extends Node3D

const RELIC_ORDER := ["midas", "runestone", "token"]
const GUARD_IDS := [211, 313, 512, 777, 909, 1200, 2455, 3888]

var world: UndergroundWorld
var ui: GameUI
var audio: ProceduralAudio
var player: PlayerController
var guards: Array[UndergroundGuard] = []
var relics: Dictionary = {}
var collected: Dictionary = {}
var running := false
var run_seed := 4242
var elapsed := 0.0
var exit_active := false
var exit_portal: Node3D
var menu_camera: Camera3D
var menu_orbit := 0.0
var last_config: Dictionary = {}
var nearest_relic: RelicItem
var nearest_relic_kind := ""
var caught_sequence := false
var max_alert := 0.0

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    randomize()
    run_seed = randi()
    _build_world_scene()
    _build_ui()
    _build_audio()
    _set_menu_camera()
    ui.show_menu()
    ui.set_inventory({})
    await get_tree().process_frame
    print("[Escape the Underground] Ready. Maze cells: ", world.open_cells.size())

func _build_world_scene() -> void:
    world = UndergroundWorld.new()
    world.name = "UndergroundWorld"
    add_child(world)
    world.build(run_seed)

func _build_ui() -> void:
    ui = GameUI.new()
    ui.name = "GameUI"
    add_child(ui)
    ui.start_requested.connect(_on_start_requested)
    ui.retry_requested.connect(_on_retry_requested)
    ui.roster_requested.connect(_on_roster_requested)
    ui.resume_requested.connect(_resume_from_pause)

func _build_audio() -> void:
    audio = ProceduralAudio.new()
    audio.name = "Audio"
    add_child(audio)

func _set_menu_camera() -> void:
    if menu_camera == null:
        menu_camera = Camera3D.new()
        menu_camera.name = "MenuCamera"
        menu_camera.fov = 68.0
        menu_camera.near = 0.05
        menu_camera.far = 180.0
        add_child(menu_camera)
    menu_camera.current = true
    _update_menu_camera(0.0)

func _update_menu_camera(delta: float) -> void:
    if menu_camera == null or world == null:
        return
    menu_orbit += delta * 0.12
    var focus := world.cell_to_world(Vector2i(19, 17), 1.35)
    var radius := 12.5
    var pos := focus + Vector3(cos(menu_orbit) * radius, 3.0 + sin(menu_orbit * 0.7) * 0.6, sin(menu_orbit) * radius)
    menu_camera.global_position = pos
    menu_camera.look_at(focus, Vector3.UP)

func _process(delta: float) -> void:
    if not running:
        if menu_camera and menu_camera.current:
            _update_menu_camera(delta)
        if exit_portal and is_instance_valid(exit_portal):
            exit_portal.rotation.y += delta * 0.7
        return
    if get_tree().paused:
        return
    elapsed += delta
    _update_interaction()
    _update_compass()
    _update_alert_ui()
    if player:
        ui.set_crouched(player.crouched)
        ui.set_alert(max_alert)
        if exit_active:
            ui.minimap.set_exit(true, world.exit_world_position())
        ui.minimap.set_context(world, player, _active_relic_nodes(), guards)
    if exit_portal and is_instance_valid(exit_portal):
        exit_portal.rotation.y += delta * 0.8
        exit_portal.scale = Vector3.ONE * (1.0 + sin(elapsed * 2.2) * 0.035)
    if exit_active and player:
        var dist := Vector2(player.global_position.x - world.exit_world_position().x, player.global_position.z - world.exit_world_position().z).length()
        if dist < 1.75:
            _win_run()

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("pause") and running:
        if get_tree().paused:
            _resume_from_pause()
        else:
            _pause_run()
        get_viewport().set_input_as_handled()

func _on_start_requested(config: Dictionary) -> void:
    start_run(config)

func _on_retry_requested() -> void:
    var config := last_config.duplicate(true)
    if config.is_empty():
        config = GimbozData.get_member(0)
    start_run(config)

func _on_roster_requested() -> void:
    _go_to_roster()

