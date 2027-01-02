extends RefCounted
# Real 3D props beside the route, from the six-piece decor kit: a banner, a
# flag, a hanging sign, ivy, a signpost and a row of spikes.  They exist only
# in the 3D view — plain MeshInstance3D nodes on the 3D layer, no collision,
# no physics, no script, no light — and the side view never hears of them.
#
# All six shapes are painted from one shared atlas through the figure shader
# (assets/decor/decor_atlas.webp + decor_atlas_surface.webp, brought in by
# tools/import_decor.py), so the whole set costs the app one texture pair.
#
# Placement is rolled with its own dice, seeded from the course, so a stage
# always grows the same props.  It runs before the weather, the meadow and
# the tufts, and those fill only the triangles that are left; the props
# themselves never exceed BUDGET triangles on a stage.
const Court = preload("res://scripts/side_world_court.gd")
const SHAPES := {
    "banner": ["res://assets/decor/decor_banner.glb", 612],
    "flag": ["res://assets/decor/decor_flag.glb", 312],
    "sign": ["res://assets/decor/decor_hanging_sign.glb", 596],
    "ivy": ["res://assets/decor/decor_ivy.glb", 1030],
    "signpost": ["res://assets/decor/decor_signpost.glb", 316],
    "spikes": ["res://assets/decor/decor_spikes.glb", 508],
}
# Which stage grows which props, by its name in the work order.
const PLAN := {
    1: ["banner", "flag", "sign", "ivy", "signpost"], # castle yard
    2: ["ivy", "signpost", "flag"], # royal gardens
    3: ["flag", "signpost"], # eagle cliff
    4: ["banner", "flag", "spikes"], # frozen bastion
    5: ["sign", "spikes"], # iron forge
    6: ["signpost", "sign", "flag"], # windmill valley
    7: [], # catacombs: nothing
    8: ["signpost", "spikes"], # shadow gorge
    9: ["spikes", "banner", "ivy"], # black forest fortress
    10: ["banner", "flag", "spikes"], # crown citadel
    11: ["sign", "flag", "signpost"], # storm harbour
    12: ["flag", "sign", "banner"], # sand city
    13: ["signpost"], # crystal mine
    14: ["signpost", "ivy"], # swamp
    15: ["banner", "flag"], # cloud castle
}
const BUDGET := 5600 # Of the 6000 the work order allows, per stage.
# What each stage's scene can still carry.  The whole 3D scene is capped at
# 60000 triangles (tests/world_art_smoke.gd), and while the weather, the
# meadow and the tufts do shrink when the props spend first, they do not
# shrink triangle for triangle — measured on the longest courses, they give
# back only a third or so.  So a stage that already builds near the cap
# (most of the long ones sit at about 58100) gets only the headroom it
# truly has; stages with room to spare get the full budget.
const ROOM := {
    1: 5600, 2: 5600, 3: 1100, 4: 2200, 5: 3300, 6: 5000, 7: 0,
    8: 1100, 9: 1300, 10: 1300, 11: 1300, 12: 1300, 13: 1200, 14: 1350,
    15: 1100,
}
const REACH := 70.0 # visibility_range_end: far props cost nothing.
const FROM := 16.0 # No props in the first metres, where the knight starts.
const CLEAR := 0.3 # Free air between a prop and the walkway's edge.
const DRESSING_GAP := 3.5 # Space along the route between foreground props.
const WALL_IN := 0.01 # Wall props sit this far into the wall face.

static var _meshes := {}
static var _look: ShaderMaterial

static func build(scene: Node3D, number: int, course: Dictionary, dressing: Array[Vector3]) -> void:
    var kinds: Array = PLAN.get(number, [])
    if kinds.is_empty():
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = int(course["seed"])*131+number*17+913
    var end: float = course["terrain"][-1][1]
    var bays := _wall_bays(course)
    var tall: float = Court.LOOKS[number]["tall"]
    var budget: int = mini(BUDGET, ROOM.get(number, BUDGET))
    var spent := 0
    var ivies := 0
    var cycle: Array = kinds.duplicate()
    _shuffle(cycle, rng)
    var turn := 0
    var last := ""
    var side := 1.0 if rng.randf() < 0.5 else -1.0
    var z := FROM+rng.randf_range(0.0, 8.0)
    while z < end-14.0:
        # The next kind in the cycle that is not a repeat of the last one and
        # still fits the triangle budget; if none fits, the stage is full.
        var kind := ""
        var cost := 0
        for probe in range(cycle.size()):
            var next: String = cycle[(turn+probe) % cycle.size()]
            if next == last and cycle.size() > 1:
                continue # Never the same twice in a row, where a choice exists.
            var price := _price(next, ivies)
            if spent+price <= budget:
                kind = next
                cost = price
                turn += probe+1
                break
        if kind.is_empty():
            break
        var hanging := kind in ["ivy", "sign"]
        var slot := z if hanging else _ground_slot(scene, kind, side, z, end, dressing)
        var spot := _place(scene, kind, side, slot, bays, tall, rng, ivies) if slot >= FROM else []
        if not spot.is_empty():
            for node: MeshInstance3D in spot:
                scene.add_child(node, true)
            spent += cost
            if kind == "ivy":
                ivies += 1
            last = kind
        side = -side
        z += rng.randf_range(25.0, 40.0)

