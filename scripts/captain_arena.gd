extends Node3D
# What lies about where a captain waits. One blow sets it off, once: a barrel
# rolls at him, a pot of coals tips over his boots, a chandelier comes down.
const Art = preload("res://scripts/gimmick_art.gd")
const Paint = preload("res://scripts/side_world_paint.gd")
const Scene3D = preload("res://scripts/side_world_scene3d.gd")
const Scenery = preload("res://scripts/world_scenery.gd")
const Props = preload("res://scripts/arena_props.gd")
const Sound = preload("res://scripts/sound.gd")
const REACH := 2.5
const ROLL := 8.0
const SPILL := 4.2 # How far the coals run.
const HANGS := 3.3 # The chandelier, past its lever.
const HIGH := 3.0
const SHARE := {"barrel":0.35, "cauldron":0.4, "chandelier":0.5}
const DAZED := {"barrel":2.0, "cauldron":1.8, "chandelier":2.6}
# Metres before the captain's post.
const SPOT := {"barrel":4.6, "cauldron":3.6, "chandelier":3.4}

static var _brazier_bowl: ArrayMesh

var gate: Node3D
var kind := ""
var used := false
var at := 0.0 # Where it is set off,
var struck := [] # and whom it has hit.
var _cards := []
var _more := []
var _run := 0.0
var _moving := false
var _hinted := false

static func build(host: Node3D, what: String, stand: float, ground: float) -> Node3D:
    var root: Node3D = new()
    root.name = "Arena"
    root.gate = host
    root.kind = what
    root.at = stand-SPOT[what]
    host.game.add_child(root)
    root.position = Vector3(0, ground, root.at)
    root._dress()
    host.game.player.attack_performed.connect(root._on_attack)
    return root

func _dress() -> void:
    match kind:
        "barrel":
            var card := Art.side(self, "barrel", Vector3(0.5,0.55,0), 1.15)
            card.mesh.center_offset = Vector3.ZERO
            var barrel := Node3D.new()
            barrel.name = "Barrel3D"
            barrel.position = Vector3(1.0,0.55,0)
            add_child(barrel)
            var model := Scenery.place(barrel, "arena_barrel", Vector3.DOWN*0.55)
            Scenery.restore_colors(model)
            Scenery.set_render_layer(model, Art.SCENE)
            _cards = [card, barrel]
        "cauldron":
            var bowl := Scenery.place(self, "arena_brazier", Vector3(1.35,-0.03,0), Vector3.ONE*0.68)
            var instance := bowl.get_node("SceneryRuntime/FireBowl") as MeshInstance3D
            # The separately animated fire goes out as the bowl tips.
            if _brazier_bowl == null:
                _brazier_bowl = instance.mesh.duplicate()
                for surface in range(_brazier_bowl.get_surface_count()):
                    if _brazier_bowl.surface_get_material(surface).resource_name == "Ember":
                        _brazier_bowl.surface_remove(surface)
                        break
            instance.mesh = _brazier_bowl
            Scenery.restore_colors(bowl)
            Scenery.set_render_layer(bowl, Art.SCENE)
            _cards = [Art.side(self, "cauldron", Vector3(0.7,-0.03,0), 1.45), bowl]
            _more = [_flame(Vector3(0.75,1.0,0), 1.0, true), _flame(Vector3(1.35,1.0,0.05), 1.0, false)]
        "chandelier":
            var lever_spot := Vector3(1.9,-0.03,0)
            _cards = [Art.side(self, "chandelier", Vector3(0.4,HIGH,HANGS), 2.7), Props.chandelier(self, Vector3(0,HIGH,HANGS))]
            _more = [Art.side(self, "lever", Vector3(0.9,-0.03,0), 1.25), Props.lever(self, lever_spot, false)]
            for card: Node3D in [Art.side(self, "lever_down", Vector3(0.9,-0.03,0), 1.05), Props.lever(self, lever_spot, true)]:
                card.visible = false
                _more.append(card)

func _flame(spot: Vector3, height: float, side: bool) -> Node3D:
    var fire := Paint.fire(self, spot, height, spot.x)
    if side:
        fire.layers = Art.SIDE
        return fire
    return Scene3D.face(fire)

func _on_attack() -> void:
    var hero: Vector3 = gate.game.player.global_position
    if not used and not gate.game.ended and absf(hero.z-at) < REACH and absf(hero.y-position.y-0.9) < 1.8:
        trigger()

