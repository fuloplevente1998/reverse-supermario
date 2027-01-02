extends SceneTree
# Flaws of the 3D view that show on the phone but break no rule of the game: a
# walkway beside its collision, cracks and cliffs in the land, pictures that
# hang in the air and stone with a smeared picture. Measured on the meshes, so
# that it needs no screen.
# Arguments: numbers of the stages; without any all ten.
const SideStageOne = preload("res://scripts/side_stage_one.gd")
const SideWorldStage = preload("res://scripts/side_world_stage.gd")
const Course = preload("res://scripts/side_world_course.gd")
const CELL := 1.0 # Metres along the route of one drawer of triangles.
const EDGE := 0.35 # Steps and banks are rounded this far from their edge.
const FLOAT := 0.3 # Air under a standing picture.
const CLIFF := 1.25 # Highest jump of the land along a quarter of a metre.
const STANDING := ["near", "mid", "undergrowth", "tufts"]

var _failed := 0

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var stages := Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return arg.is_valid_int()).map(func(arg: String) -> int: return int(arg))
    if stages.is_empty():
        stages = range(1, 16)
    for number: int in stages:
        for code: int in [77, 4021]:
            await _stage(number, code)
    if _failed > 0:
        push_error("%d flaws in the 3D view" % _failed)
        quit(1)
        return
    print("SCENE_QUALITY_SMOKE_OK: walkway on its collision, land without cracks, nothing in the air, no smeared stone on stages %s" % [stages])
    quit(0)

