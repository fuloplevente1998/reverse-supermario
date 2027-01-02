extends "res://scripts/enemy.gd"
# The painted foes (assets/foes): every kind fights in its own way, and every
# blow is announced by its raised weapon and a warm glow. They walk, rest and
# strike by one small clock in physics time.
const Card = preload("res://scripts/foe_card.gd")
const Shot = preload("res://scripts/foe_shot.gd")
const Captain = preload("res://scripts/captain.gd")
const Figure = preload("res://scripts/figure.gd")
const WispFlame = preload("res://scripts/wisp_flame.gd")
const FoeArt = preload("res://scripts/foe_art.gd")
const Slash = preload("res://scripts/slash_arc.gd")
const Sound = preload("res://scripts/sound.gd")
enum {FRONT, SIDE, BACK, READY, STRIKE}
# size: metres for 400 pixels of its atlas (256 for an animal). starts: how near
# the hero has to be, reach: how far the blow goes, back: closer than this it
# steps away. wind, act, rest: seconds. frost: seconds of heavy legs.
const KINDS := {
    "halberdier": {"size":2.55, "hp":65, "speed":3.0, "damage":14, "starts":3.2, "reach":3.1, "wind":0.6, "act":0.3, "rest":1.2},
    "trapper": {"size":2.05, "hp":45, "speed":3.2, "damage":14, "starts":7.5, "back":3.0, "wind":0.6, "act":0.35, "rest":2.6},
    "thrower": {"size":2.5, "hp":90, "speed":2.1, "damage":16, "starts":8.5, "back":2.5, "wind":0.8, "act":0.4, "rest":2.0},
    "froster": {"size":2.7, "hp":85, "speed":2.4, "damage":13, "starts":2.9, "reach":2.9, "wind":0.65, "act":0.35, "rest":1.4, "frost":2.5},
    "smith": {"size":2.4, "hp":100, "speed":2.0, "damage":18, "starts":4.6, "reach":2.0, "wind":0.8, "act":0.5, "rest":1.6, "wave":6.5},
    "reaper": {"size":2.15, "hp":80, "speed":2.6, "damage":17, "starts":2.5, "reach":2.8, "wind":0.7, "act":0.4, "rest":1.3},
    "bones": {"size":2.05, "hp":50, "speed":2.8, "damage":12, "starts":1.9, "reach":2.2, "wind":0.45, "act":0.3, "rest":1.0},
    "shade": {"size":2.05, "hp":55, "speed":3.4, "damage":14, "starts":7.0, "reach":2.3, "wind":0.5, "act":0.35, "rest":1.5},
    "wolfman": {"size":2.15, "hp":85, "speed":3.4, "damage":9, "starts":5.0, "reach":2.1, "wind":0.55, "act":1.3, "rest":1.5},
    "tower": {"size":2.45, "hp":95, "speed":1.8, "damage":20, "starts":2.2, "reach":2.4, "wind":0.75, "act":0.6, "rest":1.4},
    "raider": {"size":2.0, "hp":65, "speed":3.1, "damage":13, "starts":4.0, "reach":4.1, "wind":0.6, "act":0.4, "rest":1.6},
    "duelist": {"size":2.0, "hp":60, "speed":3.6, "damage":11, "starts":4.2, "reach":2.0, "wind":0.5, "act":0.95, "rest":1.5},
    "miner": {"size":2.05, "hp":80, "speed":2.5, "damage":16, "starts":2.8, "reach":2.3, "wind":0.65, "act":0.45, "rest":1.4, "wave":3.2},
    "blowgun": {"size":2.05, "hp":50, "speed":2.6, "damage":10, "starts":9.0, "back":3.5, "wind":0.65, "act":0.3, "rest":2.0, "frost":1.8},
    "winged": {"size":2.4, "hp":60, "speed":3.3, "damage":15, "starts":6.0, "reach":1.7, "wind":0.55, "act":1.4, "rest":1.6},
    "boar": {"size":1.35, "hp":55, "speed":2.6, "damage":15, "starts":9.0, "reach":1.4, "wind":0.7, "act":1.3, "rest":0.6, "beast":true},
    "crow": {"size":1.15, "hp":20, "speed":3.6, "damage":9, "starts":5.0, "reach":0.95, "wind":0.5, "act":1.1, "rest":1.6, "beast":true, "flies":2.3},
    "bat": {"size":1.1, "hp":18, "speed":3.0, "damage":8, "starts":0.0, "reach":0.85, "wind":0.3, "act":0.3, "rest":1.2, "beast":true, "flies":1.0},
    "wisp": {"size":1.15, "hp":25, "speed":2.0, "damage":18, "starts":1.7, "reach":2.1, "wind":0.9, "act":0.2, "rest":1.0, "beast":true, "flies":0.7},
}
const TOWER_SHARE := 0.2 # What gets past the closed shield.
const RISES := 2.2 # Seconds a heap of bones lies there,
const WHOLE := 0.8 # and as long nothing can hurt it.

