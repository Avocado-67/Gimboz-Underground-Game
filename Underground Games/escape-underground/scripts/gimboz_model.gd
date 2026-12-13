class_name GimbozModel
extends RefCounted

static var _material_cache: Dictionary = {}

static func _mat(color: Color, emission: float = 0.0, rough: float = 0.72) -> StandardMaterial3D:
    var key := "%s_%.2f_%.2f" % [color.to_html(), emission, rough]
    if _material_cache.has(key):
        return _material_cache[key]
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = rough
    mat.metallic = 0.0
    if emission > 0.0:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = emission
    mat.vertex_color_use_as_albedo = false
    _material_cache[key] = mat
    return mat

static func _metal(color: Color, emission: float = 0.0) -> StandardMaterial3D:
    var mat := _mat(color, emission, 0.25)
    mat.metallic = 0.72
    return mat

static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = mat
    mi.position = pos
    mi.scale = scl
    parent.add_child(mi)
    return mi

static func _sphere(parent: Node3D, color: Color, pos: Vector3, scl: Vector3, emission: float = 0.0) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    mesh.radial_segments = 24
    mesh.rings = 12
    return _add_mesh(parent, mesh, _mat(color, emission), pos, scl)

static func _box(parent: Node3D, color: Color, pos: Vector3, scl: Vector3, emission: float = 0.0, metal: bool = false) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE
    var mat: StandardMaterial3D = _metal(color, emission) if metal else _mat(color, emission)
    return _add_mesh(parent, mesh, mat, pos, scl)

static func _cylinder(parent: Node3D, color: Color, pos: Vector3, radius: float, height: float, scl: Vector3 = Vector3.ONE, emission: float = 0.0, metal: bool = false) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 20
    var mat: StandardMaterial3D = _metal(color, emission) if metal else _mat(color, emission)
    return _add_mesh(parent, mesh, mat, pos, scl)

static func _capsule(parent: Node3D, color: Color, pos: Vector3, radius: float, height: float, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    mesh.radial_segments = 16
    mesh.rings = 6
    return _add_mesh(parent, mesh, _mat(color), pos, scl)

static func _bone(parent: Node3D, color: Color, from: Vector3, to: Vector3, radius: float) -> void:
    var dir := to - from
    var length := dir.length()
    if length < 0.001:
        return
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = length
    mesh.radial_segments = 14
    mesh.rings = 5
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = _mat(color)
    mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), (from + to) * 0.5)
    parent.add_child(mi)

