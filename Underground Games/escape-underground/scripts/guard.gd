class_name UndergroundGuard
extends CharacterBody3D

signal player_caught
signal alert_raised(level: float)

const PATROL_SPEED := 1.38
const CHASE_SPEED := 2.62
const GRAVITY := 15.0

var world: UndergroundWorld
var player: PlayerController
var config: Dictionary = {}
var patrol_cells: Array = []
var patrol_index := 0
var state := "PATROL"
var suspicion := 0.0
var lost_timer := 0.0
var path_points := PackedVector2Array()
var path_index := 0
var repath_timer := 0.0
var active := false
var body_visual: Node3D
var alert_label: Label3D
var view_distance := 13.5
var chase_time := 0.0
var bob_time := 0.0
var last_position := Vector3.ZERO
var stuck_time := 0.0

func setup(guard_config: Dictionary, underground: UndergroundWorld, player_ref: PlayerController, cells: Array) -> void:
    config = guard_config.duplicate(true)
    world = underground
    player = player_ref
    patrol_cells = cells.duplicate()

func _ready() -> void:
    collision_layer = 1
    collision_mask = 1
    floor_snap_length = 0.4
    name = "UndergroundGuard"
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.43
    capsule.height = 1.32
    shape.shape = capsule
    shape.position.y = 0.67
    add_child(shape)

    body_visual = GimbozModel.build_character(config, true)
    body_visual.scale = Vector3(1.04, 1.04, 1.04)
    add_child(body_visual)

    alert_label = Label3D.new()
    alert_label.text = "?"
    alert_label.position = Vector3(0, 1.92, 0)
    alert_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    alert_label.font_size = 72
    alert_label.pixel_size = 0.014
    alert_label.modulate = Color(0.92, 0.84, 0.24)
    alert_label.outline_size = 12
    alert_label.outline_modulate = Color(0.02, 0.02, 0.02, 0.9)
    alert_label.no_depth_test = true
    alert_label.visible = false
    add_child(alert_label)
    last_position = global_position

    if patrol_cells.size() > 0:
        global_position = world.cell_to_world(patrol_cells[0], 0.02)
        patrol_index = 1 % patrol_cells.size()

func set_active(value: bool) -> void:
    active = value
    if not active:
        velocity = Vector3.ZERO
        alert_label.visible = false
        suspicion = 0.0

func _physics_process(delta: float) -> void:
    if not active or world == null or player == null:
        return
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    else:
        velocity.y = -0.3

    _sense_player(delta)
    if state == "CHASE":
        chase_time += delta
        _update_chase(delta)
    elif state == "ALERT":
        _update_alert(delta)
    elif state == "RETURN":
        _update_return(delta)
    else:
        _update_patrol(delta)

    _move_along_path(delta)
    _animate_body(delta)
    _check_catch()

func _sense_player(delta: float) -> void:
    var to_player := player.global_position - global_position
    var flat := Vector3(to_player.x, 0.0, to_player.z)
    var distance := flat.length()
    var forward := -global_transform.basis.z
    forward.y = 0.0
    forward = forward.normalized()
    var direction := flat.normalized()
    var fov := 76.0
    var active_view := view_distance
    if player.crouched:
        active_view *= 0.62
    if player.get_noise_level() > 0.85:
        active_view *= 1.12
    var angle_ok := forward.dot(direction) > cos(deg_to_rad(fov * 0.5))
    var near_sense := distance < 2.35
    var sees := (angle_ok and distance < active_view and _has_line_of_sight()) or (near_sense and _has_line_of_sight())
    var heard := false
    var noise := player.get_noise_level()
    if noise > 0.12:
        var hearing_range := 3.2 if noise < 0.3 else (7.8 if noise < 0.75 else 13.6)
        heard = distance < hearing_range

    if state == "CHASE":
        if sees or distance < 4.2:
            lost_timer = 0.0
            suspicion = 1.0
        else:
            lost_timer += delta
            suspicion = maxf(0.55, suspicion - delta * 0.13)
            if lost_timer > 5.0:
                state = "RETURN"
                repath_timer = 0.0
                alert_label.visible = false
    else:
        if sees:
            suspicion += delta * (1.55 + (1.0 - clampf(distance / active_view, 0.0, 1.0)) * 1.5)
        elif heard:
            suspicion += delta * 0.55
            if state == "PATROL":
                state = "ALERT"
                alert_label.visible = true
                alert_label.text = "?"
                alert_label.modulate = Color(0.95, 0.82, 0.22)
                repath_timer = 0.0
        else:
            suspicion = maxf(0.0, suspicion - delta * 0.36)
        if suspicion >= 1.0:
            state = "CHASE"
            lost_timer = 0.0
            alert_label.visible = true
            alert_label.text = "!"
            alert_label.modulate = Color(1.0, 0.25, 0.16)
            repath_timer = 0.0

    if state == "ALERT" and suspicion < 0.18:
        state = "RETURN"
        alert_label.visible = false
        repath_timer = 0.0
    alert_raised.emit(suspicion)

