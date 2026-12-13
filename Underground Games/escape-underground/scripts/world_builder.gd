class_name UndergroundWorld
extends Node3D

const TILE := 3.2
const WALL_H := 3.8
const GRID := 46

var open_cells: Dictionary = {}
var room_at: Dictionary = {}
var rooms: Array[Dictionary] = []
var room_cells: Dictionary = {}
var item_spawns: Array[Dictionary] = []
var guard_patrols: Array = []
var astar := AStarGrid2D.new()
var rng := RandomNumberGenerator.new()
var stone_mat: StandardMaterial3D
var floor_mat: StandardMaterial3D
var ceiling_mat: StandardMaterial3D
var metal_mat: StandardMaterial3D
var wood_mat: StandardMaterial3D
var felt_mat: StandardMaterial3D
var gold_mat: StandardMaterial3D
var green_glow_mat: StandardMaterial3D
var red_glow_mat: StandardMaterial3D

func build(seed_value: int = 1337) -> void:
    rng.seed = seed_value
    _create_materials()
    _carve_layout()
    _build_astar()
    _build_shell()
    _build_atmosphere()
    _decorate_rooms()
    _decorate_corridors()
    _build_guard_routes()
    _verify_connectivity()

func _verify_connectivity() -> void:
    var start := Vector2i(6, 7)
    var visited := {start: true}
    var queue: Array[Vector2i] = [start]
    var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
    while not queue.is_empty():
        var cell: Vector2i = queue.pop_front()
        for dir in dirs:
            var next: Vector2i = cell + dir
            if open_cells.has(next) and not visited.has(next):
                visited[next] = true
                queue.append(next)
    var unreachable := 0
    for cell in open_cells.keys():
        if not visited.has(cell):
            unreachable += 1
    var unreachable_rooms: Array[String] = []
    for room in rooms:
        var rect: Rect2i = room["rect"]
        var center := Vector2i(rect.position.x + int(rect.size.x * 0.5), rect.position.y + int(rect.size.y * 0.5))
        if not visited.has(center):
            unreachable_rooms.append(str(room["name"]))
    print("[Escape] Connectivity: %d/%d cells reachable, unreachable cells: %d, unreachable rooms: %s" % [visited.size(), open_cells.size(), unreachable, str(unreachable_rooms)])

func _create_materials() -> void:
    stone_mat = StandardMaterial3D.new()
    stone_mat.albedo_texture = _make_stone_texture(11, Color(0.25, 0.32, 0.25), Color(0.12, 0.16, 0.12), true)
    stone_mat.roughness = 0.96
    stone_mat.metallic = 0.02
    stone_mat.uv1_scale = Vector3(1.35, 1.35, 1.35)
    stone_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    stone_mat.texture_repeat = true

    floor_mat = StandardMaterial3D.new()
    floor_mat.albedo_texture = _make_floor_texture(23)
    floor_mat.roughness = 0.9
    floor_mat.uv1_scale = Vector3(18, 18, 1)
    floor_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    floor_mat.texture_repeat = true

    ceiling_mat = StandardMaterial3D.new()
    ceiling_mat.albedo_color = Color(0.035, 0.052, 0.038)
    ceiling_mat.roughness = 1.0

    metal_mat = StandardMaterial3D.new()
    metal_mat.albedo_color = Color(0.075, 0.09, 0.075)
    metal_mat.metallic = 0.78
    metal_mat.roughness = 0.34

    wood_mat = StandardMaterial3D.new()
    wood_mat.albedo_color = Color(0.20, 0.105, 0.045)
    wood_mat.roughness = 0.7

    felt_mat = StandardMaterial3D.new()
    felt_mat.albedo_color = Color(0.045, 0.20, 0.095)
    felt_mat.roughness = 1.0

    gold_mat = StandardMaterial3D.new()
    gold_mat.albedo_color = Color(0.92, 0.68, 0.16)
    gold_mat.metallic = 0.88
    gold_mat.roughness = 0.22
    gold_mat.emission_enabled = true
    gold_mat.emission = Color(0.20, 0.15, 0.02)
    gold_mat.emission_energy_multiplier = 0.5

    green_glow_mat = StandardMaterial3D.new()
    green_glow_mat.albedo_color = Color(0.17, 0.74, 0.29)
    green_glow_mat.emission_enabled = true
    green_glow_mat.emission = Color(0.16, 1.0, 0.30)
    green_glow_mat.emission_energy_multiplier = 0.78
    green_glow_mat.roughness = 0.3

    red_glow_mat = StandardMaterial3D.new()
    red_glow_mat.albedo_color = Color(0.92, 0.16, 0.12)
    red_glow_mat.emission_enabled = true
    red_glow_mat.emission = Color(1.0, 0.12, 0.08)
    red_glow_mat.emission_energy_multiplier = 2.0