func start_run(config: Dictionary) -> void:
    get_tree().paused = false
    caught_sequence = false
    _clear_run()
    last_config = config.duplicate(true)
    run_seed = randi()
    elapsed = 0.0
    collected = {"midas": false, "runestone": false, "token": false}
    exit_active = false
    max_alert = 0.0
    exit_portal = null
    if menu_camera:
        menu_camera.current = false

    player = PlayerController.new()
    player.name = "Player"
    player.setup(config)
    add_child(player)
    player.teleport(world.cell_to_world(Vector2i(6, 7), 0.02), 0.0)
    player.footstep.connect(_on_footstep)
    player.set_controls_enabled(true)

    _spawn_relics()
    _spawn_guards()
    ui.show_hud()
    ui.set_inventory(collected)
    ui.set_alert(0.0)
    ui.set_prompt("")
    ui.show_toast("THE NARTHEX GATE IS SEALED. FIND THREE RELICS.", 4.2)
    running = true
    print("[Escape] Run started as %s. Guards: %d. Seed: %d" % [str(config.get("name", "GIMBOZ")), guards.size(), run_seed])

func _clear_run() -> void:
    running = false
    ui.set_prompt("")
    if player and is_instance_valid(player):
        remove_child(player)
        player.queue_free()
    player = null
    for guard in guards:
        if guard and is_instance_valid(guard):
            guard.queue_free()
    guards.clear()
    for kind in relics.keys():
        var relic = relics[kind]
        if relic and is_instance_valid(relic):
            relic.queue_free()
    relics.clear()
    if exit_portal and is_instance_valid(exit_portal):
        exit_portal.queue_free()
    exit_portal = null
    nearest_relic = null
    nearest_relic_kind = ""
    exit_active = false
    if ui and ui.minimap:
        ui.minimap.relics = []
        ui.minimap.guards = []
        ui.minimap.set_exit(false, Vector3.ZERO)

func _go_to_roster() -> void:
    _clear_run()
    get_tree().paused = false
    ui.show_menu()
    ui.set_inventory({})
    _set_menu_camera()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _spawn_relics() -> void:
    var spawn_points := world.random_item_spawns(3)
    if spawn_points.size() < 3:
        return
    for i in RELIC_ORDER.size():
        var kind := str(RELIC_ORDER[i])
        var spawn := spawn_points[i]
        var relic := RelicItem.new()
        relic.setup(kind)
        relic.position = spawn["pos"]
        world.add_child(relic)
        relics[kind] = relic
        collected[kind] = false

func _spawn_guards() -> void:
    guards.clear()
    for i in mini(GUARD_IDS.size(), world.guard_patrols.size()):
        var guard_config := GimbozData.config_for_id(GUARD_IDS[i])
        guard_config["name"] = "WARDEN " + str(guard_config.get("name", "GIMBOZ"))
        var guard := UndergroundGuard.new()
        guard.setup(guard_config, world, player, world.guard_patrols[i])
        guard.player_caught.connect(_on_player_caught)
        guard.alert_raised.connect(_on_guard_alert)
        world.add_child(guard)
        guard.set_active(true)
        guards.append(guard)

func _active_relic_nodes() -> Array:
    var list := []
    for kind in RELIC_ORDER:
        if not bool(collected.get(kind, false)) and relics.has(kind) and is_instance_valid(relics[kind]):
            list.append(relics[kind])
    return list

func _update_interaction() -> void:
    if player == null:
        return
    nearest_relic = null
    nearest_relic_kind = ""
    var prompt := ""
    var best_dist := 2.65
    for kind in RELIC_ORDER:
        if bool(collected.get(kind, false)):
            continue
        if not relics.has(kind) or not is_instance_valid(relics[kind]):
            continue
        var relic: RelicItem = relics[kind]
        var dist := player.global_position.distance_to(relic.global_position + Vector3(0, 0.4, 0))
        if dist < best_dist:
            best_dist = dist
            nearest_relic = relic
            nearest_relic_kind = kind
            prompt = "[E]  TAKE " + relic.display_name.to_upper()
    if nearest_relic and Input.is_action_just_pressed("interact"):
        _collect_relic(nearest_relic_kind)
        return
    if exit_active:
        var exit_dist := Vector2(player.global_position.x - world.exit_world_position().x, player.global_position.z - world.exit_world_position().z).length()
        if exit_dist < 6.0:
            prompt = "THE GATE IS OPEN. STEP INTO THE GREEN LIGHT."
    ui.set_prompt(prompt)

