class_name RelicItem
extends Node3D

var kind := "midas"
var display_name := "Midas Pendant"
var description := ""
var base_y := 0.0
var time := 0.0
var ring: MeshInstance3D
var light: OmniLight3D
var visual: Node3D

func setup(relic_kind: String) -> void:
    kind = relic_kind
    match kind:
        "midas":
            display_name = "Midas Pendant"
            description = "A green-gold pyramid on an ornate chain."
        "runestone":
            display_name = "Missionary Runestone"
            description = "An ancient tablet marked with a cross."
        "token":
            display_name = "Ape Church Token"
            description = "The Underground's golden seal."

func _ready() -> void:
    name = "Relic_" + kind
    base_y = position.y
    visual = Node3D.new()
    visual.name = "RelicVisual"
    add_child(visual)
    match kind:
        "midas":
            _build_midas()
        "runestone":
            _build_runestone()
        "token":
            _build_token()
        _:
            _build_midas()
    _build_glow()

func _process(delta: float) -> void:
    time += delta
    if visual:
        visual.rotation.y += delta * 0.85
        visual.position.y = sin(time * 1.7) * 0.075
    if ring:
        ring.rotation.y -= delta * 0.45
        ring.rotation.x = sin(time * 0.6) * 0.1

func _mat(color: Color, emission: float = 0.0, metal: float = 0.0, rough: float = 0.35) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.emission_enabled = emission > 0.0
    mat.emission = color
    mat.emission_energy_multiplier = emission
    mat.metallic = metal
    mat.roughness = rough
    return mat