var style: Dictionary
var state := "rest"
var _clock := 0.3
var _aim := Vector3.BACK # Where the blow goes; settled when the act begins.
var _hit := false # This blow has landed.
var _beats := 0
var _risen := false
var _from := Vector3.ZERO
var _over := 0.0 # Height a flier keeps over the ground now.
var _ground := 0.0
var _heading := 1.0
var _card: MeshInstance3D
var _kit: Figure.Kit # Its modelled shape, held from the start of the stage
var _figure: Figure # and set up when the hero first comes near in the 3D view.
var _wisp_flame: WispFlame
var _rod: Node3D # What leaves the hand with the throw.
var _glow := 0.0
var _flash := 0.0
var _down := 0.0
var _fade := 1.0
var _walk := 0.0
var _pace := 0.0

static func knows(kind: String) -> bool:
    return kind in KINDS

# How tall and wide the body is that the course gives it.
static func body(kind: String) -> CapsuleShape3D:
    var shape := CapsuleShape3D.new()
    shape.height = 1.8
    shape.radius = 0.5 if KINDS[kind].has("flies") else 0.55
    return shape

func _configure_archetype() -> void:
    style = KINDS[archetype]
    max_hp = style["hp"]
    move_speed = style["speed"]
    damage = style["damage"]
    attack_range = style.get("reach", 2.0)
    aggro_range = maxf(12.0, style["starts"]+4.0)
    windup = style["wind"]

func _build_visual() -> void:
    visual_root = Node3D.new()
    visual_root.name = "DefenderVisual"
    add_child(visual_root)
    _card = Card.make(archetype)
    visual_root.add_child(_card)
    # Every stage has the light its captain stands in; what glows keeps its own.
    if archetype != "wisp":
        var light: Color = Captain.STYLES.get(int(get_parent().get("stage_number")), {}).get("shade", Color.WHITE)
        _card.set_instance_shader_parameter("shade", Vector3(light.r, light.g, light.b))
    _kit = Figure.kit("foe_"+archetype)
    if _kit or archetype == "wisp":
        _card.layers = 4 # The side view only.
    attack_marker = Art.cylinder(self, 0.18, 0.5, Vector3(0, 2.5, 0), Art.material(Color("#ffb73d")), true)
    attack_marker.visible = false
    rotation.y = PI # Towards the hero, who comes from the start of the road.
    if style.has("flies"):
        _over = style["flies"]
        collision_mask = 0
        if player:
            add_collision_exception_with(player)
            player.add_collision_exception_with(self)

func _physics_process(delta: float) -> void:
    if dead:
        return
    if player == null or not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player") as CharacterBody3D
        return
    if global_position.y < -8:
        _risen = true
        take_damage(hp+1)
        return
    if player.dead and state in ["chase", "wind"]:
        _turn("rest", 1.0)
    _clock -= delta
    if style.has("flies"):
        _fly(delta)
        return
    if not is_on_floor():
        velocity += get_gravity()*delta
    var off := player.global_position-global_position
    var flat := Vector3(off.x, 0, off.z)
    var walk := Vector3.ZERO
    match state:
        "chase":
            if flat.length() <= aggro_range*sight:
                _look(flat, delta)
                walk = _chase(off, flat)
        "wind":
            _look(flat, delta*0.6)
            if _clock <= 0.0:
                _begin(off)
        "act":
            walk = _act(delta, off)
            if state == "act" and _clock <= 0.0:
                _finish()
        "heap":
            if _clock <= 0.0:
                _rise()
        _: # rest, stun
            if state == "rest" and flat.length() < aggro_range*sight:
                _look(flat, delta*0.5)
            if _clock <= 0.0:
                _turn("chase", 0.0)
    _step(walk)

