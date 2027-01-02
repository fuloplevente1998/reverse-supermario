extends SceneTree
# The second route of stage one: fair, walkable, solid in 3D and one-way in
# the side view, with room for the lower route.

const Course = preload("res://scripts/side_course.gd")
const Ground = preload("res://scripts/side_world_course.gd")
const SideStageOne = preload("res://scripts/side_stage_one.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")
const FLAG_TO_STEPS := 30.0

var stage: Node3D
var player: CharacterBody3D
var way: Node3D

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _verify() -> void:
    root.size = Vector2i(1280,720)
    var far := 0.0
    for level in range(3):
        var reach := _rules(level)
        if reach < 0.0: return
        far = maxf(far, reach)
    Engine.physics_ticks_per_second = 960
    Engine.max_physics_steps_per_frame = 128
    Engine.time_scale = 16.0
    for level in range(3):
        if not await _walk(70+level, level): return
    Engine.time_scale = 1.0
    Engine.physics_ticks_per_second = 60
    if not await _details(): return
    print("UPPER_WAY_SMOKE_OK: 1000 courses on each difficulty, a way up within %.0f m of every flag, three upper routes walked, one-way, harmless falls, both views, archers and helpers" % far)
    quit(0)

# Blocks and traps of stages 2-10 are written down in the way of stage one.
func _compose(number: int, seed_value: int, level: int) -> Dictionary:
    if number == 1:
        return Course.compose(seed_value, level)
    var course: Dictionary = Ground.compose(number, seed_value, level)
    course["blocks"] = course["blocks"].map(func(block): return ["block", block[1], block[0]])
    course["spikes"] = course["traps"].map(func(trap): return trap[1])
    return course

