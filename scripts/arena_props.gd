extends RefCounted
# Solid props for the 3D view. Each material is one shared mesh surface.
const Art = preload("res://scripts/art.gd")
const GimmickArt = preload("res://scripts/gimmick_art.gd")

static var _chandelier: ArrayMesh
static var _lever_base: ArrayMesh
static var _lever_handle: ArrayMesh

static func chandelier(parent: Node3D, at: Vector3) -> Node3D:
    if _chandelier == null:
        var iron := Art.material(Color("#514135"), 0.62)
        var flame := Art.material(Color("#ffad42"))
        flame.emission_enabled = true
        flame.emission = flame.albedo_color
        var ring := TorusMesh.new()
        ring.inner_radius = 0.68
        ring.outer_radius = 0.83
        ring.rings = 20
        ring.ring_segments = 8
        var frame := _surface(iron)
        frame.append_from(ring, 0, Transform3D(Basis.IDENTITY, Vector3.UP*0.42))
        var wax := _surface(Art.material(Color("#f5dba2")))
        var fire := _surface(flame)
        var candle := _cylinder(0.055, 0.055, 0.19)
        var tip := _cylinder(0.012, 0.038, 0.10)
        var chain := _cylinder(0.022, 0.022, 1.0)
        for i in range(6):
            var angle := TAU*float(i)/6.0
            var at_ring := Vector3(cos(angle)*0.75, 0.5, sin(angle)*0.75)
            wax.append_from(candle, 0, Transform3D(Basis.IDENTITY, at_ring+Vector3.UP*0.09))
            fire.append_from(tip, 0, Transform3D(Basis.IDENTITY, at_ring+Vector3.UP*0.232))
            if i % 2 == 0:
                _rod(frame, chain, at_ring, Vector3.UP*1.52)
        _rod(frame, chain, Vector3.UP*1.48, Vector3.UP*2.35)
        _chandelier = frame.commit()
        wax.commit(_chandelier)
        fire.commit(_chandelier)
    return _place(parent, "Chandelier3D", _chandelier, at)

static func lever(parent: Node3D, at: Vector3, pulled: bool, flip := false) -> Node3D:
    if _lever_base == null:
        var iron := Art.material(Color("#50535c"), 0.56)
        var block := BoxMesh.new()
        block.size = Vector3(0.66, 0.15, 0.57)
        var foot := _surface(Art.material(Color("#726353")))
        foot.append_from(block, 0, Transform3D(Basis.IDENTITY, Vector3.UP*0.075))
        var head := _surface(iron)
        head.append_from(_cylinder(0.13, 0.18, 0.22), 0, Transform3D(Basis.IDENTITY, Vector3.UP*0.25))
        _lever_base = foot.commit()
        head.commit(_lever_base)
        var arm := _surface(iron)
        arm.append_from(_cylinder(0.036, 0.055, 0.61), 0, Transform3D(Basis.IDENTITY, Vector3.UP*0.305))
        var grip := _surface(Art.material(Color("#91352c"), 0.24))
        grip.append_from(_cylinder(0.09, 0.064, 0.13), 0, Transform3D(Basis.IDENTITY, Vector3.UP*0.64))
        _lever_handle = arm.commit()
        grip.commit(_lever_handle)
    var base := _place(parent, "Lever3D", _lever_base, at)
    var handle := _place(base, "Handle", _lever_handle, Vector3.UP*0.33)
    handle.rotation.x = 0.96 if pulled else -0.22
    if flip:
        base.rotation.y = PI
    return base

static func _surface(material: Material) -> SurfaceTool:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_material(material)
    return surface

static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
    var mesh := CylinderMesh.new()
    mesh.top_radius = top
    mesh.bottom_radius = bottom
    mesh.height = height
    mesh.radial_segments = 8
    return mesh

static func _rod(surface: SurfaceTool, mesh: Mesh, start: Vector3, end: Vector3) -> void:
    var direction := end-start
    var rotation := Basis(Quaternion(Vector3.UP, direction.normalized()))
    surface.append_from(mesh, 0, Transform3D(rotation*Basis.from_scale(Vector3(1,direction.length(),1)), (start+end)*0.5))

static func _place(parent: Node3D, label: String, mesh: ArrayMesh, at: Vector3) -> MeshInstance3D:
    var item := Art.piece(parent, mesh, at, null)
    item.name = label
    item.layers = GimmickArt.SCENE
    item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return item
