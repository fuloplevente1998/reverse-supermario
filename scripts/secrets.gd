extends Node3D
# What only one of the two views shows: a cracked wall for the side view, a
# lever for the 3D view and, on hard, stepping stones off the end of the upper
# route that the side view does not draw. Each holds a helper; finding one
# counts once and for good.
const Art = preload("res://scripts/gimmick_art.gd")
const Props = preload("res://scripts/arena_props.gd")
const Paint = preload("res://scripts/side_world_paint.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Progress = preload("res://scripts/progress.gd")
const Room = preload("res://scripts/secret_room.gd")
const Sound = preload("res://scripts/sound.gd")

const REACH := 2.4 # A blow opens them from this near.
const NEAR := 5.0 # The hint comes from this near, in the wrong view.
const APART := 6.0
const WALL := Vector2(2.6, 2.7)
const EDGE := 2.15 # The lever stands on the rim of the walkway.
const CELL := 2.75 # Its grate stands on the kerb, never out on the land.
const LANDING := 5.0 # Ground needed below the end of the stones.
const STONE := 1.7
const LEAP := 2.0

var game: Node3D
var spots := [] # {kind, slot, z, y, open, ...}
var _hinted := false
static var _panels := {}

static func build(host: Node3D, course: Dictionary, height_at: Callable, end: float) -> Node3D:
    var root: Node3D = new()
    root.name = "Secrets"
    root.game = host
    Art.use(host.stage_number)
    host.add_child(root)
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([course.get("seed", 0), end, "secrets"])
    root._add("crack", 0, root._spot(course, end*rng.randf_range(0.18, 0.36)), height_at)
    root._add("lever", 1, root._spot(course, end*rng.randf_range(0.5, 0.72)), height_at)
    if Progress.secret_count(host.difficulty_index) > 2 and not root._stones(course, end):
        root._add("lever", 2, root._spot(course, end*rng.randf_range(0.8, 0.86)), height_at)
    host.player.attack_performed.connect(root._on_attack)
    return root

# Free ground, away from whatever else is lying about.
func _spot(course: Dictionary, from: float) -> float:
    var z: float = Pickup._clear_spot(course, from)
    while _crowded(course, z):
        z = Pickup._clear_spot(course, z+1.0)
    return z

func _crowded(course: Dictionary, z: float) -> bool:
    if absf(float(Pickup._clear_spot(course, z-1.4))-z+1.4) > 0.01 or absf(float(Pickup._clear_spot(course, z+1.4))-z-1.4) > 0.01:
        return true
    for banner in course["checkpoints"]:
        if absf(float(banner)-z) < 4.0:
            return true
    if spots.any(func(spot): return absf(spot["z"]-z) < APART):
        return true
    return game.get_children().any(func(item): return item is Pickup and absf(item.position.z-z) < 2.5)

func _add(kind: String, slot: int, z: float, height_at: Callable) -> void:
    var spot := {"kind":kind, "slot":slot, "z":z, "y":float(height_at.call(z)), "open":false}
    spots.append(spot)
    var root := Node3D.new()
    root.name = "%s%d" % [kind.capitalize(), slot]
    root.position = Vector3(0, spot["y"], z)
    add_child(root)
    spot["root"] = root
    if kind == "crack":
        _wall(root, spot)
    else:
        _cell(root, spot, z)

func _wall(root: Node3D, spot: Dictionary) -> void:
    _panel(root, Vector3(2.42,-0.05,0), WALL, Color(0.74,0.74,0.76))
    var hollow := _panel(root, Vector3(2.38,-0.05,0), WALL*Vector2(0.62,0.74), Color(0.2,0.115,0.05), false)
    hollow.visible = false
    spot["hollow"] = hollow
    var light := Art.side(root, "torch", Vector3(2.34,0.2,0.35), 1.45)
    light.visible = false
    spot["light"] = light
    spot["shut"] = [Art.side(root, "crack", Vector3(2.36,0.15,0), 2.1)]
    var rubble := Art.side(root, "rubble", Vector3(2.0,-0.1,0), 0.75)
    rubble.visible = false
    spot["rubble"] = rubble

# Kept for good: a shader compiled anew for every stage would stall the frame.
static func panel_skin(painted: bool) -> StandardMaterial3D:
    var mat: StandardMaterial3D = _panels.get(painted)
    if mat == null:
        mat = StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.disable_fog = true
        _panels[painted] = mat
    if painted:
        mat.albedo_texture = Paint.texture("wall")
    return mat

func _panel(root: Node3D, at: Vector3, size: Vector2, shade: Color, painted := true) -> MeshInstance3D:
    var mesh := QuadMesh.new()
    mesh.size = size
    mesh.center_offset = Vector3(0, size.y*0.5, 0)
    var mat: StandardMaterial3D = panel_skin(painted).duplicate()
    mat.albedo_color = shade
    if painted:
        var span := Art.wall_span(mat.albedo_texture)
        mat.uv1_scale = Vector3(size.x/span.x, size.y/span.y, 1)
        mat.uv1_offset = Vector3(0.35, 0, 0)
    var card := MeshInstance3D.new()
    card.mesh = mesh
    card.material_override = mat
    card.layers = Art.SIDE
    card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    card.position = at
    card.rotation.y = -PI*0.5
    root.add_child(card)
    return card

# The kerb a cell stands on: the left one, unless the upper way runs there.
func _free_side(z: float) -> float:
    return -1.0 if game.upper_way.parts.any(func(part): return z > part[0]-4.0 and z < part[1]+4.0) else 1.0

func _cell(root: Node3D, spot: Dictionary, z: float) -> void:
    var out := _free_side(z) if spot["slot"] == 1 else -1.0
    spot["x"] = out*EDGE
    spot["shut"] = [Props.lever(root, Vector3(out*EDGE,-0.03,0), false, out < 0.0)]
    var down := Props.lever(root, Vector3(out*EDGE,-0.03,0), true, out < 0.0)
    down.visible = false
    spot["rubble"] = down
    spot["grate"] = Art.scene(root, "grate", Vector3(out*CELL,-0.05,1.2), 2.2)
    spot["prize"] = _prize(spot, Vector3(out*CELL,Pickup.FLOAT,1.5)+root.position)
    spot["prize"].set_deferred("monitoring", false)
    for card: Sprite3D in [spot["prize"]._icon, spot["prize"]._halo]:
        card.layers = Art.SCENE

func _prize(spot: Dictionary, at: Vector3) -> Area3D:
    var item: Area3D = Pickup.new()
    item.kind = ["power", "shield", "haste"][spot["slot"]]
    item.name = "SecretPrize%d" % spot["slot"]
    item.secret = true
    item.position = at
    game.add_child(item)
    return item

# --- Stones off the end of the upper route ---------------------------------

func _stones(course: Dictionary, end: float) -> bool:
    var way: Node3D = game.upper_way
    var long := (LEAP+STONE)*2.0
    var ends := []
    for part: Array in way.parts:
        if part[3] == "step":
            continue
        var from: float = part[1]
        var free := from+long+2.0 < end-10.0
        for other: Array in way.parts:
            free = free and (other[1] <= from+0.01 or other[0] > from+long+1.6)
        for gap: Vector2 in course["gaps"]:
            # Stepping off the last stone must not end in a hole.
            free = free and (gap.y < from+LEAP or gap.x > from+long+LANDING)
        if free:
            ends.append(part)
    if ends.is_empty():
        return false
    var part: Array = ends[ends.size()/2]
    way.parts = way.parts.duplicate() # The course itself keeps its own list.
    var z: float = part[1]
    for i in range(2):
        z += LEAP
        way.add_part([z, z+STONE, part[2], "hidden"])
        var root := Node3D.new()
        root.position = Vector3(way.TERRACE_X, part[2], z+STONE*0.5)
        add_child(root)
        Art.deck(root, "crumble", Vector3(way.TERRACE.y-way.TERRACE.x,0.3,STONE), 0.02, Vector4(0.3,0.06,0.35,0.6), 0.42)
        z += STONE
    var spot := {"kind":"path", "slot":2, "z":z-STONE*0.5, "y":part[2], "open":false, "from":part[1]}
    var item := _prize_up(spot, way)
    spot["prize"] = item
    spots.append(spot)
    return true

func _prize_up(spot: Dictionary, way: Node3D) -> Area3D:
    var item: Area3D = Pickup.new()
    item.kind = "heal"
    item.name = "SecretPrize2"
    item.secret = true
    item.upper = true
    item.position = Vector3(0, spot["y"]+Pickup.FLOAT, spot["z"])
    way.add_item(item)
    for card: Sprite3D in [item._icon, item._halo]:
        card.layers = Art.SCENE
    return item

# --- Finding them ----------------------------------------------------------

func _shown(spot: Dictionary) -> bool:
    return game.side_view == (spot["kind"] == "crack")

func _on_attack() -> void:
    if game.ended:
        return
    var at: Vector3 = game.player.global_position
    for spot: Dictionary in spots:
        if spot["open"] or spot["kind"] == "path" or not _shown(spot):
            continue
        if absf(at.z-spot["z"]) < REACH and absf(at.y-spot["y"]) < 2.6 and (spot["kind"] == "crack" or absf(at.x-spot["x"]) < REACH+0.6):
            open(spot)

func open(spot: Dictionary) -> void:
    spot["open"] = true
    for card: Node3D in spot["shut"]:
        card.visible = false
    spot["rubble"].visible = true
    if spot["kind"] == "crack":
        spot["hollow"].visible = true
        spot["light"].visible = true
        Sound.play("hit_3", -2.0, 0.7)
        spot["room"] = Room.build(self, spot) # Counted once he is inside.
        game._pulse_status(tr("TITKOS KAMRA: ÁLLJ AZ AJTÓBA!"), 1.8)
        return
    Sound.play("block", -2.0, 0.6)
    var lift := create_tween()
    lift.tween_property(spot["grate"], "position:y", spot["grate"].position.y+2.1, 0.7)
    _bring(spot["prize"], Vector3(0, spot["y"]+Pickup.FLOAT, spot["z"]+2.2), 0.5)
    found(spot)

func _bring(item: Area3D, to: Vector3, wait := 0.0) -> void:
    for card: Sprite3D in [item._icon, item._halo]:
        card.layers = 1
    item.set_deferred("monitoring", false)
    var glide := create_tween()
    glide.tween_interval(wait+0.05)
    glide.tween_property(item, "position", to, 0.6).set_trans(Tween.TRANS_SINE)
    glide.tween_callback(item.set.bind("monitoring", true))

func found(spot: Dictionary) -> void:
    Progress.keep(game.stage_number, "secret", spot["slot"])
    var state := Progress.keepsakes(game.stage_number, game.difficulty_index)
    Sound.play("star", -3.0)
    game._pulse_status(tr("TITOK: %d / %d") % [state["secrets"], state["secret_total"]], 1.4)

func _physics_process(_delta: float) -> void:
    if game.ended:
        return
    var at: Vector3 = game.player.global_position
    for spot: Dictionary in spots:
        if spot["open"]:
            continue
        if spot["kind"] == "path" and (not is_instance_valid(spot["prize"]) or spot["prize"].taken):
            spot["open"] = true
            found(spot)
        elif not _hinted and not _shown(spot) and absf(at.z-float(spot.get("from", spot["z"]))) < NEAR and (spot["kind"] != "path" or game.upper_way.hero_up()):
            _hinted = true
            game._pulse_status(tr("VALAMI REJTŐZIK ITT — VÁLTS NÉZETET!"), 1.8)