static func _price(kind: String, ivies: int) -> int:
    # Every second ivy grows dense: two overlapping copies, one mirrored.
    return SHAPES[kind][1]*(2 if kind == "ivy" and ivies % 2 == 1 else 1)

# One prop (or, for a dense ivy, its pair) at about `z` on `side`, or an
# empty array when the spot cannot hold it: over a gap, on a slope, with no
# wall where a wall is needed.  Nothing stands on the walkway, and nothing
# reaches over it below head-clearing height: every prop's whole footprint
# stays outside the walkway's half width plus CLEAR.  The terrace posts
# stand at x = 2.51, inside the walkway's edge, so off the walkway is
# already clear of them, and the land beside the route only starts to rise
# at 9 m, so land_at(z) is the ground height everywhere a prop can stand.
static func _place(scene: Node3D, kind: String, side: float, z: float, bays: Array, tall: float, rng: RandomNumberGenerator, ivies: int) -> Array:
    match kind:
        "ivy", "sign":
            return _on_wall(scene, kind, side, z, bays, tall, rng, ivies)
        "spikes":
            var at := Vector3(side*(scene.PATH+CLEAR+0.25), scene.land_at(z)-0.03, z)
            return [_node(kind, Transform3D(Basis(Vector3.UP, PI*0.5), at))]
        "banner", "flag":
            var yaw := rng.randf_range(-0.21, 0.21) # Never a stiff copy: up to 12 degrees.
            var at := Vector3(_out(kind, side, yaw, scene.PATH), scene.land_at(z)-0.03, z)
            return [_node(kind, Transform3D(Basis(Vector3.UP, yaw), at))]
        "signpost":
            var at := Vector3(_out(kind, side, 0.0, scene.PATH), scene.land_at(z)-0.03, z)
            return [_node(kind, Transform3D(Basis(), at))]
    return []

# Move a ground prop a little if an established picture occupies the same row.
static func _ground_slot(scene: Node3D, kind: String, side: float, z: float, end: float, dressing: Array[Vector3]) -> float:
    var half := 0.9 if kind == "spikes" else 0.5
    if not _ground_ok(scene, z, half):
        return -INF
    for offset: float in [0.0, 4.0, -4.0, 8.0, -8.0]:
        var candidate := z+offset
        if candidate < FROM or candidate >= end-14.0:
            continue
        if dressing.any(func(at: Vector3) -> bool: return at.x*side > 0.0 and absf(at.z-candidate) < DRESSING_GAP):
            continue
        if _ground_ok(scene, candidate, half):
            return candidate
    return -INF

# How far out the origin of a ground prop stands on `side`, so that even
# turned by `yaw` no part of it crosses the walkway's edge plus CLEAR.
static func _out(kind: String, side: float, yaw: float, path_half: float) -> float:
    var box: AABB = _meshes_of(kind).get_aabb()
    var turn := Basis(Vector3.UP, yaw)
    var low := 1e9
    var high := -1e9
    for corner in [box.position, box.position+Vector3(box.size.x, 0, 0),
            box.position+Vector3(0, 0, box.size.z), box.position+Vector3(box.size.x, 0, box.size.z)]:
        var spun: Vector3 = turn*corner
        low = minf(low, spun.x)
        high = maxf(high, spun.x)
    # side > 0: the prop's lowest x must clear the edge; side < 0: its highest.
    return path_half+CLEAR-low if side > 0.0 else -(path_half+CLEAR)-high