func _make_stone_texture(seed_value: int, light: Color, dark: Color, bricks: bool) -> ImageTexture:
    var size := 256
    var img := Image.create(size, size, true, Image.FORMAT_RGB8)
    var noise := FastNoiseLite.new()
    noise.seed = seed_value
    noise.frequency = 0.028
    var fine := FastNoiseLite.new()
    fine.seed = seed_value + 33
    fine.frequency = 0.19
    for y in size:
        for x in size:
            var mortar := false
            if bricks:
                var row := int(y / 30.0)
                var offset := 30 if row % 2 == 1 else 0
                mortar = (y % 30) < 3 or ((x + offset) % 62) < 3
            var n := (noise.get_noise_2d(x, y) + 1.0) * 0.5
            var f := (fine.get_noise_2d(x, y) + 1.0) * 0.5
            var c := dark.lerp(light, clampf(n * 0.72 + f * 0.28, 0.0, 1.0))
            if mortar:
                c = c.darkened(0.48)
            elif (x * 7 + y * 13) % 179 == 0:
                c = c.lightened(0.12)
            img.set_pixel(x, y, c)
    return ImageTexture.create_from_image(img)

func _make_floor_texture(seed_value: int) -> ImageTexture:
    var size := 256
    var img := Image.create(size, size, true, Image.FORMAT_RGB8)
    var noise := FastNoiseLite.new()
    noise.seed = seed_value
    noise.frequency = 0.05
    for y in size:
        for x in size:
            var tile_x := int(x / 64.0)
            var tile_y := int(y / 64.0)
            var checker := (tile_x + tile_y) % 2
            var grout := (x % 64) < 3 or (y % 64) < 3
            var base := Color(0.12, 0.15, 0.11) if checker == 0 else Color(0.10, 0.13, 0.095)
            var n := (noise.get_noise_2d(x, y) + 1.0) * 0.5
            base = base.lerp(Color(0.19, 0.24, 0.17), n * 0.35)
            if grout:
                base = base.darkened(0.55)
            img.set_pixel(x, y, base)
    return ImageTexture.create_from_image(img)

func _carve_layout() -> void:
    _room("NARTHEX", Rect2i(3, 3, 7, 6), "The way out is sealed.")
    _room("POKER PIT", Rect2i(14, 3, 11, 10), "No one leaves a winner.")
    _room("ONE-ARMED CHOIR", Rect2i(29, 2, 12, 11), "The machines sing all night.")
    _room("RELIQUARY STORAGE", Rect2i(3, 13, 10, 9), "Dust, crates, and holy junk.")
    _room("UNDERGROUND CROSSING", Rect2i(15, 14, 8, 7), "All tunnels meet beneath the church.")
    _room("APE CHAPEL", Rect2i(18, 23, 15, 12), "Kneel. Or keep moving.")
    _room("VELVET LOUNGE", Rect2i(3, 28, 11, 11), "Velvet walls. Bad intentions.")
    _room("MIDAS VAULT", Rect2i(31, 38, 11, 8), "The high rollers never surfaced.")

    _corridor_h(10, 6, 13, 2)
    _corridor_h(25, 6, 28, 2)
    _corridor_v(6, 9, 12, 2)
    _corridor_h(13, 17, 14, 2)
    _corridor_v(6, 22, 27, 2)
    _corridor_v(19, 13, 13, 2)
    _corridor_v(19, 21, 22, 2)
    _corridor_v(34, 13, 25, 2)
    _corridor_h(33, 24, 33, 2)
    _corridor_v(18, 21, 27, 2)
    _corridor_h(14, 28, 19, 2)
    _corridor_v(8, 39, 40, 2)
    _corridor_h(8, 40, 30, 2)
    _corridor_v(36, 35, 37, 2)
    _corridor_h(32, 35, 35, 2)

func _room(room_name: String, rect: Rect2i, subtitle: String) -> void:
    var cells: Array[Vector2i] = []
    for y in range(rect.position.y, rect.position.y + rect.size.y):
        for x in range(rect.position.x, rect.position.x + rect.size.x):
            var cell := Vector2i(x, y)
            open_cells[cell] = true
            room_at[cell] = room_name
            cells.append(cell)
    var accent := Color(0.24, 0.92, 0.40)
    if room_name.contains("POKER"):
        accent = Color(0.30, 0.90, 0.42)
    elif room_name.contains("CHOIR"):
        accent = Color(0.22, 0.96, 0.54)
    elif room_name.contains("CHAPEL"):
        accent = Color(0.88, 0.80, 0.25)
    elif room_name.contains("LOUNGE"):
        accent = Color(0.88, 0.28, 0.34)
    elif room_name.contains("VAULT"):
        accent = Color(0.95, 0.70, 0.16)
    rooms.append({"name": room_name, "rect": rect, "subtitle": subtitle, "accent": accent})
    room_cells[room_name] = cells

func _corridor_h(x_start: int, z_start: int, x_end: int, width: int) -> void:
    for x in range(x_start, x_end + 1):
        for z in range(z_start, z_start + width):
            var cell := Vector2i(x, z)
            open_cells[cell] = true
            room_at[cell] = "CORRIDOR"

