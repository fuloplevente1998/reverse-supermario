extends Node3D
# The 3D view of the ten stages, dressed in the pictures of the side view.
# Few plain surfaces carry the painted stone; trees, statues, banners and the
# scenery beside the route are standing pictures of two triangles each.
const Paint = preload("res://scripts/side_world_paint.gd")
const Pit = preload("res://scripts/side_paint.gd")
const Worlds = preload("res://scripts/side_worlds.gd")
const Course = preload("res://scripts/side_world_course.gd")
const Dressing = preload("res://scripts/side_world_dressing.gd")
const Terrain = preload("res://scripts/side_terrain.gd")
const Yard = preload("res://scripts/side_sample_art.gd")
const Daylight = preload("res://scripts/side_world_light.gd")
const Upper = preload("res://scripts/upper_way.gd")
const Court = preload("res://scripts/side_world_court.gd")
const Meadow = preload("res://scripts/side_world_meadow.gd")
const Decor = preload("res://scripts/side_world_decor.gd")
const Scene3D = preload("res://scripts/side_world_scene3d.gd")
const LAYER := 2 # Only the 3D camera draws it.
const PATH := 2.75 # Half width of the walkway; the unseen walls stand here.
# Strips of the walkway and their light: it darkens in the corner of the kerb.
const ACROSS := [[-PATH,-2.45,0.5,0.9],[-2.45,-1.2,0.9,1.06],[-1.2,1.2,1.06,1.06],[1.2,2.45,1.06,0.9],[2.45,PATH,0.9,0.5]]
# Single stones in the picture of the paving that may lie loose.
const LOOSE := [Rect2(0.4404,0.0029,0.1230,0.1377), Rect2(0.0029,0.5029,0.1270,0.1445), Rect2(0.1357,0.0566,0.1445,0.1289), Rect2(0.2861,0.5312,0.1484,0.1289), Rect2(0.0029,0.6533,0.1270,0.1562), Rect2(0.2861,0.3906,0.1484,0.1348)]
# Worlds with a painted paving of their own, and the stones to pick from it.
const OWN_PAVING := {
    3: [Rect2(0.1768,0.0098,0.1484,0.2305), Rect2(0.5098,0.7588,0.1484,0.2314), Rect2(0.1768,0.2578,0.1484,0.2344), Rect2(0.6758,0.3799,0.1494,0.2354)],
    5: [Rect2(0.3418,0.7598,0.1523,0.2285), Rect2(0.6768,0.7588,0.1494,0.2305), Rect2(0.1748,0.6289,0.1494,0.2305), Rect2(0.0098,0.0088,0.1475,0.2305)],
    7: [Rect2(0.6758,0.1328,0.1494,0.2305), Rect2(0.6758,0.6328,0.1494,0.2305), Rect2(0.5107,0.5078,0.1475,0.2305), Rect2(0.3438,0.1328,0.1494,0.2305)],
    8: [Rect2(0.0107,0.6318,0.1514,0.2266), Rect2(0.5117,0.2607,0.1475,0.2295), Rect2(0.3447,0.6172,0.1494,0.2295), Rect2(0.1797,0.5088,0.1475,0.2295)],
    9: [Rect2(0.3398,0.0664,0.1514,0.1680), Rect2(0.0107,0.7695,0.1436,0.1748), Rect2(0.5088,0.0156,0.1484,0.2188), Rect2(0.5088,0.2520,0.1484,0.2383)],
    11: [Rect2(0.3906,0.7344,0.1055,0.0781), Rect2(0.5195,0.6602,0.1016,0.082), Rect2(0.3906,0.8398,0.1016,0.082), Rect2(0.6445,0.1367,0.0977,0.0859)],
    12: [Rect2(0.185,0.275,0.135,0.275), Rect2(0.355,0.42,0.13,0.27), Rect2(0.52,0.28,0.135,0.275), Rect2(0.69,0.42,0.13,0.27)],
    13: [Rect2(0.5117,0.043,0.1758,0.3242), Rect2(0.1094,0.0781,0.1875,0.3047), Rect2(0.707,0.2227,0.1836,0.3281), Rect2(0.313,0.255,0.17,0.305)],
    14: [Rect2(0.6328,0.8633,0.1055,0.1172), Rect2(0.1289,0.3633,0.1094,0.1133), Rect2(0.8828,0.3555,0.1055,0.1289), Rect2(0.5156,0.4453,0.0977,0.1406)],
    15: [Rect2(0.3516,0.0938,0.1367,0.3203), Rect2(0.6836,0.4297,0.1367,0.3203), Rect2(0.1836,0.2891,0.1406,0.3125), Rect2(0.3516,0.4414,0.1367,0.3242)],
}
const LIP := 0.42 # Kerb between the walkway and the land beside it.
const LAND := [[PATH,0.0,0.96],[9.0,0.0,0.88],[26.0,1.2,0.75],[90.0,7.0,0.68]] # Distance, rise, light.
const DEPTH := 8.0
# What grows beside the route: ground picture, its colour and brightness, the
# soil under it, its colour, share of bare land and colour of the dry spots.
# Worlds without an entry stay paved with their own stone.
const SOIL := {
    1: ["grass", Color(1.0,0.95,0.8), 1.15, "earth", Color(1.0,0.92,0.78), 0.2, Color(1.25,1.0,0.7)],
    2: ["grass", Color(0.92,1.0,0.86), 1.15, "earth", Color(1.0,0.9,0.76), 0.14, Color(1.15,1.05,0.75)],
    3: ["grass", Color(0.96,0.92,0.95), 0.95, "earth", Color(0.9,0.88,0.92), 0.34, Color(1.25,0.98,0.75)],
    4: ["snow", Color(0.86,0.93,1.0), 0.93, "earth", Color(0.72,0.9,1.2), 0.03, Color(0.8,0.92,1.05)],
    5: ["earth", Color(0.72,0.56,0.5), 0.72, "earth", Color(0.62,0.5,0.5), 0.35, Color(0.95,0.6,0.42)],
    6: ["grass", Color(1.05,1.0,0.8), 1.2, "earth", Color(1.15,0.98,0.72), 0.22, Color(1.5,1.12,0.65)],
    7: ["earth", Color(0.72,0.6,0.74), 0.62, "earth", Color(0.9,0.72,0.72), 0.4, Color(0.62,0.6,0.8)],
    8: ["earth", Color(0.62,0.68,0.98), 0.66, "earth", Color(0.5,0.58,0.9), 0.4, Color(0.7,0.62,0.8)],
    9: ["grass", Color(0.66,0.86,0.85), 0.85, "earth", Color(0.62,0.66,0.72), 0.32, Color(0.9,0.85,0.7)],
    10: ["grass", Color(0.95,1.0,0.88), 1.15, "earth", Color(1.1,1.0,0.86), 0.2, Color(1.25,1.05,0.75)],
    11: ["earth", Color(0.78,0.8,0.86), 0.72, "earth", Color(0.62,0.68,0.8), 0.35, Color(0.85,0.75,0.62)],
    12: ["earth", Color(1.5,1.12,0.68), 1.25, "earth", Color(1.6,1.2,0.75), 0.3, Color(1.35,0.92,0.5)],
    13: ["earth", Color(0.5,0.52,0.98), 0.62, "earth", Color(0.42,0.46,0.92), 0.4, Color(0.6,0.55,0.9)],
    14: ["grass", Color(0.7,0.85,0.55), 0.72, "earth", Color(0.62,0.62,0.45), 0.3, Color(0.85,0.78,0.45)],
    15: ["grass", Color(1.0,1.08,0.95), 1.25, "earth", Color(1.25,1.18,1.1), 0.12, Color(1.2,1.1,0.85)],
}
# The tufts of each ground: picture, brightness and how many of the places grow one.
const TUFTS := {"grass": ["tufts_grass", 1.0, 1.0], "earth": ["tufts_earth", 1.7, 0.6], "snow": ["tufts_snow", 1.05, 0.4]}
# Rows of tufts: distance from the middle, width, shortest and longest step.
const TUFT_ROWS := [
    [Vector2(2.75,2.95), Vector2(0.35,0.7), 0.2, 0.6], [Vector2(3.0,4.2), Vector2(0.5,1.0), 0.22, 0.75],
    [Vector2(4.0,6.2), Vector2(0.65,1.25), 0.25, 0.8], [Vector2(6.0,9.0), Vector2(0.8,1.5), 0.35, 1.0],
    [Vector2(9.0,13.0), Vector2(1.0,1.8), 0.6, 1.5],
]
const TUFT_SIGHT := 75.0
const TRIANGLES := 40000.0 # Of the whole scene; tufts fill up what the rest leaves.
const MOST_TRIANGLES := 58000.0 # A long way may take more, so that it is not bare: only its nearest part is drawn.
const WEAR := 4.5 # Triangles of loose slabs and grass in the joints of one metre.
const GROWN := 18.0 # Triangles of tufts that every metre gets then.
const UPRIGHT := 0.9 # Taller pictures keep their sides upright on the screen.
const SOIL_SIZE := 6.0
# Rows of low growth: distance from the middle, width, shortest and longest
# step along the route, share of the land beyond the gate that is covered.
const GROWTH := [
    [Vector2(2.95,3.3), Vector2(0.55,1.0), 2.0, 5.0, 0.15],
    [Vector2(4.2,6.0), Vector2(1.2,2.3), 2.0, 4.4, 0.3],
    [Vector2(7.0,12.0), Vector2(1.8,3.4), 2.6, 5.4, 0.5],
]
const SPARSE := {15: 1.6} # The fortress has many battlements to draw: less grows between them.
const BEHIND := 40.0
const RAMP := 4.0 # The land beside a step climbs along this length.
const CHEEK := 1.3 # The kerb climbs along this length before a step.
const KERB := 0.24 # Width of the kerb's top.
const NOSE := 0.2 # Rounded edge of a step.
# A bank falls into a gap along these rows: share of its reach, depth, light.
const FALL := [[0.0,0.0,1.0],[0.3,0.12,1.05],[0.62,0.8,0.9],[0.88,2.1,0.66],[1.0,3.7,0.42],[1.03,DEPTH,0.12]]
const BANKS := [PATH,3.7,5.2,7.4,10.5,16.0,26.0,90.0] # The columns of its land.
const BROW := 0.2 # The walkway only rounds off over a gap.
const LEDGE := Vector2(0.16, 0.36) # Thinnest and thickest of the broken stones along that edge.
const REACH := 2.4
const DECK := Upper.TERRACE_THICK
const POST_OFF := 0.55 # Its posts stand this far from a gap.
const DETAILED_TERRACE_LENGTH := 720.0
const BLAZE := 1.55 # Fires of the 3D view against those of the side view.
const KETTLES := {"ust": 0.75, "olvasztotegely": 0.7} # Burn in the 3D view only.
const TURN := -0.24 # The pictures face the 3D camera, which looks across the way.
# Tall things that only the 3D view has beside the way: [height, width, kind].
const TALL_ONES := {5: {"kemeny": [6.6, 2.457, "tall"]}, 7: {"oszlop_magas": [5.4, 1.872, "tall"]},
    8: {"fenyo_magas_1": [6.4, 2.574, "tall"], "fenyo_magas_2": [5.6, 3.497, "tall"]}}
# What the way leads to, far off: [width, height of its foot, turn from the way].
const LANDMARKS := {2: [205.0, -4.0, 0.03], 3: [142.0, -9.0, 0.03], 4: [185.0, -5.0, 0.03], 5: [168.0, -8.0, 0.03], 6: [235.0, 2.0, 0.05],
    7: [165.0, -8.0, 0.03], 8: [158.0, -8.0, 0.03], 9: [225.0, 2.0, 0.03], 10: [195.0,-9.0,0.03],
    11: [190.0, -8.0, 0.03], 12: [190.0, -8.0, 0.03], 13: [185.0, -8.0, 0.03], 14: [135.0, -8.0, 0.03], 15: [170.0, -6.0, 0.03]}
