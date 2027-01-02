#!/usr/bin/env python3
"""Bring the six-piece 3D decor kit into the game on one shared atlas.

    python3 tools/import_decor.py <kit folder>

<kit folder> holds the kit's .glb files (decor_banner, decor_flag,
decor_hanging_sign, decor_ivy, decor_signpost, decor_spikes).  All six embed
the same painted atlas, so — unlike tools/import_figures.py, which saves each
figure's pictures with the figure — the atlas is written ONCE, as
assets/decor/decor_atlas.webp (colour, full size) and
assets/decor/decor_atlas_surface.webp (roughness/metal, half size), and every
shape is stored with its embedded pictures and material stripped: the game
paints all six from the one atlas through the figure shader.

The shapes keep their kit geometry untouched: one mesh, metres, feet at the
origin (the hanging sign hangs from its wall plate), front toward -Z.
"""
import io
import json
import struct
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "decor"
NAMES = ["decor_banner", "decor_flag", "decor_hanging_sign",
         "decor_ivy", "decor_signpost", "decor_spikes"]
SURFACE_SIZE = 512  # The surface (roughness/metal) atlas, half the colour one.


def read_glb(path):
    data = path.read_bytes()
    assert data[:4] == b"glTF", f"{path}: not a GLB"
    jlen = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(data[20:20 + jlen])
    off = 20 + jlen
    blen = struct.unpack_from("<I", data, off)[0]
    return gltf, bytearray(data[off + 8:off + 8 + blen])


def image_bytes(gltf, blob, index):
    view = gltf["bufferViews"][gltf["images"][index]["bufferView"]]
    start = view.get("byteOffset", 0)
    return bytes(blob[start:start + view["byteLength"]])


def atlas_of(gltf, blob):
    """The (colour, surface) picture pair of a kit shape's one material."""
    material = gltf["materials"][0]["pbrMetallicRoughness"]
    colour = gltf["textures"][material["baseColorTexture"]["index"]]
    surface = gltf["textures"][material["metallicRoughnessTexture"]["index"]]
    return (image_bytes(gltf, blob, colour["source"]),
            image_bytes(gltf, blob, surface["source"]))


# The kit modelled the two cloths facing +Z, so from the front — the way the
# game's camera comes — backface culling would hide them.  Turn the cloth
# triangles around and flip the normals of the vertices only they use.  The
# banner's cloth is the part sampling the BANNER atlas region; the flag's
# UVs sprawl, so its cloth is picked by shape instead: out along the pole's
# +X and up high, where only cloth is.
CLOTH = {
    "decor_banner": ("uv", (0.0, 0.25, 0.4375, 0.78125)),
    "decor_flag": ("box", (0.12, 1.8)),
}
FORMATS = {5126: ("f", 4), 5123: ("H", 2), 5125: ("I", 4)}


def _read_accessor(gltf, blob, index):
    accessor = gltf["accessors"][index]
    view = gltf["bufferViews"][accessor["bufferView"]]
    fmt, size = FORMATS[accessor["componentType"]]
    count = accessor["count"] * ({"SCALAR": 1, "VEC2": 2, "VEC3": 3}[accessor["type"]])
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    return list(struct.unpack_from(f"<{count}{fmt}", blob, start)), accessor, start


def fix_cloth(name, gltf, blob):
    mode, spec = CLOTH[name]
    primitive = gltf["meshes"][0]["primitives"][0]
    indices, index_accessor, index_start = _read_accessor(gltf, blob, primitive["indices"])
    uvs, _, _ = _read_accessor(gltf, blob, primitive["attributes"]["TEXCOORD_0"])
    points, _, _ = _read_accessor(gltf, blob, primitive["attributes"]["POSITION"])
    normals, _, normal_start = _read_accessor(gltf, blob, primitive["attributes"]["NORMAL"])
    cloth_vertices = set()
    other_vertices = set()
    for t in range(0, len(indices), 3):
        tri = indices[t:t + 3]
        if mode == "uv":
            u0, v0, u1, v1 = spec
            cu = sum(uvs[i * 2] for i in tri) / 3.0
            cv = sum(uvs[i * 2 + 1] for i in tri) / 3.0
            is_cloth = u0 + 0.005 < cu < u1 - 0.005 and v0 + 0.005 < cv < v1 - 0.005
        else:
            min_x, min_y = spec
            is_cloth = all(points[i * 3] > min_x and points[i * 3 + 1] > min_y for i in tri)
        if is_cloth:
            indices[t + 1], indices[t + 2] = indices[t + 2], indices[t + 1]
            cloth_vertices.update(tri)
        else:
            other_vertices.update(tri)
    fmt, _ = FORMATS[index_accessor["componentType"]]
    struct.pack_into(f"<{len(indices)}{fmt}", blob, index_start, *indices)
    for vertex in cloth_vertices - other_vertices:
        for k in range(3):
            normals[vertex * 3 + k] = -normals[vertex * 3 + k]
    struct.pack_into(f"<{len(normals)}f", blob, normal_start, *normals)