func _collect_relic(kind: String) -> void:
    if bool(collected.get(kind, false)):
        return
    collected[kind] = true
    var relic = relics.get(kind)
    if relic and is_instance_valid(relic):
        relic.queue_free()
    relics.erase(kind)
    audio.play_pickup()
    ui.set_inventory(collected)
    ui.set_prompt("")
    var remaining := _remaining_relics()
    if remaining == 0:
        _activate_exit()
    else:
        ui.show_toast("%s RECOVERED  //  %d RELIC%s STILL HIDDEN" % [_relic_name(kind).to_upper(), remaining, "" if remaining == 1 else "S"], 3.2)
    print("[Escape] Collected ", kind, ". Remaining: ", remaining)

func _remaining_relics() -> int:
    var count := 0
    for kind in RELIC_ORDER:
        if not bool(collected.get(kind, false)):
            count += 1
    return count

func _relic_name(kind: String) -> String:
    match kind:
        "midas":
            return "Midas Pendant"
        "runestone":
            return "Missionary Runestone"
        "token":
            return "Ape Church Token"
    return kind

func _activate_exit() -> void:
    if exit_active:
        return
    exit_active = true
    var pos := world.exit_world_position()
    exit_portal = _build_exit_portal(pos)
    world.add_child(exit_portal)
    exit_portal.scale = Vector3.ONE * 0.04
    var tween := create_tween()
    tween.tween_property(exit_portal, "scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    ui.minimap.set_exit(true, pos)
    ui.show_toast("ALL THREE RELICS RECOVERED  //  RETURN TO THE NARTHEX GATE", 6.0)
    audio.play_portal()
    print("[Escape] Exit gate activated at ", pos)

func _build_exit_portal(pos: Vector3) -> Node3D:
    var root := Node3D.new()
    root.name = "EscapeGate"
    root.position = pos
    var beam := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 1.1
    cylinder.bottom_radius = 1.45
    cylinder.height = 3.2
    cylinder.radial_segments = 36
    beam.mesh = cylinder
    var beam_mat := StandardMaterial3D.new()
    beam_mat.albedo_color = Color(0.18, 1.0, 0.32, 0.20)
    beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    beam_mat.emission_enabled = true
    beam_mat.emission = Color(0.20, 1.0, 0.34)
    beam_mat.emission_energy_multiplier = 2.2
    beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    beam.material_override = beam_mat
    beam.position.y = 1.6
    root.add_child(beam)
    for i in 3:
        var ring := MeshInstance3D.new()
        var torus := TorusMesh.new()
        torus.inner_radius = 1.15 + i * 0.18
        torus.outer_radius = 1.28 + i * 0.18
        torus.rings = 48
        torus.ring_segments = 10
        ring.mesh = torus
        var ring_mat := StandardMaterial3D.new()
        ring_mat.albedo_color = Color(0.34, 1.0, 0.42)
        ring_mat.emission_enabled = true
        ring_mat.emission = Color(0.25, 1.0, 0.38)
        ring_mat.emission_energy_multiplier = 2.6
        ring.material_override = ring_mat
        ring.position.y = 0.12 + i * 0.055
        ring.rotation.x = PI * 0.5
        ring.name = "GateRing%d" % i
        root.add_child(ring)
    var light := OmniLight3D.new()
    light.light_color = Color(0.25, 1.0, 0.38)
    light.light_energy = 5.0
    light.omni_range = 11.0
    light.shadow_enabled = true
    light.position = Vector3(0, 1.7, 0)
    root.add_child(light)
    var label := Label3D.new()
    label.text = "ESCAPE"
    label.position = Vector3(0, 3.35, 0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.font_size = 52
    label.pixel_size = 0.014
    label.modulate = Color(0.70, 1.0, 0.50)
    label.outline_size = 10
    label.outline_modulate = Color(0.0, 0.06, 0.01)
    label.no_depth_test = true
    root.add_child(label)
    return root

func _update_compass() -> void:
    if player == null:
        return
    var target := Vector3.ZERO
    var active := false
    var label := "RELIC"
    if exit_active:
        target = world.exit_world_position() - player.global_position
        active = true
        label = "EXIT"
    else:
        var best := 999999.0
        for kind in RELIC_ORDER:
            if bool(collected.get(kind, false)):
                continue
            if relics.has(kind) and is_instance_valid(relics[kind]):
                var relic: RelicItem = relics[kind]
                var idist := player.global_position.distance_to(relic.global_position)
                if idist < best:
                    best = idist
                    target = relic.global_position - player.global_position
                    active = true
    ui.compass.set_heading(player.yaw, target, active, label)

func _update_alert_ui() -> void:
    max_alert = 0.0
    for guard in guards:
        if guard == null or not is_instance_valid(guard):
            continue
        max_alert = maxf(max_alert, guard.suspicion)
        if guard.state == "CHASE":
            max_alert = 1.0
    ui.set_alert(max_alert)

func _on_footstep(strength: float) -> void:
    audio.play_footstep(strength)

func _on_guard_alert(level: float) -> void:
    if level > 0.96 and max_alert < 0.95:
        audio.play_alert()

func _on_player_caught() -> void:
    if not running or caught_sequence:
        return
    caught_sequence = true
    running = false
    if player:
        player.set_controls_enabled(false)
        player.add_shake(0.09, 0.55)
    for guard in guards:
        if guard and is_instance_valid(guard):
            guard.set_active(false)
    audio.play_caught()
    ui.set_prompt("")
    await get_tree().create_timer(0.65).timeout
    ui.show_end(false, {"relics": _collected_count(), "time": _format_time(elapsed)})
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _win_run() -> void:
    if not running:
        return
    running = false
    if player:
        player.set_controls_enabled(false)
    for guard in guards:
        if guard and is_instance_valid(guard):
            guard.set_active(false)
    audio.play_success()
    ui.show_end(true, {"relics": 3, "time": _format_time(elapsed)})
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    print("[Escape] Escaped in ", _format_time(elapsed))

func _pause_run() -> void:
    if not running:
        return
    ui.show_pause()
    if player:
        player.set_controls_enabled(false)

func _resume_from_pause() -> void:
    if not running:
        return
    ui.hide_pause()
    if player:
        player.set_controls_enabled(true)

func _collected_count() -> int:
    var count := 0
    for kind in RELIC_ORDER:
        if bool(collected.get(kind, false)):
            count += 1
    return count

func _format_time(seconds: float) -> String:
    var total := int(seconds)
    return "%02d:%02d" % [int(total / 60.0), total % 60]

func summer_game_state() -> Dictionary:
    return {
        "running": running,
        "gimboz": str(last_config.get("name", "")),
        "relics_collected": _collected_count(),
        "relics": collected.duplicate(true),
        "exit_active": exit_active,
        "guards": guards.size(),
        "alert": max_alert,
        "elapsed": elapsed,
        "player_position": [player.global_position.x, player.global_position.y, player.global_position.z] if player else [],
        "relic_positions": _relic_positions_for_debug(),
        "guard_positions": _guard_positions_for_debug(),
        "rooms": world.rooms.size() if world else 0
    }

func _relic_positions_for_debug() -> Array:
    var out := []
    for kind in RELIC_ORDER:
        if relics.has(kind) and is_instance_valid(relics[kind]):
            var p: Vector3 = relics[kind].global_position
            out.append([kind, p.x, p.y, p.z])
    return out

func _guard_positions_for_debug() -> Array:
    var out := []
    for guard in guards:
        if is_instance_valid(guard):
            var p: Vector3 = guard.global_position
            out.append([p.x, p.y, p.z])
    return out