func _mesh(mesh: Mesh, mat: Material, pos: Vector3, mesh_scale: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = mat
    mi.position = pos
    mi.scale = mesh_scale
    mi.rotation = rot
    visual.add_child(mi)
    return mi

func _build_midas() -> void:
    var gold := _mat(Color(0.93, 0.72, 0.18), 0.55, 0.9, 0.18)
    var green_gold := _mat(Color(0.48, 0.91, 0.28), 0.9, 0.68, 0.15)
    var pyramid := CylinderMesh.new()
    pyramid.top_radius = 0.0
    pyramid.bottom_radius = 0.40
    pyramid.height = 0.74
    pyramid.radial_segments = 4
    _mesh(pyramid, green_gold, Vector3(0, 0.08, 0), Vector3.ONE, Vector3(0, PI * 0.25, 0))
    var cap := SphereMesh.new()
    cap.radius = 0.10
    cap.height = 0.17
    _mesh(cap, gold, Vector3(0, 0.52, 0))
    var collar := TorusMesh.new()
    collar.inner_radius = 0.13
    collar.outer_radius = 0.20
    _mesh(collar, gold, Vector3(0, 0.38, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
    var handle := TorusMesh.new()
    handle.inner_radius = 0.15
    handle.outer_radius = 0.23
    _mesh(handle, gold, Vector3(0, 0.68, 0), Vector3(1.0, 1.2, 1.0), Vector3(PI * 0.5, 0, 0))
    for i in 7:
        var a := TAU * float(i) / 7.0
        var link := SphereMesh.new()
        link.radius = 0.045
        link.height = 0.08
        _mesh(link, gold, Vector3(cos(a) * 0.27, 0.20 + sin(a) * 0.27, 0), Vector3(1.25, 1.0, 1.0))
    var core := SphereMesh.new()
    core.radius = 0.12
    core.height = 0.24
    _mesh(core, green_gold, Vector3(0, 0.08, 0))

func _build_runestone() -> void:
    var stone := _mat(Color(0.25, 0.30, 0.23), 0.04, 0.0, 0.95)
    var rune := _mat(Color(0.27, 0.99, 0.38), 1.9, 0.0, 0.3)
    var slab := BoxMesh.new()
    slab.size = Vector3(0.74, 1.04, 0.20)
    _mesh(slab, stone, Vector3(0, 0.06, 0), Vector3.ONE)
    var chip1 := BoxMesh.new()
    chip1.size = Vector3(0.18, 0.20, 0.23)
    _mesh(chip1, stone, Vector3(-0.31, 0.50, 0), Vector3.ONE, Vector3(0.2, 0.1, 0.18))
    var cross_v := BoxMesh.new()
    cross_v.size = Vector3(0.06, 0.44, 0.035)
    _mesh(cross_v, rune, Vector3(0, 0.20, -0.115))
    var cross_h := BoxMesh.new()
    cross_h.size = Vector3(0.30, 0.06, 0.035)
    _mesh(cross_h, rune, Vector3(0, 0.28, -0.115))
    for row in 4:
        for col in 3:
            if row == 0 and col == 1:
                continue
            var bar := BoxMesh.new()
            bar.size = Vector3(0.07, 0.045, 0.03)
            _mesh(bar, rune, Vector3(-0.22 + col * 0.22, -0.12 - row * 0.12, -0.116))
    var rune_ring := TorusMesh.new()
    rune_ring.inner_radius = 0.25
    rune_ring.outer_radius = 0.29
    _mesh(rune_ring, rune, Vector3(0, 0.17, -0.105), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
    var base := CylinderMesh.new()
    base.top_radius = 0.44
    base.bottom_radius = 0.52
    base.height = 0.16
    _mesh(base, stone, Vector3(0, -0.54, 0))

func _build_token() -> void:
    var gold := _mat(Color(0.95, 0.72, 0.16), 0.55, 0.92, 0.16)
    var green := _mat(Color(0.20, 0.94, 0.36), 1.2, 0.3, 0.25)
    var coin := CylinderMesh.new()
    coin.top_radius = 0.58
    coin.bottom_radius = 0.58
    coin.height = 0.13
    coin.radial_segments = 48
    _mesh(coin, gold, Vector3(0, 0.02, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
    var inset := CylinderMesh.new()
    inset.top_radius = 0.44
    inset.bottom_radius = 0.44
    inset.height = 0.15
    inset.radial_segments = 48
    _mesh(inset, green, Vector3(0, 0.02, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
    var rim := TorusMesh.new()
    rim.inner_radius = 0.46
    rim.outer_radius = 0.57
    _mesh(rim, gold, Vector3(0, 0.02, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
    var church := BoxMesh.new()
    church.size = Vector3(0.20, 0.30, 0.035)
    _mesh(church, gold, Vector3(0, -0.01, -0.09))
    var roof := CylinderMesh.new()
    roof.top_radius = 0.0
    roof.bottom_radius = 0.19
    roof.height = 0.18
    roof.radial_segments = 4
    _mesh(roof, gold, Vector3(0, 0.22, -0.09), Vector3.ONE, Vector3(0, PI * 0.25, 0))
    var steeple := BoxMesh.new()
    steeple.size = Vector3(0.035, 0.20, 0.035)
    _mesh(steeple, gold, Vector3(0, 0.34, -0.09))
    var eye_l := SphereMesh.new()
    eye_l.radius = 0.035
    eye_l.height = 0.06
    _mesh(eye_l, gold, Vector3(-0.055, 0.02, -0.11))
    var eye_r := SphereMesh.new()
    eye_r.radius = 0.035
    eye_r.height = 0.06
    _mesh(eye_r, gold, Vector3(0.055, 0.02, -0.11))
    for i in 8:
        var a := TAU * float(i) / 8.0
        var dot := SphereMesh.new()
        dot.radius = 0.032
        dot.height = 0.05
        _mesh(dot, gold, Vector3(cos(a) * 0.50, sin(a) * 0.50, -0.08))

func _build_glow() -> void:
    var color := Color(0.34, 1.0, 0.44)
    if kind == "token" or kind == "midas":
        color = Color(0.72, 1.0, 0.34)
    light = OmniLight3D.new()
    light.name = "RelicGlow"
    light.light_color = color
    light.light_energy = 1.35
    light.omni_range = 4.4
    light.omni_attenuation = 1.35
    light.shadow_enabled = false
    light.position = Vector3(0, 0.25, 0)
    add_child(light)

    ring = MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.inner_radius = 0.50
    torus.outer_radius = 0.56
    torus.rings = 32
    torus.ring_segments = 8
    ring.mesh = torus
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.emission_enabled = true
    mat.emission = color
    mat.emission_energy_multiplier = 1.0
    ring.material_override = mat
    ring.position.y = -0.58
    add_child(ring)

    var beam := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.03
    cylinder.bottom_radius = 0.42
    cylinder.height = 1.7
    cylinder.radial_segments = 20
    beam.mesh = cylinder
    var beam_mat := StandardMaterial3D.new()
    beam_mat.albedo_color = Color(color.r, color.g, color.b, 0.042)
    beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    beam_mat.emission_enabled = true
    beam_mat.emission = color
    beam_mat.emission_energy_multiplier = 0.42
    beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    beam.material_override = beam_mat
    beam.position.y = 0.38
    add_child(beam)
