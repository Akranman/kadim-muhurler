class_name PlayerController
extends CharacterBody3D

signal seal_select_requested(seal_id: int)
signal seal_cycle_requested(delta: int)
signal hand_sign_requested(side: String)
signal cast_single_requested(side: String)
signal cast_fusion_requested()
signal look_sway(rel: Vector2)
signal dashed()
signal damaged(hp: float, max_hp: float)
signal died()

const BASE_SPEED := 7.6
const DASH_SPEED := 16.5
const DASH_DURATION := 0.18
const BASE_DASH_COOLDOWN := 1.6
const JUMP_VELOCITY := 7.4
const GRAVITY := 20.0

var camera: Camera3D
var max_hp := 100.0
var hp := 100.0
var invuln_timer := 0.0

var yaw := 0.0
var pitch := -0.04
var is_playing := false
var shake_intensity := 0.0

var _dash_timer := 0.0
var _dash_cooldown := 0.0
var _dash_dir := Vector3.FORWARD
var _stats_ref: Dictionary = {}
var _last_mouse_pos := Vector2.ZERO
var _has_mouse_pos := false
var _move_speed_current := 0.0


func _ready() -> void:
	position = Vector3(0.0, 0.05, 9.5)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.50
	cap.height = 1.75
	col.shape = cap
	col.position = Vector3(0.0, 0.875, 0.0)
	add_child(col)

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.fov = 68.0
	camera.near = 0.1
	camera.far = 120.0
	camera.position = Vector3(0.0, 1.65, 0.0)
	camera.current = true
	add_child(camera)
	_apply_camera()


func configure_stats(stats: Dictionary) -> void:
	_stats_ref = stats


func reset_player() -> void:
	position = Vector3(0.0, 0.05, 9.5)
	velocity = Vector3.ZERO
	yaw = 0.0
	pitch = -0.04
	max_hp = 100.0
	hp = 100.0
	invuln_timer = 0.0
	_dash_timer = 0.0
	_dash_cooldown = 0.0
	shake_intensity = 0.0
	_has_mouse_pos = false
	_apply_camera()


func set_playing(active: bool) -> void:
	is_playing = active
	_has_mouse_pos = false
	if active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func get_eye_position() -> Vector3:
	return camera.global_position


func get_look_direction() -> Vector3:
	return -camera.global_transform.basis.z.normalized()


func get_move_speed() -> float:
	return _move_speed_current


func get_dash_ready_ratio() -> float:
	var cd_mult: float = float(_stats_ref.get("dash_cooldown_mult", 1.0))
	var max_cd := BASE_DASH_COOLDOWN * cd_mult
	return clampf(1.0 - _dash_cooldown / max_cd, 0.0, 1.0)


func add_shake(amount: float) -> void:
	shake_intensity = minf(0.4, shake_intensity + amount)


func take_damage(amount: float) -> bool:
	if invuln_timer > 0.0 or not is_playing:
		return false
	hp = maxf(0.0, hp - amount)
	invuln_timer = 0.45
	add_shake(0.22)
	damaged.emit(hp, max_hp)
	if hp <= 0.0:
		died.emit()
	return true


func handle_gameplay_input(event: InputEvent) -> void:
	if not is_playing:
		return

	if event is InputEventMouseMotion:
		var rel: Vector2 = event.relative
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			if _has_mouse_pos:
				rel = (event.position - _last_mouse_pos).clamp(Vector2(-50, -50), Vector2(50, 50))
			else:
				rel = Vector2.ZERO
			_last_mouse_pos = event.position
			_has_mouse_pos = true
		var sens := 0.0024 if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else 0.0034
		yaw -= rel.x * sens
		pitch = clampf(pitch - rel.y * sens, -1.25, 1.25)
		look_sway.emit(rel)

	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				hand_sign_requested.emit("left")
			MOUSE_BUTTON_RIGHT:
				hand_sign_requested.emit("right")
			MOUSE_BUTTON_MIDDLE:
				seal_cycle_requested.emit(1)
			MOUSE_BUTTON_WHEEL_UP:
				seal_cycle_requested.emit(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				seal_cycle_requested.emit(1)

	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1:
				seal_select_requested.emit(0)
			KEY_2:
				seal_select_requested.emit(1)
			KEY_3:
				seal_select_requested.emit(2)
			KEY_4:
				seal_select_requested.emit(3)
			KEY_Q:
				cast_single_requested.emit("left")
			KEY_E:
				cast_single_requested.emit("right")
			KEY_F:
				cast_fusion_requested.emit()
			KEY_SHIFT:
				_try_dash()
			KEY_SPACE:
				if is_on_floor():
					velocity.y = JUMP_VELOCITY


func _try_dash() -> void:
	if _dash_cooldown > 0.0 or _dash_timer > 0.0:
		return
	var cd_mult: float = float(_stats_ref.get("dash_cooldown_mult", 1.0))
	_dash_timer = DASH_DURATION
	_dash_cooldown = BASE_DASH_COOLDOWN * cd_mult
	invuln_timer = maxf(invuln_timer, DASH_DURATION + 0.08)

	var wish := _compute_wish_dir()
	if wish.length_squared() > 0.01:
		_dash_dir = wish
	else:
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()
		_dash_dir = fwd
	dashed.emit()


func _compute_wish_dir() -> Vector3:
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var wish := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		wish += fwd
	if Input.is_physical_key_pressed(KEY_S):
		wish -= fwd
	if Input.is_physical_key_pressed(KEY_D):
		wish += right
	if Input.is_physical_key_pressed(KEY_A):
		wish -= right
	if wish.length_squared() > 0.0:
		wish = wish.normalized()
	return wish


func _physics_process(delta: float) -> void:
	invuln_timer = maxf(0.0, invuln_timer - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	shake_intensity = maxf(0.0, shake_intensity - delta * 1.4)

	if not is_playing:
		_move_speed_current = 0.0
		return

	# Arrow key look fallback (always works!)
	var turn_speed := 2.0
	if Input.is_physical_key_pressed(KEY_LEFT):
		yaw += turn_speed * delta
	if Input.is_physical_key_pressed(KEY_RIGHT):
		yaw -= turn_speed * delta
	if Input.is_physical_key_pressed(KEY_UP):
		pitch = minf(1.25, pitch + turn_speed * 0.7 * delta)
	if Input.is_physical_key_pressed(KEY_DOWN):
		pitch = maxf(-1.25, pitch - turn_speed * 0.7 * delta)

	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		velocity.x = _dash_dir.x * DASH_SPEED
		velocity.z = _dash_dir.z * DASH_SPEED
	else:
		var wish := _compute_wish_dir()
		var speed_mult: float = float(_stats_ref.get("move_speed_mult", 1.0))
		var target := wish * (BASE_SPEED * speed_mult)
		var accel := 1.0 - exp(-14.0 * delta)
		velocity.x = lerpf(velocity.x, target.x, accel)
		velocity.z = lerpf(velocity.z, target.z, accel)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	move_and_slide()
	_move_speed_current = Vector2(velocity.x, velocity.z).length()
	_apply_camera()


func _apply_camera() -> void:
	rotation.y = yaw
	var sx := randf_range(-1.0, 1.0) * shake_intensity * 0.09
	var sy := randf_range(-1.0, 1.0) * shake_intensity * 0.09
	camera.rotation = Vector3(pitch + sy, sx, 0.0)