func _corridor_v(x_start: int, z_start: int, z_end: int, width: int) -> void:
    for z in range(z_start, z_end + 1):
        for x in range(x_start, x_start + width):
            var cell := Vector2i(x, z)
            open_cells[cell] = true
            room_at[cell] = "CORRIDOR"

func _build_astar() -> void:
    astar.region = Rect2i(0, 0, GRID, GRID)
    astar.cell_size = Vector2(TILE, TILE)
    astar.offset = Vector2(TILE * 0.5, TILE * 0.5)
    astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
    astar.update()
    for z in GRID:
        for x in GRID:
            var cell := Vector2i(x, z)
            astar.set_point_solid(cell, not open_cells.has(cell))

func _build_shell() -> void:
    var floor_mesh := PlaneMesh.new()
    floor_mesh.size = Vector2(GRID * TILE, GRID * TILE)
    var floor_mi := MeshInstance3D.new()
    floor_mi.mesh = floor_mesh
    floor_mi.material_override = floor_mat
    floor_mi.position = Vector3(GRID * TILE * 0.5, 0.0, GRID * TILE * 0.5)
    add_child(floor_mi)
    var floor_body := StaticBody3D.new()
    var floor_shape := CollisionShape3D.new()
    var floor_box := BoxShape3D.new()
    floor_box.size = Vector3(GRID * TILE, 0.5, GRID * TILE)
    floor_shape.shape = floor_box
    floor_body.position = Vector3(GRID * TILE * 0.5, -0.25, GRID * TILE * 0.5)
    floor_body.add_child(floor_shape)
    add_child(floor_body)

    var ceiling_mesh := PlaneMesh.new()
    ceiling_mesh.size = Vector2(GRID * TILE, GRID * TILE)
    var ceiling_mi := MeshInstance3D.new()
    ceiling_mi.mesh = ceiling_mesh
    ceiling_mi.material_override = ceiling_mat
    ceiling_mi.position = Vector3(GRID * TILE * 0.5, WALL_H, GRID * TILE * 0.5)
    ceiling_mi.rotation.x = PI
    add_child(ceiling_mi)

    for z in GRID:
        for x in GRID:
            var cell := Vector2i(x, z)
            if open_cells.has(cell):
                continue
            if not _touches_open(cell):
                continue
            var pos := cell_to_world(cell, WALL_H * 0.5)
            var wall := MeshInstance3D.new()
            var wall_mesh := BoxMesh.new()
            wall_mesh.size = Vector3(TILE, WALL_H, TILE)
            wall.mesh = wall_mesh
            wall.material_override = stone_mat
            wall.position = pos
            var jitter := rng.randf_range(-0.025, 0.025)
            wall.scale = Vector3(1.0 + jitter, 1.0, 1.0 - jitter)
            add_child(wall)
            var body := StaticBody3D.new()
            body.position = pos
            var shape := CollisionShape3D.new()
            var box := BoxShape3D.new()
            box.size = Vector3(TILE, WALL_H, TILE)
            shape.shape = box
            body.add_child(shape)
            add_child(body)

    _add_wall_trim()

func _touches_open(cell: Vector2i) -> bool:
    for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
        if open_cells.has(cell + offset):
            return true
    return false

func _add_wall_trim() -> void:
    for z in range(0, GRID, 4):
        for x in range(0, GRID, 4):
            var cell := Vector2i(x, z)
            if not open_cells.has(cell):
                continue
            for direction in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
                var wall_cell: Vector2i = cell + direction
                if open_cells.has(wall_cell):
                    continue
                var pos := cell_to_world(wall_cell, WALL_H * 0.52)
                var strip := MeshInstance3D.new()
                var mesh := BoxMesh.new()
                mesh.size = Vector3(TILE * 0.98, 0.075, TILE * 0.98) if abs(direction.x) > 0 else Vector3(TILE * 0.98, 0.075, TILE * 0.98)
                strip.mesh = mesh
                strip.material_override = green_glow_mat
                strip.position = pos
                add_child(strip)

func _build_atmosphere() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.007, 0.012, 0.008)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.17, 0.40, 0.22)
    env.ambient_light_energy = 0.62
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.15
    env.fog_enabled = true
    env.fog_light_color = Color(0.035, 0.13, 0.065)
    env.fog_light_energy = 0.7
    env.fog_density = 0.022
    env.fog_height = 0.0
    env.fog_height_density = 0.05
    env.glow_enabled = true
    env.glow_intensity = 0.85
    env.glow_strength = 1.1
    env.glow_bloom = 0.18
    env.glow_hdr_threshold = 0.85
    world_env.environment = env
    add_child(world_env)