func _turn(next: String, time: float) -> void:
    state = next
    _clock = time
    attack_marker.visible = next == "wind"

func _look(flat: Vector3, delta: float) -> void:
    if flat.length() > 0.05:
        rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.z), minf(1.0, delta*8.0))

func _in_side_view() -> bool:
    return get_parent().get("side_view") == true

func _step(walk: Vector3) -> void:
    var side := _in_side_view()
    if walk.length_squared() > 0.01 and is_on_floor() and not _ground_at(global_position+walk.normalized()*1.1):
        walk = Vector3.ZERO
        if state == "act" and archetype in ["boar", "duelist", "wolfman"]:
            _finish() # Stops at the edge instead of running into the gap.
    velocity.x = 0.0 if side else walk.x
    velocity.z = walk.z
    move_and_slide()
    if side:
        position.x = 0.0
        velocity.x = 0.0

func _ground_at(spot: Vector3, deep := 2.4) -> bool:
    return not _ray(spot+Vector3.UP*0.3, spot-Vector3.UP*deep).is_empty()

func _ray(from: Vector3, to: Vector3) -> Dictionary:
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [get_rid(), player.get_rid()]
    return get_world_3d().direct_space_state.intersect_ray(query)

# Walking pace: slower on the painted courses, where the hero is slower too.
func _gait() -> float:
    var course: bool = _in_side_view() or (get_parent().has_method("on_side_course") and get_parent().on_side_course())
    return move_speed*(SIDE_PACE if course else 1.0)

func _chase(off: Vector3, flat: Vector3) -> Vector3:
    var far := flat.length()
    var sees: bool = far <= style["starts"] and absf(off.y) < (3.5 if style.has("back") else 2.0) and _can_see_player()
    if sees and not player.dead:
        _turn("wind", windup)
        if archetype == "shade" and far > 2.2:
            _vanish()
        return Vector3.ZERO
    if far < style.get("back", 0.0):
        return -flat.normalized()*_gait()
    if far > minf(style["starts"], 1.6 if not style.has("back") else 6.0):
        return flat.normalized()*_gait()
    return Vector3.ZERO

# The blow itself starts.
func _begin(off: Vector3) -> void:
    _turn("act", style["act"])
    _hit = false
    _beats = 0
    if _figure and _figure.animation and archetype != "wolfman":
        _figure.strike(0.45 if archetype == "duelist" else 0.0)
    _aim = Vector3(off.x, 0, off.z).normalized()
    if _in_side_view():
        _aim = Vector3(0, 0, 1.0 if off.z >= 0.0 else -1.0)
    rotation.y = atan2(_aim.x, _aim.z)
    var side := _in_side_view()
    match archetype:
        "halberdier":
            _strike(3.1, damage if off.length() > 1.4 else roundi(damage*0.5))
        "trapper":
            var ahead := Vector3(player.velocity.x, 0, player.velocity.z)*0.55
            Shot.send(self, "trap", global_position+Vector3.UP*0.5, player.global_position+ahead-Vector3.UP*0.8)
        "thrower":
            Shot.send(self, "stone", global_position+Vector3.UP*1.1, player.global_position)
        "blowgun":
            var from := global_position+Vector3.UP*0.55+_aim*0.7
            Shot.send(self, "dart", from, player.global_position+Vector3.UP*0.2).slow = style["frost"]
        "froster":
            if _strike(style["reach"], damage) and not player.blocking:
                player.slow(style["frost"])
            Card.burst(get_parent(), "ice", global_position+_aim*2.0-Vector3.UP*SOLE, 1.7, 0.6)
        "smith", "miner":
            _strike(style["reach"], damage)
            var foot := global_position+_aim*1.2-Vector3.UP*(SOLE-0.05)
            Card.burst(get_parent(), "dust", foot, 1.8)
            Shot.send(self, "wave", foot, foot+_aim).reach = style["wave"]
        "reaper":
            _strike(style["reach"], damage, true)
            Card.burst(get_parent(), "arc", global_position+_aim*0.9, 3.4, 0.35, 0.5, _aim.dot(_eye_right()) > 0.0)
        "raider":
            _strike(style["reach"], damage)
        "winged":
            velocity.y = 6.0
            _from = global_position
        "bones", "shade", "tower":
            _strike(style["reach"], damage)
            Slash.swing(self, 2.4, side, false)
        "duelist":
            Slash.swing(self, 2.4, side, true)

