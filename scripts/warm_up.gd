extends Node3D
# Draws everything that would otherwise first appear in the middle of a fight
# (foes, their warning mark, shots, the sword's arc, dust, the glow of helpers)
# for a few frames at the start, as specks before the camera. The phone builds
# its drawing programs then, and not at the first blow, where it would stall.

const Figure = preload("res://scripts/figure.gd")
const BONELESS := ["foe_boar", "foe_crow", "foe_bat"]
const FoeCard = preload("res://scripts/foe_card.gd")
const PaintedFoe = preload("res://scripts/painted_foe.gd")
const WispFlame = preload("res://scripts/wisp_flame.gd")
const Art = preload("res://scripts/art.gd")
const Slash = preload("res://scripts/slash_arc.gd")
const Shot = preload("res://scripts/projectile.gd")
const Pickup = preload("res://scripts/pickup.gd")
const GimmickArt = preload("res://scripts/gimmick_art.gd")
const Secrets = preload("res://scripts/secrets.gd")
const FRAMES := 10
const SPECK := 0.01

var _left := FRAMES

# Once for each view of a stage: the two cameras draw with different programs.
static func run(game: Node3D) -> void:
    if game.warmed.has(game.side_view):
        return
    var camera := game.get_viewport().get_camera_3d()
    if camera == null:
        return
    game.warmed[game.side_view] = true
    var specks: Node3D = load("res://scripts/warm_up.gd").new()
    specks.name = "WarmUp"
    specks.position = Vector3(0, 0, -6)
    specks.scale = Vector3.ONE*SPECK
    camera.add_child(specks)
    specks._fill(game)

func _fill(game: Node3D) -> void:
    Art.cylinder(self, 0.18, 0.5, Vector3.ZERO, Art.material(Color("#ffb73d")), true)
    var shot := MeshInstance3D.new()
    shot.mesh = SphereMesh.new()
    shot.material_override = Shot.skin()
    add_child(shot)
    for mirrored: float in [1.0, -1.0]: # The cut across is a mirrored one.
        var arc := MeshInstance3D.new()
        arc.mesh = Slash._mesh()
        arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        arc.material_override = Slash.skin(false)
        arc.material_override.set_shader_parameter("sweep", 0.5)
        arc.scale.x = mirrored
        add_child(arc)
    var cloud := Slash.dust(self)
    cloud.position = Vector3.ZERO
    cloud.local_coords = true # Or the puffs ignore the scale of the specks.
    cloud.scale_amount_min = SPECK
    cloud.scale_amount_max = SPECK
    cloud.emitting = true
    for picture: Texture2D in [Pickup.GLOW, Pickup.ART["heal"]]:
        var card := Sprite3D.new()
        card.texture = picture
        card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        add_child(card)
    # The moving parts and the secrets, in whichever view the stage opens.
    for soft: bool in [true, false]:
        GimmickArt._node(self, "warm", QuadMesh.new(), GimmickArt.material("crumble", true, soft), 7)
    for painted: bool in [true, false]:
        var panel := MeshInstance3D.new()
        panel.mesh = QuadMesh.new()
        panel.material_override = Secrets.panel_skin(painted)
        add_child(panel)
    # The rig sets the new camera mask after it calls the game's view change.
    _rest_of(game, 5 if game.side_view else 3)
    # The painted foes, their shots and bursts share one shader and one mesh.
    var card := FoeCard.make("shots")
    card.top_level = false
    add_child(card)
    var kinds := []
    for foe in game.get_tree().get_nodes_in_group("enemies"):
        if foe.archetype not in kinds and foe.visual_root and not PaintedFoe.knows(foe.archetype):
            kinds.append(foe.archetype)
            add_child(foe.visual_root.duplicate(0))
    if game.side_view:
        return # The model meshes belong to the other view.
    # The modelled ones; of each build, one that is fading as well.
    var models := {}
    var has_wisp := false
    for foe in game.get_tree().get_nodes_in_group("enemies"):
        if foe.archetype == "wisp":
            has_wisp = true
        if foe.get("_kit") != null:
            models["captain_%02d" % foe.number if foe.archetype == "captain" else "foe_"+foe.archetype] = true
    if has_wisp:
        add_child(WispFlame.make())
    var faded := {}
    for id: String in models:
        for fade: float in [1.0, 0.9]:
            if fade < 1.0 and faded.has(id in BONELESS):
                continue
            var figure := Figure.make(id)
            figure.look(0.0, 0.0, fade)
            add_child(figure)
            if fade < 1.0:
                faded[id in BONELESS] = true

# One of each picture and surface that waits further down the road or has not
# shown yet (a spout of lava, a trap, the captain's gate), shrunk to a speck.
func _rest_of(game: Node3D, camera_mask: int) -> void:
    var seen := {}
    for part: GeometryInstance3D in game.find_children("*", "GeometryInstance3D", true, false):
        if part.layers & camera_mask == 0:
            continue
        var skin := part.material_override
        var surface: Resource = null
        if part is MeshInstance3D:
            surface = part.mesh
            if part.skin != null or not part.skeleton.is_empty() and part.get_node_or_null(part.skeleton) is Skeleton3D:
                continue # The foes, below.
        elif part is MultiMeshInstance3D:
            surface = part.multimesh.mesh if part.multimesh else null
        elif not part is Sprite3D:
            continue
        if surface == null and not part is Sprite3D:
            continue
        if skin == null and surface is PrimitiveMesh:
            skin = surface.material
        elif skin == null and surface is Mesh and surface.get_surface_count() > 0:
            skin = surface.surface_get_material(0)
        var key := [skin, surface.get_class() if surface else "", part.get_class(), part.layers]
        var box := part.get_aabb()
        var longest := box.get_longest_axis_size()
        if seen.has(key) or longest <= 0.0 or is_ancestor_of(part):
            continue
        seen[key] = true
        var speck: GeometryInstance3D = part.duplicate(0)
        for child in speck.get_children():
            speck.remove_child(child)
            child.free()
        speck.name = "Speck" # Nobody should find it as the real one.
        speck.visible = true
        speck.transform = Transform3D(Basis.from_scale(Vector3.ONE*2.0/longest), -box.get_center()*2.0/longest)
        add_child(speck)

func _process(_delta: float) -> void:
    _left -= 1
    if _left < 0:
        queue_free()
