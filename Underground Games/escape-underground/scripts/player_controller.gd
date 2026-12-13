class_name PlayerController
extends CharacterBody3D

signal footstep(strength: float)

const WALK_SPEED := 3.55
const SPRINT_SPEED := 5.15
const CROUCH_SPEED := 1.42
const ACCEL := 11.0
const AIR_ACCEL := 3.2
const MOUSE_SENS := 0.0022
const GRAVITY := 16.0
const JUMP_VELOCITY := 4.7

var config: Dictionary = {}
var camera: Camera3D
var view_root: Node3D
var can_move := false
var yaw := 0.0
var pitch := 0.0
var crouched := false
var is_sprinting := false
var noise_level := 0.0
var eye_height := 1.23
var bob_time := 0.0
var step_distance := 0.0
var last_safe_position := Vector3.ZERO
var shake_time := 0.0
var shake_strength := 0.0

func setup(character_config: Dictionary) -> void:
    config = character_config.duplicate(true)

func _ready() -> void:
    name = "Player"
    collision_layer = 1
    collision_mask = 1
    floor_snap_length = 0.38
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.44
    capsule.height = 1.34
    shape.shape = capsule
    shape.position.y = 0.68
    add_child(shape)

    camera = Camera3D.new()
    camera.name = "PlayerCamera"
    camera.position = Vector3(0, eye_height, -0.02)
    camera.near = 0.035
    camera.far = 140.0
    camera.fov = 76.0
    camera.current = true
    add_child(camera)

    view_root = GimbozModel.build_viewmodel(config)
    view_root.position = Vector3(0, 0.0, 0.0)
    camera.add_child(view_root)
    last_safe_position = global_position

func set_controls_enabled(enabled: bool) -> void:
    can_move = enabled
    if enabled:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    else:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        velocity = Vector3.ZERO

func _unhandled_input(event: InputEvent) -> void:
    if not can_move:
        return
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        yaw -= event.relative.x * MOUSE_SENS
        pitch = clampf(pitch - event.relative.y * MOUSE_SENS, -1.22, 1.18)
        rotation.y = yaw
        camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    else:
        velocity.y = -0.4

    if not can_move:
        velocity.x = move_toward(velocity.x, 0.0, ACCEL * delta * 2.0)
        velocity.z = move_toward(velocity.z, 0.0, ACCEL * delta * 2.0)
        move_and_slide()
        _update_view(delta, 0.0)
        return

    crouched = Input.is_action_pressed("crouch")
    is_sprinting = Input.is_action_pressed("sprint") and not crouched
    if Input.is_action_just_pressed("jump") and is_on_floor() and not crouched:
        velocity.y = JUMP_VELOCITY

    var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
    var target_speed := CROUCH_SPEED if crouched else (SPRINT_SPEED if is_sprinting else WALK_SPEED)
    if direction.length_squared() < 0.01:
        target_speed = 0.0
    var target_velocity := direction * target_speed
    var accel := ACCEL if is_on_floor() else AIR_ACCEL
    velocity.x = move_toward(velocity.x, target_velocity.x, accel * delta * 2.4)
    velocity.z = move_toward(velocity.z, target_velocity.z, accel * delta * 2.4)
    if direction.length_squared() > 0.01 and velocity.length() > 0.05:
        step_distance += velocity.length() * delta
        var step_interval := 1.45 if crouched else (2.0 if is_sprinting else 1.75)
        if step_distance >= step_interval:
            step_distance = 0.0
            footstep.emit(0.35 if crouched else (1.0 if is_sprinting else 0.62))
    else:
        step_distance = 0.0

    if direction.length_squared() > 0.1:
        if crouched:
            noise_level = 0.18
        elif is_sprinting:
            noise_level = 1.0
        else:
            noise_level = 0.58
    else:
        noise_level = 0.0

    move_and_slide()
    if is_on_floor():
        last_safe_position = global_position
    _update_view(delta, input.length())
    if global_position.y < -8.0:
        global_position = last_safe_position + Vector3(0, 0.2, 0)

func _update_view(delta: float, move_amount: float) -> void:
    var target_height := 0.86 if crouched else eye_height
    camera.position.y = lerpf(camera.position.y, target_height, delta * 10.0)
    var speed_factor := clampf(Vector2(velocity.x, velocity.z).length() / WALK_SPEED, 0.0, 1.5)
    if is_on_floor() and move_amount > 0.05:
        bob_time += delta * (8.0 + speed_factor * 4.2)
    else:
        bob_time = lerpf(bob_time, 0.0, delta * 5.0)
    var bob_y := sin(bob_time) * 0.018 * speed_factor
    var bob_x := cos(bob_time * 0.5) * 0.012 * speed_factor
    if shake_time > 0.0:
        shake_time = maxf(0.0, shake_time - delta)
        bob_x += randf_range(-shake_strength, shake_strength) * shake_time
        bob_y += randf_range(-shake_strength, shake_strength) * shake_time
    camera.position.x = lerpf(camera.position.x, bob_x, delta * 12.0)
    if view_root:
        view_root.position = Vector3(bob_x * 1.5, bob_y - (0.08 if crouched else 0.0) + sin(bob_time * 2.0) * 0.006 * speed_factor, 0)
        view_root.rotation.z = lerpf(view_root.rotation.z, -bob_x * 0.9, delta * 9.0)
        view_root.rotation.x = lerpf(view_root.rotation.x, sin(bob_time * 2.0) * 0.008 * speed_factor, delta * 8.0)

func get_noise_level() -> float:
    return noise_level

func get_eye_position() -> Vector3:
    return camera.global_position

func add_shake(strength: float, duration: float) -> void:
    shake_strength = strength
    shake_time = duration

func teleport(pos: Vector3, face_yaw: float = 0.0) -> void:
    global_position = pos
    velocity = Vector3.ZERO
    yaw = face_yaw
    pitch = 0.0
    rotation.y = yaw
    if camera:
        camera.rotation.x = 0.0
    last_safe_position = pos