# While it lasts: returns the way it runs.
func _act(_delta: float, off: Vector3) -> Vector3:
    var gone: float = style["act"]-_clock
    match archetype:
        "halberdier", "froster":
            return _aim*(4.0 if gone < 0.12 else 0.0)
        "raider":
            if _hit and gone < 0.3 and absf(off.z)+absf(off.x) > 1.7:
                _pull()
        "wolfman":
            if _beats == 0 and gone < 0.6 and off.length() > 1.6:
                return _aim*7.5*move_speed/style["speed"]
            if _beats == 0:
                _clock = minf(_clock, 0.95)
            # Three quick blows: the later two follow a hero who stays.
            if _beats < 3 and _clock <= 0.95-_beats*0.4:
                _beats += 1
                if _figure:
                    _figure.strike(0.4 if _beats < 3 else 0.0)
                _strike(style["reach"], damage)
                Slash.swing(self, 2.1, _in_side_view(), _beats == 3)
        "duelist":
            if not _hit:
                _strike(style["reach"], damage)
            if _beats == 0 and gone > 0.45:
                _beats = 1
                _hit = false
                if _figure:
                    _figure.strike()
                Slash.swing(self, 2.4, _in_side_view(), true)
            return _aim*5.0*move_speed/style["speed"]*(1.0 if gone < 0.8 else 0.3)
        "boar":
            if not _hit:
                _strike(style["reach"], damage, true)
            if is_on_wall() and gone > 0.1 and not _hit:
                _clock = 0.0
            return _aim*8.0*move_speed/style["speed"]
        "winged":
            if not _hit:
                _strike(style["reach"], damage, true, 1.6)
            if gone > 0.2 and is_on_floor():
                _clock = 0.0
            # The leap ends where there is ground to land on.
            return _aim*6.0 if _ground_at(global_position+_aim*1.4, 6.0) else Vector3.ZERO
    return Vector3.ZERO

func _finish() -> void:
    if archetype == "boar":
        remove_collision_exception_with(player)
        _turn("stun", 1.7)
        return
    _turn("rest", style["rest"])

# True when the hero is within reach before (or `around`) the foe.
func _strike(reach: float, amount: int, around := false, high := 1.9) -> bool:
    var off := player.global_position-global_position
    var flat := Vector3(off.x, 0, off.z)
    if flat.length() > reach or absf(off.y) > high:
        return false
    if not around and flat.length() > 0.7 and flat.normalized().dot(_aim) < 0.3:
        return false
    if not _can_see_player():
        return false
    _hit = true
    player.take_damage(amount)
    if archetype == "boar":
        add_collision_exception_with(player) # Runs him over and on.
    return true

# The hook drags the hero closer, never over a gap.
func _pull() -> void:
    var way := -_aim*7.0*get_physics_process_delta_time()
    if not player.blocking and _ground_at(player.global_position+way*4.0):
        player.move_and_collide(way)

# Fades out and comes up behind the hero, if there is ground as high as his.
func _vanish() -> void:
    var back := player.global_position+Vector3(0, 0, signf(player.global_position.z-global_position.z)*1.9)
    var ground := _ray(back+Vector3.UP*0.6, back-Vector3.UP*1.6)
    if ground.is_empty() or not _ray(player.global_position, back).is_empty():
        return
    _turn("wind", windup+0.45)
    Card.burst(get_parent(), "smoke", global_position-Vector3.UP*SOLE, 1.9, 0.6)
    global_position = ground["position"]+Vector3.UP*(SOLE+0.05)
    velocity = Vector3.ZERO
    reset_physics_interpolation()
    Card.burst(get_parent(), "smoke", ground["position"], 1.9, 0.6)
    _fade = 0.0

