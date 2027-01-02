extends Node3D
# Ordinary terraces are solid in 3D. Side platforms and hidden shelves only
# catch the hero when the hero's soles are above them and coming down.
const Paint = preload("res://scripts/side_world_paint.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Pickup = preload("res://scripts/pickup.gd")

const BIT := 16 # Collision layer only the hero looks at; foes walk underneath.
const THICK := 0.3
const TERRACE_THICK := 0.4
const SOLE := 0.9 # From the hero's origin down to his soles.
const SIDE_WIDTH := 5.2
# In 3D the same platforms are a terrace along the +X edge, away from the camera.
const TERRACE := Vector2(1.2, 2.75)
const TERRACE_X := 1.85
# Metres of the pictures tools/build_upper_art.py cuts for every stage:
# up_walk is laid end to end, up_tower closes a long run, up_step leads up.
const TILE := 3.0
const LADDER := 0.9
# Where a stage differs. "line": the share of the walk picture above the feet.
# "hang": the closing picture hangs on chains, [width, line]. "under": it
# carries the walk from below, by so many metres. "lift": a cage on chains
# instead of a ladder, [width, line].
const LOOKS := {
    3: {"ladder": 0.7},
    6: {"line": 0.02},
    7: {"line": 0.07, "hang": [1.5, 0.375], "ladder": 0.7},
    8: {"lift": [1.8, 0.55]},
    10: {"under": 0.3, "lift": [1.8, 0.84]},
    11: {"line": 0.3, "ladder": 1.1},
    12: {"ladder": 1.1},
    13: {"ladder": 0.7},
    14: {"line": 0.17},
    15: {"line": 0.03},
}
# Where a long run of the walk picture repeats: from one cut to the other it is
# laid back and forth, mirrored, so the seams meet in solid paint and only the
# two outer ends show the picture's own ends.
const CUTS := {
    1: [0.263, 0.70], 2: [0.085, 0.91], 3: [0.2, 0.8], 4: [0.1, 0.9], 5: [0.06, 0.94],
    6: [0.145, 0.855], 7: [0.15, 0.855], 8: [0.08, 0.93], 9: [0.1, 0.9], 10: [0.08, 0.92],
    11: [0.07, 0.93], 12: [0.045, 0.94], 13: [0.215, 0.87], 14: [0.06, 0.94], 15: [0.03, 0.97],
}
# Pictures whose middle repeats as it stands, unturned: [from, to].
const REPEATS := {2: [0.279, 0.6], 3: [0.175, 0.598], 4: [0.188, 0.785], 9: [0.263, 0.631]}
# Pictures too dark for their background, brightened.
const GLOW := {7: Color(1.6, 1.5, 1.4), 8: Color(1.35, 1.35, 1.35), 9: Color(1.5, 1.6, 1.5)}
const OVERLAP := 0.35 # The walk runs on behind the picture that closes it.
const BACK := 0.75 # Side view: the platforms stand right behind the route.

var game: Node3D
var parts := []
var bodies: Array[StaticBody3D] = []
var perches := [] # [holder, archer, top]
var loot := []
var side := false
var standing_top := -INF # Top of the platform the hero last stood on.

static func build(host: Node3D, course: Dictionary) -> Node3D:
    var way: Node3D = load("res://scripts/upper_way.gd").new()
    way.name = "UpperWay"
    way.game = host
    way.parts = course["upper"]
    way.process_physics_priority = -10 # Before the hero moves.
    host.add_child(way)
    host.upper_way = way
    host.player.collision_mask |= BIT
    way._platforms()
    way._picture()
    way._archers(course["upper_archers"])
    way._loot(course["seed"])
    return way

# A platform beyond the pictured ones (secrets.gd draws it).
func add_part(part: Array) -> void:
    parts.append(part)
    _platform(part)
    _shape()

func _platforms() -> void:
    for part: Array in parts:
        _platform(part)
    _shape()

func _platform(part: Array) -> void:
    var body := StaticBody3D.new()
    body.name = "UpperPlatform%d" % bodies.size()
    body.add_to_group("upper_platforms")
    body.collision_layer = 0
    body.collision_mask = 0
    var shape := CollisionShape3D.new()
    shape.shape = BoxShape3D.new()
    body.add_child(shape)
    body.position = Vector3(0, part[2]-THICK*0.5, (part[0]+part[1])*0.5)
    add_child(body)
    bodies.append(body)

func _shape() -> void:
    for i in range(parts.size()):
        var part: Array = parts[i]
        var body := bodies[i]
        var box: BoxShape3D = body.get_child(0).shape
        var bottom: float = part[2]-TERRACE_THICK
        if side:
            bottom = part[2]-THICK
        elif part[3] == "step":
            bottom = step_foot(part, game.side_ground_height)
        box.size = Vector3(SIDE_WIDTH if side else TERRACE.y-TERRACE.x, part[2]-bottom, part[1]-part[0])
        body.position.x = 0.0 if side else (TERRACE.x+TERRACE.y)*0.5
        body.position.y = (part[2]+bottom)*0.5
        body.collision_layer = BIT if not side and part[3] != "hidden" else 0

static func step_foot(part: Array, height_at: Callable) -> float:
    var low := minf(height_at.call(part[0]+0.3), height_at.call(part[1]-0.3))-0.1
    return minf(low, part[2]-TERRACE_THICK)

# Is the hero up on the second route (standing, or in the air above it)?
func hero_up() -> bool:
    return standing_top > -INF

# game.set_side_view calls this after it has moved everybody to the new view.
func set_side(enabled: bool) -> void:
    side = enabled
    _shape()
    for perch: Array in perches:
        if is_instance_valid(perch[0]):
            perch[0].position.x = 0.0 if side else TERRACE_X
    for item in loot:
        if is_instance_valid(item):
            item.position.x = 0.0 if side else TERRACE_X
    if not side and hero_up():
        game.player.position.x = TERRACE_X
        game.player.velocity.x = 0.0
        game.player.reset_physics_interpolation()

func _physics_process(_delta: float) -> void:
    var hero: CharacterBody3D = game.player
    var feet := hero.global_position.y-SOLE
    var z := hero.global_position.z
    var falling := hero.velocity.y <= 0.05
    var over_terrace := side or (hero.position.x >= TERRACE.x and hero.position.x <= TERRACE.y)
    var stood := -INF
    for i in range(parts.size()):
        var part: Array = parts[i]
        var on: bool = falling and z > part[0]-0.8 and z < part[1]+0.8 and feet >= part[2]-0.08
        var solid: bool = not side and part[3] != "hidden"
        var layer := BIT if solid or on else 0
        if bodies[i].collision_layer != layer:
            bodies[i].collision_layer = layer
        if over_terrace and on and feet < part[2]+0.12:
            stood = maxf(stood, part[2])
    if hero.is_on_floor():
        standing_top = stood
    elif feet < standing_top-1.6:
        standing_top = -INF
    for perch: Array in perches:
        if is_instance_valid(perch[1]):
            perch[1].collision_layer = BIT if feet > perch[2]-0.4 else 0

func _archers(spots: Array) -> void:
    for z: float in spots:
        for part: Array in parts:
            if part[3] == "step" or z < part[0] or z > part[1]:
                continue
            var holder := Node3D.new() # Carries the view's offset; the archer keeps x = 0.
            holder.name = "Perch%d" % int(z)
            holder.position = Vector3(0 if side else TERRACE_X, 0, 0)
            add_child(holder)
            var archer := Enemy.new()
            archer.archetype = "archer"
            archer.name = "UpperArcher_%d" % int(z)
            archer.perched = true
            archer.position = Vector3(0, part[2]+Enemy.SOLE, z)
            archer.rotation.y = PI
            archer.collision_layer = 0
            var shape := CollisionShape3D.new()
            var capsule := CapsuleShape3D.new()
            capsule.height = 1.8
            capsule.radius = 0.55
            shape.shape = capsule
            archer.add_child(shape)
            holder.add_child(archer)
            perches.append([holder, archer, part[2]])
            break

# Two helpers beyond the ground ones, as a reason to climb.
func _loot(seed_value: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([seed_value, "upperloot"])
    var free := parts.filter(func(part): return part[3] != "step" and not perches.any(func(perch): return perch[2] == part[2] and perch[1].position.z > part[0] and perch[1].position.z < part[1]))
    var kinds := ["heal", "power", "shield", "haste"]
    var taken := []
    while taken.size() < 2 and not free.is_empty():
        var part: Array = free.pop_at(rng.randi_range(0, free.size()-1))
        var z: float = (part[0]+part[1])*0.5
        if taken.any(func(other): return absf(other-z) < 40.0):
            continue
        taken.append(z)
        var item: Area3D = Pickup.new()
        item.kind = kinds.pop_at(rng.randi_range(0, kinds.size()-1))
        item.upper = true
        item.name = "UpperPickup%d" % roundi(z)
        item.position = Vector3(0, part[2]+Pickup.FLOAT, z)
        add_item(item)

# Everything lying up here moves with the platforms when the view changes.
func add_item(item: Area3D) -> void:
    item.position.x = 0.0 if side else TERRACE_X
    add_child(item)
    loot.append(item)

# Side view only: everything stands behind the route, so the hero below stays
# in front of it.
func _picture() -> void:
    var root := Node3D.new()
    root.name = "UpperPicture"
    add_child(root)
    for part: Array in parts:
        draw_part(root, part[0], part[1], part[2], part[3])

# The one place that decides what a platform looks like from the side.
func draw_part(root: Node3D, z0: float, z1: float, top: float, kind: String) -> void:
    var look: Dictionary = LOOKS.get(Paint.stage, {})
    var line: float = look.get("line", 0.0)
    if kind == "step":
        var mid := (z0+z1)*0.5
        if look.has("lift"):
            _picture_row(root, "up_step", mid-look["lift"][0]*0.5, mid+look["lift"][0]*0.5, top, look["lift"][1], 1, BACK)
            return
        # The ladder ends in the ground, whatever its picture's length.
        var half: float = look.get("ladder", LADDER)*0.5
        var ground: float = minf(game.side_ground_height(z0), game.side_ground_height(z1))
        _ladder(root, mid-half, mid+half, top-0.12, ground-0.1)
        _picture_row(root, "up_walk", z0, z1, top, line, 1, BACK)
        return
    var close := 0.0
    if kind == "tower":
        close = minf(TILE, z1-z0)
        if look.has("hang"):
            var wide: float = look["hang"][0]
            _picture_row(root, "up_tower", z1-close, z1, top, look["hang"][1], maxi(1, roundi(close/wide)), BACK-0.02)
        elif look.has("under"):
            _picture_row(root, "up_tower", z1-close, z1, top-look["under"], 0.0, 1, BACK+0.06)
            close = 0.0
        else:
            _picture_row(root, "up_tower", z1-close, z1, top, 0.0, 1, BACK-0.02)
    if z1-close-z0 > 0.4:
        var end := z1-close
        if close > 0.0 and not look.has("hang"):
            end += OVERLAP
        _walk(root, z0, end, top, line)
        if close > 0.0:
            _growth(root, z1-close, top)

# The walk picture over any length, without open seams.
func _walk(root: Node3D, z0: float, z1: float, top: float, line: float) -> void:
    var plain: bool = Paint.stage in REPEATS
    var cuts: Array = REPEATS[Paint.stage] if plain else CUTS[Paint.stage]
    # Pieces as [from, to] in the picture; the last one runs to the open end.
    var pieces := [[0.0, 1.0]]
    var share := 1.0
    var middles := roundi(((z1-z0)/TILE-cuts[1]-(1.0-cuts[0]+cuts[1])*0.5)/(cuts[1]-cuts[0]))
    if (z1-z0)/TILE > 1.35:
        pieces = [[0.0, cuts[1]]]
        var at: float = cuts[1]
        for i in range(maxi(0, middles)):
            if plain:
                pieces.append(cuts)
                continue
            var next: float = cuts[0] if at == cuts[1] else cuts[1]
            pieces.append([at, next])
            at = next
        if plain:
            pieces.append([cuts[0], 1.0])
        else:
            pieces.append([at, 0.0 if at == cuts[1] else 1.0])
        share = 0.0
        for piece: Array in pieces:
            share += absf(piece[1]-piece[0])
    var size := Paint.texture("up_walk").get_size()
    var wide := (z1-z0)/share
    var height := minf(wide, TILE*1.15)*size.y/size.x
    var tool := _tool()
    var z := z0
    for piece: Array in pieces:
        var next := z+absf(piece[1]-piece[0])*wide
        _cut(tool, z, next, top+height*line, top-height*(1.0-line), BACK, 1.0, piece[0], piece[1])
        z = next
    _show(root, tool, "up_walk")

# A clump where two pictures meet.
func _growth(root: Node3D, z: float, top: float) -> void:
    var tool := _tool()
    var kind := 0.0 if Paint.stage == 3 else 0.25 # The brightest of the four.
    Paint.Paint._quad(tool, [[Vector3(BACK-0.05,top+0.34,z-0.42),Vector2(kind+0.003,0.01),0.9], [Vector3(BACK-0.05,top+0.34,z+0.42),Vector2(kind+0.247,0.01),0.9],
        [Vector3(BACK-0.05,top-0.12,z+0.42),Vector2(kind+0.247,0.99),0.75], [Vector3(BACK-0.05,top-0.12,z-0.42),Vector2(kind+0.003,0.99),0.75]])
    Paint.Paint._add(root, tool.commit(), Paint.material("undergrowth"), "UpperGrowth")

func _show(root: Node3D, tool: SurfaceTool, id: String) -> void:
    var mat := Paint.material(id)
    mat.albedo_color = GLOW.get(Paint.stage, Color.WHITE)
    Paint.Paint._add(root, tool.commit(), mat, "Upper_"+id)

# `copies` of a picture from z0 to z1 whose walking line lies at `top`.
func _picture_row(root: Node3D, id: String, z0: float, z1: float, top: float, line: float, copies: int, x: float) -> void:
    var size := Paint.texture(id).get_size()
    var width := (z1-z0)/copies
    var height := width*size.y/size.x
    var tool := _tool()
    for i in range(copies):
        # Every other one is mirrored: neighbours always share the same edge.
        _cut(tool, z0+width*i, z0+width*(i+1), top+height*line, top-height*(1.0-line), x, 1.0, float(i % 2), 1.0-i % 2)
    _show(root, tool, id)

func _ladder(root: Node3D, z0: float, z1: float, top: float, bottom: float) -> void:
    var size := Paint.texture("up_step").get_size()
    var height := (z1-z0)*size.y/size.x
    var tool := _tool()
    var y := top
    while y > bottom+0.02:
        var piece := minf(height, y-bottom)
        _cut(tool, z0, z1, y, y-piece, BACK+0.04, piece/height, 0.0, 1.0)
        y -= piece
    Paint.Paint._add(root, tool.commit(), Paint.material("up_step"), "UpperLadder")

static func _tool() -> SurfaceTool:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    return tool

# One upright picture between two of its sides, or its upper `share`.
static func _cut(tool: SurfaceTool, z0: float, z1: float, top: float, bottom: float, x: float, share: float, left: float, right: float) -> void:
    Paint.Paint._quad(tool, [[Vector3(x,top,z0),Vector2(left,0),1.0], [Vector3(x,top,z1),Vector2(right,0),1.0],
        [Vector3(x,bottom,z1),Vector2(right,share),1.0], [Vector3(x,bottom,z0),Vector2(left,share),1.0]])