const LANDMARK_AT := 300.0
const VIEW_YAW := 0.234 # Where the 3D camera looks; the horizon is centred on it.
# Where the route of each stage leads: picture and its height in metres.
const GATES := {1: ["mid_c", 8.0], 2: ["pavilon", 8.0], 3: ["oromtorony", 9.0], 4: ["jegkapu", 8.5], 5: ["scene", 10.0],
    6: ["szelmalom", 10.0], 7: ["vaskapu", 8.0], 8: ["viadukt", 8.0], 9: ["kapuerod", 9.0], 10: ["uvegablak_kapu", 9.0],
    11: ["scene", 10.0], 12: ["scene", 10.0], 13: ["scene", 10.0], 14: ["scene", 10.0], 15: ["scene", 10.0]}
const GATE_BEHIND := 6.0
const BEYOND := 170.0
const CHUNK := 64.0 # Pictures of one kind share a mesh along this length.
const SIGHT := 230.0
const SKY_AT := 420.0
const FAR_AT := 330.0
var _horizon: Node3D
var _bins := {}
var _burning := {} # Pictures with a flame on top, which has to stay on them.
var _mats := {}
var _sun: MeshInstance3D # The halo on the horizon.
var _beam: ShaderMaterial
var _skies: Array[StandardMaterial3D] = []
var _hour := -1.0 # Of the day, as last shown by the three above.
var _air := Color.WHITE
static var _fires := {}
var _lamps := [] # Pictures that light the ground: [name, place, beat].
var _course := {}
var _land := []
var _last := {}
var _parts := [] # The terrain with its ends drawn out: [start, end, height, height].
var _lip := LIP
var _court := {}
var _along := 1.0 # Metres of one repeat of the wall picture, along and down.
var _down := 1.0

static func build(game: Node3D, number: int, course: Dictionary) -> Node3D:
    var scene := Scene3D.new()
    scene.name = "SideScene3D"
    game.add_child(scene)
    scene._setup(number, course)
    return scene

func _setup(number: int, course: Dictionary) -> void:
    _course = course
    _land = SOIL.get(number, [])
    _along = Paint.world.get("wall_span", Paint.world["span"])
    _down = Paint.world.get("wall_repeat", Paint.WALL_REPEAT)
    _court = Court.LOOKS[number]
    _lip = _court["bed"]
    _along *= Court.BLOCKS
    _down *= Court.BLOCKS
    _air = air()
    var rng := RandomNumberGenerator.new()
    rng.seed = course["seed"]*5+number
    _ground(course["terrain"], soil(number), SOIL.has(number))
    var dressing: Array[Vector3] = []
    for side: float in [-1.0, 1.0]:
        _dressing(number, side, rng, dressing)
        _growth(side, SPARSE.get(number, 1.0), rng)
        _wings("near", side, Court.WALL_X+1.2, 14.0, Vector2(8.0,12.0), Color(0.82,0.87,0.93), rng)
        _wings("mid", side, 17.0, 30.0, Vector2(20.0,30.0), Color(0.92,0.95,1.0), rng)
    Court.build(self, _course, _court)
    _pools(number)
    _beams(number, rng)
    _motes(number, rng)
    if course.has("upper"):
        _terrace(course["upper"])
    # The 3D props go in before the weather, the meadow and the tufts, so
    # those fill only the triangles the props did not spend.
    Decor.build(self, number, course, dressing)
    if SOIL.has(number):
        _rims(SOIL[number])
        _weather(SOIL[number], MOST_TRIANGLES-_triangles())
        Meadow.build(self, SOIL[number], TUFTS[SOIL[number][0]], MOST_TRIANGLES-_triangles())
        _tufts(SOIL[number], rng)
    _flush()
    _backdrop()

# The haze in the distance.
static func air() -> Color:
    var shade: Array = Paint.world["air"]
    return Color(shade[0], shade[1], shade[2]).lightened(0.12)

func _paint(id: String, shader: Shader) -> ShaderMaterial:
    if not _mats.has(id):
        var mat := ShaderMaterial.new()
        mat.shader = shader
        mat.set_shader_parameter("paint", Paint.texture(id))
        Daylight.apply(mat, Paint.stage, _air)
        mat.set_shader_parameter("stands", id not in ["caps","bed","slab","ledge","bridge"] and not id.begins_with("common/tufts"))
        mat.set_shader_parameter("rooted", id == "undergrowth" or id.begins_with("common/tufts"))
        mat.set_shader_parameter("mound", id == "scene" or id.begins_with("near") or id.begins_with("mid"))
        _mats[id] = mat
    return _mats[id]

# The first stage has paler pictures of its masonry for this view.
static func own(id: String) -> String:
    return Court.PALE.get(id, id) if Paint.stage == 1 else id

# The flagstones of the walkway: painted for this world, or one picture for all
# in the colour of each.
func paving() -> ShaderMaterial:
    if not _mats.has("common/paving"):
        _mats["common/paving"] = flagstones()
    return _mats["common/paving"]

static func flagstones() -> ShaderMaterial:
    var look: Dictionary = Court.LOOKS[Paint.stage]
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://assets/materials/painted_paving.gdshader")
    var from := "" if OWN_PAVING.has(Paint.stage) else "common/"
    mat.set_shader_parameter("paint", Paint.texture(from+"paving"))
    mat.set_shader_parameter("form", Paint.texture(from+"paving_form"))
    mat.set_shader_parameter("span", Court.PAVING)
    mat.set_shader_parameter("wash", look["flags"])
    mat.set_shader_parameter("gain", look["gain"])
    Daylight.apply(mat, Paint.stage, air())
    return mat

func stone() -> ShaderMaterial:
    var mat := _paint(own("wall"), preload("res://assets/materials/painted_ground.gdshader"))
    if not _land.is_empty() and _land[0] != "earth":
        mat.set_shader_parameter("moss", load("res://assets/backgrounds/side_common/ground_%s.webp" % _land[0]))
        mat.set_shader_parameter("cover", load("res://assets/backgrounds/side_common/ground_cover.webp"))
        mat.set_shader_parameter("moss_wash", _land[1])
        mat.set_shader_parameter("moss_gain", _land[2])
    return mat

func soil(number: int) -> ShaderMaterial:
    if not SOIL.has(number):
        return stone()
    var item: Array = SOIL[number]
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://assets/materials/painted_land.gdshader")
    mat.set_shader_parameter("paint", load("res://assets/backgrounds/side_common/ground_%s.webp" % item[0]))
    mat.set_shader_parameter("under", load("res://assets/backgrounds/side_common/ground_%s.webp" % item[3]))
    mat.set_shader_parameter("cover", load("res://assets/backgrounds/side_common/ground_cover.webp"))
    mat.set_shader_parameter("wash", item[1])
    mat.set_shader_parameter("gain", item[2])
    mat.set_shader_parameter("under_wash", item[4])
    mat.set_shader_parameter("bare", item[5])
    mat.set_shader_parameter("dry", item[6])
    mat.set_shader_parameter("edge", PATH)
    mat.set_shader_parameter("wall", Court.WALL_X-PATH)
    Daylight.apply(mat, number, _air)
    return mat

func cutout(id: String) -> ShaderMaterial:
    return _paint(id, preload("res://assets/materials/painted_cutout.gdshader"))

static func _tool() -> SurfaceTool:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    return tool

static func _mesh(parent: Node3D, tool: SurfaceTool, mat: Material, node_name: String) -> MeshInstance3D:
    var mesh := Pit._add(parent, tool.commit(), mat, node_name)
    mesh.layers = LAYER
    if Daylight.sunny(Paint.stage) and casts(node_name):
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        mesh.add_to_group("sun_casters")
    return mesh

# Walls, steps, obstacles and standing pictures throw shadows under a moving
# sun. Grass, fire and the bare ground do not: many triangles, little to see.
static func casts(id: String) -> bool:
    for start: String in ["SceneMasonry", "SceneRampart", "SceneLoose", "SceneLedge", "SceneTerrace", "SceneBlock", "SceneDeck"]:
        if id.begins_with(start):
            return true
    return id.begins_with("Scene_") and not (id.contains("tufts") or id.contains("shade") or id.contains("landmark") or id.contains("sky") or id.contains("far"))

# --- Ground ---------------------------------------------------------------

func _ground(terrain: Array, land: Material, grown: bool) -> void:
    var first: Array = terrain[0]
    var last: Array = terrain[-1]
    _parts = [[first[0]-BEHIND, first[0], first[2], first[2]]]
    _parts.append_array(terrain)
    _parts.append([last[1], last[1]+BEYOND, last[3], last[3]])
    for i in range(_parts.size()):
        var part: Array = _parts[i]
        var enter := Terrain.joint(_parts, i)
        var leave := Terrain.joint(_parts, i+1)
        var floor_tool := _tool()
        # The courtyard's walkway has flagstones of its own.
        var wall_tool := _tool()
        var land_tool := _tool()
        var trim := _tool()
        var slab_tool := _tool()
        var rows := Terrain.rows(_parts, i)
        # The walkway darkens at the foot of a step and is worn bright on its edge.
        var path := []
        for z: float in Terrain.cuts(rows+[part[0]+NOSE if enter[0] == "step" and enter[1] > 0.0 else part[0],
            part[1]-0.3 if leave[0] == "step" else part[1], part[1]-1.1 if leave[0] == "step" and leave[1] > 0.0 else part[1]]):
            if enter[0] == "step" and enter[1] > 0.0 and z < part[0]+NOSE-0.001:
                continue
            var light := 1.0
            if leave[0] == "step" and z > part[1]-0.31:
                light = 0.62 if leave[1] > 0.0 else (1.1 if z > part[1]-0.01 else 1.0)
            path.append([z, Terrain.path_at(_parts, i, z), light])
        for k in range(path.size()-1):
            for strip in ACROSS:
                _flat(floor_tool, path[k], path[k+1], [strip[0],0.0,strip[2]], [strip[1],0.0,strip[3]])
        # The land beside the route runs through a step as a gentle slope.
        var ramp := _ramp(part, enter, leave)
        var shelf := []
        for z: float in Terrain.cuts(rows+[part[0]+ramp.x/3.0, part[0]+ramp.x*2.0/3.0, part[0]+ramp.x, part[1]-ramp.y/3.0, part[1]-ramp.y*2.0/3.0, part[1]-ramp.y]):
            shelf.append([z, _land_on(i, z), 1.0])
        for side: float in [-1.0, 1.0]:
            for r in range(shelf.size()-1):
                for k in range(LAND.size()-1):
                    _flat(land_tool, shelf[r], shelf[r+1], [LAND[k][0]*side,_lip+LAND[k][1],LAND[k][2]], [LAND[k+1][0]*side,_lip+LAND[k+1][1],LAND[k+1][2]], grown)
        var wall := []
        for z: float in Terrain.cuts(rows+[part[0]+(CHEEK if enter[0] == "step" and enter[1] < 0.0 else 0.0), part[1]-(CHEEK if leave[0] == "step" and leave[1] > 0.0 else 0.0)]):
            var over := 0.0
            if enter[0] == "step" and enter[1] < 0.0:
                over = -enter[1]*clampf(1.0-(z-part[0])/CHEEK, 0.0, 1.0)
            if leave[0] == "step" and leave[1] > 0.0:
                over = maxf(over, leave[1]*clampf(1.0-(part[1]-z)/CHEEK, 0.0, 1.0))
            wall.append([z, Terrain.path_at(_parts, i, z), over])
        for side: float in [-1.0, 1.0]:
            for k in range(wall.size()-1):
                _kerb(trim, wall_tool, wall[k], wall[k+1], side)
        if leave[0] == "gap":
            _bank(wall_tool, land_tool, part[1], part[3], 1.0, _parts[i+1][0]-part[1], grown)
            _ledge(slab_tool, wall_tool, part[1], part[3], 1.0)
            _corner_posts(wall_tool, part[1]-0.12, part[3], 0.75 if grown else 3.4, 0.42)
        elif leave[0] == "step" and leave[1] < 0.0:
            var z: float = part[1]
            var top: float = part[3]
            var bottom: float = top+leave[1]
            _quad(wall_tool, _corners([[Vector3(PATH,top,z),0.84], [Vector3(-PATH,top,z),0.84],
                [Vector3(-PATH,bottom,z),0.65], [Vector3(PATH,bottom,z),0.65]], 0, 1), Vector3.BACK)
        if enter[0] == "gap":
            _bank(wall_tool, land_tool, part[0], part[2], -1.0, part[0]-_parts[i-1][1], grown)
            _ledge(slab_tool, wall_tool, part[0], part[2], -1.0)
            _corner_posts(wall_tool, part[0]+0.12, part[2], 0.75 if grown else 3.4, 0.42)
        elif enter[0] == "step" and enter[1] > 0.0:
            _step(floor_tool, part[0], part[2], enter[1])
            _fold(_shades(part[0]), PATH, Vector3(0, part[2]-enter[1], part[0]-0.26), enter[1]*0.6, 0.15, 1.6)
            _corner_posts(wall_tool, part[0]-0.02, part[2], enter[1]+0.1, 0.12)
        var middle := Node3D.new()
        middle.name = "SceneGround%d" % i
        add_child(middle)
        _mesh(middle, floor_tool, paving(), "SceneStone")
        _mesh(middle, wall_tool, stone(), "SceneMasonry")
        if enter[0] == "gap" or leave[0] == "gap":
            _mesh(middle, slab_tool, paving(), "SceneLedge")
        _mesh(middle, land_tool, land, "LandscapeShelf")
        _mesh(middle, trim, cutout(own("caps")), "SceneKerb")