# Returns the longest way from a flag to the next steps up, or -1 on failure.
func _rules(level: int, number := 1, seeds := 1000) -> float:
    var width: float = [3.0,2.4,1.8][level]
    var hole_most: float = [1.5,2.2,3.0][level]
    var holes := 0
    var metres := 0.0
    var farthest := 0.0
    for seed_value in range(seeds):
        var course: Dictionary = _compose(number, seed_value, level)
        var tag := " (stage %d, seed %d, level %d)" % [number, seed_value, level]
        if seed_value % 20 == 0 and not _check(str(course["upper"]) == str(_compose(number, seed_value, level)["upper"]), "Same seed, different upper way"+tag): return -1.0
        var upper: Array = course["upper"]
        var flags: Array = course["checkpoints"]
        var starts := []
        var ends := []
        var run_top := 0.0
        for i in range(upper.size()):
            var part: Array = upper[i]
            var new_chain: bool = i == 0 or (part[3] == "step" and upper[i-1][3] != "step")
            if new_chain:
                starts.append(part[0])
                if i > 0: ends.append(upper[i-1][1])
                if not _check(part[3] == "step", "A chain without steps"+tag): return -1.0
            else:
                var hole: float = part[0]-upper[i-1][1]
                if not _check(hole >= -0.001 and part[2]-upper[i-1][2] <= 1.551, "Too high or overlapping: %s %s" % [upper[i-1], part]+tag): return -1.0
                if not _check(hole <= (0.701 if upper[i-1][3] == "step" else hole_most+0.001), "Hole too long: %s" % hole+tag): return -1.0
                if part[3] != "step" and upper[i-1][3] != "step" and hole > 0.01:
                    holes += 1
                    # Forward or back, a missed leap ends on the ground.
                    for gap: Vector2 in course["gaps"]:
                        if not _check(upper[i-1][1]-0.5 >= gap.y or part[0]+0.5 <= gap.x, "A hole above a pit"+tag): return -1.0
                    for trap: float in course["spikes"]:
                        if not _check(upper[i-1][1]-0.5 >= trap+1.0 or part[0]+0.5 <= trap-1.0, "A hole above a trap"+tag): return -1.0
            if part[3] != "step":
                metres += part[1]-part[0]
                if not _check(part[1]-part[0] >= width-0.001, "Narrow platform %s" % [part]+tag): return -1.0
            var z: float = part[0]
            while z <= part[1]:
                var land: float = Ground.height_at(course, z)
                if not _check(part[2]-land >= (0.8 if part[3] == "step" else 2.999), "Platform too low %s" % [part]+tag): return -1.0
                if new_chain and not _check(part[2]-land <= 1.61, "First step out of reach %s" % [part]+tag): return -1.0
                z += 0.25
            for block: Array in course["blocks"]:
                if block[2]+1.0 > part[0]-4.0 and block[2]-1.0 < part[1]+4.0:
                    var block_top: float = Ground.height_at(course, block[2])+block[1]
                    if part[3] != "step":
                        if not _check(part[2] >= block_top+2.3, "Platform %s hinders the leap over the block at %s" % [part, block[2]]+tag): return -1.0
                    elif block[2]+1.0 > part[0] and block[2]-1.0 < part[1]:
                        if not _check(part[2] >= block_top+0.79, "Step %s cuts into the block at %s" % [part, block[2]]+tag): return -1.0
            for flag: float in flags:
                if not _check(part[1] <= flag-2.499 or part[0] >= flag+2.499, "Platform over a flag"+tag): return -1.0
        if not upper.is_empty(): ends.append(upper[-1][1])
        for end: float in ends:
            for gap: Vector2 in course["gaps"]:
                if not _check(end+6.5 <= gap.x or end-0.5 >= gap.y, "The way down ends in a pit"+tag): return -1.0
            for trap: float in course["spikes"]:
                if not _check(end+6.5 <= trap-1.0 or end-0.5 >= trap+1.0, "The way down ends on a trap"+tag): return -1.0
        # A way up and down in every stretch between two flags.
        var bounds: Array = [6.5]+flags+[course["end"]]
        for i in range(bounds.size()-1):
            var inside: Array = starts.filter(func(z): return z > bounds[i] and z < bounds[i+1])
            if not _check(not inside.is_empty(), "No way up between %s and %s" % [bounds[i], bounds[i+1]]+tag): return -1.0
            farthest = maxf(farthest, inside[0]-bounds[i])
        var archers: Array = course["upper_archers"]
        if not _check(archers.size() == [0,1,2][level], "Wrong number of upper archers: %d" % archers.size()+tag): return -1.0
        for z: float in archers:
            if not _check(upper.any(func(part): return part[3] == "tower" and z > part[0]+0.5 and z < part[1]-0.5), "Archer without a tower"+tag): return -1.0
    print("stage %d, level %d: %.1f holes per course, %.0f m of platforms, steps within %.0f m of a flag" % [number, level, float(holes)/seeds, metres/seeds, farthest])
    if not _check(farthest <= FLAG_TO_STEPS, "A way up is too far from its flag"): return -1.0
    return farthest

func _open(seed_value: int, level: int, abilities := []) -> void:
    var progress := ConfigFile.new()
    progress.set_value("progress", "difficulty", level)
    if not abilities.is_empty():
        progress.set_value("progress", "abilities", abilities)
    progress.save("user://reverse_platformer_progress.cfg")
    SideStageOne.course_seed = seed_value
    SideStageOne.keep_course = true
    stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    player = stage.player
    way = stage.upper_way
    for hazard in get_nodes_in_group("hazards"):
        hazard.set_physics_process(false)

func _close() -> void:
    player.touch_axis = Vector2.ZERO
    stage.queue_free()
    paused = false
    await process_frame