func _has_line_of_sight() -> bool:
    var space := get_world_3d().direct_space_state
    var from := global_position + Vector3(0, 1.05, 0)
    var to := player.global_position + Vector3(0, 1.05, 0)
    var query := PhysicsRayQueryParameters3D.create(from, to, 1)
    query.exclude = [get_rid()]
    var result := space.intersect_ray(query)
    if result.is_empty():
        return true
    return result.get("collider") == player

func _update_patrol(delta: float) -> void:
    if patrol_cells.is_empty():
        velocity.x = 0.0
        velocity.z = 0.0
        return
    var target: Vector3 = world.cell_to_world(patrol_cells[patrol_index], 0.02)
    if global_position.distance_to(target) < 0.65:
        patrol_index = (patrol_index + 1) % patrol_cells.size()
        target = world.cell_to_world(patrol_cells[patrol_index], 0.02)
        repath_timer = 0.0
    _path_toward(target, delta, 0.8)

func _update_alert(delta: float) -> void:
    _path_toward(player.global_position, delta, 0.45)

func _update_chase(delta: float) -> void:
    _path_toward(player.global_position, delta, 0.26)

func _update_return(delta: float) -> void:
    if patrol_cells.is_empty():
        state = "PATROL"
        return
    var target: Vector3 = world.cell_to_world(patrol_cells[patrol_index], 0.02)
    if global_position.distance_to(target) < 1.0:
        state = "PATROL"
    _path_toward(target, delta, 0.7)

func _path_toward(target: Vector3, delta: float, interval: float) -> void:
    repath_timer -= delta
    if repath_timer <= 0.0 or path_points.is_empty():
        repath_timer = interval
        path_points = world.find_path(global_position, target)
        path_index = 0
        if path_points.size() > 1:
            path_index = 1
    var move_target := target
    if path_points.size() > 1 and path_index < path_points.size():
        move_target = Vector3(path_points[path_index].x, global_position.y, path_points[path_index].y)
        if Vector2(global_position.x - move_target.x, global_position.z - move_target.z).length() < 0.42:
            path_index += 1
            if path_index < path_points.size():
                move_target = Vector3(path_points[path_index].x, global_position.y, path_points[path_index].y)
    var direction := move_target - global_position
    direction.y = 0.0
    if direction.length() > 0.05:
        direction = direction.normalized()
    var speed := PATROL_SPEED
    if state == "CHASE":
        speed = CHASE_SPEED
    elif state == "ALERT":
        speed = PATROL_SPEED * 1.16
    elif state == "RETURN":
        speed = PATROL_SPEED * 1.25
    velocity.x = move_toward(velocity.x, direction.x * speed, delta * 7.0)
    velocity.z = move_toward(velocity.z, direction.z * speed, delta * 7.0)
    if direction.length() > 0.05:
        var yaw_target := atan2(-direction.x, -direction.z)
        rotation.y = lerp_angle(rotation.y, yaw_target, delta * 7.0)

func _move_along_path(delta: float) -> void:
    move_and_slide()
    var moved := global_position.distance_to(last_position)
    last_position = global_position
    if move_and_slide_safe_velocity_length() > 0.1 and moved < 0.002:
        stuck_time += delta
        if stuck_time > 0.75:
            stuck_time = 0.0
            repath_timer = 0.0
            path_points = PackedVector2Array()
    else:
        stuck_time = 0.0

func move_and_slide_safe_velocity_length() -> float:
    return Vector2(velocity.x, velocity.z).length()

func _animate_body(delta: float) -> void:
    var horizontal := Vector2(velocity.x, velocity.z).length()
    if horizontal > 0.1:
        bob_time += delta * (horizontal * 6.3 + 4.0)
    var bob := sin(bob_time) * 0.025
    if body_visual:
        body_visual.position.y = bob
        body_visual.rotation.z = lerpf(body_visual.rotation.z, sin(bob_time * 0.5) * 0.035, delta * 8.0)
        body_visual.rotation.x = lerpf(body_visual.rotation.x, cos(bob_time) * 0.015, delta * 8.0)
    if alert_label.visible:
        alert_label.position.y = 1.92 + sin(Time.get_ticks_msec() * 0.008) * 0.05

func _check_catch() -> void:
    if player == null:
        return
    var dist := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
    if dist < 0.92 and (state == "CHASE" or _has_line_of_sight()):
        active = false
        player_caught.emit()