func _decorate_rooms() -> void:
    for room in rooms:
        var rect: Rect2i = room["rect"]
        var center := cell_to_world(Vector2i(rect.position.x + int(rect.size.x * 0.5), rect.position.y + int(rect.size.y * 0.5)))
        var accent: Color = room["accent"]
        _add_room_rug(rect, accent)
        _add_lamp(center + Vector3(0, WALL_H - 0.65, 0), accent.lerp(Color(0.3, 1.0, 0.45), 0.45), 1.15, 11.0)
        var room_sign := Label3D.new()
        room_sign.text = str(room["name"])
        room_sign.position = center + Vector3(0, 2.85, 0)
        room_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        room_sign.font_size = 27
        room_sign.pixel_size = 0.008
        room_sign.modulate = accent.lightened(0.2)
        room_sign.outline_size = 8
        room_sign.outline_modulate = Color(0.0, 0.04, 0.01, 0.9)
        room_sign.no_depth_test = true
        add_child(room_sign)

    _decorate_narthex()
    _decorate_poker()
    _decorate_slots()
    _decorate_storage()
    _decorate_crossing()
    _decorate_chapel()
    _decorate_lounge()
    _decorate_vault()

func _add_room_rug(rect: Rect2i, color: Color) -> void:
    var center := cell_to_world(Vector2i(rect.position.x + int(rect.size.x * 0.5), rect.position.y + int(rect.size.y * 0.5)), 0.012)
    var rug := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(rect.size.x * TILE * 0.76, rect.size.y * TILE * 0.74)
    rug.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color.darkened(0.66)
    mat.roughness = 1.0
    rug.material_override = mat
    rug.position = center
    add_child(rug)

func _decorate_narthex() -> void:
    var center := cell_to_world(Vector2i(6, 6))
    _sign("APE CHURCH // SUBLEVEL 03", center + Vector3(0, 2.65, 2.0), Color(0.35, 1.0, 0.5), 0.0)
    var rim := _cylinder(Vector3(center.x, 0.03, center.z), 1.55, 0.08, 0.08, metal_mat)
    rim.name = "ExitGateRim"
    var glyph := _torus(Vector3(center.x, 0.055, center.z), 0.48, 0.62, Vector3.ZERO, green_glow_mat)
    glyph.name = "ExitGateGlyph"
    _torus(Vector3(center.x, 0.055, center.z), 0.13, 0.23, Vector3.ZERO, green_glow_mat)
    _box(Vector3(center.x, 0.055, center.z), Vector3(1.28, 0.018, 0.075), Color.WHITE, green_glow_mat, Vector3.ZERO, false)
    _box(Vector3(center.x, 0.055, center.z), Vector3(0.075, 0.018, 1.28), Color.WHITE, green_glow_mat, Vector3.ZERO, false)
    for i in 8:
        var a := TAU * float(i) / 8.0
        _box(Vector3(center.x + cos(a) * 1.35, 0.07, center.z + sin(a) * 1.35), Vector3(0.28, 0.02, 0.12), Color(0.2, 0.9, 0.35), green_glow_mat, Vector3(0, -a, 0))
    _add_bench(center + Vector3(-3.3, 0, -1.8), PI * 0.5)
    _add_bench(center + Vector3(3.3, 0, -1.8), -PI * 0.5)

func _decorate_poker() -> void:
    for p in [Vector2i(17, 6), Vector2i(21, 6), Vector2i(19, 10)]:
        _poker_table(cell_to_world(p))
    item_spawns.append({"pos": cell_to_world(Vector2i(17, 6), 1.14), "room": "POKER PIT"})
    item_spawns.append({"pos": cell_to_world(Vector2i(21, 6), 1.14), "room": "POKER PIT"})
    item_spawns.append({"pos": cell_to_world(Vector2i(19, 10), 1.14), "room": "POKER PIT"})
    _sign("ALL IN / ALL OUT", cell_to_world(Vector2i(19, 4), 2.6), Color(0.25, 1.0, 0.38))

func _poker_table(pos: Vector3) -> void:
    _cylinder(pos + Vector3(0, 0.42, 0), 0.30, 0.84, 0.10, metal_mat)
    _cylinder(pos + Vector3(0, 0.92, 0), 1.36, 0.13, 0.13, wood_mat, true)
    _cylinder(pos + Vector3(0, 1.0, 0), 1.21, 0.055, 0.055, felt_mat)
    for i in 6:
        var a := TAU * float(i) / 6.0
        var chip_pos := pos + Vector3(cos(a) * 0.82, 1.08, sin(a) * 0.82)
        var chip_color := Color(0.92, 0.18, 0.16) if i % 3 == 0 else (Color(0.22, 0.82, 0.38) if i % 3 == 1 else Color(0.94, 0.74, 0.18))
        for stack in 3:
            _cylinder(chip_pos + Vector3(0, stack * 0.035, 0), 0.12, 0.028, 0.028, chip_color, true)
    for i in 4:
        var a := TAU * float(i) / 4.0 + PI * 0.25
        var chair_pos := pos + Vector3(cos(a) * 1.85, 0, sin(a) * 1.85)
        var chair := _box(chair_pos + Vector3(0, 0.45, 0), Vector3(0.62, 0.12, 0.62), Color(0.18, 0.08, 0.06), wood_mat)
        chair.rotation.y = -a
        _box(chair_pos + Vector3(cos(a) * 0.24, 0.85, sin(a) * 0.24), Vector3(0.60, 0.85, 0.12), Color(0.18, 0.08, 0.06), wood_mat, Vector3(0, -a, 0))