# Lengths of the slopes that carry the land up behind and down before a step.
static func _ramp(part: Array, enter: Array, leave: Array) -> Vector2:
    var up: bool = enter[0] == "step" and enter[1] > 0.0
    var down: bool = leave[0] == "step" and leave[1] < 0.0
    var most: float = minf(RAMP, (part[1]-part[0])*(0.48 if up and down else 0.95))
    return Vector2(most if up else 0.0, most if down else 0.0)

func _land_on(i: int, z: float) -> float:
    var part: Array = _parts[i]
    var enter := Terrain.joint(_parts, i)
    var leave := Terrain.joint(_parts, i+1)
    var ramp := _ramp(part, enter, leave)
    var height := Terrain.path_at(_parts, i, z)
    if ramp.x > 0.0:
        height -= enter[1]*(1.0-smoothstep(0.0, ramp.x, z-part[0]))
    if ramp.y > 0.0:
        height += leave[1]*(1.0-smoothstep(0.0, ramp.y, part[1]-z))
    return height

# Height of the land right beside the kerb.
func land_at(z: float) -> float:
    for i in range(_parts.size()):
        if z >= _parts[i][0] and z <= _parts[i][1]:
            return _land_on(i, z)+_lip
    return Course.height_at(_course, z)+_lip

# A strip along the route between two rows [z, height, light], from one
# [x, height over the row, light] to the other.
func _flat(tool: SurfaceTool, near: Array, far: Array, a: Array, b: Array, grown := false) -> void:
    var corners := []
    for pick in [[a,near],[a,far],[b,far],[b,near]]:
        var at: Array = pick[0]
        var z: float = pick[1][0]
        corners.append([Vector3(at[0], pick[1][1]+at[1], z), Vector2(-at[0],-z)/SOIL_SIZE if grown else tread(z, at[0]), at[2]*pick[1][2]])
    _quad(tool, corners, Vector3.UP)

# Where the picture of the walkway lies, `z` along the route and `x` across it.
static func tread(z: float, x: float) -> Vector2:
    return Vector2(z, x)/Court.PAVING

# The stones of the walkway bend up over a step: hollow foot, rounded edge.
func _step(tool: SurfaceTool, z: float, top: float, rise: float) -> void:
    var rows := [[z+NOSE,top,1.0], [z+0.02,top-0.03,1.12], [z-0.07,top-0.16,0.98], [z-0.11,top-rise+0.22,0.74], [z-0.3,top-rise+0.01,0.6]]
    var along := z+NOSE
    for k in range(rows.size()-1):
        var next: float = along-Vector2(rows[k][0]-rows[k+1][0], rows[k][1]-rows[k+1][1]).length()
        for strip in ACROSS:
            var corners := []
            for pick in [[0,0],[1,0],[1,1],[0,1]]:
                var row: Array = rows[k+pick[1]]
                corners.append([Vector3(strip[pick[0]], row[1], row[0]), tread(next if pick[1] else along, strip[pick[0]]), row[2]*strip[2+pick[0]]])
            _quad(tool, corners, Vector3.FORWARD)
        along = next

static func _quad(tool: SurfaceTool, corners: Array, normal: Vector3) -> void:
    tool.set_normal(normal)
    Pit._quad(tool, corners)

# The painted cap stones with their tufts stand along both sides of the route.
# Beside a step they climb ahead of it, on a cheek of the walkway's stone.
func _kerb(tool: SurfaceTool, stones: SurfaceTool, near: Array, far: Array, side: float) -> void:
    var tall: float = Paint.world["rise"]+Paint.world["cap"]
    # A whole little wall: both rows of its stones, as wide as painted.
    var low := 0.985
    var share: float = Paint.world["rise"]/(tall+Paint.CAP_TAIL)
    var height: float = _lip/(1.0-share)
    var span: float = Paint.world["span"]*height/(tall+Paint.CAP_TAIL)
    var corners := []
    var cheek := []
    for pick in [[near,1],[far,1],[far,0],[near,0]]:
        var row: Array = pick[0]
        corners.append([Vector3(PATH*side, row[1]+row[2]+height*pick[1], row[0]), Vector2(row[0]/span, 0.02 if pick[1] else low), 0.96])
        cheek.append([Vector3(PATH*side, row[1]+row[2]*pick[1], row[0]), Vector2(row[0]/_along, (PATH-row[2]*pick[1])/_down), 0.86 if pick[1] else 0.7])
    _quad(tool, corners, Vector3(-side,0,0))
    # Its worn top runs out into the grass; from above only this shows. The
    # tufts painted over the stone are left out of it.
    var rim: float = Paint.world["rise"]/(tall+Paint.CAP_TAIL)
    var top := []
    for pick in [[near,1],[far,1],[far,0],[near,0]]:
        var row: Array = pick[0]
        top.append([Vector3((PATH+KERB*pick[1])*side, row[1]+row[2]+_lip+(_rise(PATH+KERB)+0.012 if pick[1] else 0.02), row[0]),
            Vector2(row[0]/span, lerpf(rim, tall/(tall+Paint.CAP_TAIL), 0.3 if pick[1] else 0.5)), 0.92 if pick[1] else 1.06])
    _quad(tool, top, Vector3.UP)
    if near[2] > 0.01 or far[2] > 0.01:
        _quad(stones, cheek, Vector3(-side,0,0))

# How far the bank at `edge` reaches into its gap, `x` beside the middle of the
# route. `way` points into the gap. The ragged line is the same for the water.
static func _reach(edge: float, way: float, x: float, width: float) -> float:
    var wild := 0.72+0.5*fposmod(sin(edge*12.9898+way*4.1+x*78.233)*43758.5453, 1.0)
    return lerpf(BROW, minf(REACH, width*0.3)*wild, smoothstep(PATH, 6.0, absf(x)))

# One bank of a gap across the whole land: the walkway rounds off into a face of
# the soil under it, the land beside it falls away as a slope.
func _bank(stones: SurfaceTool, land: SurfaceTool, edge: float, top: float, way: float, width: float, grown: bool) -> void:
    var spans := ACROSS.duplicate()
    for side: float in [-1.0, 1.0]:
        for k in range(BANKS.size()-1):
            spans.append([BANKS[k]*side, BANKS[k+1]*side, 0.95, 0.95])
    for s in range(spans.size()):
        var span: Array = spans[s]
        var beside := s >= ACROSS.size()
        var earthen := beside or grown
        # Of the bank in front of the gap only the rounded edge shows from behind.
        var fall := FALL.slice(0, 4) if way > 0.0 else (FALL if beside else _ledge_fall())
        for r in range(fall.size()-1):
            var corners := []
            for pick in [[0,r],[1,r],[1,r+1],[0,r+1]]:
                var row: Array = fall[pick[1]]
                var x: float = span[pick[0]]
                if earthen and not beside and absf(x) == PATH:
                    x *= 1.02 # Under the land beside it: no crack between them.
                var out: float = row[0]*_reach(edge, way, x, width)
                var height: float = _lip+_rise(absf(x)) if beside else 0.0
                # Down to the bend the slope is as wide as it looks in the picture.
                var along: float = edge+way*(out+row[1]*0.8)
                corners.append([Vector3(x, top+height-row[1], edge+way*out),
                    Vector2(-x,-along)/SOIL_SIZE if grown else Vector2(along/_along, x/_down), row[2]*(0.95 if earthen else span[2+pick[0]]), 1.0-clampf(row[1]/4.0, 0.0, 1.0) if grown else 1.0])
            _quad(land if earthen else stones, corners, Vector3.UP if beside else Vector3(0,0,way))
    # Never see through the ground: the depth of the gap is dark.
    if way > 0.0:
        var deep := []
        for pick in [[-90.0,0.0],[90.0,0.0],[90.0,1.0],[-90.0,1.0]]:
            deep.append([Vector3(pick[0], top-DEPTH+0.4, edge+width*pick[1]), Vector2(pick[0]/_along, pick[1]), 0.08])
        _quad(stones, deep, Vector3.UP)

# The rows of a landing's stone face: right below its cap stones it lies in
# their shadow, so they stand out as a ledge instead of ending in a cut.
func _ledge_fall() -> Array:
    var edge := _brow_height()
    var rows := FALL.filter(func(row: Array) -> bool: return row[1] < edge-0.05 or row[1] > edge+0.5)
    for add in [[edge-0.06,0.7], [edge+0.04,0.46], [edge+0.2,0.62], [edge+0.45,0.88]]:
        var at := 0
        while FALL[at+1][1] < add[0]:
            at += 1
        rows.append([lerpf(FALL[at][0], FALL[at+1][0], inverse_lerp(FALL[at][1], FALL[at+1][1], add[0])), add[0], add[1]])
    rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
    return rows

static func _brow_height() -> float:
    return LEDGE.y