# Flat, unbroken ground at z: not over a gap and not on a step or a ramp,
# checked a little beyond the prop's own length along the route.
static func _ground_ok(scene: Node3D, z: float, half: float) -> bool:
    if scene._over_gap(z-half) or scene._over_gap(z+half):
        return false
    return absf(scene.land_at(z-half-0.4)-scene.land_at(z+half+0.4)) <= 0.3

# Ivy and the hanging sign live on the long wall.  The wall runs in bays of
# about 8 m between the gaps (see Court._run); both props take the middle of
# a bay that is still free, nearest the rolled z, and are skipped when no
# bay is near — never floating in the air where the wall is not.
static func _on_wall(scene: Node3D, kind: String, side: float, z: float, bays: Array, tall: float, rng: RandomNumberGenerator, ivies: int) -> Array:
    var bay := _bay_near(bays, z)
    if bay < 0.0:
        return []
    var ground: float = scene.land_at(bay)
    if kind == "ivy":
        if tall < 1.9: # The wall must be able to hold the whole plant.
            return []
        var turn := Basis(Vector3.UP, PI*0.5 if side > 0.0 else -PI*0.5)
        var at := Vector3(side*(Court.WALL_X+WALL_IN), ground-0.02, bay)
        var out := [_node(kind, Transform3D(turn, at))]
        if ivies % 2 == 1:
            # A second, mirrored copy overlapping the first, where it should
            # look dense.  The mirror flips the shape's own width axis.
            var flip := Transform3D(turn*Basis.from_scale(Vector3(-1, 1, 1)),
                Vector3(at.x, ground-0.02, bay+0.85))
            out.append(_node(kind, flip))
        return out
    # The hanging sign: its origin is the back of its wall plate and its arm
    # reaches toward -Z, so a quarter turn points the arm at the route and
    # the board at the camera coming up the way.  It hangs as high as the
    # wall allows, never with its board in a walker's face.
    var height := clampf(tall-0.85, 1.3, 2.6)
    var turn := Basis(Vector3.UP, PI*0.5 if side > 0.0 else -PI*0.5)
    var at := Vector3(side*(Court.WALL_X+WALL_IN), ground+height, bay)
    return [_node(kind, Transform3D(turn, at))]

# Middles of the wall's bays, recomputed with the court's own rule, so a
# wall prop can only land where the wall truly stands.
static func _wall_bays(course: Dictionary) -> Array:
    var end: float = course["terrain"][-1][1]+Court.VIEW
    var out := []
    var from := -36.0
    for gap: Vector2 in course["gaps"]+[Vector2(end, end)]:
        var to := gap.x-2.6
        if to-from >= 2.0:
            var count := maxi(1, roundi((to-from)/Court.BAY))
            var bay := (to-from)/count
            for i in range(count):
                var middle := from+bay*(i+0.5)
                if middle >= 8.0 and middle <= end-Court.VIEW-6.0:
                    out.append(middle)
        from = gap.y+2.6
    return out

static func _bay_near(bays: Array, z: float) -> float:
    var best := -1.0
    var best_off := 14.0
    for middle: float in bays:
        var off := absf(middle-z)
        if off < best_off:
            best = middle
            best_off = off
    if best >= 0.0:
        bays.erase(best)
    return best

static func _node(kind: String, where: Transform3D) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = "Decor_"+kind
    node.mesh = _meshes_of(kind)
    node.material_override = _material()
    node.transform = where
    node.layers = 2
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.visibility_range_end = REACH
    node.add_to_group("decor")
    return node

static func _meshes_of(kind: String) -> ArrayMesh:
    if not _meshes.has(kind):
        var packed: PackedScene = load(SHAPES[kind][0])
        var root := packed.instantiate()
        var found: MeshInstance3D = root if root is MeshInstance3D else null
        if found == null:
            for child in root.find_children("*", "MeshInstance3D", true, false):
                found = child
                break
        _meshes[kind] = found.mesh
        root.free()
    return _meshes[kind]

static func _material() -> ShaderMaterial:
    if _look == null:
        _look = ShaderMaterial.new()
        _look.shader = load("res://assets/materials/figure.gdshader")
        _look.set_shader_parameter("colour", load("res://assets/decor/decor_atlas.webp"))
        _look.set_shader_parameter("surface", load("res://assets/decor/decor_atlas_surface.webp"))
    return _look

static func _shuffle(kinds: Array, rng: RandomNumberGenerator) -> void:
    for i in range(kinds.size()-1, 0, -1):
        var j := rng.randi_range(0, i)
        var hold = kinds[i]
        kinds[i] = kinds[j]
        kinds[j] = hold