func _fly(delta: float) -> void:
    var off := player.global_position-global_position
    var flat := Vector3(off.x, 0, off.z)
    var side := _in_side_view()
    var below := _ray(global_position+Vector3.UP*1.0, global_position-Vector3.UP*7.0)
    if not below.is_empty():
        _ground = below["position"].y
    var near: bool = flat.length() <= aggro_range*sight
    if near and flat.length() < 6.0:
        _ground = maxf(_ground, player.global_position.y-SOLE) # Follows him up the stairs of blocks.
    var way := Vector3.ZERO
    var height := _ground+SOLE+_over
    match state:
        "wind":
            _look(flat, delta)
            height += 0.35
            if _clock <= 0.0:
                _begin_flight(off)
        "act":
            if archetype == "crow":
                # Down through the hero and up again on his other side.
                var gone := clampf(1.0-_clock/style["act"], 0.0, 1.0)
                var over := _from+_aim*6.5*gone
                over.y = lerpf(_from.y, _heading, sin(gone*PI))
                if not side:
                    global_position.x = over.x
                global_position.z = over.z
                global_position.y = over.y
                if not _hit:
                    _strike(style["reach"], damage, true, 1.1)
            if _clock <= 0.0:
                _turn("rest", style["rest"])
            if archetype == "crow":
                return
        _:
            if near:
                if archetype == "bat":
                    way = _swarm(off, flat)
                    height += sin(_walk*0.55)*0.75
                else:
                    _look(flat, delta)
                    var keep := 3.0 if archetype == "crow" else 1.2
                    if flat.length() > keep:
                        way = flat.normalized()*move_speed*(0.8 if archetype == "wisp" else 1.0)
                    if _clock <= 0.0 and flat.length() <= style["starts"] and absf(off.y) < 3.6 and not player.dead and _can_see_player():
                        _turn("wind", windup)
    way = way*(SIDE_PACE if side else 0.7)
    global_position += way*delta
    global_position.y = move_toward(global_position.y, height, delta*3.0)
    if side:
        global_position.x = 0.0
    velocity = way

# Weaves to and fro through the hero and bites in passing.
func _swarm(off: Vector3, flat: Vector3) -> Vector3:
    if absf(off.z) > 4.5:
        _heading = signf(off.z)
    rotation.y = 0.0 if _heading > 0.0 else PI
    if _clock <= 0.0 and flat.length() < style["reach"] and absf(off.y) < 1.2:
        _aim = Vector3(0, 0, _heading)
        if _strike(style["reach"], damage, true, 1.2):
            _clock = style["rest"]
    return Vector3(clampf(off.x, -1.0, 1.0)*0.5, 0, _heading)*move_speed*1.5

func _begin_flight(off: Vector3) -> void:
    _turn("act", style["act"])
    _hit = false
    _from = global_position
    _aim = Vector3(off.x, 0, off.z).normalized()
    if archetype == "crow":
        _heading = player.global_position.y+0.15
        rotation.y = atan2(_aim.x, _aim.z)
    elif archetype == "wisp":
        _strike(style["reach"], damage, true, 2.2)
        Card.burst(get_parent(), "ember", global_position, 3.4, 0.4, 0.5)
        Sound.play("hit", -2.0, 0.6)
        take_damage(hp)

func take_damage(amount: int, source_position := Vector3.ZERO) -> void:
    if dead:
        return
    if state == "heap":
        if _clock > RISES-WHOLE:
            return
        amount = hp # A blow into the heap scatters it for good.
    var ahead := (source_position-global_position)
    if archetype == "tower" and state != "act" and not player.can_break and source_position != Vector3.ZERO:
        if ahead.y < 1.3 and global_transform.basis.z.dot(Vector3(ahead.x, 0, ahead.z).normalized()) > 0.2:
            amount = maxi(1, roundi(amount*TOWER_SHARE))
            Card.burst(get_parent(), "spark", global_position+global_transform.basis.z*0.7, 1.2, 0.3, 0.5)
    if state == "stun":
        amount = roundi(amount*1.5)
    hp = maxi(0, hp-amount)
    _flash = 1.0
    if hp > 0:
        if not style.has("flies"):
            var away := Vector3(-ahead.x, 0, -ahead.z).normalized()*0.12
            if _ground_at(global_position+away*6.0):
                move_and_collide(away)
        return
    if archetype == "bones" and not _risen:
        hp = 1
        _risen = true
        velocity = Vector3.ZERO
        _turn("heap", RISES)
        return
    _fall()