# The last flagstones of the walkway over a gap: broken ones, each as thick as it
# came and reaching out as far as it held, with stones of the bed in the soil below.
func _ledge(slabs: SurfaceTool, stones: SurfaceTool, z: float, top: float, way: float) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = int(z*100.0)+int(way)*7
    var cuts: Array = OWN_PAVING.get(Paint.stage, LOOSE)
    var x := -PATH
    while x < PATH-0.01:
        var cut: Rect2 = cuts[rng.randi() % cuts.size()]
        var wide: float = cut.size.y*Court.PAVING*rng.randf_range(0.85, 1.15)
        if PATH-x-wide < 0.35:
            wide = PATH-x
        var out := BROW+rng.randf_range(-0.08, 0.14)
        var thick := rng.randf_range(LEDGE.x, LEDGE.y)
        var turn := rng.randf_range(-0.05, 0.05) # One corner reaches further.
        var sag := rng.randf_range(0.0, 0.035)
        var light := rng.randf_range(0.9, 1.04)
        # Rows from the walkway over the rounded edge down to the foot.
        var rows := [[-0.34,0.012,1.0,0.0], [out-0.05,0.02-sag,1.06,0.72], [out,-0.035-sag,1.1,0.8]]
        if way < 0.0: # From behind only this bank shows its face.
            rows.append([out-0.07,-thick,0.42,1.0])
        for r in range(rows.size()-1):
            var corners := []
            for pick in [[0,r],[1,r],[1,r+1],[0,r+1]]:
                var row: Array = rows[pick[1]]
                # Narrower towards the edge and the foot: worn corners, dark joints.
                var slim: float = 0.015+0.03*row[3]*row[3]
                var at := lerpf(x+slim, x+wide-slim, pick[0])
                var far: float = row[0]+(turn*(pick[0]*2.0-1.0) if pick[1] > 0 else 0.0)
                corners.append([Vector3(at, top+row[1], z+way*far),
                    cut.position+cut.size*Vector2(0.06+0.88*(row[3] if way > 0.0 else 1.0-row[3]), 0.06+0.88*pick[0]), row[2]*light])
            _quad(slabs, corners, Vector3.UP if r < 2 else Vector3.FORWARD)
        x += wide
        if way > 0.0:
            continue
        # The side of a stone that stands out beside its neighbour.
        for end: float in [x-wide+0.045, x-0.045]:
            _quad(slabs, [[Vector3(end,top+0.01-sag,z), cut.get_center(), 0.5], [Vector3(end,top-0.02-sag,z+way*(out-0.03)), cut.get_center()+Vector2(0.03,0), 0.55],
                [Vector3(end,top-thick*0.9,z+way*(out-0.09)), cut.get_center()+Vector2(0.03,0.03), 0.25], [Vector3(end,top-thick*0.9,z), cut.get_center()+Vector2(0,0.03), 0.2]], Vector3.FORWARD)
    if way > 0.0:
        return
    for i in range(4):
        var down := LEDGE.y+pow(rng.randf(), 1.6)*1.7
        var size := rng.randf_range(0.09, 0.24)*lerpf(1.0, 0.7, down/2.0)
        _pebble(stones, Vector3(rng.randf_range(-PATH+0.2, PATH-0.2), top-down-size*0.5, z-BROW*lerpf(0.5, 0.9, down/2.0)), Vector3(size, size*0.8, size*0.6), rng, true)

# --- Standing pictures ----------------------------------------------------

# Queues a picture facing the 3D camera; `at` is the middle of its lower edge.
# `part` is the share of the picture's width that is shown.
func _stand(id: String, at: Vector3, size: Vector2, flip: bool, tint := Color.WHITE, part := Vector2(0,1), sway := 0.0) -> void:
    var key := [id, int(floor(at.z/CHUNK))]
    if not _bins.has(key):
        _bins[key] = _tool()
    var tool: SurfaceTool = _bins[key]
    var half := size.x*0.5*(-1.0 if flip else 1.0)
    for pick in [[1,1,0.0],[-1,1,1.0],[-1,0,1.0],[1,1,0.0],[-1,0,1.0],[1,0,0.0]]:
        tool.set_color(tint)
        tool.set_uv(Vector2(clampf(lerpf(part.x,part.y,pick[2]),0.004,0.996), 0.996 if pick[1] == 0 else 0.004))
        tool.set_uv2(Vector2(size.y if size.y > UPRIGHT and not _burning.has(id) else 0.0, sway)*pick[1])
        tool.add_vertex(at+_turned(size.x)*half*pick[0]+Vector3(0, size.y*pick[1], 0))

# Which way a picture of this width spreads. A wide one turns less, for its ends
# would reach over the way or into the row behind it.
static func _turned(width: float) -> Vector3:
    var angle := TURN*clampf(1.25-width*0.09, 0.35, 1.0)
    return Vector3(cos(angle), 0, sin(angle))

# Grass at the foot of a picture, so that its straight lower edge never shows.
func _foot(at: Vector3, wide: float, rng: RandomNumberGenerator) -> void:
    if _land.is_empty():
        return
    var kinds: Array = TUFTS[_land[0]]
    var along := _turned(wide)
    for i in range(maxi(1, roundi(wide/1.1))):
        var kind := rng.randi_range(0, 1)*2
        var x := wide*((i+0.5)/maxi(1, roundi(wide/1.1))-0.5)
        _stand("common/"+kinds[0], at+along*x+Vector3(0.02, -0.03, -0.07), Vector2(minf(wide, 1.1)*1.15, rng.randf_range(0.2,0.3)), rng.randf() < 0.5,
            _land[1]*(_land[2]*kinds[1]*rng.randf_range(0.7,0.9)), Vector2(kind+0.01,kind+0.99)*0.25, 0.015)

func _shades(z: float) -> SurfaceTool:
    var key := ["shade", int(floor(z/CHUNK))]
    if not _bins.has(key):
        _bins[key] = _tool()
    return _bins[key]

# The soft shade in the corner between the ground and a wall across the way:
# darkest in the fold, fading out over the ground and up the wall.
func _fold(tool: SurfaceTool, half: float, at: Vector3, up: float, lean: float, deep: float) -> void:
    for far: Vector3 in [Vector3(0, 0, -deep), Vector3(0, up, lean)]:
        for pick in [[-1,0],[1,0],[1,1],[-1,0],[1,1],[-1,1]]:
            tool.set_uv(Vector2(0.5, 0.5+0.5*pick[1]))
            tool.add_vertex(at+Vector3(half*pick[0], 0.07, 0)+far*pick[1])

# Queues the soft shade under a picture; all of them share one material.
func _shade(at: Vector3, wide: float, deep: float) -> void:
    var tool := _shades(at.z)
    for pick in [[-1,1],[1,1],[1,-1],[-1,1],[1,-1],[-1,-1]]:
        tool.set_uv(Vector2(pick[0]+1, pick[1]+1)*0.5)
        var along := _turned(wide)
        tool.add_vertex(at+along*wide*0.5*pick[0]+Vector3(-along.z, 0, along.x)*deep*0.5*pick[1]+Vector3(0, 0.07, 0))

func _flush() -> void:
    var soft := ShaderMaterial.new()
    soft.shader = preload("res://assets/materials/painted_shade.gdshader")
    for key: Array in _bins:
        var skin: Material = soft if key[0] == "shade" else (fire_look(key[0]) if key[0] in ["blaze", "halo", "spark"] else cutout(key[0]))
        var mesh := _mesh(self, _bins[key], skin, ("Light_%s_%d" if key[0] in ["blaze", "halo", "spark"] else "Scene_%s_%d") % [str(key[0]).trim_prefix("common/"), key[1]])
        mesh.visibility_range_end = (TUFT_SIGHT if str(key[0]).contains("tufts") else SIGHT)+CHUNK*0.5
        mesh.extra_cull_margin = 4.0 # The upright pictures lean out of their box.
    _bins.clear()

func _dressing(number: int, side: float, rng: RandomNumberGenerator, occupied: Array[Vector3]) -> void:
    var props: Dictionary = Yard.sizes() if number == 1 else Dressing.pictures()
    props.merge(TALL_ONES.get(number, {}))
    _burning = {"brazier": 0.95, "fire_bowl": 0.85} if number == 1 else Worlds.WORLDS[number]["flames"].merged(KETTLES)
    for item: Array in Yard.standing(_course, rng) if number == 1 else Dressing.standing(_course, props, rng):
        var size: Array = props[item[0]]
        var half: float = size[1]*0.5
        var at := Vector3(side*(PATH+0.35+half+(rng.randf_range(0.5,1.2)+(1.5 if side > 0.0 else 0.0) if size[2] == "tall" else rng.randf_range(0.0,0.4))),
            land_at(item[1])-0.05, item[1])
        if size[0] >= 1.4 and absf(at.x)-half < PATH+2.0:
            occupied.append(at)
        _stand(item[0], at, Vector2(size[1], size[0]), item[0] in (Yard.MIRRORED if number == 1 else Dressing.MIRRORED) and rng.randf() < 0.5)
        _shade(at, size[1]*1.35, 1.5)
        var beat := fposmod(at.z*0.37+at.x*0.11, 1.0)
        if Daylight.LAMPS.has(item[0]):
            _lamps.append([item[0], at, beat])
        if _burning.has(item[0]):
            _blaze(at+Vector3(0, size[0]-0.24, -0.03), _burning[item[0]]*BLAZE, beat)

# --- Light ----------------------------------------------------------------

# A fire: three tongues of the painted flame, its glow in the air and sparks.
# The queue of the pictures carries it, so a stretch of the way has them in one.
func _blaze(at: Vector3, height: float, beat: float) -> void:
    var chunk := int(floor(at.z/CHUNK))
    for id: String in ["blaze", "halo", "spark"]:
        if not _bins.has([id, chunk]):
            _bins[[id, chunk]] = _tool()
    for tongue: Array in [[0.0,0.0,1.0,0.0], [-0.2,-0.04,0.7,0.37], [0.21,-0.07,0.62,0.71]]:
        blaze(_bins[["blaze", chunk]], at+Vector3(tongue[0], 0, tongue[1])*height, height*tongue[2], beat+tongue[3])
    halo(_bins[["halo", chunk]], at+Vector3(0, height*0.42, 0.06), height*1.9)
    sparks(_bins[["spark", chunk]], at, Vector2(height, height*0.6), 5, beat)

static func blaze(tool: SurfaceTool, at: Vector3, height: float, beat: float) -> void:
    var half := height*128.0/179.0*0.5
    for pick in [[1,1],[-1,1],[-1,0],[1,1],[-1,0],[1,0]]:
        tool.set_color(Color(fposmod(beat, 1.0), 0, 0))
        tool.set_uv(Vector2((1-pick[0])*0.5, 1-pick[1]))
        tool.add_vertex(at+_turned(1.0)*half*pick[0]+Vector3(0, height*pick[1], 0))

static func halo(tool: SurfaceTool, at: Vector3, reach: float, shine := 0.5) -> void:
    for pick in [[1,1],[-1,1],[-1,-1],[1,1],[-1,-1],[1,-1]]:
        tool.set_color(Color(1.0, 0.42, 0.12)*shine)
        tool.set_uv(Vector2(pick[0]+1, pick[1]+1)*0.5)
        tool.add_vertex(at+(_turned(1.0)*pick[0]+Vector3(0, pick[1], 0))*reach)

static func sparks(tool: SurfaceTool, at: Vector3, size: Vector2, count: int, beat: float) -> void:
    for i in range(count):
        var luck := beat+i*0.618
        tool.set_color(Color(fposmod(luck, 1.0), fposmod(luck*3.7, 1.0), fposmod(luck*7.3, 1.0)))
        tool.set_uv2(size)
        for corner in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
            tool.set_uv(Vector2(corner[0], corner[1]))
            tool.add_vertex(at)

# What burns, glows and flies in a fire of the 3D view.
static func fire_look(id: String) -> ShaderMaterial:
    if not _fires.has(id):
        var mat := ShaderMaterial.new()
        mat.shader = {"blaze": preload("res://assets/materials/painted_flame.gdshader"), "halo": preload("res://assets/materials/painted_beam.gdshader"),
            "spark": preload("res://assets/materials/painted_spark.gdshader")}[id]
        mat.render_priority = {"blaze": 1, "halo": 0, "spark": 2}[id]
        if id == "blaze":
            mat.set_shader_parameter("paint", load(Pit.ART % "flame"))
            mat.set_shader_parameter("living", true)
            mat.set_shader_parameter("shine", 2.0)
        elif id == "halo":
            mat.set_shader_parameter("halo", true)
        _fires[id] = mat
    return _fires[id]

func _sheet(id: String, shader: Shader) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = shader
    mat.render_priority = 1
    if id != "":
        mat.set_shader_parameter("paint", Paint.texture(id))
    return mat