func _stage(number: int, code: int) -> void:
    load("res://scripts/progress.gd").visit = {"difficulty":code % 3,"side_view":false,"unlocked_stage":15,"open_level":2,"reach":[10,10,10]}
    SideWorldStage.course = {"stage":number}
    SideWorldStage.course_seed = code
    SideStageOne.course_seed = code
    SideStageOne.keep_course = true
    load("res://scripts/stage_generator.gd").keep_course(true)
    var stage = load("res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(stage)
    await process_frame
    var course: Dictionary = SideStageOne.course if number == 1 else SideWorldStage.course
    var scene: Node3D = stage.get_node("SideScene3D")
    var stone := {}
    var land := {}
    var solid := {}
    for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
        var kind := String(mesh.name)
        if kind.begins_with("SceneStone"):
            _sort(mesh, [stone, solid])
        elif kind.begins_with("LandscapeShelf"):
            _sort(mesh, [land, solid])
        elif not kind.begins_with("Scene_") and not kind.begins_with("Light"):
            _sort(mesh, [solid])
    var place := "stage %d, course %d" % [number, code]
    _walkway(place, course, stone)
    _land(place, course, land)
    _standing(place, scene, solid)
    _smears(place, scene)
    _blocks(place, stage)
    stage.queue_free()
    await process_frame

# The painted walkway lies where the hero walks.
func _walkway(place: String, course: Dictionary, stone: Dictionary) -> void:
    var end: float = course["terrain"][-1][1]
    var z := 0.5
    while z < end:
        if not _near_edge(course, z):
            var wanted: float = Course.height_at(course, z)
            for x: float in [-2.2, 0.0, 2.2]:
                var found := _top(stone, x, z)
                if absf(found-wanted) > 0.12:
                    _flaw("%s: walkway at x %.1f z %.1f lies %s instead of %.2f" % [place, x, z, "nowhere" if found == -INF else "at %.2f" % found, wanted])
        z += 0.25

# The land beside it has neither cracks nor cliffs.
func _land(place: String, course: Dictionary, land: Dictionary) -> void:
    var end: float = course["terrain"][-1][1]
    for x: float in [-7.0, -3.6, 3.6, 7.0]:
        var last := -INF
        var z := 0.5
        while z < end:
            var gap: bool = course["gaps"].any(func(at: Vector2) -> bool: return z > at.x-0.4 and z < at.y+0.4)
            var found := -INF if gap else _top(land, x, z)
            if not gap and found == -INF:
                _flaw("%s: hole in the land at x %.1f z %.1f" % [place, x, z])
            elif last > -INF and found > -INF and absf(found-last) > CLIFF:
                _flaw("%s: cliff of %.2f m in the land at x %.1f z %.1f" % [place, absf(found-last), x, z])
            last = found
            z += 0.25

# Plants, trees and houses stand on something.
func _standing(place: String, scene: Node3D, solid: Dictionary) -> void:
    for mesh: MeshInstance3D in scene.find_children("Scene_*", "MeshInstance3D", true, false):
        var kind := String(mesh.name).trim_prefix("Scene_")
        if not STANDING.any(func(start: String) -> bool: return kind.begins_with(start)):
            continue
        var points: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        for i in range(0, points.size()-5, 6): # Two triangles for each picture.
            var foot := mesh.global_transform*((points[i+2]+points[i+5])*0.5)
            var under := _top(solid, foot.x, foot.z, foot.y+FLOAT)
            if under == -INF and _top(solid, foot.x, foot.z) > -INF:
                continue # Its foot is in the ground.
            if foot.y-under > FLOAT:
                _flaw("%s: %s hangs %.2f m above the ground at %s" % [place, kind, foot.y-under, foot])

# Everywhere on the masonry about as many points of the picture on a metre.
func _smears(place: String, scene: Node3D) -> void:
    for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
        var kind := String(mesh.name)
        if not (kind.begins_with("SceneStone") or kind.begins_with("SceneMasonry") or kind.begins_with("SceneLoose") or kind.begins_with("SceneTerrace")):
            continue
        for surface in range(mesh.mesh.get_surface_count()):
            var arrays := mesh.mesh.surface_get_arrays(surface)
            var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var picture: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
            var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
            for i in range(0, order.size(), 3):
                var a := points[order[i]]
                var area := (points[order[i+1]]-a).cross(points[order[i+2]]-a).length()*0.5
                if area < 0.12:
                    continue
                var o := picture[order[i]]
                var share := absf((picture[order[i+1]]-o).cross(picture[order[i+2]]-o))*0.5
                if share/area < 0.004:
                    _flaw("%s: smeared picture on %s at %s, %.2f square metres" % [place, kind, mesh.global_transform*a, area])

func _near_edge(course: Dictionary, z: float) -> bool:
    if course["gaps"].any(func(gap: Vector2) -> bool: return z > gap.x-EDGE and z < gap.y+EDGE):
        return true
    return course["terrain"].any(func(part: Array) -> bool: return absf(part[0]-z) < EDGE or absf(part[1]-z) < EDGE)

# The stone and its collider both meet a player coming from either end.
func _blocks(place: String, stage: Node3D) -> void:
    for block: StaticBody3D in stage.find_children("JumpBlock*", "StaticBody3D", false, false):
        var skin: MeshInstance3D = block.get_node("SceneBlock")
        var shape: CollisionShape3D = block.get_child(0)
        var box: BoxShape3D = shape.shape
        var faces := skin.mesh.get_faces()
        var middle := shape.position
        for direction: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
            var start := middle+direction*4.0
            var closed := false
            for i in range(0, faces.size(), 3):
                var outward := (faces[i+2]-faces[i]).cross(faces[i+1]-faces[i]).normalized()
                if absf(outward.dot(direction)) > 0.9 and Geometry3D.segment_intersects_triangle(start, middle, faces[i], faces[i+1], faces[i+2]) != null:
                    closed = true
                    break
            if not closed:
                _flaw("%s: %s has an open face towards %s" % [place, block.name, direction])
        if shape.disabled or block.collision_layer == 0 or box.size.x < 5.2-0.01 or not is_equal_approx(box.size.z, 2.0):
            _flaw("%s: %s is missing its full-width solid collider" % [place, block.name])

func _flaw(text: String) -> void:
    _failed += 1
    if _failed <= 25:
        print("FLAW ", text)

# Triangles seen from above, in drawers along the route.
func _sort(mesh: MeshInstance3D, chests: Array) -> void:
    for surface in range(mesh.mesh.get_surface_count()):
        var arrays := mesh.mesh.surface_get_arrays(surface)
        var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
        for i in range(0, order.size(), 3):
            var a := mesh.global_transform*points[order[i]]
            var b := mesh.global_transform*points[order[i+1]]
            var c := mesh.global_transform*points[order[i+2]]
            if absf((b.x-a.x)*(c.z-a.z)-(c.x-a.x)*(b.z-a.z)) < 0.0001:
                continue # Upright: nothing stands on it.
            for drawer in range(floori(minf(a.z, minf(b.z, c.z))/CELL), floori(maxf(a.z, maxf(b.z, c.z))/CELL)+1):
                for chest: Dictionary in chests:
                    if not chest.has(drawer):
                        chest[drawer] = []
                    chest[drawer].append([a, b, c])

# Height of the highest triangle at this place, but none above `most`.
func _top(chest: Dictionary, x: float, z: float, most := INF) -> float:
    var best := -INF
    for three: Array in chest.get(floori(z/CELL), []):
        var a: Vector3 = three[0]
        var b: Vector3 = three[1]
        var c: Vector3 = three[2]
        var whole := (b.z-c.z)*(a.x-c.x)+(c.x-b.x)*(a.z-c.z)
        var u := ((b.z-c.z)*(x-c.x)+(c.x-b.x)*(z-c.z))/whole
        var v := ((c.z-a.z)*(x-c.x)+(a.x-c.x)*(z-c.z))/whole
        if u < -0.001 or v < -0.001 or u+v > 1.001:
            continue
        var y := a.y*u+b.y*v+c.y*(1.0-u-v)
        if y <= most:
            best = maxf(best, y)
    return best