func _decorate_slots() -> void:
    for i in 8:
        var p := cell_to_world(Vector2i(30 + i, 3), 0.0)
        _slot_machine(p + Vector3(0, 0, -0.35))
    item_spawns.append({"pos": cell_to_world(Vector2i(31, 7), 0.82), "room": "ONE-ARMED CHOIR"})
    item_spawns.append({"pos": cell_to_world(Vector2i(38, 8), 0.82), "room": "ONE-ARMED CHOIR"})
    _sign("THE ONE-ARMED CHOIR", cell_to_world(Vector2i(34, 4), 2.8), Color(0.3, 1.0, 0.52))

func _slot_machine(pos: Vector3) -> void:
    _box(pos + Vector3(0, 1.05, 0), Vector3(1.25, 2.05, 0.92), Color(0.08, 0.10, 0.075), metal_mat)
    _box(pos + Vector3(0, 1.38, 0.47), Vector3(1.0, 0.74, 0.045), Color(0.03, 0.075, 0.045), green_glow_mat)
    for row in 3:
        _box(pos + Vector3(0, 1.62 - row * 0.23, 0.50), Vector3(0.82, 0.035, 0.025), Color(0.5, 1.0, 0.55), green_glow_mat)
    _box(pos + Vector3(0, 0.27, 0.46), Vector3(0.8, 0.20, 0.03), Color(0.24, 0.85, 0.42), green_glow_mat)
    _cylinder(pos + Vector3(0.72, 1.2, 0.42), 0.045, 0.22, 0.04, gold_mat).rotation.z = -0.42
    _sphere(pos + Vector3(0.80, 1.38, 0.42), 0.08, 0.10, Color(0.9, 0.15, 0.14), gold_mat)

func _decorate_storage() -> void:
    for i in 6:
        var p := cell_to_world(Vector2i(4 + (i % 3) * 3, 15 + int(i / 3.0) * 3), 0.0)
        _crate(p + Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 1.1), Color(0.22, 0.14, 0.07))
    for z in [14, 18, 20]:
        _shelf(cell_to_world(Vector2i(11, z)))
    item_spawns.append({"pos": cell_to_world(Vector2i(5, 16), 0.96), "room": "RELIQUARY STORAGE"})
    item_spawns.append({"pos": cell_to_world(Vector2i(10, 19), 0.96), "room": "RELIQUARY STORAGE"})
    _sign("HOLY FREIGHT", cell_to_world(Vector2i(7, 16), 2.7), Color(0.3, 0.95, 0.45))

func _crate(pos: Vector3, size: Vector3, color: Color) -> void:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.9
    _box(pos, size, color, mat)
    _box(pos + Vector3(0, 0, size.z * 0.51), Vector3(size.x * 0.9, 0.06, 0.03), Color(0.40, 0.28, 0.12), wood_mat)
    _box(pos + Vector3(0, 0, -size.z * 0.51), Vector3(size.x * 0.9, 0.06, 0.03), Color(0.40, 0.28, 0.12), wood_mat)

func _shelf(pos: Vector3) -> void:
    _box(pos + Vector3(0, 1.25, 0), Vector3(2.4, 2.5, 0.32), Color(0.16, 0.095, 0.045), wood_mat)
    for y in [0.42, 1.0, 1.58, 2.16]:
        _box(pos + Vector3(0, y, -0.22), Vector3(2.2, 0.08, 0.62), Color(0.29, 0.17, 0.075), wood_mat)
    for i in 4:
        _cylinder(pos + Vector3(-0.72 + i * 0.48, 0.70, -0.42), 0.15, 0.34, 0.04, Color(0.10, 0.18, 0.11), metal_mat)

func _decorate_crossing() -> void:
    var center := cell_to_world(Vector2i(19, 17), 0.0)
    _cylinder(center + Vector3(0, 0.28, 0), 1.55, 0.56, 0.08, stone_mat)
    _cylinder(center + Vector3(0, 0.65, 0), 0.76, 0.25, 0.25, green_glow_mat)
    _cylinder(center + Vector3(0, 1.9, 0), 0.16, 2.5, 0.16, metal_mat)
    _box(center + Vector3(0, 3.0, 0), Vector3(1.7, 0.20, 0.20), gold_mat)
    _box(center + Vector3(0, 3.70, 0), Vector3(0.22, 2.2, 0.20), gold_mat)
    _torus(center + Vector3(0, 2.25, 0), 0.72, 0.88, Vector3(PI * 0.5, 0, 0), green_glow_mat)
    item_spawns.append({"pos": center + Vector3(1.0, 0.02, 0.9), "room": "UNDERGROUND CROSSING"})
    _add_lamp(center + Vector3(0, 2.9, 0), Color(0.2, 1.0, 0.40), 2.0, 14.0)