# Takes every step and platform of the course like a player would.
func _walk(seed_value: int, level: int) -> bool:
    await _open(seed_value, level)
    var tag := " (seed %d, level %d)" % [seed_value, level]
    CaptainFall.now(self)
    for enemy in get_nodes_in_group("enemies"): enemy.free()
    var course: Dictionary = stage.get_meta("side_course")
    var upper: Array = course["upper"]
    var health: int = player.hp
    var stood := {}
    var aim := INF
    var low_point := player.position.z
    var flags_seen := 0.0
    var next := 0
    var on := -1
    for frame in range(12000):
        var z := player.position.z
        var feet := player.position.y-0.9
        if player.is_on_floor():
            on = -1
            for i in range(upper.size()):
                if z > upper[i][0]-0.6 and z < upper[i][1]+0.6 and absf(feet-upper[i][2]) < 0.12:
                    on = i
            if on >= 0:
                stood[on] = true
                next = on+1
            while next < upper.size() and upper[next][1] < z+0.2:
                next += 1
            aim = INF
            var jump := false
            if next < upper.size():
                var part: Array = upper[next]
                var climbing: bool = on >= 0 or (part[3] == "step" and z > part[0]-1.3 and z < part[1]-0.3)
                if on < 0 and climbing:
                    jump = true
                elif on >= 0:
                    var hole: float = part[0]-upper[on][1]
                    if hole > 0.05:
                        jump = z >= upper[on][1]-0.3
                    elif part[2] > upper[on][2]+0.05:
                        jump = z >= part[0]-1.3
                if jump:
                    aim = part[0]+minf(1.2, (part[1]-part[0])*0.5)
            if on < 0 and not jump:
                var here := _floor(course, z)
                var ahead := _floor(course, z+1.6)
                jump = here > -INF and (ahead == -INF or ahead-here > 0.5)
            if jump:
                player.touch_jump = true
        player.touch_axis = Vector2(1.0 if aim == INF or z < aim else 0.0, 0)
        await physics_frame
        low_point = maxf(low_point, z)
        if not _check(player.hp >= health and player.position.z > low_point-6.0, "The upper way hurt the hero at %s" % z+tag): return false
        if stage.ended: break
    var missed := range(upper.size()).filter(func(i): return not stood.has(i))
    if not _check(missed.is_empty(), "Not walked: %s" % [missed.map(func(i): return upper[i])]+tag): return false
    if not _check(stage.ended, "The upper walk did not reach the banner: %s" % player.position.z+tag): return false
    print("walked the upper way of seed %d, level %d: %d platforms" % [seed_value, level, upper.size()])
    await _close()
    return true

func _floor(course: Dictionary, z: float) -> float:
    for gap: Vector2 in course["gaps"]:
        if z > gap.x and z < gap.y: return -INF
    for block: Array in course["blocks"]:
        if absf(z-block[2]) <= 1.0: return stage.side_ground_height(block[2])+block[1]
    return stage.side_ground_height(z)

func _put(z: float, soles: float) -> void:
    player.position = Vector3(player.position.x, soles+0.92, z)
    player.velocity = Vector3.ZERO
    player.reset_physics_interpolation()

func _wait(frames: int) -> void:
    for i in range(frames): await physics_frame

func _terraces() -> int:
    return stage.get_node("SideScene3D").find_children("SceneTerrace*", "MeshInstance3D", true, false).size()

func _terrace_collision(upper: Array) -> bool:
    var space := stage.get_world_3d().direct_space_state
    var step: Array = upper.filter(func(part): return part[3] == "step")[0]
    var deck: Array = upper.filter(func(part): return part[3] == "walk")[0]
    for part: Array in [step, deck]:
        var index := upper.find(part)
        var y: float = part[2]-(0.5 if part == step else 0.2)
        var middle := Vector3(way.TERRACE_X, y, (part[0]+part[1])*0.5)
        for direction: float in [-1.0, 1.0]:
            var start: float = part[0] if direction < 0.0 else part[1]
            var ray := PhysicsRayQueryParameters3D.create(Vector3(middle.x,y,start+direction*0.04), middle, way.BIT)
            var hit := space.intersect_ray(ray)
            if not _check(hit.get("collider") == way.bodies[index], "A solid 3D terrace face is missing at %s" % start): return false
        var lane := PhysicsRayQueryParameters3D.create(Vector3(0,y,part[0]-0.04), Vector3(0,y,part[1]+0.04), way.BIT)
        if not _check(space.intersect_ray(lane).is_empty(), "The terrace blocks the main lane"): return false
    return true

