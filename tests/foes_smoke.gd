extends SceneTree
# Every painted foe, on a floor high above the first stage: it comes for the
# hero, its blow lands, it can be beaten and reports that once. Both views.
# Argument: side=<0|1>
const Progress = preload("res://scripts/progress.gd")
const Foes = preload("res://scripts/foes.gd")
const Painted = preload("res://scripts/painted_foe.gd")
const Shot = preload("res://scripts/foe_shot.gd")
const SideWorlds = preload("res://scripts/side_worlds.gd")
const HIGH := 60.0
var failed := false
var game: Node3D
var hero: CharacterBody3D
var falls := 0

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

func _ready_hero() -> void:
    hero.global_position = Vector3(0, HIGH+0.95, 0)
    hero.velocity = Vector3.ZERO
    hero.max_hp = 100000
    hero.hp = 100000
    hero.slow_time = 0.0
    for shot in get_nodes_in_group("projectiles"):
        shot.queue_free()

func _foe(kind: String, away: float) -> CharacterBody3D:
    var foe := Foes.add(game, kind, Vector3(0, HIGH+1.1, away))
    foe.defeated.connect(func(): falls += 1)
    return foe

func _wisp_visual(side: bool) -> void:
    _ready_hero()
    var foe := _foe("wisp", 50.0)
    foe.set_physics_process(false)
    await process_frame
    await process_frame
    _check(foe._card.layers == 4 and foe._wisp_flame == null, "The wisp card is side-only and the distant flame is lazy")
    foe.position.z = 6.0
    await process_frame
    await process_frame
    _check((foe._wisp_flame == null) == side, "Only a nearby wisp in 3D builds a flame")
    var rig: Node3D = hero.camera_pivot
    rig.set_view(false)
    await process_frame
    await process_frame
    var flame: Node3D = foe._wisp_flame
    _check(flame != null and flame.visible and not foe._card.visible, "Only the flame appears in 3D")
    rig.set_view(true)
    await process_frame
    await process_frame
    _check(flame != null and not flame.visible and foe._card.visible, "Only the card appears from the side")
    rig.set_view(false)
    await process_frame
    await process_frame
    _check(flame != null and flame == foe._wisp_flame and flame.visible, "Returning to 3D wakes the same flame")
    rig.set_view(side)
    foe.queue_free()
    await process_frame

func _verify() -> void:
    var side := true
    for word in OS.get_cmdline_user_args()+OS.get_cmdline_args():
        if word == "side=0":
            side = false
    # The same steps of a sixtieth, four times as fast.
    Engine.physics_ticks_per_second = 240
    Engine.max_physics_steps_per_frame = 32
    Engine.time_scale = 4.0
    Progress.visit = {"difficulty": 1, "side_view": side, "unlocked_stage": 15, "open_level": 2, "reach": [15, 15, 15]}
    game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    current_scene = game
    await _frames(6)
    hero = game.player
    for foe in get_nodes_in_group("enemies"):
        foe.queue_free()
    var floor_body := StaticBody3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(6, 1, 50)
    var box := CollisionShape3D.new()
    box.shape = shape
    floor_body.add_child(box)
    floor_body.position = Vector3(0, HIGH-0.5, 0)
    game.add_child(floor_body)
    await _frames(2)
    await _wisp_visual(side)

    # Every kind stands on some stage.
    var met := {"halberdier": true}
    for number in SideWorlds.WORLDS:
        for kind in SideWorlds.WORLDS[number]["foes"]+SideWorlds.WORLDS[number]["extra"]:
            met[kind] = true
    for kind: String in Painted.KINDS:
        _check(met.has(kind), "%s stands on no stage" % kind)

    for kind: String in Painted.KINDS:
        if failed:
            return
        _ready_hero()
        falls = 0
        var foe := _foe(kind, 6.0)
        await _frames(3)
        var steps := 0
        while hero.hp == 100000 and steps < 900:
            await physics_frame
            steps += 1
        _check(hero.hp < 100000, "%s must reach and hurt the hero" % kind)
        _check(steps > 25, "%s must announce its blow" % kind)
        print("%s hits after %.1f s for %d" % [kind, steps/60.0, 100000-hero.hp])
        if Painted.KINDS[kind].has("frost"):
            _check(hero.slow_time > 0.0, "%s must slow the hero" % kind)
        if kind == "wisp":
            await _frames(60)
            _check(falls == 1 and not is_instance_valid(foe), "The wisp burns out in its blow")
            continue
        _check(is_instance_valid(foe) and not foe.dead, "%s lives on" % kind)
        _check(foe.global_position.y > HIGH-0.2, "%s keeps to the ground" % kind)
        var blows := 0
        while is_instance_valid(foe) and not foe.dead and blows < 40:
            foe.take_damage(30, foe.global_position+foe.global_transform.basis.z)
            blows += 1
            await _frames(12)
        _check(blows < 40, "%s can be beaten" % kind)
        await _frames(60)
        _check(falls == 1, "%s must fall once, not %d times" % [kind, falls])
        _check(not is_instance_valid(foe), "%s must be gone" % kind)

    # The shield holds from the front only.
    _ready_hero()
    hero.global_position.z = -20.0
    var tower := _foe("tower", 10.0)
    await _frames(3)
    var full: int = tower.hp
    tower.take_damage(30, tower.global_position+tower.global_transform.basis.z*2.0)
    _check(full-tower.hp <= 8, "The tower shield must hold in front")
    full = tower.hp
    tower.take_damage(30, tower.global_position-tower.global_transform.basis.z*2.0)
    _check(full-tower.hp == 30, "The back is open")
    tower.queue_free()
    # Bones get up once.
    var bones := _foe("bones", 10.0)
    await _frames(3)
    falls = 0
    bones.take_damage(1000)
    _check(not bones.dead and bones.state == "heap", "The bones fall into a heap")
    await _frames(150)
    _check(bones.state != "heap" and bones.hp > 1, "and get up again")
    bones.take_damage(1000)
    _check(bones.dead and falls == 1, "but only once")
    # A wave passes under a hero in the air, a trap waits before it can shut.
    _ready_hero()
    var miner := _foe("miner", 14.0)
    miner.set_physics_process(false)
    await _frames(2)
    var wave: Node3D = Shot.send(miner, "wave", Vector3(0, HIGH+0.05, 4.0), Vector3(0, HIGH+0.05, 0))
    for i in range(70):
        hero.global_position = Vector3(0, HIGH+2.8, 0)
        hero.velocity = Vector3.ZERO
        await physics_frame
    _check(hero.hp == 100000, "A wave can be jumped")
    if is_instance_valid(wave):
        wave.queue_free()
    _ready_hero()
    hero.global_position.z = -3.0
    var trap: Node3D = Shot.send(miner, "trap", Vector3(0, HIGH+1.0, 6.0), Vector3(0, HIGH, 2.0))
    await _frames(100)
    _check(trap.landed > 0.0 and hero.hp == 100000, "The trap lies on the ground")
    hero.global_position = Vector3(0, HIGH+0.95, trap.global_position.z)
    await _frames(4)
    _check(is_instance_valid(trap) and trap.shut and hero.hp < 100000, "and shuts under the hero")
    if not failed:
        print("FOES_SMOKE_OK")
        quit(0)