func trigger() -> void:
    used = true
    _run = 0.0
    match kind:
        "barrel":
            _moving = true
            Sound.play("block", -2.0, 0.8)
        "cauldron":
            _tip()
        "chandelier":
            _drop()

func _tip() -> void:
    Sound.play("hit_3", -2.0, 0.7)
    var fall := create_tween().set_parallel(true)
    for i in range(2):
        # In the side view it goes over to the right, in the other one away.
        var over: Basis = _cards[i].basis*(Basis(Vector3.BACK, -1.35) if i == 0 else Basis(Vector3.RIGHT, 1.35))
        fall.tween_property(_cards[i], "quaternion", over.get_rotation_quaternion(), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        fall.tween_property(_cards[i], "position:y", 0.45, 0.35)
        _more[i].visible = false
    fall.chain().tween_callback(_spill)

func _spill() -> void:
    _moving = true
    for i in range(3):
        var z := 1.1+i*1.35
        _more.append(_flame(Vector3(0.4,-0.05,z), 1.0-i*0.12, true))
        _more.append(_flame(Vector3(-0.9+i*0.9,-0.05,z), 1.0-i*0.12, false))

func _drop() -> void:
    for i in range(4):
        _more[i].visible = i > 1
    Sound.play("block", -2.0, 0.6)
    var fall := create_tween().set_parallel(true)
    for card: Node3D in _cards:
        fall.tween_property(card, "position:y", -0.35, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    fall.chain().tween_callback(func() -> void:
        Sound.play("hit_3", 0.0, 0.6)
        _hit(HANGS, 2.0))

# Whoever stands within `wide` of that spot, measured along the road.
func _hit(from: float, wide: float) -> void:
    for foe: Node3D in get_tree().get_nodes_in_group("enemies"):
        var off := foe.global_position.z-(global_position.z+from)
        if foe in struck or absf(off) > wide or foe.get("perched") == true or absf(foe.global_position.y-position.y) > 2.0:
            continue
        struck.append(foe)
        if foe.has_method("trapped"):
            foe.trapped(SHARE[kind], DAZED[kind])
        else:
            foe.take_damage(60, foe.global_position+Vector3.UP)

func _physics_process(delta: float) -> void:
    var hero: Vector3 = gate.game.player.global_position
    if not _hinted and not used and absf(hero.z-at) < 6.0:
        _hinted = true
        gate.game._pulse_status({
            "barrel": tr("ÜSD MEG A HORDÓT: ELGURUL"),
            "cauldron": tr("ÜSD MEG AZ ÜSTÖT: FELBORUL"),
            "chandelier": tr("ÜSD MEG A KART: LEZUHAN A CSILLÁR"),
        }[kind], 1.6)
    if not _moving:
        return
    _run += delta
    if kind == "barrel":
        var way := _run*ROLL
        _cards[0].position.z = way
        _cards[0].rotate_object_local(Vector3.BACK, -delta*ROLL/0.57)
        _cards[1].position = Vector3(maxf(0.0, 1.0-_run*2.0), 0.55, way)
        _cards[1].rotate_object_local(Vector3.RIGHT, delta*ROLL/0.55)
        _hit(way, 1.0)
        if not struck.is_empty() or global_position.z+way > gate.position.z-1.6:
            _moving = false
            Sound.play("hit_3", -3.0, 0.8)
            for card: Node3D in _cards:
                card.queue_free()
            _cards.clear()
            for card: Node3D in [Art.side(self, "rubble", Vector3(0.4,-0.05,way), 0.55), Art.scene(self, "rubble", Vector3(0,-0.05,way), 0.55)]:
                create_tween().tween_property(card, "scale", Vector3.ONE*0.05, 0.5).set_delay(1.2)
                get_tree().create_timer(1.75).timeout.connect(card.queue_free)
    else: # The coals burn for a while.
        if _run < 2.6:
            _hit(SPILL*0.5+0.3, SPILL*0.5)
        var size := clampf((3.4-_run)*1.2, 0.02, 1.0)
        for i in range(2, _more.size()):
            _more[i].scale = Vector3.ONE*size
        if _run > 3.4:
            _moving = false
            for i in range(2, _more.size()):
                _more[i].queue_free()