# Firelight on the walkway and on the land around every lamp. It follows the
# ground, bend by bend, and shows the picture of what it falls on.
func _pools(number: int) -> void:
    var tools := {}
    for lamp: Array in _lamps:
        var look: Array = Daylight.LAMPS[lamp[0]]
        var shine: Color = Daylight.BLUE if number == 8 and lamp[0] == "lampas" else look[0]
        var at: Vector3 = lamp[1]
        var reach: float = look[1]
        var side := signf(at.x)
        var colour: Color = shine*look[2]
        colour.a = lamp[2]
        for i in range(_parts.size()):
            var from: float = maxf(at.z-reach, _parts[i][0])
            var to: float = minf(at.z+reach, _parts[i][1])
            if to-from < 0.3:
                continue
            for on_land in [false, true]:
                var near := PATH if on_land else maxf(absf(at.x)-reach, -PATH)
                var far := minf(absf(at.x)+reach, LAND[1][0]) if on_land else PATH
                if far-near < 0.2:
                    continue
                var key := "%s_%d" % ["land" if on_land else "path", int(floor(at.z/CHUNK))]
                if not tools.has(key):
                    tools[key] = _tool()
                var tool: SurfaceTool = tools[key]
                var steps := 3
                for k in range(steps):
                    var corners := []
                    for pick in [[near,k],[near,k+1],[far,k+1],[far,k]]:
                        var z := lerpf(from, to, float(pick[1])/steps)
                        var x: float = pick[0]*side
                        var y := _land_on(i, z)+_lip+_rise(pick[0]) if on_land else Terrain.path_at(_parts, i, z)
                        corners.append([Vector3(x, y+0.05, z), Vector2(x-at.x, z-at.z)/reach, Vector2(-x,-z)/SOIL_SIZE if on_land and SOIL.has(number) else Vector2(z/_along, x/_down)])
                    for c in [0,1,2,0,2,3]:
                        tool.set_color(colour)
                        tool.set_uv(corners[c][1])
                        tool.set_uv2(corners[c][2])
                        tool.add_vertex(corners[c][0])
    var path := _sheet("wall", preload("res://assets/materials/painted_pool.gdshader"))
    var land := path
    if SOIL.has(number):
        land = path.duplicate()
        land.set_shader_parameter("paint", load("res://assets/backgrounds/side_common/ground_%s.webp" % SOIL[number][0]))
    for key: String in tools:
        _mesh(self, tools[key], land if key.begins_with("land") else path, "Light_"+key).visibility_range_end = 130.0

# Slanted sunbeams between the crowns beside the route.
func _beams(number: int, rng: RandomNumberGenerator) -> void:
    var strength: float = Daylight.day(number)["beams"]
    if strength <= 0.0:
        return
    var end: float = _course["terrain"][-1][1]
    var glow: Color = Daylight.day(number)["glow"]
    var beam := _sheet("", preload("res://assets/materials/painted_beam.gdshader"))
    _beam = beam
    var z := 6.0
    var side := 1.0
    while z < end+60.0:
        var tool := _tool()
        for k in range(3):
            var x := side*rng.randf_range(3.6, 9.5)
            var foot := land_at(z)
            var tall := rng.randf_range(8.0, 11.0)
            var half := rng.randf_range(0.6, 1.5)
            var colour := glow*strength*rng.randf_range(0.7, 1.2)
            colour.a = rng.randf()
            for pick in [[-1,1],[1,1],[1,0],[-1,1],[1,0],[-1,0]]:
                tool.set_color(colour)
                tool.set_uv(Vector2((pick[0]+1)*0.5, 1-pick[1]))
                tool.set_uv2(Vector2(tall*pick[1], 0)) # How far this corner leans with the sun.
                tool.add_vertex(Vector3(x+half*pick[0]*(0.75 if pick[1] else 1.15), foot+tall*pick[1], z))
            side = -side
            z += rng.randf_range(5.0, 11.0)
        var mesh := _mesh(self, tool, beam, "Light_beams")
        mesh.visibility_range_end = 120.0
        mesh.extra_cull_margin = 8.0

# Snow, sparks, petals or fireflies around the camera, a single mesh.
func _motes(number: int, rng: RandomNumberGenerator) -> void:
    var look: Array = Daylight.MOTES[Daylight.day(number)["motes"]]
    var mat := _sheet("", preload("res://assets/materials/painted_motes.gdshader"))
    for pair in [["tint",0],["flow",1],["size",2],["sway",3],["shine",4],["blink",5],["leaf",6]]:
        mat.set_shader_parameter(pair[0], look[pair[1]])
    mat.render_priority = 2
    var tool := _tool()
    for i in range(90):
        tool.set_color(Color(rng.randf(), rng.randf(), rng.randf()))
        for corner in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
            tool.set_uv(Vector2(corner[0], corner[1]))
            tool.add_vertex(Vector3.ZERO)
    var mesh := _mesh(self, tool, mat, "Light_motes")
    mesh.custom_aabb = AABB(Vector3(-2000,-500,-2000), Vector3(4000,1000,4000))

# Clumps of the world's own bushes, flowers or rubble cover the land between
# the kerb and the scenery, dense beside the route and looser further out.
func _growth(side: float, apart: float, rng: RandomNumberGenerator) -> void:
    var end: float = _course["terrain"][-1][1]
    for row: Array in GROWTH:
        var z := -10.0+rng.randf_range(0.0, row[2])
        while z < end+BEYOND*row[4]:
            var wide: float = rng.randf_range(row[1].x, row[1].y)
            var x: float = rng.randf_range(row[0].x, row[0].y)+wide*0.5
            x = minf(x, Court.WALL_X-0.9)
            if not _over_gap(z):
                var kind := rng.randi_range(0, 3)
                var at := Vector3(side*x, land_at(z)+_rise(x)-0.04*wide, z)
                _stand("undergrowth", at, Vector2(wide, wide*rng.randf_range(0.52,0.66)), rng.randf() < 0.5, Color.WHITE*rng.randf_range(0.86,1.06), Vector2(kind+0.01,kind+0.99)*0.25)
                if wide > 0.7:
                    _foot(at+Vector3(0,0.04*wide,0), wide*0.9, rng)
                if wide > 1.0:
                    _shade(at+Vector3(0,0.04*wide,-0.1), wide*1.2, 1.2)
            z += rng.randf_range(row[2], row[3])*apart

# Tufts of grass, dry stalks or frosted blades stand out of the painted land.
# The rows beside the route come first; the outer ones share what is left of
# the triangles, so that a long course costs no more on the screen than a short one.
func _tufts(land: Array, rng: RandomNumberGenerator) -> void:
    var end: float = _course["terrain"][-1][1]
    var kinds: Array = TUFTS[land[0]]
    var spent := _triangles()
    var left := maxi(0, int(maxf(TRIANGLES-spent, minf(MOST_TRIANGLES-spent, end*GROWN))*0.5))
    for row: Array in TUFT_ROWS:
        var step: float = (row[2]+row[3])*0.5
        var wanted: float = 2.0*(end+42.0)/step*kinds[2]
        # At most half of what is left, so that no row stays bare.
        var share := minf(1.0, left*(0.5 if row != TUFT_ROWS[-1] else 0.92)/wanted)
        if share < 0.01:
            break # Nothing left to spend; a step below zero would never arrive.
        for side: float in [-1.0, 1.0]:
            var z := -12.0+rng.randf_range(0.0, row[2])
            while z < end+30.0:
                var wide: float = rng.randf_range(row[1].x, row[1].y)*lerpf(1.35, 1.0, share)
                var x: float = rng.randf_range(row[0].x, row[0].y)+wide*0.25
                if rng.randf() < kinds[2] and not _over_gap(z):
                    # Mostly plain blades; every fifth tuft or so is in flower.
                    var kind := rng.randi_range(0, 1)*2+(1 if rng.randf() < 0.2 else 0)
                    var tint: Color = land[1]*(land[2]*kinds[1]*rng.randf_range(0.82,1.1))
                    _stand("common/"+kinds[0], Vector3(side*x, land_at(z)+_rise(x)-0.02, z), Vector2(wide, wide*rng.randf_range(0.7,1.0)),
                        rng.randf() < 0.5, tint, Vector2(kind+0.01,kind+0.99)*0.25, 0.035)
                    left -= 1
                z += rng.randf_range(row[2], row[3])/share
    # A few more grow in the corner at the foot of every step.
    for i in range(1, _parts.size()):
        var joint := Terrain.joint(_parts, i)
        if joint[0] == "step" and joint[1] > 0.0:
            for k in range(6):
                var kind := rng.randi_range(0, 1)*2
                var x := (PATH-0.15-pow(rng.randf(), 2.0)*2.4)*(1.0 if k % 2 else -1.0)
                _stand("common/"+kinds[0], Vector3(x, _parts[i][2]-joint[1]-0.01, _parts[i][0]-0.32), Vector2(0.55,0.3)*rng.randf_range(0.8,1.3), rng.randf() < 0.5,
                    land[1]*(land[2]*kinds[1]*0.85), Vector2(kind+0.01,kind+0.99)*0.25, 0.02)

# Years of wear on the walkway: slabs that have come loose lean on the kerb, and
# grass comes up between the stones. Its own dice, so that the rest stays put.
# `room`: triangles to spare; most of them belong to the grass, so a full scene wears less.
func _weather(land: Array, room: float) -> void:
    var worn := clampf(room*0.5/(float(_course["terrain"][-1][1])*WEAR), 0.1, 1.0)
    var rng := RandomNumberGenerator.new()
    rng.seed = _course["seed"]*7+31
    var kinds: Array = TUFTS[land[0]]
    var slabs := _tool()
    var stones: Array = OWN_PAVING.get(Paint.stage, LOOSE)
    for i in range(1, _parts.size()-1):
        var part: Array = _parts[i]
        var z: float = part[0]+0.9+rng.randf_range(0.0, 2.0)
        while z < part[1]-0.9:
            var side := 1.0 if rng.randf() < 0.5 else -1.0
            var top := Terrain.path_at(_parts, i, z)
            if rng.randf() < 0.4:
                var turn := rng.randf_range(-0.35, 0.35)
                _loose(slabs, Vector3(side*rng.randf_range(2.22,2.4), top, z), (Terrain.path_at(_parts, i, z+0.4)-top)/0.4, side, turn, stones[rng.randi() % stones.size()])
            for k in range(rng.randi_range(1, 3)):
                var kind := rng.randi_range(0, 1)*2
                var along := clampf(z+rng.randf_range(-0.8,0.8), part[0]+0.3, part[1]-0.3)
                var x := PATH-0.1-pow(rng.randf(), 2.2)*1.7
                var wide := rng.randf_range(0.45, 0.85)*lerpf(0.6, 1.0, (x-0.95)/1.7)
                if rng.randf() < maxf(kinds[2], 0.6):
                    _stand("common/"+kinds[0], Vector3((side if k else -side)*x, Terrain.path_at(_parts, i, along)-0.02, along), Vector2(wide, wide*rng.randf_range(0.4,0.6)),
                        rng.randf() < 0.5, land[1]*(land[2]*kinds[1]*rng.randf_range(0.75,0.95)), Vector2(kind+0.01,kind+0.99)*0.25, 0.02)
            z += rng.randf_range(1.1, 2.6)/worn
    _mesh(self, slabs, paving(), "SceneLoose")

# Growth hangs over the rim of the banks beside the walkway, so that the ground
# does not end in a cut.
func _rims(land: Array) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = _course["seed"]*3+11
    var kinds: Array = TUFTS[land[0]]
    for i in range(1, _parts.size()):
        if Terrain.joint(_parts, i)[0] != "gap":
            continue
        var width: float = _parts[i][0]-_parts[i-1][1]
        for bank: Array in [[_parts[i-1][1], _parts[i-1][3], 1.0], [_parts[i][0], _parts[i][2], -1.0]]:
            for side: float in [-1.0, 1.0]:
                var x := PATH+0.3
                while x < 4.9:
                    var wide := rng.randf_range(0.7, 1.15)*(1.0+(x-PATH)*0.06)
                    if rng.randf() < maxf(kinds[2], 0.6):
                        var kind := rng.randi_range(0, 1)*2+(1 if rng.randf() < 0.15 else 0)
                        var share := rng.randf_range(0.05, FALL[1][0]) # Not on the steep part below.
                        var column := 0 if x < BANKS[1] else 1
                        var reach := lerpf(_reach(bank[0], bank[2], side*BANKS[column], width), _reach(bank[0], bank[2], side*BANKS[column+1], width),
                            inverse_lerp(BANKS[column], BANKS[column+1], x))
                        _stand("common/"+kinds[0], Vector3(side*x, bank[1]+_lip+_rise(x)-share*0.4-0.03, bank[0]+bank[2]*share*reach),
                            Vector2(wide, wide*rng.randf_range(0.5,0.8)), rng.randf() < 0.5, land[1]*(land[2]*kinds[1]*rng.randf_range(0.78,1.0)), Vector2(kind+0.01,kind+0.99)*0.25, 0.03)
                    x += wide*rng.randf_range(0.8, 1.15)