def stripped(gltf, blob):
    """The shape with pictures, samplers and materials removed.

    The picture bytes go too: their buffer views are dropped from the binary
    chunk and the remaining views are packed tight, so the file carries
    geometry only.
    """
    image_views = {gltf["images"][t["source"]]["bufferView"]
                   for t in gltf.get("textures", [])}
    image_views |= {img["bufferView"] for img in gltf.get("images", [])}
    for key in ("images", "textures", "samplers", "materials"):
        gltf.pop(key, None)
    for mesh in gltf.get("meshes", []):
        for primitive in mesh["primitives"]:
            primitive.pop("material", None)
    views = []
    remap = {}
    packed = bytearray()
    for index, view in enumerate(gltf["bufferViews"]):
        if index in image_views:
            continue
        start = view.get("byteOffset", 0)
        packed += b"\0" * (-len(packed) % 4)
        remap[index] = len(views)
        view = dict(view, byteOffset=len(packed))
        packed += blob[start:start + view["byteLength"]]
        views.append(view)
    gltf["bufferViews"] = views
    gltf["buffers"] = [{"byteLength": len(packed)}]
    for accessor in gltf.get("accessors", []):
        if "bufferView" in accessor:
            accessor["bufferView"] = remap[accessor["bufferView"]]
    head = json.dumps(gltf, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    packed = bytes(packed) + b"\0" * (-len(packed) % 4)
    return (b"glTF" + struct.pack("<II", 2, 12 + len(head) + 8 + len(packed))
            + struct.pack("<I", len(head)) + b"JSON" + head
            + struct.pack("<I", len(packed)) + b"BIN\0" + packed)


# The kit's first run painted the leaf and grass bands (rows 895 and below in
# a 1024 atlas) plainer than its second; the three shapes that were not
# rebuilt carry that older copy, but none of them samples those bands, so the
# newest copy paints all six right.  A difference anywhere else would mean
# the kit no longer shares one atlas, and the import stops instead of
# painting a shape wrong.
REPAINTED_FROM = 895

def colour_matches(candidate, canonical):
    a = Image.open(io.BytesIO(candidate)).convert("RGB")
    b = Image.open(io.BytesIO(canonical)).convert("RGB")
    if a.size != b.size:
        return False
    pa, pb = a.load(), b.load()
    for y in range(min(REPAINTED_FROM, a.height)):
        for x in range(a.width):
            if pa[x, y] != pb[x, y]:
                return False
    return True

def main():
    kit = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    shapes = {}
    for name in NAMES:
        gltf, blob = read_glb(kit / f"{name}.glb")
        if name in CLOTH:
            fix_cloth(name, gltf, blob)
        shapes[name] = (gltf, blob, atlas_of(gltf, blob))
    # The hanging sign and ivy carry the newest atlas; take it as the one.
    colour, surface = shapes["decor_ivy"][2]
    for name in NAMES:
        mine_colour, mine_surface = shapes[name][2]
        if mine_surface != surface or not colour_matches(mine_colour, colour):
            print(f"{name}: embedded atlas differs outside the repainted "
                  "leaf/grass bands; the kit no longer shares one atlas — stopping")
            return 1
        (OUT / f"{name}.glb").write_bytes(stripped(shapes[name][0], shapes[name][1]))
    Image.open(io.BytesIO(colour)).convert("RGB").save(
        OUT / "decor_atlas.webp", "WEBP", quality=86, method=6)
    Image.open(io.BytesIO(surface)).convert("RGB").resize(
        (SURFACE_SIZE, SURFACE_SIZE), Image.LANCZOS).save(
        OUT / "decor_atlas_surface.webp", "WEBP", quality=86, method=6)
    for path in sorted(OUT.iterdir()):
        print(f"{path.name}: {path.stat().st_size} bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
