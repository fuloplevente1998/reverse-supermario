extends SceneTree
# The 3D decor kit, placed by scripts/side_world_decor.gd: on every stage
# the props the work order names for it, and only those — each one a plain
# MeshInstance3D on the 3D layer (2), with no collision, no script and no
# light, standing on the ground off the walkway (or flat on the long wall,
# for the ivy and the hanging sign), never over a gap, the whole set within
# its triangle allowance, and the same course seed growing the same props
# in the same places.
const Course = preload("res://scripts/side_world_course.gd")
const FirstCourse = preload("res://scripts/side_course.gd")
const Scene3D = preload("res://scripts/side_world_scene3d.gd")
const Paint = preload("res://scripts/side_world_paint.gd")
const Decor = preload("res://scripts/side_world_decor.gd")
const PATH := 2.75 # Half width of the walkway, as in the scene.

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var progress := ConfigFile.new()
    progress.set_value("progress", "difficulty", 2)
    progress.save("user://reverse_platformer_progress.cfg")
    for number in range(1, 16):
        var stage = load("res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number).instantiate()
        root.add_child(stage)
        await process_frame
        _check(stage.get_node("SideScene3D"), number)
        stage.queue_free()
        await process_frame
    # The same seed must grow the same props in the same places.  (Stage 1
    # composes its course elsewhere; 9 and 14 prove the rule.)
    var game := Node3D.new()
    root.add_child(game)
    _check_banner_spacing(game)
    for number in [9, 14]:
        var first := await _snapshot(game, number)
        var second := await _snapshot(game, number)
        assert(first == second, "Stage %d decor moved between builds of one course" % number)
        assert(not first.is_empty(), "Stage %d grew no decor to compare" % number)
    print("DECOR_SMOKE_OK: kit props placed by the work order on all fifteen stages")
    quit(0)

func _check_banner_spacing(game: Node3D) -> void:
    Paint.use(1)
    var scene := Scene3D.build(game, 1, FirstCourse.compose(77, 1))
    var banner: MeshInstance3D = scene.find_child("Decor_banner", false, false)
    var cards := scene.find_children("Scene_great_banner*", "MeshInstance3D", false, false)
    assert(banner != null and not cards.is_empty(), "The courtyard must have both kinds of banner")
    for card: MeshInstance3D in cards:
        var points: PackedVector3Array = card.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        for i in range(0, points.size(), 6):
            var foot := (points[i+2]+points[i+5])*0.5
            if foot.x*banner.position.x > 0.0:
                assert(absf(foot.z-banner.position.z) >= Decor.DRESSING_GAP, "The model banner sits behind a painted banner")
    scene.free()

func _check(scene: Node3D, number: int) -> void:
    var props := get_nodes_in_group("decor")
    props = props.filter(func(node: Node) -> bool: return scene.is_ancestor_of(node))
    var allowed: Array = Decor.PLAN.get(number, [])
    if allowed.is_empty():
        assert(props.is_empty(), "Stage %d must stay bare, grew %d props" % [number, props.size()])
        return
    assert(not props.is_empty(), "Stage %d grew no decor" % number)
    var triangles := 0
    var boxes: Array = []
    for node: MeshInstance3D in props:
        assert(node is MeshInstance3D and node.get_script() == null and node.get_child_count() == 0,
            "%s is not a plain prop" % node.name)
        assert(node.layers == 2, "%s is not on the 3D layer only" % node.name)
        assert(node.material_override is ShaderMaterial
            and (node.material_override as ShaderMaterial).shader.resource_path.ends_with("figure.gdshader"),
            "%s is not painted by the shared atlas material" % node.name)
        assert(absf(node.visibility_range_end-70.0) < 5.0, "%s does not fade at about 70 m" % node.name)
        var kind := _kind_of(node.name)
        assert(allowed.has(kind), "Stage %d grew a %s, which its plan does not name" % [number, kind])
        var counted := 0
        for surface in range(node.mesh.get_surface_count()):
            var arrays: Array = node.mesh.surface_get_arrays(surface)
            counted += arrays[Mesh.ARRAY_INDEX].size()/3 if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX].size()/3
        assert(counted == Decor.SHAPES[kind][1], "%s has %d triangles, the kit shape has %d" % [node.name, counted, Decor.SHAPES[kind][1]])
        triangles += counted
        var box: AABB = node.global_transform*node.mesh.get_aabb()
        boxes.append([kind, box])
        var zc := (box.position.z+box.end.z)*0.5
        assert(box.end.x <= -PATH+0.02 or box.position.x >= PATH-0.02,
            "%s reaches over the walkway: %s" % [node.name, box])
        assert(not scene._over_gap(box.position.z) and not scene._over_gap(box.end.z),
            "%s hangs over a gap: %s" % [node.name, box])
        var ground: float = scene.land_at(zc)
        if kind == "sign":
            assert(box.position.y > ground+0.8, "The sign %s hangs in a walker's face: %s" % [node.name, box])
            assert(box.end.x >= 8.35 or box.position.x <= -8.35, "The sign %s is not on the wall: %s" % [node.name, box])
        else:
            assert(absf(box.position.y-ground) <= 0.3, "%s floats or is buried: bottom %f, ground %f" % [node.name, box.position.y, ground])
            if kind == "ivy":
                assert(box.end.x >= 8.35 or box.position.x <= -8.35, "The ivy %s is not flat on the wall: %s" % [node.name, box])
    assert(triangles <= 6000, "Stage %d decor costs %d triangles" % [number, triangles])
    # No prop inside another — except a dense ivy's own mirrored copy.
    for a in range(boxes.size()):
        for b in range(a+1, boxes.size()):
            if boxes[a][0] == "ivy" and boxes[b][0] == "ivy" \
                    and absf(boxes[a][1].get_center().z-boxes[b][1].get_center().z) < 1.2:
                continue
            assert(not boxes[a][1].intersects(boxes[b][1].grow(0.05)),
                "Stage %d: %s inside %s" % [number, boxes[a][1], boxes[b][1]])
    var total := 0
    for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
        for surface in range(mesh.mesh.get_surface_count()):
            var arrays: Array = mesh.mesh.surface_get_arrays(surface)
            total += arrays[Mesh.ARRAY_INDEX].size()/3 if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX].size()/3
    assert(total < 60000, "Stage %d scene too heavy with decor: %d" % [number, total])

func _kind_of(node_name: String) -> String:
    var rest := node_name.trim_prefix("Decor_")
    while not rest.is_empty() and rest[-1].is_valid_int():
        rest = rest.left(rest.length()-1)
    return rest

func _snapshot(game: Node3D, number: int) -> Array:
    Paint.use(number)
    var course: Dictionary = Course.compose(number, 77, 2)
    var scene: Node3D = Scene3D.build(game, number, course)
    var out := []
    for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
        if node.is_in_group("decor"):
            out.append([node.name, node.transform.origin, node.transform.basis.get_euler()])
    out.sort()
    scene.queue_free()
    await process_frame
    return out