static func _torus(parent: Node3D, color: Color, pos: Vector3, inner: float, outer: float, rot: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
    var mesh := TorusMesh.new()
    mesh.inner_radius = inner
    mesh.outer_radius = outer
    mesh.rings = 20
    mesh.ring_segments = 10
    var mi := _add_mesh(parent, mesh, _mat(color, emission), pos)
    mi.rotation = rot
    return mi

static func build_character(config: Dictionary, is_guard: bool = false) -> Node3D:
    var root := Node3D.new()
    root.name = "GimbozBody"
    var body_color: Color = config.get("body", Color(0.3, 0.7, 0.35))
    var belly_color: Color = config.get("belly", Color(0.85, 0.92, 0.62))
    var accent: Color = config.get("accent", Color(0.9, 0.75, 0.2))
    var outfit: String = str(config.get("outfit", "none"))
    if is_guard:
        body_color = body_color.darkened(0.28).lerp(Color(0.12, 0.30, 0.18), 0.55)
        belly_color = belly_color.darkened(0.16)
        accent = Color(0.74, 0.64, 0.20)
        outfit = "warden"

    var body := _sphere(root, body_color, Vector3(0, 0.72, 0), Vector3(1.28, 1.30, 1.0))
    body.name = "Body"
    var belly := _sphere(root, belly_color, Vector3(0, 0.62, -0.46), Vector3(0.72, 0.74, 0.18))
    belly.name = "Belly"

    var eye_l := _sphere(root, Color(0.98, 0.97, 0.86), Vector3(-0.25, 1.06, -0.39), Vector3(0.31, 0.34, 0.26), 0.04)
    var eye_r := _sphere(root, Color(0.98, 0.97, 0.86), Vector3(0.25, 1.06, -0.39), Vector3(0.31, 0.34, 0.26), 0.04)
    eye_l.name = "EyeL"
    eye_r.name = "EyeR"
    _sphere(root, Color(0.035, 0.055, 0.035), Vector3(-0.24, 1.06, -0.595), Vector3(0.12, 0.16, 0.07))
    _sphere(root, Color(0.035, 0.055, 0.035), Vector3(0.24, 1.06, -0.595), Vector3(0.12, 0.16, 0.07))
    _sphere(root, Color(0.96, 0.97, 0.92), Vector3(-0.27, 1.10, -0.628), Vector3(0.035, 0.045, 0.02), 0.25)
    _sphere(root, Color(0.96, 0.97, 0.92), Vector3(0.21, 1.10, -0.628), Vector3(0.035, 0.045, 0.02), 0.25)

    var mouth := _sphere(root, Color(0.10, 0.16, 0.08), Vector3(0, 0.64, -0.61), Vector3(0.56, 0.13, 0.09))
    mouth.name = "Mouth"
    _sphere(root, Color(0.72, 0.36, 0.35), Vector3(0, 0.62, -0.665), Vector3(0.27, 0.055, 0.035))
    _sphere(root, Color(0.08, 0.12, 0.06), Vector3(-0.10, 0.82, -0.61), Vector3(0.045, 0.032, 0.025))
    _sphere(root, Color(0.08, 0.12, 0.06), Vector3(0.10, 0.82, -0.61), Vector3(0.045, 0.032, 0.025))
    _sphere(root, Color(0.58, 0.86, 0.42), Vector3(-0.34, 0.83, -0.57), Vector3(0.11, 0.055, 0.025), 0.02)
    _sphere(root, Color(0.58, 0.86, 0.42), Vector3(0.34, 0.83, -0.57), Vector3(0.11, 0.055, 0.025), 0.02)

    var arm_l_from := Vector3(-0.52, 0.77, -0.08)
    var arm_l_to := Vector3(-0.63, 0.47, -0.34)
    var arm_r_from := Vector3(0.52, 0.77, -0.08)
    var arm_r_to := Vector3(0.63, 0.47, -0.34)
    _bone(root, body_color.darkened(0.05), arm_l_from, arm_l_to, 0.105)
    _bone(root, body_color.darkened(0.05), arm_r_from, arm_r_to, 0.105)
    var hand_l := _sphere(root, body_color.lightened(0.06), arm_l_to + Vector3(-0.015, -0.06, -0.04), Vector3(0.18, 0.19, 0.16))
    var hand_r := _sphere(root, body_color.lightened(0.06), arm_r_to + Vector3(0.015, -0.06, -0.04), Vector3(0.18, 0.19, 0.16))
    hand_l.name = "HandL"
    hand_r.name = "HandR"
    for side in [-1.0, 1.0]:
        for finger in [-1.0, 0.0, 1.0]:
            _sphere(root, body_color.lightened(0.08), Vector3(side * 0.63 + finger * 0.045, 0.39, -0.39), Vector3(0.056, 0.09, 0.055))

    _capsule(root, body_color.darkened(0.12), Vector3(-0.27, 0.22, -0.06), 0.10, 0.34)
    _capsule(root, body_color.darkened(0.12), Vector3(0.27, 0.22, -0.06), 0.10, 0.34)
    _sphere(root, body_color.darkened(0.2), Vector3(-0.28, 0.075, -0.16), Vector3(0.23, 0.11, 0.32))
    _sphere(root, body_color.darkened(0.2), Vector3(0.28, 0.075, -0.16), Vector3(0.23, 0.11, 0.32))

    _apply_outfit(root, outfit, accent, body_color, belly_color)
    if is_guard:
        _add_guard_kit(root, body_color, accent)
    return root

static func _apply_outfit(root: Node3D, outfit: String, accent: Color, body_color: Color, _belly_color: Color) -> void:
    match outfit:
        "crown":
            _cylinder(root, accent, Vector3(0, 1.34, 0), 0.27, 0.07, Vector3.ONE, 0.18, true)
            for i in 5:
                var angle := TAU * float(i) / 5.0
                var p := Vector3(cos(angle) * 0.23, 1.43, sin(angle) * 0.18)
                var cone := _cylinder(root, accent, p, 0.0, 0.18, Vector3(0.12, 1, 0.12), 0.1, true)
                cone.mesh = CylinderMesh.new()
                cone.mesh.top_radius = 0.0
                cone.mesh.bottom_radius = 0.11
                cone.mesh.height = 0.22
        "tophat":
            _cylinder(root, Color(0.045, 0.055, 0.045), Vector3(0, 1.30, 0), 0.42, 0.055)
            _cylinder(root, Color(0.045, 0.055, 0.045), Vector3(0, 1.51, 0), 0.26, 0.45)
            _cylinder(root, accent, Vector3(0, 1.35, 0), 0.265, 0.055, Vector3.ONE, 0.1, true)
        "beanie":
            _sphere(root, accent.darkened(0.25), Vector3(0, 1.27, 0.02), Vector3(0.74, 0.42, 0.64))
            _cylinder(root, accent.darkened(0.4), Vector3(0, 1.16, 0.02), 0.37, 0.10)
            _sphere(root, accent.lightened(0.18), Vector3(0, 1.52, 0.02), Vector3(0.16, 0.16, 0.16), 0.08)
        "suit":
            _box(root, Color(0.055, 0.07, 0.055), Vector3(0, 0.61, -0.57), Vector3(0.54, 0.52, 0.08))
            _box(root, Color(0.82, 0.84, 0.76), Vector3(0, 0.84, -0.62), Vector3(0.20, 0.26, 0.035))
            _box(root, accent, Vector3(0, 0.68, -0.64), Vector3(0.075, 0.30, 0.03), 0.05, true)
        "chain":
            for i in 7:
                var angle := lerpf(-1.1, 1.1, float(i) / 6.0)
                _sphere(root, accent, Vector3(sin(angle) * 0.34, 0.50 - cos(angle) * 0.06, -0.57), Vector3(0.10, 0.10, 0.08), 0.15)
            _cylinder(root, accent, Vector3(0, 0.40, -0.60), 0.13, 0.035, Vector3(1.4, 1, 1), 0.18, true)
        "headphones":
            _torus(root, Color(0.05, 0.06, 0.055), Vector3(0, 1.17, 0.03), 0.35, 0.43, Vector3(PI * 0.5, 0, 0))
            _cylinder(root, accent, Vector3(-0.41, 1.06, -0.07), 0.12, 0.11, Vector3.ONE, 0.14, true).rotation = Vector3(0, 0, PI * 0.5)
            _cylinder(root, accent, Vector3(0.41, 1.06, -0.07), 0.12, 0.11, Vector3.ONE, 0.14, true).rotation = Vector3(0, 0, PI * 0.5)
        "visor":
            var visor := _box(root, Color(0.12, 0.35, 0.36), Vector3(0, 1.04, -0.59), Vector3(0.62, 0.17, 0.06), 0.65)
            visor.rotation.z = 0.03
            _box(root, Color(0.85, 1.0, 0.95), Vector3(0, 1.06, -0.625), Vector3(0.48, 0.035, 0.02), 0.9)
            _cylinder(root, accent, Vector3(0.42, 1.08, -0.35), 0.10, 0.1, Vector3.ONE, 0.2, true)
        "hood":
            _sphere(root, accent.darkened(0.5), Vector3(0, 0.99, 0.18), Vector3(1.13, 1.22, 0.72))
            _sphere(root, body_color, Vector3(0, 1.04, -0.16), Vector3(0.83, 0.83, 0.55))
            _box(root, accent, Vector3(0, 0.49, -0.61), Vector3(0.10, 0.42, 0.03), 0.05, true)
            _torus(root, accent, Vector3(0, 0.33, -0.60), 0.18, 0.24, Vector3(PI * 0.5, 0, 0), 0.1)
        "warden":
            _cylinder(root, Color(0.055, 0.095, 0.06), Vector3(0, 1.29, 0), 0.35, 0.14)
            _box(root, Color(0.05, 0.09, 0.055), Vector3(0, 1.35, -0.30), Vector3(0.42, 0.055, 0.33))
            _box(root, accent, Vector3(0, 1.35, -0.48), Vector3(0.16, 0.025, 0.025), 0.35, true)
            _box(root, Color(0.10, 0.14, 0.09), Vector3(0, 0.43, -0.57), Vector3(0.60, 0.11, 0.08))
            _cylinder(root, accent, Vector3(0, 0.43, -0.63), 0.075, 0.035, Vector3.ONE, 0.18, true)
        "bandana":
            _cylinder(root, accent.darkened(0.25), Vector3(0, 1.18, 0.01), 0.40, 0.16)
            _box(root, accent.darkened(0.35), Vector3(0.22, 1.13, 0.38), Vector3(0.16, 0.25, 0.035))
        "medal":
            _torus(root, accent, Vector3(0, 0.91, -0.61), 0.06, 0.09, Vector3(PI * 0.5, 0, 0), 0.18)
            _box(root, accent.darkened(0.15), Vector3(0, 0.61, -0.63), Vector3(0.60, 0.07, 0.04), 0.06, true)

static func _add_guard_kit(root: Node3D, _body_color: Color, accent: Color) -> void:
    var lantern := Node3D.new()
    lantern.name = "Lantern"
    lantern.position = Vector3(0.64, 0.32, -0.46)
    root.add_child(lantern)
    _cylinder(lantern, Color(0.12, 0.16, 0.11), Vector3(0, 0.0, 0), 0.12, 0.24)
    _cylinder(lantern, Color(0.30, 1.0, 0.45), Vector3(0, 0.0, 0), 0.075, 0.19, Vector3.ONE, 2.6)
    var glow := OmniLight3D.new()
    glow.light_color = Color(0.26, 1.0, 0.45)
    glow.light_energy = 1.4
    glow.omni_range = 5.2
    glow.shadow_enabled = false
    lantern.add_child(glow)
    _box(root, Color(0.14, 0.10, 0.06), Vector3(-0.63, 0.46, -0.39), Vector3(0.08, 0.58, 0.08))
    _box(root, accent, Vector3(-0.63, 0.18, -0.39), Vector3(0.10, 0.08, 0.10), 0.2, true)

static func build_viewmodel(config: Dictionary) -> Node3D:
    var root := Node3D.new()
    root.name = "FirstPersonGimboz"
    var body_color: Color = config.get("body", Color(0.3, 0.7, 0.35))
    var belly_color: Color = config.get("belly", Color(0.85, 0.92, 0.62))
    var accent: Color = config.get("accent", Color(0.9, 0.75, 0.2))

    var torso := _sphere(root, body_color, Vector3(0, -0.80, -0.98), Vector3(0.36, 0.20, 0.18))
    torso.name = "ViewBelly"
    _sphere(root, belly_color, Vector3(0, -0.82, -1.09), Vector3(0.22, 0.13, 0.05))
    _bone(root, body_color.darkened(0.04), Vector3(-0.46, -0.30, -0.52), Vector3(-0.64, -0.50, -0.84), 0.072)
    _bone(root, body_color.darkened(0.04), Vector3(0.46, -0.30, -0.52), Vector3(0.64, -0.50, -0.84), 0.072)
    _sphere(root, body_color.lightened(0.04), Vector3(-0.64, -0.54, -0.88), Vector3(0.14, 0.14, 0.11))
    _sphere(root, body_color.lightened(0.04), Vector3(0.64, -0.54, -0.88), Vector3(0.14, 0.14, 0.11))
    for side in [-1.0, 1.0]:
        for finger in [-1.0, 0.0, 1.0]:
            _sphere(root, body_color.lightened(0.06), Vector3(side * 0.64 + finger * 0.033, -0.60, -0.92), Vector3(0.038, 0.058, 0.038))
        _sphere(root, accent.darkened(0.18), Vector3(side * 0.605, -0.465, -0.80), Vector3(0.095, 0.042, 0.095))
    _make_unshaded(root)
    return root

static func _make_unshaded(root: Node3D) -> void:
    for child in root.get_children():
        if child is MeshInstance3D:
            var original = child.material_override
            if original is StandardMaterial3D:
                var mat := StandardMaterial3D.new()
                mat.albedo_color = original.albedo_color.darkened(0.40)
                mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
                mat.emission_enabled = true
                mat.emission = original.albedo_color
                mat.emission_energy_multiplier = 0.02
                mat.roughness = 1.0
                child.material_override = mat
