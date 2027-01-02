extends Node3D
# The clinker, six tapered jets and a single additive pass for sparks and glow.
# Everything moves on the GPU. Hidden wisps have no process callback.
static var _core: SphereMesh
static var _fire: ArrayMesh
static var _air: ArrayMesh
var _heat := Vector3(0, 0, 1)
var _drift := Vector2.ZERO
var _jets: MeshInstance3D

static func make() -> Node3D:
    if _core == null:
        _core = SphereMesh.new()
        _core.radius = 0.36
        _core.height = 0.72
        _core.radial_segments = 18
        _core.rings = 7
        _core.material = _paint(preload("res://assets/materials/wisp_core.gdshader"))
        _fire = _tongues()
        _air = _embers()
    var flame: Node3D = load("res://scripts/wisp_flame.gd").new()
    flame.name = "WispFlame"
    flame.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    flame._part("Core", _core)
    flame._jets = flame._part("Tongues", _fire)
    flame._part("Embers", _air)
    return flame

static func _paint(shader: Shader) -> ShaderMaterial:
    var paint := ShaderMaterial.new()
    paint.shader = shader
    return paint

func _part(label: String, mesh: Mesh) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh
    part.layers = 2
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Include the longest bent tip, flying sparks and the swollen core.
    part.custom_aabb = AABB(Vector3(-1, -0.9, -1), Vector3(2, 2.6, 2))
    add_child(part)
    return part

static func _tongues() -> ArrayMesh:
    var shape := SurfaceTool.new()
    shape.begin(Mesh.PRIMITIVE_TRIANGLES)
    shape.set_material(_paint(preload("res://assets/materials/wisp_fire.gdshader")))
    var heights: Array[float] = [0.83, 0.55, 0.69, 0.48, 0.63, 0.51]
    var widths: Array[float] = [0.16, 0.20, 0.155, 0.115, 0.065, 0.0]
    for jet in range(6):
        # One central plume and five around it. Keep the eyes clear (+Z).
        var angle := TAU*(jet-1)/5.0
        var root := Vector3(sin(angle), 0, -cos(angle))*(0.0 if jet == 0 else 0.205)
        var radius := 1.0 if jet == 0 else 0.69
        var first := jet*26
        for ring in range(6):
            var h := ring/5.0
            for side in range(1 if ring == 5 else 5):
                var a := TAU*side/5.0
                var spoke := Vector3(sin(a), 0, cos(a))
                shape.set_uv(Vector2(h, jet/6.0))
                shape.set_normal(spoke)
                shape.add_vertex(root + spoke*widths[ring]*radius + Vector3.UP*lerpf(0.13, heights[jet], h))
                if ring < 5:
                    var i := first+ring*5+side
                    var j := first+ring*5+(side+1)%5
                    shape.add_index(i)
                    shape.add_index(first+25 if ring == 4 else i+5)
                    shape.add_index(j)
                    if ring < 4:
                        shape.add_index(j)
                        shape.add_index(i+5)
                        shape.add_index(j+5)
    return shape.commit()

static func _embers() -> ArrayMesh:
    var shape := SurfaceTool.new()
    shape.begin(Mesh.PRIMITIVE_TRIANGLES)
    shape.set_material(_paint(preload("res://assets/materials/wisp_air.gdshader")))
    for i in range(9): # The first quad is the soft halo.
        for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
            shape.set_uv(corner)
            shape.set_uv2(Vector2(i, fmod(i*0.382, 1.0)))
            shape.add_vertex(Vector3.ZERO)
        for index: int in [0, 1, 2, 0, 2, 3]:
            shape.add_index(4*i+index)
    return shape.commit()

func look(glow: float, flash: float, fade: float) -> void:
    var heat := Vector3(glow, flash, fade)
    if heat != _heat:
        _heat = heat
        for part: MeshInstance3D in get_children():
            part.set_instance_shader_parameter("heat", heat)

func lean(velocity: Vector3) -> void:
    var local := global_basis.transposed()*velocity
    var drift := -Vector2(local.x, local.z).limit_length(2.0)*0.18
    if not drift.is_equal_approx(_drift):
        _drift = drift
        _jets.set_instance_shader_parameter("drift", drift)

func rest(asleep: bool) -> void:
    visible = not asleep
