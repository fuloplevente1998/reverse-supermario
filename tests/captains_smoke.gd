extends SceneTree
# Every stage ends with a captain: he waits before a shut gate, the goal stays
# shut while he stands, what lies about hurts him, and he can be beaten.
# Arguments: stage=<n> level=<0-2>
const Progress = preload("res://scripts/progress.gd")
var failed := false

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> void:
    if not ok and not failed:
        failed = true
        push_error(message)
        quit(1)

func _frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func _verify() -> void:
    var number := 1
    var level := 1
    for word in OS.get_cmdline_user_args()+OS.get_cmdline_args():
        if word.begins_with("stage="):
            number = int(word.trim_prefix("stage="))
        elif word.begins_with("level="):
            level = int(word.trim_prefix("level="))
    Progress.visit = {"difficulty": level, "side_view": true, "unlocked_stage": 15, "open_level": 2, "reach": [15, 15, 15]}
    var game: Node3D = load("res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(game)
    current_scene = game
    await _frames(4)
    _check(game.difficulty_index == level, "The stage must run on the difficulty under test")
    var hero: CharacterBody3D = game.player
    var gate: Node3D = game.get_node("CaptainGate")
    var captains := get_nodes_in_group("captains")
    _check(captains.size() == (2 if number == 10 else 1), "Every stage has its captain, the citadel two")
    var captain: CharacterBody3D = captains[0]
    _check(captain.phases == level+1, "One phase on Easy, two on Normal, three on Hard")
    _check(captain.home.z < gate.position.z-3.0, "The captain waits before the gate")
    _check(gate.open == (number == 10), "Only the citadel gate is open from afar")
    for z in range(int(captain.home.z)-7, int(gate.position.z)):
        _check(not game.get_meta("side_course_gaps").any(func(gap: Vector2) -> bool: return z > gap.x and z < gap.y), "His ground has no gap")
    # He holds his ground until someone comes.
    await _frames(90)
    _check(captain.is_on_floor() and absf(captain.global_position.z-captain.home.z) < 4.0, "The captain must stand on his ground")
    _check(not captain.aware and not game.captain_bar.visible, "He must not notice the hero from afar")
    # The gate holds, on the road and above it.
    hero.max_hp = 100000
    hero.hp = 100000
    game._on_goal_body_entered(hero)
    _check(not game.ended, "The goal stays shut while a captain stands")
    for other in captains:
        other.set_physics_process(false)
    var top: float = gate.position.y
    if number == 10:
        hero.global_position = Vector3(0, top+1.0, gate.end-25.0)
        await _frames(60)
        _check(not gate.open, "The last gate falls shut when the hero comes")
    for height: float in [1.0, 5.0]:
        hero.global_position = Vector3(0, top+height, gate.position.z-2.4)
        hero.velocity = Vector3.ZERO
        hero.set_touch_axis(Vector2(1,0))
        for i in range(70):
            hero.set_touch_action("jump", i % 20 == 5)
            await physics_frame
        _check(hero.global_position.z < gate.position.z, "Nobody passes the shut gate")
    hero.set_touch_axis(Vector2.ZERO)
    # What lies about.
    var arena: Node3D = gate.arena
    if arena.kind in ["barrel", "cauldron"]:
        var prop: Node3D = arena._cards[1]
        var meshes := prop.find_children("*", "MeshInstance3D", true, false)
        _check(arena._cards[0].layers == 4 and not meshes.is_empty(), "The arena prop has a model and a side card")
        for mesh: MeshInstance3D in meshes:
            _check(mesh.layers == 2, "The solid arena prop belongs to the 3D view")
    elif arena.kind == "chandelier":
        for prop: MeshInstance3D in [arena._cards[1], arena._more[1], arena._more[3]]:
            _check(prop.layers == 2 and prop.mesh is ArrayMesh, "The chandelier and the two lever poses use 3D meshes")
    hero.global_position = Vector3(0, top+1.0, arena.at-1.4)
    hero.velocity = Vector3.ZERO
    hero.rotation.y = 0.0
    var before: int = captain.hp
    await _frames(20)
    captain.global_position = Vector3(0, captain.global_position.y, captain.home.z)
    hero.attack()
    _check(arena.used, "A blow must set it off")
    await _frames(130)
    _check(captain.hp < before, "What lies about must hurt the captain")
    # And now by hand.
    for other in captains:
        other.set_physics_process(true)
    var blows := 0
    var seen := {}
    var ticks := 0
    while gate.standing() > 0 and ticks < 60*110:
        hero.shield_hits = 0 # A shield found on the way would swallow his blows.
        var target: CharacterBody3D = null
        for other in captains:
            if is_instance_valid(other) and not other.dead and (target == null or absf(other.global_position.z-hero.global_position.z) < absf(target.global_position.z-hero.global_position.z)):
                target = other
        seen[target.state] = true
        var off := target.global_position.z-hero.global_position.z
        hero.set_touch_axis(Vector2(signf(off) if absf(off) > 2.2 else 0.0, 0))
        # A common foe may have wandered between the two: he is struck down first.
        var barred: bool = get_nodes_in_group("enemies").any(func(foe: Node3D) -> bool:
            var ahead := (foe.global_position.z-hero.global_position.z)*signf(off)
            return not foe.dead and not foe in captains and ahead > 0.0 and ahead < 2.0)
        if (absf(off) < 3.2 or barred) and hero.attack_ready:
            hero.rotation.y = 0.0 if off > 0.0 else PI
            hero.attack()
            blows += 1
        ticks += 1
        await physics_frame
        _check(hero.global_position.y > top-1.5, "Nobody falls out of the captain's ground")
    hero.set_touch_axis(Vector2.ZERO)
    _check(gate.standing() == 0, "The captain can be beaten")
    _check(game.captain_bar != null and (level == 0 or hero.hp < 100000), "The captain fights back")
    _check(blows >= 3, "He does not fall at once")
    await _frames(80)
    _check(gate.open, "The gate opens once he is beaten")
    hero.global_position = Vector3(0, top+1.0, gate.position.z-3.0)
    hero.set_touch_axis(Vector2(1,0))
    await _frames(150)
    _check(game.ended, "Behind the gate the stage is won")
    if not failed:
        print("CAPTAINS_SMOKE_OK: stage=%d level=%d blows=%d seconds=%.0f hurt=%d states=%s" % [number, level, blows, ticks/60.0, 100000-hero.hp, seen.keys()])
        quit(0)