func _decorate_chapel() -> void:
    var center := cell_to_world(Vector2i(25, 28), 0.0)
    _box(center + Vector3(0, 0.02, 0), Vector3(7.4, 0.05, 31.0), Color(0.18, 0.035, 0.04), felt_mat)
    for row in 5:
        var z := 25 + row * 2.2
        _pew(Vector3(center.x - 5.2, 0, z))
        _pew(Vector3(center.x + 5.2, 0, z))
    var altar := cell_to_world(Vector2i(25, 24), 0.0)
    _box(altar + Vector3(0, 0.52, 0), Vector3(4.2, 1.0, 1.3), Color(0.22, 0.115, 0.055), wood_mat)
    _box(altar + Vector3(0, 1.04, 0), Vector3(4.45, 0.10, 1.5), gold_mat)
    _box(altar + Vector3(0, 2.2, -0.35), Vector3(0.26, 2.05, 0.22), gold_mat)
    _box(altar + Vector3(0, 2.65, -0.35), Vector3(1.35, 0.25, 0.22), gold_mat)
    _torus(altar + Vector3(0, 2.2, -0.35), 0.40, 0.52, Vector3(0, 0, 0), green_glow_mat)
    item_spawns.append({"pos": altar + Vector3(0, 1.33, 0), "room": "APE CHAPEL"})
    _stained_glass(Vector3(center.x - 6.6, 2.2, 28.0), Vector3(0, PI * 0.5, 0))
    _stained_glass(Vector3(center.x + 6.6, 2.2, 28.0), Vector3(0, -PI * 0.5, 0))
    _stained_glass(Vector3(center.x - 6.6, 2.2, 31.5), Vector3(0, PI * 0.5, 0))
    _stained_glass(Vector3(center.x + 6.6, 2.2, 31.5), Vector3(0, -PI * 0.5, 0))
    _sign("THE APE CHAPEL", cell_to_world(Vector2i(25, 23), 3.0), Color(0.94, 0.85, 0.26))

func _pew(pos: Vector3) -> void:
    _box(pos + Vector3(0, 0.44, 0), Vector3(3.5, 0.16, 0.65), Color(0.20, 0.105, 0.05), wood_mat)
    _box(pos + Vector3(0, 0.91, 0.27), Vector3(3.5, 0.72, 0.14), Color(0.17, 0.085, 0.035), wood_mat)
    _box(pos + Vector3(-1.45, 0.22, 0), Vector3(0.15, 0.46, 0.55), wood_mat)
    _box(pos + Vector3(1.45, 0.22, 0), Vector3(0.15, 0.46, 0.55), wood_mat)

func _stained_glass(pos: Vector3, rot: Vector3) -> void:
    var colors: Array[Color] = [Color(0.15, 0.95, 0.35), Color(0.95, 0.74, 0.14), Color(0.13, 0.55, 0.95), Color(0.92, 0.18, 0.18), Color(0.65, 0.3, 0.92)]
    for i in 5:
        var col: Color = colors[i]
        var mat := StandardMaterial3D.new()
        mat.albedo_color = col
        mat.emission_enabled = true
        mat.emission = col
        mat.emission_energy_multiplier = 1.8
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color.a = 0.85
        var glass := _box(pos + Vector3(-0.48 + i * 0.24, 0, 0), Vector3(0.21, 2.45, 0.08), col, mat)
        glass.rotation = rot
    var beam := OmniLight3D.new()
    beam.light_color = Color(0.45, 1.0, 0.40)
    beam.light_energy = 0.85
    beam.omni_range = 5.5
    beam.shadow_enabled = false
    beam.position = pos + Vector3(0, 0, -0.5 if rot.y > 0 else 0.5)
    add_child(beam)

func _decorate_lounge() -> void:
    var center := cell_to_world(Vector2i(8, 32), 0.0)
    _sofa(center + Vector3(-3.0, 0, -2.8), 0.0)
    _sofa(center + Vector3(3.0, 0, -2.8), 0.0)
    _sofa(center + Vector3(0, 0, 3.2), PI)
    _low_table(center + Vector3(0, 0, 0.6))
    _box(center + Vector3(0, 0.55, -0.4), Vector3(0.8, 1.1, 0.7), Color(0.08, 0.13, 0.075), metal_mat)
    _cylinder(center + Vector3(0, 0.18, 0.7), 1.95, 0.08, 0.08, Color(0.24, 0.04, 0.06), felt_mat)
    item_spawns.append({"pos": center + Vector3(0, 0.87, 0.6), "room": "VELVET LOUNGE"})
    item_spawns.append({"pos": center + Vector3(4.0, 0.75, 2.0), "room": "VELVET LOUNGE"})
    _sign("THE VELVET TRAP", center + Vector3(0, 2.8, 0), Color(1.0, 0.36, 0.44))