func _details() -> bool:
    await _open(72, 2)
    if not _check(_terraces() == 2, "Only the upper way has a terrace before he can jump twice"): return false
    _close()
    await _wait(3)
    await _open(72, 2, ["double"])
    var course: Dictionary = stage.get_meta("side_course")
    var upper: Array = course["upper"]
    for enemy in get_nodes_in_group("enemies"):
        if not enemy.perched:
            enemy.free()
    var archers := get_nodes_in_group("enemies")
    if not _check(archers.size() == 2 and stage.enemies_total == course["foes"].size()+3, "Upper archers do not count as guards"): return false
    for mesh: MeshInstance3D in way.find_children("*", "MeshInstance3D", true, false):
        if not mesh.get_parent().name.begins_with("UpperArcher") and mesh.name.begins_with("Upper"):
            if not _check(mesh.layers == 4, "Side picture of the upper way leaks into 3D"): return false
    for mesh: MeshInstance3D in stage.get_node("SideScene3D").find_children("SceneTerrace*", "MeshInstance3D", true, false):
        if not _check(mesh.layers == 2, "Terrace leaks into the side view"): return false
    if not _check(_terraces() == 4, "No terrace in 3D, for the upper way and for the skilled one"): return false
    # What lies on the upper way lies on the terrace in 3D too, not beside it.
    var helpers := get_nodes_in_group("upper_pickups")
    if not _check(not helpers.is_empty() and helpers.all(func(item): return absf(item.position.x) < 0.01), "Upper helpers leave the side path"): return false
    stage.set_side_view(false)
    if not _check(helpers.all(func(item): return is_equal_approx(item.position.x, way.TERRACE_X)), "Upper helpers hang beside the terrace"): return false
    await _wait(2)
    if not _terrace_collision(upper): return false
    stage.set_side_view(true)
    if not _check(helpers.all(func(item): return absf(item.position.x) < 0.01), "Upper helpers did not come back"): return false

    # From below: a leap passes through a step and lands on it.
    var step: Array = upper.filter(func(part): return part[3] == "step")[0]
    var middle: float = (step[0]+step[1])*0.5
    _put(middle, stage.side_ground_height(middle))
    await _wait(20)
    player.touch_jump = true
    var apex := 0.0
    for i in range(90):
        await physics_frame
        apex = maxf(apex, player.position.y-0.9)
    if not _check(apex > step[2]+0.3 and absf(player.position.y-0.9-step[2]) < 0.1 and way.hero_up(), "No leap through the step: apex %s, stands %s of %s" % [apex, player.position.y-0.9, step[2]]): return false

    # A walk platform high above: the leap below is as free as anywhere.
    var walk: Array = upper.filter(func(part): return part[3] == "walk" and part[1]-part[0] >= 3.0 and course["blocks"].all(func(block): return absf(block[2]-(part[0]+part[1])*0.5) > 4.0) and course["gaps"].all(func(gap): return gap.y < part[0]-1.0 or gap.x > part[1]+1.0))[0]
    middle = (walk[0]+walk[1])*0.5
    var ground: float = stage.side_ground_height(middle)
    _put(middle, ground)
    await _wait(20)
    player.touch_jump = true
    apex = ground
    for i in range(90):
        await physics_frame
        apex = maxf(apex, player.position.y-0.9)
    if not _check(apex > ground+1.9 and absf(player.position.y-0.9-ground) < 0.1, "The platform hinders the leap below"): return false
    var camera: Node3D = player.camera_pivot
    var low_frame: float = camera.global_position.y

    # Standing up there: his level takes the usual place of the ground, a bit higher.
    var usual: float = camera.camera.unproject_position(Vector3(0, ground, middle)).y
    _put(middle, walk[2]+0.02)
    await _wait(90)
    for i in range(30): await process_frame
    if not _check(player.is_on_floor() and absf(player.position.y-0.9-walk[2]) < 0.1, "Hero does not stand on the platform"): return false
    var head: Vector2 = camera.camera.unproject_position(player.position+Vector3(0, 1.0+2.1, 0))
    var sole: float = camera.camera.unproject_position(Vector3(0, walk[2], middle)).y
    var meter: float = 720.0/camera.camera.size
    if not _check(head.y > 0.0, "Jump out of the picture: head %s" % head.y): return false
    # The main way stays in the picture, and lifts his level no more than that takes.
    var below: float = 720.0-camera.camera.unproject_position(Vector3(0, ground, middle)).y
    if not _check(below > 0.6*meter, "The main way left the picture: %s px over its edge" % below): return false
    if not _check(sole < usual-0.1*meter and (sole > usual-0.8*meter or below < 0.8*meter), "The upper way does not take the place of the ground: %s of %s, main way %s px" % [sole, usual, below]): return false
    if not _check(camera.global_position.y > low_frame+1.0, "Camera stayed below"): return false

    # Changing the view keeps him up, on the terrace and back.
    camera.toggle_view()
    await _wait(40)
    if not _check(absf(player.position.x-way.TERRACE_X) < 0.05 and absf(player.position.y-0.9-walk[2]) < 0.1, "Lost the terrace in 3D: %s" % player.position): return false
    camera.toggle_view()
    await _wait(40)
    if not _check(absf(player.position.x) < 0.001 and absf(player.position.y-0.9-walk[2]) < 0.1, "Lost the platform back in 2D: %s" % player.position): return false
    # And below, a change of view never lifts him onto it.
    _put(middle, ground)
    await _wait(20)
    camera.toggle_view()
    player.position.x = way.TERRACE_X
    camera.toggle_view()
    await _wait(20)
    if not _check(absf(player.position.y-0.9-ground) < 0.1, "A view change lifted the hero"): return false

    # A missed leap: off an open end, down to the ground without harm.
    var open := -1
    for i in range(upper.size()-1):
        if upper[i][3] != "step" and upper[i+1][3] != "step" and upper[i+1][0]-upper[i][1] > 1.0:
            open = i
            break
    var edge: float = upper[open][1]
    _put(edge-1.0, upper[open][2]+0.02)
    await _wait(20)
    var health: int = player.hp
    for i in range(60):
        player.touch_axis = Vector2(1,0) if player.position.z < edge+0.8 else Vector2.ZERO
        await physics_frame
    await _wait(90)
    player.touch_axis = Vector2.ZERO
    if not _check(player.hp == health and player.position.y-0.9 < upper[open][2]-2.0 and player.is_on_floor(), "The fall was not harmless: %s hp %s" % [player.position, player.hp]): return false

    # Archers hold their post, leave the lower route alone and are out of reach from it.
    var archer: CharacterBody3D = archers[0]
    var post := archer.global_position
    _put(post.z-3.0, stage.side_ground_height(post.z-3.0))
    await _wait(100)
    player.rotation.y = 0.0
    var strength: int = archer.hp
    player.attack()
    if not _check(get_nodes_in_group("projectiles").is_empty() and archer.hp == strength, "An archer reaches the lower route, or is reached from it"): return false
    player.grace = 0.0
    player.shield_hits = 0
    health = player.hp
    _put(post.z-3.0, post.y-0.9)
    await _wait(150)
    if not _check(player.hp < health, "The archer does not guard the upper way"): return false
    if not _check(archer.global_position.distance_to(post) < 0.05, "The archer left his post"): return false
    player.grace = 9.0
    player.hp = 100
    _put(post.z-1.6, post.y-0.9)
    await _wait(20)
    player.attack_ready = true
    player.attack()
    if not _check(archer.hp < strength, "The archer cannot be struck up there"): return false

    # Helpers up there are taken up there only.
    var loot := get_nodes_in_group("upper_pickups")
    if not _check(loot.size() >= 1 and loot.size() <= 2, "Upper helpers: %d" % loot.size()): return false
    var item: Area3D = loot[0]
    var spot := item.global_position
    for enemy in archers: enemy.free()
    _put(spot.z, spot.y-1.25-2.4)
    player.touch_jump = true
    await _wait(60)
    if not _check(is_instance_valid(item) and item.monitoring, "An upper helper was taken from below"): return false
    _put(spot.z-2.0, spot.y-1.25+0.02)
    await _wait(10)
    for i in range(60):
        player.touch_axis = Vector2(1,0)
        await physics_frame
        if not is_instance_valid(item) or not item.monitoring: break
    if not _check(not is_instance_valid(item) or not item.monitoring, "An upper helper cannot be taken"): return false
    await _close()
    return true