# One flagstone out of its bed; `cut` is its place in the picture of the paving.
func _loose(tool: SurfaceTool, at: Vector3, slope: float, side: float, turn: float, cut: Rect2) -> void:
    var half := cut.size*Court.PAVING*0.5 # Along the way, across it.
    var lie := Basis(Vector3.UP, turn)
    var top := []
    var foot := []
    for pick in [[-1,-1],[1,-1],[1,1],[-1,1]]:
        var spot := lie*Vector3(half.y*pick[1], 0, half.x*pick[0])
        var lean: float = 0.045+0.03*pick[1]*side # The outer edge rests on the kerb.
        var uv := cut.position+cut.size*Vector2(pick[0]+1, pick[1]+1)*0.5
        var corner := at+spot+Vector3(0, slope*spot.z, 0)
        top.append([corner+Vector3(0, lean, 0), uv, 0.93])
        foot.append([corner+Vector3(spot.x, 0, spot.z)*0.03+Vector3(0, -0.02, 0), uv.lerp(cut.get_center(), 0.3), 0.3])
    _quad(tool, top, Vector3.UP)
    for k in range(4):
        var next := (k+1) % 4
        var edges := [top[k].duplicate(), top[next].duplicate(), foot[next], foot[k]]
        for e in range(2): # The broken side shows the middle of the stone.
            edges[e][1] = edges[e][1].lerp(cut.get_center(), 0.3)
            edges[e][2] = 0.72
        var out: Vector3 = (top[k][0]+top[next][0])*0.5-at
        if out.z > absf(out.x): # Nobody sees it from behind.
            continue
        _quad(tool, edges, Vector3(out.x, 0, out.z).normalized())

# Triangles of everything laid out so far, the queued pictures included.
func _triangles() -> int:
    var count := 0
    for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
        for i in range(mesh.mesh.get_surface_count()):
            count += mesh.mesh.surface_get_array_len(i)/3
    for tool: SurfaceTool in _bins.values():
        count += tool.commit_to_arrays()[Mesh.ARRAY_VERTEX].size()/3
    return count

# The painted places line the route like the wings of a stage, in the order
# in which the side view travels through them.
func _wings(id: String, side: float, inner: float, wide: float, step: Vector2, tint: Color, rng: RandomNumberGenerator) -> void:
    var places: int = Paint.world["places"]
    var end: float = _course["terrain"][-1][1]
    var z := -14.0+rng.randf_range(0.0, minf(step.x, 14.0)) # Never a bare start.
    while z < end+BEYOND*0.8:
        var place := clampi(int(z/end*places), 0, places-1)
        if Paint.world.has("mixed"): # One garden all along: its pictures alternate.
            var kinds := 3
            _last[id] = (_last.get(id, 0)+rng.randi_range(1, kinds-1)) % kinds
            place = _last[id]
        var picture := "%s_%s" % [id, "abcd"[place]]
        if id == "mid" and Paint.stage > 1:
            _last[id] = _last.get(id, 0)+1
            if _last[id] % 3 == 2:
                picture = "scene"
        # Through the material: it keeps the picture loaded between two pieces.
        var pixels: Vector2 = cutout(picture).get_shader_parameter("paint").get_size()
        var width: float = wide*rng.randf_range(0.85, 1.1)*Worlds.grow(Paint.stage, picture)
        var height := width*pixels.y/pixels.x
        if not _over_gap(z):
            var x := inner+width*0.5+rng.randf_range(0.0, 2.0)
            var ground := land_at(z)+_rise(inner+1.0)
            _stand(picture, Vector3(side*x, ground-(Worlds.sink(Paint.stage, picture)+0.02)*height, z), Vector2(width, height), rng.randf() < 0.5, tint)
            if id == "near":
                _shade(Vector3(side*x, ground, z-0.5), width*1.05, 5.0)
        z += rng.randf_range(step.x, step.y)

# The landmark the route leads to, a little behind the finish banner.
static func gateway(game: Node3D, number: int, end: float) -> Node3D:
    var gate := Node3D.new()
    gate.name = "FortressGateVisual"
    gate.position = Vector3(0, 0, end+GATE_BEHIND)
    game.add_child(gate)
    var card := face(Paint.card(gate, GATES[number][0], Vector3(0, -0.1, 0), GATES[number][1]))
    card.name = "PaintedGate"
    return gate

func _over_gap(z: float) -> bool:
    return _course["gaps"].any(func(gap: Vector2): return z > gap.x-0.6 and z < gap.y+0.6)

static func _rise(x: float) -> float:
    for k in range(LAND.size()-1):
        if x < LAND[k+1][0]:
            return lerpf(LAND[k][1], LAND[k+1][1], (x-LAND[k][0])/(LAND[k+1][0]-LAND[k][0]))
    return LAND[-1][1]

# Turns a side-view card towards the 3D camera and hands it to that view.
static func face(card: Node3D) -> Node3D:
    card.name = "Scene"+String(card.name).validate_node_name().trim_prefix("_").get_slice("_", 0)
    card.rotation.y = -PI*0.5
    (card as MeshInstance3D).layers = LAYER
    return card

# --- Terrace --------------------------------------------------------------

# The upper way (upper_way.gd) as a narrow arcade along the far edge: a deck on
# posts with arches between them, merlons on its outer side, solid stepping
# stones. `under` holds platforms the posts may stand on instead of the ground.
func _terrace(parts: Array, under := []) -> void:
    var stones := _tool()
    var caps := _tool()
    var near: float = Upper.TERRACE.x
    var far: float = Upper.TERRACE.y
    var post := far-0.24 # The middle of the posts.
    var height_at := func(z: float) -> float: return Course.height_at(_course, z)
    var compact: bool = _course["end"] >= DETAILED_TERRACE_LENGTH
    for part: Array in parts:
        var z0: float = part[0]
        var z1: float = part[1]
        var top: float = part[2]
        if part[3] == "step":
            var foot := Upper.step_foot(part, height_at)
            _slab(stones, near, far, z0, z1, top, foot, 1.18)
            var at := Vector3((far+near)*0.5, 0, (z0+z1)*0.5)
            if under.is_empty():
                _shade(Vector3(near, foot+0.1, at.z), 1.9, z1-z0+0.9)
                _sprout(Vector3(near-0.02, foot+0.1, at.z), z1-z0)
        else:
            _slab(stones, near, far, z0, z1, top, top-DECK, 1.18)
            var places := _posts(z0, z1, under)
            for z: float in places:
                var foot: float = Course.height_at(_course, z)-0.1
                for low: Array in under:
                    if z > low[0]-0.2 and z < low[1]+0.2 and low[2] < top-0.5:
                        foot = maxf(foot, low[2])
                var neck := top-DECK
                if compact:
                    _slab(stones, post-0.24, post+0.24, z-0.24, z+0.24, neck, foot, 0.92)
                elif neck-foot > 1.2:
                    _pillar(stones, Vector3(post,0,z), Vector2(0.24,0.24), [[neck,0.12,0.92], [neck-0.3,-0.04,0.7],
                        [foot+0.5,-0.02,0.86], [foot,0.12,0.74]], 0.09, false, true)
                else:
                    _pillar(stones, Vector3(post,0,z), Vector2(0.24,0.24), [[neck,0.04,0.7], [foot,0.06,0.6]], 0.09, false, true)
                if not compact:
                    # A corbel carries the deck out over the way.
                    var reach := minf(0.75, neck-foot-0.1)
                    _quad(stones, _corners([[Vector3(near+0.1,neck,z-0.1),1.0],[Vector3(post,neck,z-0.1),0.8],[Vector3(post,neck-reach,z-0.1),0.62],[Vector3(near+0.34,neck-0.16,z-0.1),0.85]], 0, 1), Vector3.FORWARD)
                    _quad(stones, _corners([[Vector3(near+0.34,neck-0.16,z-0.1),0.7],[Vector3(near+0.34,neck-0.16,z+0.1),0.7],[Vector3(post,neck-reach,z+0.1),0.5],[Vector3(post,neck-reach,z-0.1),0.5]], 2, 1), Vector3.LEFT)
                if under.is_empty():
                    _shade(Vector3(post-0.1, foot+0.1, z), 1.3, 1.2)
                    _sprout(Vector3(post-0.3, foot+0.1, z), 0.7)
            for i in range(places.size()-1):
                _arch(stones, post-0.17, far-0.05, places[i]+0.2, places[i+1]-0.2, top-DECK, minf(0.95, (places[i+1]-places[i])*0.26), 4 if compact else 6)
            var tall: float = 0.75 if part[3] == "tower" else 0.45
            var count := maxi(1, int((z1-z0)/(3.3 if compact else 1.65)))
            for i in range(count):
                _pillar(stones, Vector3(far-0.15, 0, z0+(z1-z0)*(i+0.5)/count), Vector2(0.15,0.32), [[top+tall,-0.04,1.15], [top,0.0,0.72]], 0.05, true, true)
        # The painted cap stones mark the edge the hero sees, round its corner.
        for run: Array in [[Vector3(near-0.02,0,z0), Vector3(near-0.02,0,z1), Vector3.LEFT, 1.0], [Vector3(near-0.02,0,z0-0.02), Vector3(far,0,z0-0.02), Vector3.FORWARD, 0.8]]:
            var corners := []
            for pick in [[0,1],[1,1],[1,0],[0,0]]:
                var at: Vector3 = run[pick[0]]
                at.y = top+0.05 if pick[1] else top-DECK-0.02
                corners.append([at, Vector2((at.z if run[2] == Vector3.LEFT else z0-at.x+near)/Paint.world["span"], 0.02 if pick[1] else 0.55), run[3]])
            _quad(caps, corners, run[2])
    _mesh(self, stones, stone(), "SceneTerrace")
    _mesh(self, caps, cutout(own("caps")), "SceneTerraceEdge")

# Where the deck from `z0` to `z1` has its posts: about every four metres, but
# never above a gap; they stand on both of its banks instead.
func _posts(z0: float, z1: float, under: Array) -> Array:
    var ends := [[z0+0.3, z1-0.3]]
    for gap: Vector2 in _course["gaps"]:
        if under.is_empty() and gap.x-POST_OFF < z1-0.3 and gap.y+POST_OFF > z0+0.3:
            var last: Array = ends.pop_back()
            if gap.x-POST_OFF > last[0]:
                ends.append([last[0], gap.x-POST_OFF])
            ends.append([gap.y+POST_OFF, last[1]])
    var out := []
    for span: Array in ends:
        if span[1] < span[0]-0.01:
            continue
        var count := maxi(1, roundi((span[1]-span[0])/4.0)) if span[1]-span[0] > 1.2 else 0
        for i in range(count+1):
            out.append(lerpf(span[0], span[1], float(i)/maxi(1, count)))
    return out