func _rise() -> void:
    hp = maxi(1, max_hp/2)
    _turn("rest", 0.5)
    _flash = 1.0

func _fall() -> void:
    dead = true
    attack_marker.visible = false
    remove_from_group("enemies")
    set_physics_process(false)
    collision_layer = 0
    collision_mask = 0
    defeated.emit()
    var tween := create_tween()
    tween.tween_property(self, "_down", 1.0, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
    if _figure and _figure.visible and _figure.animation:
        tween.tween_interval(0.4) # The modelled one goes down in its own time.
    tween.tween_property(self, "_fade", 0.0, 0.3)
    tween.tween_callback(queue_free)

func _eye_right() -> Vector3:
    var camera := get_viewport().get_camera_3d()
    return Card.upright(camera).x if camera else Vector3.BACK

func _process(delta: float) -> void:
    if _card == null or not is_instance_valid(player):
        return
    var close := absf(player.global_position.z-global_position.z) < 45.0
    var side := _in_side_view()
    _card.visible = close and (side or _card.layers != 4)
    if close:
        _pose(delta)
    _embody(close and not side, delta)

# The modelled shape, for the view from behind.
func _embody(shown: bool, delta: float) -> void:
    if archetype == "wisp":
        _embody_wisp(shown)
        return
    if _kit == null or not shown:
        if _figure and _figure.visible:
            _figure.rest(true)
        return
    if _figure == null:
        _figure = Figure.make("foe_"+archetype, Captain.STYLES.get(int(get_parent().get("stage_number")), {}).get("shade", Color.WHITE))
        _figure.position.y = 0.0 if style.has("flies") else -SOLE-0.02
        visual_root.add_child(_figure)
        _rod = _figure.part("WeaponPivot") if archetype == "thrower" else null
    elif not _figure.visible:
        _figure.rest(false)
    _figure.look(_glow, _flash, _fade)
    if archetype == "boar":
        var run := 1.0 if state == "act" else _pace
        _figure.gallop(_walk*0.75, run, 0.35*_glow+(0.25 if state == "act" else 0.0))
        _figure.rotation.z = _down*1.45+(sin(_clock*14.0)*0.06 if state == "stun" else 0.0)
        return
    if style.has("flies"):
        var hangs: bool = archetype == "bat" and not dead and global_position.distance_to(player.global_position) > aggro_range*sight
        var stoops: bool = archetype == "crow" and state == "act" and _clock > 0.4
        _figure.flap(-0.9 if hangs else 0.75 if stoops else sin(_walk*1.3)*1.0)
        _figure.rotation = Vector3(0.5 if stoops else _down*0.6, 0, move_toward(_figure.rotation.z, PI, delta*6.0) if hangs else move_toward(_figure.rotation.z, _down*1.2, delta*6.0))
        return
    if _rod:
        _rod.visible = state not in ["act", "rest"]
    _figure.rotation.y = -TAU*clampf(1.0-_clock/style["act"], 0.0, 1.0)*2.0 if archetype == "duelist" and state == "act" else 0.0
    if dead:
        _figure.act("dead", 1.0, self, delta)
    elif state == "wind":
        _figure.act("wind", _glow, self, delta)
    elif state == "act":
        _figure.act("blow" if archetype != "wolfman" or _beats > 0 else "", 0.0, self, delta)
    elif state == "heap":
        _figure.act("heap", minf(RISES-_clock, _clock), self, delta)
    else:
        _figure.act("", 0.0, self, delta)

func _embody_wisp(shown: bool) -> void:
    if not shown:
        if _wisp_flame and _wisp_flame.visible:
            _wisp_flame.rest(true)
        return
    if _wisp_flame == null:
        _wisp_flame = WispFlame.make()
        visual_root.add_child(_wisp_flame)
    elif not _wisp_flame.visible:
        _wisp_flame.rest(false)
    _wisp_flame.look(_glow, _flash, _fade)
    _wisp_flame.lean(velocity)

func _pose(delta: float) -> void:
    var quick := Vector2(velocity.x, velocity.z).length()
    _pace = move_toward(_pace, clampf(quick/2.5, 0.0, 1.0) if state != "stun" else 0.0, delta*5.0)
    _walk += delta*(2.5+_pace*2.6*maxf(1.0, quick*0.5)) if not style.has("beast") else delta*(9.0+quick*0.8)
    _glow = clampf(1.0-_clock/maxf(0.05, windup), 0.0, 1.0) if state == "wind" else move_toward(_glow, 0.0, delta*6.0)
    _flash = move_toward(_flash, 0.0, delta*6.0)
    if not dead:
        _fade = move_toward(_fade, 1.0, delta*2.2)
    if not _card.visible:
        return
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return
    var stand := Card.upright(camera)
    var face := global_transform.basis.z
    var turned := face.dot(stand.z)
    var right := face.dot(stand.x) > 0.0
    var out := 1.0 if right else -1.0
    var foot := global_position-Vector3.UP*(SOLE+0.02)
    var stretch := Vector2(1.0+_flash*0.06, 1.0+_glow*0.03-_flash*0.05)
    var shown := archetype
    var index := SIDE
    var high := 0.0
    var tilt := 0.0 # Forward is positive.
    var flat_on := false
    if style.has("beast"):
        index = _beast_frame()
        if style.has("flies"):
            high = 1.0
            foot = global_position
            tilt = _down*1.2
        else:
            tilt = 0.05*sin(_walk) if state == "act" else 0.0
        if absf(turned) > 0.6:
            stretch.x *= 0.72 # Coming on, it is shorter.
    else:
        flat_on = absf(turned) > 0.6
        if state == "wind":
            index = READY
            tilt = -0.05*_glow
        elif state == "act":
            index = STRIKE
        if flat_on:
            index = FRONT if turned > 0.0 else BACK
            tilt = -0.22*_glow if state == "wind" else (0.34 if state == "act" else 0.0)
        elif archetype == "duelist" and state == "act":
            right = right != (int(_clock*9.0) % 2 == 0) # He spins.
    var pixels := 256.0 if style.has("beast") else 400.0
    var scale: float = style["size"]/pixels
    if state == "heap" and not dead:
        shown = "shots"
        index = FoeArt.SHOTS.find("pile")
        scale = 1.6/FoeArt.ART["shots"]["poses"][index][2]
        # It rattles before it gets up.
        tilt = sin(_clock*40.0)*0.05 if _clock < 0.7 else 0.0
        flat_on = false
    if not style.has("flies"):
        tilt = lerpf(tilt, -1.45, _down)
    if flat_on:
        stand = stand*Basis(Vector3.RIGHT, tilt*(1.0 if turned > 0.0 else -1.0))
    else:
        stand = stand*Basis(Vector3.BACK, -tilt*out)
    _show(shown, index)
    Card.place(_card, shown, index, foot, stand, scale, right and not flat_on, stretch, high)
    _card.set_instance_shader_parameter("turned", 1.0 if flat_on else 0.0)
    _card.set_instance_shader_parameter("walk", _walk)
    _card.set_instance_shader_parameter("pace", _pace if index in [FRONT, SIDE, BACK] and not style.has("beast") else 0.0)
    _card.set_instance_shader_parameter("glow", _glow)
    _card.set_instance_shader_parameter("flash", _flash)
    _card.set_instance_shader_parameter("fade", _fade)

var _shown := ""
var _posed := -1

func _show(kind: String, index: int) -> void:
    if kind == _shown and index == _posed:
        return
    if kind != _shown:
        _card.material_override = Card.skin(kind)
    _shown = kind
    _posed = index
    Card.show_pose(_card, kind, index)

func _beast_frame() -> int:
    if archetype == "boar":
        if state == "act":
            return 1+int(_walk*0.6) % 2
        if state == "stun":
            return 3
        return 0 if state == "wind" or _pace < 0.2 else 1+int(_walk*0.35) % 2
    if archetype == "crow" and state == "act":
        return 3 if _clock > 0.4 else int(_walk) % 3
    if archetype == "wisp" and state == "wind":
        return 3 if _glow > 0.45 else 2
    if archetype == "bat" and global_position.distance_to(player.global_position) > aggro_range*sight:
        return 3 # Hangs head down until somebody comes.
    return [0, 1, 2, 1][int(_walk) % 4]