func _sofa(pos: Vector3, yaw: float) -> void:
    _box(pos + Vector3(0, 0.51, 0), Vector3(3.1, 0.62, 1.1), Color(0.24, 0.035, 0.065), wood_mat, Vector3(0, yaw, 0))
    _box(pos + Vector3(0, 1.0, -0.43), Vector3(3.1, 0.95, 0.24), Color(0.20, 0.025, 0.055), wood_mat, Vector3(0, yaw, 0))
    _box(pos + Vector3(-1.45, 0.82, 0), Vector3(0.20, 0.70, 1.0), Color(0.18, 0.02, 0.05), wood_mat, Vector3(0, yaw, 0))
    _box(pos + Vector3(1.45, 0.82, 0), Vector3(0.20, 0.70, 1.0), Color(0.18, 0.02, 0.05), wood_mat, Vector3(0, yaw, 0))

func _low_table(pos: Vector3) -> void:
    _cylinder(pos + Vector3(0, 0.30, 0), 1.15, 0.10, 0.08, gold_mat)
    _cylinder(pos + Vector3(0, 0.12, 0), 0.18, 0.24, 0.18, gold_mat)

func _decorate_vault() -> void:
    var center := cell_to_world(Vector2i(36, 41), 0.0)
    _poker_table(center)
    for i in 6:
        var a := TAU * float(i) / 6.0
        _box(center + Vector3(cos(a) * 5.0, 0.85, sin(a) * 3.0), Vector3(0.25, 1.7, 0.25), gold_mat)
    for i in 3:
        _crate(center + Vector3(-5.0 + i * 1.2, 0.55, 4.2), Vector3(1.0, 1.1, 1.0), Color(0.22, 0.15, 0.06))
    item_spawns.append({"pos": center + Vector3(0, 1.14, 0), "room": "MIDAS VAULT"})
    _sign("THE MIDAS VAULT", center + Vector3(0, 3.0, -3.0), Color(0.98, 0.74, 0.18))

func _decorate_corridors() -> void:
    var lights_at := [
        Vector2i(11, 5), Vector2i(27, 5), Vector2i(6, 11), Vector2i(13, 17),
        Vector2i(6, 24), Vector2i(19, 21), Vector2i(34, 17), Vector2i(34, 24),
        Vector2i(18, 24), Vector2i(16, 28), Vector2i(8, 40), Vector2i(20, 40),
        Vector2i(36, 36), Vector2i(30, 40), Vector2i(14, 40)
    ]
    for cell in lights_at:
        if not open_cells.has(cell):
            continue
        var p := cell_to_world(cell, WALL_H - 0.55)
        _add_lamp(p, Color(0.22, 1.0, 0.40), 0.92, 7.2)
    for cell in [Vector2i(11, 5), Vector2i(27, 5), Vector2i(13, 17), Vector2i(19, 21), Vector2i(34, 24), Vector2i(16, 28), Vector2i(20, 40)]:
        if open_cells.has(cell):
            _sign("UNDERGROUND", cell_to_world(cell, 2.7), Color(0.23, 0.72, 0.30), 0.0)

func _add_lamp(pos: Vector3, color: Color, energy: float, light_range: float) -> void:
    var light := OmniLight3D.new()
    light.light_color = color
    light.light_energy = energy
    light.omni_range = light_range
    light.omni_attenuation = 1.2
    light.shadow_enabled = false
    light.position = pos
    add_child(light)
    _cylinder(pos + Vector3(0, 0.08, 0), 0.24, 0.07, 0.07, metal_mat)
    _cylinder(pos + Vector3(0, 0.0, 0), 0.11, 0.22, 0.22, color, green_glow_mat)

func _sign(text: String, pos: Vector3, color: Color, yaw: float = 0.0) -> void:
    var label := Label3D.new()
    label.text = text
    label.position = pos
    label.rotation.y = yaw
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.font_size = 24
    label.pixel_size = 0.008
    label.modulate = color
    label.outline_size = 7
    label.outline_modulate = Color(0.0, 0.035, 0.01, 0.95)
    label.no_depth_test = false
    add_child(label)

func _add_bench(pos: Vector3, yaw: float) -> void:
    _box(pos + Vector3(0, 0.45, 0), Vector3(3.2, 0.16, 0.62), Color(0.19, 0.10, 0.05), wood_mat, Vector3(0, yaw, 0))
    _box(pos + Vector3(0, 0.8, 0.27), Vector3(3.2, 0.58, 0.14), Color(0.16, 0.075, 0.035), wood_mat, Vector3(0, yaw, 0))
    _box(pos + Vector3(-1.3, 0.23, 0), Vector3(0.16, 0.46, 0.5), wood_mat, Vector3(0, yaw, 0))
    _box(pos + Vector3(1.3, 0.23, 0), Vector3(0.16, 0.46, 0.5), wood_mat, Vector3(0, yaw, 0))