# The wall between two posts: straight above, hollowed to an arch below.
func _arch(tool: SurfaceTool, x0: float, x1: float, z0: float, z1: float, top: float, tall: float, steps: int) -> void:
    if z1-z0 < 0.6:
        return
    var low := func(k: int) -> Vector3:
        var t := absf(2.0*k/steps-1.0)
        return Vector3(x0, top-0.14-(tall-0.14)*(1.0-sqrt(maxf(0.0, 1.0-t*t))), lerpf(z0, z1, float(k)/steps))
    var way := z0 # Along the curve, so that its stones keep their length.
    for k in range(steps):
        var a: Vector3 = low.call(k)
        var b: Vector3 = low.call(k+1)
        _quad(tool, _corners([[Vector3(x0,top,a.z),0.62],[Vector3(x0,top,b.z),0.62],[b,0.95],[a,0.95]], 2, 1), Vector3.LEFT)
        var back := Vector3(x1-x0, 0, 0)
        var on := way+a.distance_to(b)
        _quad(tool, [[a,Vector2(way/_along,0),0.6], [b,Vector2(on/_along,0),0.6],
            [b+back,Vector2(on/_along,back.x/_down),0.42], [a+back,Vector2(way/_along,back.x/_down),0.42]], Vector3.DOWN)
        way = on

# Corners [place, light] with the wall picture laid along two axes of the world.
func _corners(points: Array, along: int, down: int) -> Array:
    return points.map(func(p: Array) -> Array: return [p[0], Vector2(p[0][along]/_along, (-1.0 if down == 1 else 1.0)*p[0][down]/_down), p[1]])

# A post or block with cut corners. `rows` run down: [height, how far it stands
# out over `half`, light]. Terrace posts close around the deck with a bevel
# towards the route. Kerb posts use the front part of a bevelled ring.
func _pillar(tool: SurfaceTool, at: Vector3, half: Vector2, rows: Array, cut: float, topped := false, plain := false) -> void:
    var ring := func(row: Array) -> Array:
        var x: float = half.x+row[1]
        var z: float = half.y+row[1]
        if plain:
            return [Vector3(x,row[0],-z), Vector3(-x+cut,row[0],-z), Vector3(-x,row[0],-z+cut), Vector3(-x,row[0],z), Vector3(x,row[0],z)]
        return [Vector3(x,row[0],-z+cut), Vector3(x-cut,row[0],-z), Vector3(-x+cut,row[0],-z), Vector3(-x,row[0],-z+cut), Vector3(-x,row[0],z-cut), Vector3(-x+cut,row[0],z)]
    var shades := [0.72, 0.95, 1.0, 0.68, 0.58] if plain else [0.55, 0.72, 0.95, 1.0]
    var bevel := Vector3(-1,0,-1).normalized()
    var normals := [Vector3.FORWARD, bevel, Vector3.LEFT, Vector3.BACK, Vector3.RIGHT] if plain else [Vector3(1,0,-1).normalized(), Vector3.FORWARD, bevel, Vector3.LEFT]
    var shift := fposmod(at.z*0.37, 1.0)
    for r in range(rows.size()-1):
        var over: Array = ring.call(rows[r])
        var low: Array = ring.call(rows[r+1])
        var round_way := 0.0
        var tilt: float = clampf((rows[r+1][1]-rows[r][1])/maxf(0.05, rows[r][0]-rows[r+1][0]), -0.8, 0.8)
        for k in range(normals.size()):
            var following := (k+1)%over.size()
            var next: float = round_way+over[k].distance_to(over[following])
            var corners := []
            for pick in [[over,k,0,false],[over,following,0,true],[low,following,1,true],[low,k,1,false]]:
                var row: Array = rows[r+pick[2]]
                corners.append([at+pick[0][pick[1]], Vector2(shift+(next if pick[3] else round_way)/_along, -row[0]/_down), row[2]*shades[k]])
            _quad(tool, corners, (normals[k]+Vector3(0,tilt,0)).normalized())
            round_way = next
    if topped:
        var rim: Array = ring.call(rows[0])
        for quad in ([[0,1,2,3],[0,3,4,4]] if plain else [[1,2,3,0],[0,3,4,5]]):
            _quad(tool, _corners(quad.map(func(k: int) -> Array: return [at+rim[k], rows[0][2]]), 2, 0), Vector3.UP)

# Growth at the foot of masonry hides where it enters the ground.
func _sprout(at: Vector3, wide: float) -> void:
    if _land.is_empty():
        return
    var kinds: Array = TUFTS[_land[0]]
    var chance := fposmod(sin(at.z*12.9898)*43758.5453, 1.0)
    var kind := int(chance*7.0) % 2*2
    var foot := at+Vector3(0,-0.04,-minf(wide,1.4)*0.5-0.02)
    foot.y = minf(foot.y, Course.height_at(_course, foot.z)-0.04) # A step may lie between.
    _stand("common/"+kinds[0], foot, Vector2(minf(wide,1.4)*1.1, 0.2+0.12*chance), chance < 0.5, _land[1]*(_land[2]*kinds[1]*0.85), Vector2(kind+0.01,kind+0.99)*0.25, 0.015)

# Stone posts where the kerb ends: at both banks of a gap, which they announce
# from afar, and lower ones beside a step.
func _corner_posts(tool: SurfaceTool, z: float, top: float, deep: float, tall: float) -> void:
    for side: float in [-1.0, 1.0]:
        var at := Vector3((PATH+0.1)*side, 0, z)
        var head := top+_lip+tall
        _pillar(tool, at, Vector2(0.24,0.24), [[head+0.1,-0.16,1.35], [head,0.06,1.3], [head-0.13,0.06,1.0], [head-0.17,-0.02,0.72], [top+0.1,0.0,1.0], [top-deep*0.4,0.03,0.72], [top-deep,0.05,0.16]], 0.07, true)

# A closed box that can be approached from both ends of the route.
func _slab(tool: SurfaceTool, x0: float, x1: float, z0: float, z1: float, top: float, bottom: float, light: float) -> void:
    if top <= bottom:
        return
    for face: Array in [
        [Vector3.UP, light, [[x0,top,z0],[x0,top,z1],[x1,top,z1],[x1,top,z0]]],
        [Vector3.DOWN, light*0.34, [[x0,bottom,z0],[x0,bottom,z1],[x1,bottom,z1],[x1,bottom,z0]]],
        [Vector3.LEFT, light*0.72, [[x0,top,z0],[x0,top,z1],[x0,bottom,z1],[x0,bottom,z0]]],
        [Vector3.RIGHT, light*0.68, [[x1,top,z1],[x1,top,z0],[x1,bottom,z0],[x1,bottom,z1]]],
        [Vector3.FORWARD, light*0.6, [[x0,top,z0],[x1,top,z0],[x1,bottom,z0],[x0,bottom,z0]]],
        [Vector3.BACK, light*0.62, [[x1,top,z1],[x0,top,z1],[x0,bottom,z1],[x1,bottom,z1]]]]:
        var corners := []
        for p: Array in face[2]:
            # Overhead the courses lie across the way: along it they would run out into lines.
            var uv := Vector2(p[0]/_along, p[2]/_down) if face[0].y < -0.5 else Vector2(p[2]/_along, p[0]/_down) if absf(face[0].y) > 0.5 else (Vector2(p[2]/_along, -p[1]/_down) if absf(face[0].x) > 0.5 else Vector2(p[0]/_along, -p[1]/_down))
            corners.append([Vector3(p[0], p[1], p[2]), uv, face[1]])
        _quad(tool, corners, face[0])

# --- Plain bodies ---------------------------------------------------------

# Skin of a jump block: closed sides and a slab along its front edge.
func block(parent: Node3D, width: float, height: float, depth: float) -> void:
    var tool := _tool()
    var half := width*0.5
    var span := _along
    var z := -depth*0.5
    var world_z := parent.position.z
    _quad(tool, [[Vector3(-half,height,z),Vector2((world_z+z)/span,-half/_down),1.18],[Vector3(-half,height,-z),Vector2((world_z-z)/span,-half/_down),1.18],
        [Vector3(half,height,-z),Vector2((world_z-z)/span,half/_down),1.18],[Vector3(half,height,z),Vector2((world_z+z)/span,half/_down),1.18]], Vector3.UP)
    # Its front darkens towards the ground and curves out into it.
    var rows := [[height,0.0,0.84], [minf(0.34,height*0.5),0.0,0.76], [0.15,0.04,0.64], [0.05,0.12,0.52], [-0.02,0.26,0.4]]
    var down := 0.0
    for k in range(rows.size()-1):
        var corners := []
        var next: float = down+Vector2(rows[k][0]-rows[k+1][0], rows[k][1]-rows[k+1][1]).length()
        for pick in [[-half,k],[half,k],[half,k+1],[-half,k+1]]:
            var row: Array = rows[pick[1]]
            corners.append([Vector3(pick[0],row[0],z-row[1]), Vector2(pick[0]/span,(down if pick[1] == k else next)/_down), row[2]])
        _quad(tool, corners, Vector3(0, float(k)*0.25, -1).normalized())
        var top: Array = rows[k]
        var foot: Array = rows[k+1]
        for side: float in [-1.0, 1.0]:
            var x := half*side
            var ends := [[Vector3(x,top[0],z-top[1]),top[2]], [Vector3(x,top[0],-z),top[2]],
                [Vector3(x,foot[0],-z),foot[2]], [Vector3(x,foot[0],z-foot[1]),foot[2]]]
            if side > 0.0:
                ends.reverse()
            _quad(tool, _corners(ends, 2, 1), Vector3(side,0,0))
        down = next
    _quad(tool, _corners([[Vector3(half,height,-z),0.84], [Vector3(-half,height,-z),0.84],
        [Vector3(-half,-0.02,-z),0.55], [Vector3(half,-0.02,-z),0.55]], 0, 1), Vector3.BACK)
    var rng := RandomNumberGenerator.new()
    rng.seed = int(world_z*10.0)+17
    _rubble(tool, Vector3(-half,0,z-0.16), Vector3(half,0,z-0.16), 1.0, rng)
    _contact(parent, half, z, height*0.5)
    _verge(parent, half, z-0.3, rng)
    _mesh(parent, tool, stone(), "SceneBlock")
    var slab: float = Paint.world["slab"]
    _strip(parent, own("slab"), Vector3(0, height+0.03-slab, z-0.03), width+0.1, slab, 3)

# Worn stones with round backs, fallen along the foot of masonry between two
# points: the straight line in which it would meet the ground breaks up.
func _rubble(tool: SurfaceTool, from: Vector3, to: Vector3, size: float, rng: RandomNumberGenerator) -> void:
    var long := from.distance_to(to)
    var at := rng.randf_range(0.1, 0.5)
    while at < long-0.1:
        # Mostly small ones, close together near the ends, a big one now and then.
        var wide: float = size*(rng.randf_range(0.2,0.32) if rng.randf() < 0.25 else rng.randf_range(0.08,0.17))
        _pebble(tool, from.lerp(to, at/long)+Vector3(0,0.02,rng.randf_range(-0.1,0.1)), Vector3(wide, wide*rng.randf_range(0.6,0.95), wide*0.8), rng)
        at += wide*rng.randf_range(1.6,2.4)+(rng.randf_range(0.2,0.8) if rng.randf() < 0.4 else 0.0)

# One round stone of 18 triangles; its shape turns with the dice.
# `set_in`: it sits in a wall that faces the start, so that nobody sees its back.
func _pebble(tool: SurfaceTool, at: Vector3, half: Vector3, rng: RandomNumberGenerator, set_in := false) -> void:
    var turn := PI if set_in else rng.randf()*TAU
    var shift := Vector2(rng.randf(), rng.randf())
    var rings := [[], []]
    for k in range(6):
        var way := turn+TAU*k/6.0
        var out := Vector3(cos(way)*half.x, 0, sin(way)*half.z)*rng.randf_range(0.85,1.15)
        rings[0].append(at+out)
        rings[1].append(at+out*0.72+Vector3(0,half.y*rng.randf_range(0.62,0.8),0))
    var top := at+Vector3(0,half.y,0)
    var put := func(p: Vector3, light: float) -> void:
        var from := p-at
        tool.set_normal(Vector3(from.x/half.x, from.y/half.y+0.15, from.z/half.z).normalized())
        tool.set_color(Color(light, light, light, 1.0))
        tool.set_uv(shift+Vector2((from.x+from.z*0.4)/_along, (from.z*0.5-from.y)/_down))
        tool.add_vertex(p)
    for k in range(3 if set_in else 6):
        var a: Vector3 = rings[0][k]
        var b: Vector3 = rings[0][(k+1) % 6]
        var c: Vector3 = rings[1][(k+1) % 6]
        var d: Vector3 = rings[1][k]
        for corner: Array in [[a,0.3],[b,0.3],[c,0.7],[a,0.3],[c,0.7],[d,0.7],[d,0.7],[c,0.7],[top,0.88]]:
            put.call(corner[0], corner[1])

func _contact(parent: Node3D, half: float, z: float, up: float) -> void:
    var tool := _tool()
    _fold(tool, half, Vector3(0, 0, z-0.12), up, 0.1, 1.9)
    var soft := ShaderMaterial.new()
    soft.shader = preload("res://assets/materials/painted_shade.gdshader")
    _mesh(parent, tool, soft, "SceneContact")

# Growth in that corner, denser towards the sides of the way where nobody walks.
func _verge(parent: Node3D, half: float, z: float, rng: RandomNumberGenerator) -> void:
    if _land.is_empty():
        return
    var kinds: Array = TUFTS[_land[0]]
    var tool := _tool()
    var light: float = _land[2]*kinds[1]
    for i in range(int(9*lerpf(0.5, 1.0, kinds[2]))):
        var x := half*(1.0-pow(rng.randf(), 1.7)*0.9)*(1.0 if i % 2 else -1.0)
        var wide := rng.randf_range(0.4, 0.8)
        var tall := wide*rng.randf_range(0.45, 0.7)
        var kind := rng.randi_range(0, 1)*2
        var tint: Color = _land[1]*light*rng.randf_range(0.75, 0.95)
        for pick in [[-1,0],[1,0],[1,1],[-1,0],[1,1],[-1,1]]:
            tool.set_normal(Vector3.FORWARD)
            tool.set_color(tint)
            tool.set_uv(Vector2((kind+(0.01 if pick[0] < 0 else 0.99))*0.25, 0.995-0.99*pick[1]))
            tool.add_vertex(Vector3(x+pick[0]*wide*0.5, pick[1]*tall-0.02, z-rng.randf()*0.02))
    _mesh(parent, tool, cutout("common/"+kinds[0]), "SceneVerge")

# A ferry: the painted bridge on its front edge, planks of the same wood on top.
func ferry(parent: Node3D, size: Vector3) -> void:
    var height: float = Paint.world["bridge"]
    var top := size.y*0.5+0.06
    _strip(parent, "bridge", Vector3(0, top-height, -size.z*0.5-0.02), size.x, height, 2)
    var tool := _tool()
    var rows := 5
    for i in range(rows):
        var z0 := -size.z*0.5+size.z*i/rows
        var corners := []
        for pick in [[-1,1],[1,1],[1,0],[-1,0]]:
            corners.append([Vector3(size.x*0.5*pick[0], top-0.03, z0+size.z/rows*pick[1]), Vector2(pick[0]+1.0, 0.22 if pick[1] else 0.62), 0.92+0.12*(i % 2)])
        _quad(tool, corners, Vector3.UP)
    _mesh(parent, tool, cutout("bridge"), "SceneDeck")

# `count` copies of a picture side by side across the route.
func _strip(parent: Node3D, id: String, at: Vector3, width: float, height: float, count: int) -> void:
    var tool := _tool()
    for i in range(count):
        var a := -width*0.5+width*i/count
        var b := a+width/count
        _quad(tool, [[at+Vector3(a,height,0),Vector2(0.996,0.004),1.0],[at+Vector3(b,height,0),Vector2(0.004,0.004),1.0],
            [at+Vector3(b,0,0),Vector2(0.004,0.996),1.0],[at+Vector3(a,0,0),Vector2(0.996,0.996),1.0]], Vector3.FORWARD)
    _mesh(parent, tool, cutout(id), "SceneStrip_"+id)

# How far from the edge of the walkway the bank dips into the liquid.
func _shore(edge: float, way: float, x: float, width: float, surface: float) -> float:
    var deep := Course.height_at(_course, edge-way*0.05)+(_lip+_rise(absf(x)) if absf(x) > PATH else 0.0)-surface
    for r in range(FALL.size()-1):
        if deep < FALL[r+1][1]:
            return _reach(edge, way, x, width)*lerpf(FALL[r][0], FALL[r+1][0], clampf((deep-FALL[r][1])/(FALL[r+1][1]-FALL[r][1]), 0.0, 1.0))
    return _reach(edge, way, x, width)

# The moat crosses the whole land as a river of the same painted liquid.
func liquid(parent: Node3D, span: float, surface: float) -> void:
    var tool := _tool()
    # Rows from bank to bank; UV2 tells the way to the nearest shore, where it
    # foams, and which way the shore lies.
    var columns := []
    for x: float in BANKS:
        columns.append(x)
        columns.push_front(-x)
    var near := parent.position.z-span*0.5
    var far := parent.position.z+span*0.5
    for k in range(columns.size()-1):
        for r in range(4):
            var spots := []
            for pick in [[0,r],[1,r],[1,r+1],[0,r+1]]:
                var x: float = columns[k+pick[0]]
                var from := _shore(near, 1.0, x, span, parent.position.y+surface)
                var to := span-_shore(far, -1.0, x, span, parent.position.y+surface)
                var wide := minf(1.6, (to-from)*0.4)
                var z: float = [from-0.4, from+wide, (from+to)*0.5, to-wide, to+0.4][pick[1]]
                spots.append([Vector3(x, surface, z-span*0.5), Vector2(x, z)/6.0, Vector2(minf(z-from, to-z), 0.0)])
            for c in [0,1,2,0,2,3]:
                tool.set_normal(Vector3.UP)
                tool.set_color(Color.WHITE)
                tool.set_uv(spots[c][1])
                tool.set_uv2(spots[c][2])
                tool.add_vertex(spots[c][0])
    var lava: bool = Paint.world.get("water", "") == "lava"
    if not _mats.has("moat"):
        var mat := ShaderMaterial.new()
        mat.shader = preload("res://assets/materials/painted_river.gdshader")
        mat.set_shader_parameter("paint", (Pit if Paint.stage == 1 else Paint).materials["moat"].get_shader_parameter("paint"))
        mat.set_shader_parameter("lava", lava)
        # The harbour is painted almost black; the open sea carries more blue.
        if Paint.stage == 11:
            mat.set_shader_parameter("tint", Vector3(1.0, 2.0, 2.9))
        Daylight.apply(mat, Paint.stage, _air)
        _mats["moat"] = mat
    _mesh(parent, tool, _mats["moat"], "SceneLiquid")
    if lava:
        # Its glow stands over the pool, as wide as the land.
        var heat := _sheet("", preload("res://assets/materials/painted_beam.gdshader"))
        heat.set_shader_parameter("heat", true)
        var glow := _tool()
        for pick in [[-1,1],[1,1],[1,0],[-1,1],[1,0],[-1,0]]:
            glow.set_color(Color(0.75,0.22,0.04))
            glow.set_uv(Vector2((pick[0]+1)*0.5, 1-pick[1]))
            glow.add_vertex(Vector3(14.0*pick[0], surface+4.2*pick[1], span*0.5-0.1))
        _mesh(parent, glow, heat, "Light_heat")

# --- Horizon --------------------------------------------------------------

func _backdrop() -> void:
    _horizon = Node3D.new()
    _horizon.name = "SceneHorizon"
    _horizon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    add_child(_horizon)
    _panorama("sky", SKY_AT, 1100.0, -150.0, 3, 0.03)
    if Paint.stage == 1:
        _panorama("castle", FAR_AT, 400.0, -34.0, 5, 0.0)
    else:
        _panorama("far", FAR_AT, 420.0, -26.0, 5, 0.0)
    _halo()
    if LANDMARKS.has(Paint.stage):
        _landmark(LANDMARKS[Paint.stage])

# The castle, the mill or the crypt at the end of the way. It stays as far as
# the hills do; the gate itself (gateway) is what the hero reaches.
func _landmark(look: Array) -> void:
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.disable_fog = true
    mat.albedo_texture = Paint.texture("latkep")
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.render_priority = -7
    var pixels := mat.albedo_texture.get_size()
    var size := Vector2(look[0], look[0]*pixels.y/pixels.x)
    var turn := Basis(Vector3.UP, look[2])
    var tool := _tool()
    for pick in [[0.5,1],[-0.5,1],[-0.5,0],[0.5,1],[-0.5,0],[0.5,0]]:
        tool.set_uv(Vector2(0.5-pick[0], 1-pick[1]))
        tool.add_vertex(turn*Vector3(size.x*pick[0], look[1]+size.y*pick[1], LANDMARK_AT))
    _mesh(_horizon, tool, mat, "Scene_landmark").extra_cull_margin = 200.0

# The glow of the sun over the horizon, between the sky and the far hills.
func _halo() -> void:
    var light := Daylight.day(Paint.stage)
    if light["halo"] <= 0.0:
        return
    var mat := _sheet("", preload("res://assets/materials/painted_beam.gdshader"))
    mat.set_shader_parameter("halo", true)
    mat.render_priority = -8
    var away := FAR_AT+12.0
    var tool := _tool()
    for pick in [[-1,1],[1,1],[1,-1],[-1,1],[1,-1],[-1,-1]]:
        tool.set_color(light["glow"]*light["halo"])
        tool.set_uv(Vector2(pick[0]+1, 1-pick[1])*0.5)
        tool.add_vertex(Vector3(230.0*pick[0], 95.0+190.0*pick[1], away))
    _sun = _mesh(_horizon, tool, mat, "Light_halo")
    _sun.extra_cull_margin = 200.0

func _panorama(id: String, away: float, width: float, low: float, count: int, trim: float) -> void:
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.disable_fog = true
    mat.albedo_texture = Paint.texture(id)
    mat.render_priority = -10 if id == "sky" else -9
    if id != "sky":
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var pixels := mat.albedo_texture.get_size()
    var height := width*pixels.y/pixels.x
    var tool := _tool()
    # Copies of the picture, each the mirror of its neighbour, bent around the
    # place of the camera, so that no turn of it finds an end.
    var bends := 6
    for i in range(count):
        for b in range(bends):
            for pick in [[0,1],[1,1],[1,0],[0,1],[1,0],[0,0]]:
                var along: float = (b+pick[0])/float(bends)
                var angle := VIEW_YAW+(i-count*0.5+along)*width/away
                tool.set_uv(Vector2(lerpf(trim, 1.0-trim, along if (i-count/2) % 2 else 1.0-along), 0.998-0.996*pick[1]))
                tool.add_vertex(Vector3(sin(angle)*away, low+height*pick[1], cos(angle)*away))
    var mesh := _mesh(_horizon, tool, mat, "Scene_"+("sky" if id == "sky" else "far"))
    mesh.extra_cull_margin = 200.0
    _skies.append(mat)

# Turns whatever shows where the sun is: its halo, the beams and the sky.
func _follow_sun() -> void:
    if Daylight.hour == _hour:
        return
    _hour = Daylight.hour
    var sun := Daylight.aim(Paint.stage)
    if _sun != null:
        _sun.rotation.y = atan(sun.x/sun.z*0.55)
        # Higher at noon than at both ends of the day.
        _sun.position.y = 70.0*(sun.y-0.6) if Daylight.sunny(Paint.stage) else 0.0
    if _beam != null:
        _beam.set_shader_parameter("lean", clampf(sun.x/sun.y*0.9, -0.6, 0.6))
    var tone := Daylight.tint(Paint.stage, "air")
    for mat in _skies:
        mat.albedo_color = Color(tone.x, tone.y, tone.z)

func _process(_delta: float) -> void:
    _follow_sun()
    var camera := get_viewport().get_camera_3d()
    if camera != null:
        _horizon.global_position = Vector3(camera.global_position.x*0.9, camera.global_position.y*0.8, camera.global_position.z)