func _build_guard_routes() -> void:
    guard_patrols = [
        [Vector2i(16, 5), Vector2i(22, 5), Vector2i(22, 10), Vector2i(16, 10)],
        [Vector2i(31, 4), Vector2i(38, 4), Vector2i(38, 10), Vector2i(31, 10)],
        [Vector2i(20, 26), Vector2i(30, 26), Vector2i(30, 33), Vector2i(20, 33)],
        [Vector2i(17, 15), Vector2i(21, 15), Vector2i(21, 19), Vector2i(17, 19)],
        [Vector2i(5, 15), Vector2i(11, 15), Vector2i(11, 19), Vector2i(5, 19)],
        [Vector2i(5, 30), Vector2i(11, 30), Vector2i(11, 36), Vector2i(5, 36)],
        [Vector2i(15, 40), Vector2i(27, 40), Vector2i(35, 40), Vector2i(36, 44)],
        [Vector2i(33, 40), Vector2i(39, 40), Vector2i(39, 44), Vector2i(33, 44)]
    ]

func cell_to_world(cell: Vector2i, y: float = 0.0) -> Vector3:
    return Vector3((cell.x + 0.5) * TILE, y, (cell.y + 0.5) * TILE)

func world_to_cell(pos: Vector3) -> Vector2i:
    return Vector2i(int(floor(pos.x / TILE)), int(floor(pos.z / TILE)))

func is_open_cell(cell: Vector2i) -> bool:
    return open_cells.has(cell)

func is_open_world(pos: Vector3) -> bool:
    return open_cells.has(world_to_cell(pos))

func find_path(from_world: Vector3, to_world: Vector3) -> PackedVector2Array:
    var a := world_to_cell(from_world)
    var b := world_to_cell(to_world)
    if not open_cells.has(a) or not open_cells.has(b):
        return PackedVector2Array()
    return astar.get_point_path(a, b)

func random_item_spawns(count: int) -> Array[Dictionary]:
    var pool := item_spawns.duplicate(true)
    pool.shuffle()
    var result: Array[Dictionary] = []
    for i in mini(count, pool.size()):
        result.append(pool[i])
    return result

func exit_world_position() -> Vector3:
    return cell_to_world(Vector2i(6, 6), 0.05)

func _box(pos: Vector3, size: Vector3, arg3: Variant = Color.WHITE, arg4: Variant = null, arg5: Variant = null, arg6: Variant = true) -> MeshInstance3D:
    var color := Color.WHITE
    var mat: Material = null
    var rot := Vector3.ZERO
    var collide := true
    if arg3 is Color:
        color = arg3
    elif arg3 is Material:
        mat = arg3
    if arg4 is Material:
        mat = arg4
    elif arg4 is Vector3:
        rot = arg4
    elif arg4 is bool:
        collide = arg4
    if arg5 is Vector3:
        rot = arg5
    elif arg5 is bool:
        collide = arg5
    elif arg5 is Material:
        mat = arg5
    if arg6 is bool:
        collide = arg6
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    if mat == null:
        var new_mat := StandardMaterial3D.new()
        new_mat.albedo_color = color
        new_mat.roughness = 0.8
        mi.material_override = new_mat
    else:
        mi.material_override = mat
    mi.position = pos
    mi.rotation = rot
    add_child(mi)
    if collide and size.x > 0.4 and size.y > 0.4 and size.z > 0.4:
        var body := StaticBody3D.new()
        body.position = pos
        body.rotation = rot
        var shape := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = size
        shape.shape = box
        body.add_child(shape)
        add_child(body)
    return mi

func _cylinder(pos: Vector3, radius: float, height: float, arg4: Variant = null, arg5: Variant = null, arg6: Variant = null) -> MeshInstance3D:
    var color := Color.WHITE
    var mat: Material = null
    if arg4 is Material:
        mat = arg4
    elif arg4 is Color:
        color = arg4
    if arg5 is Material:
        mat = arg5
    elif arg5 is Color:
        color = arg5
    if arg6 is Material:
        mat = arg6
    var mi := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 24
    mi.mesh = mesh
    if mat == null:
        var new_mat := StandardMaterial3D.new()
        new_mat.albedo_color = color
        mi.material_override = new_mat
    else:
        mi.material_override = mat
    mi.position = pos
    add_child(mi)
    return mi

func _sphere(pos: Vector3, radius: float, height: float, color: Color, mat: Material = null) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = height
    mi.mesh = mesh
    if mat == null:
        var new_mat := StandardMaterial3D.new()
        new_mat.albedo_color = color
        mi.material_override = new_mat
    else:
        mi.material_override = mat
    mi.position = pos
    add_child(mi)
    return mi

func _torus(pos: Vector3, inner: float, outer: float, rot: Vector3, mat: Material) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := TorusMesh.new()
    mesh.inner_radius = inner
    mesh.outer_radius = outer
    mesh.rings = 24
    mesh.ring_segments = 10
    mi.mesh = mesh
    mi.material_override = mat
    mi.position = pos
    mi.rotation = rot
    add_child(mi)
    return mi
