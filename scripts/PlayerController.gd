class_name PlayerController
extends CharacterBody3D

# Rebuilt v0.6.0 Agile Battle-Mage Controller:
# - Snappy 8.4 m/s movement with crisp acceleration/friction & responsive air control
# - Coyote time (0.12s) + Jump buffer (0.12s)
# - 19.5 m/s agile dash with kill cooldown refund hook + dynamic FOV kick & strafe roll
# - Smooth recoil kick/recovery + camera.position strictly ZERO inside _head_pivot

signal seal_select_requested(seal_id: int)
signal seal_cycle_requested(delta: int)
signal hand_sign_requested(side: String)
signal cast_single_requested(side: String)
signal cast_fusion_requested()
signal look_sway(rel: Vector2)
signal jumped()
signal landed(impact: float)
signal dashed()
signal footstep()
signal damaged(hp: float, max_hp: float)
signal died()

const SPAWN_POS := Vector3(0.0, 0.05, 16.0)
const EYE_HEIGHT := 1.65
const BASE_FOV := 68.0
const DASH_FOV := 76.0
const BASE_SPEED := 8.4
const GROUND_ACCEL := 20.0
const GROUND_FRICTION := 15.0
const AIR_ACCEL := 7.0
const DASH_SPEED := 19.5
const DASH_DURATION := 0.17
const BASE_DASH_COOLDOWN := 1.4
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.12
const JUMP_VELOCITY := 7.8
const GRAVITY := 21.0

var _head_pivot: Node3D
var camera: Camera3D
var max_hp := 100.0
var hp := 100.0
var invuln_timer := 0.0

var yaw := 0.0
var pitch := -0.03
var is_playing := false
var shake_intensity := 0.0

var _dash_timer := 0.0
var _dash_cooldown := 0.0
var _dash_dir := Vector3.FORWARD
var _stats_ref: Dictionary = {}
var _last_mouse_pos := Vector2.ZERO
var _has_mouse_pos := false
var _move_speed_current := 0.0
var _stride_phase := 0.0
var _last_step_half := 0
var _land_dip := 0.0
var _strafe_tilt := 0.0
var _was_on_floor := true
var _prev_vy := 0.0
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _fov_kick := 0.0
var _recoil_pitch := 0.0


func _ready() -> void:
	# Layer 2 = Player, Mask 1 = Arena static geometry
	collision_layer = 2
	collision_mask = 1
	position = SPAWN_POS
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.50
	cap.height = 1.75
	col.shape = cap
	col.position = Vector3(0.0, 0.875, 0.0)
	add_child(col)

	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	add_child(_head_pivot)

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.fov = BASE_FOV
	camera.near = 0.08
	camera.far = 220.0
	camera.position = Vector3.ZERO
	camera.current = false
	_head_pivot.add_child(camera)
	_apply_camera()


func configure_stats(stats: Dictionary) -> void:
	_stats_ref = stats


func reset_player() -> void:
	position = SPAWN_POS
	velocity = Vector3.ZERO
	yaw = 0.0
	pitch = -0.03
	max_hp = 100.0
	hp = 100.0
	invuln_timer = 0.0
	_dash_timer = 0.0
	_dash_cooldown = 0.0
	shake_intensity = 0.0
	_fov_kick = 0.0
	_recoil_pitch = 0.0
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_has_mouse_pos = false
	_move_speed_current = 0.0
	_stride_phase = 0.0
	_last_step_half = 0
	_land_dip = 0.0
	_strafe_tilt = 0.0
	_was_on_floor = true
	_prev_vy = 0.0
	if _head_pivot != null:
		_head_pivot.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	if camera != null:
		camera.position = Vector3.ZERO
		camera.fov = BASE_FOV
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


func get_hand_world_origin(side: String) -> Vector3:
	var eye := get_eye_position()
	var fwd := get_look_direction()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	var x_off := -0.34 if side == "left" else (0.34 if side == "right" else 0.0)
	return eye + fwd * 0.68 + right * x_off + up * -0.22


func get_move_speed() -> float:
	return _move_speed_current


func get_vertical_velocity() -> float:
	return velocity.y


func is_dashing() -> bool:
	return _dash_timer > 0.0


func get_dash_ready_ratio() -> float:
	var cd_mult: float = float(_stats_ref.get("dash_cooldown_mult", 1.0))
	var max_cd := maxf(0.25, BASE_DASH_COOLDOWN * cd_mult)
	return clampf(1.0 - _dash_cooldown / max_cd, 0.0, 1.0)


func refund_dash_cooldown(fraction: float) -> void:
	var cd_mult: float = float(_stats_ref.get("dash_cooldown_mult", 1.0))
	var max_cd := BASE_DASH_COOLDOWN * cd_mult
	_dash_cooldown = maxf(0.0, _dash_cooldown - max_cd * clampf(fraction, 0.0, 1.0))


func add_shake(amount: float) -> void:
	shake_intensity = minf(0.45, shake_intensity + amount)


func add_fov_kick(delta_fov: float) -> void:
	_fov_kick = clampf(_fov_kick + delta_fov, -6.5, 11.0)


func add_recoil(pitch_kick: float, shake: float = 0.0) -> void:
	_recoil_pitch = clampf(_recoil_pitch + pitch_kick, -0.06, 0.14)
	if shake > 0.0:
		add_shake(shake)


func take_damage(amount: float) -> bool:
	if invuln_timer > 0.0 or not is_playing:
		return false
	hp = maxf(0.0, hp - amount)
	invuln_timer = 0.45
	add_shake(0.24)
	add_fov_kick(-3.0)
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
			KEY_F, KEY_R:
				cast_fusion_requested.emit()
			KEY_SHIFT:
				_try_dash()
			KEY_SPACE:
				_jump_buffer_timer = JUMP_BUFFER_TIME


func _try_dash() -> void:
	if _dash_cooldown > 0.0 or _dash_timer > 0.0:
		return
	var cd_mult: float = float(_stats_ref.get("dash_cooldown_mult", 1.0))
	_dash_timer = DASH_DURATION
	_dash_cooldown = BASE_DASH_COOLDOWN * cd_mult
	invuln_timer = maxf(invuln_timer, DASH_DURATION + 0.09)
	add_fov_kick(6.0)

	var wish := _compute_wish_dir()
	if wish.length_squared() > 0.01:
		_dash_dir = wish
	else:
		_dash_dir = Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()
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
	if not is_playing:
		return

	invuln_timer = maxf(0.0, invuln_timer - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var on_floor_now := is_on_floor()
	if on_floor_now:
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	var wish := _compute_wish_dir()
	var spd_mult: float = float(_stats_ref.get("move_speed_mult", 1.0))
	var target_spd := BASE_SPEED * spd_mult

	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		velocity.x = _dash_dir.x * DASH_SPEED
		velocity.z = _dash_dir.z * DASH_SPEED
	else:
		var target_vx := wish.x * target_spd
		var target_vz := wish.z * target_spd
		var accel := (GROUND_ACCEL if wish.length_squared() > 0.01 else GROUND_FRICTION) if on_floor_now else AIR_ACCEL
		var blend := 1.0 - exp(-accel * delta)
		velocity.x = lerpf(velocity.x, target_vx, blend)
		velocity.z = lerpf(velocity.z, target_vz, blend)

	# Jump with coyote time + jump input buffer
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		on_floor_now = false
		jumped.emit()

	if not on_floor_now:
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	_prev_vy = velocity.y
	move_and_slide()

	global_position.x = clampf(global_position.x, -DungeonArena.PLAYABLE_LIMIT, DungeonArena.PLAYABLE_LIMIT)
	global_position.z = clampf(global_position.z, -DungeonArena.PLAYABLE_LIMIT, DungeonArena.PLAYABLE_LIMIT)

	var now_floor := is_on_floor()
	if not _was_on_floor and now_floor:
		var impact := clampf(-_prev_vy / 12.0, 0.2, 1.0)
		_land_dip = -0.14 * impact
		add_shake(0.04 * impact)
		landed.emit(impact)
	_was_on_floor = now_floor

	_move_speed_current = Vector2(velocity.x, velocity.z).length()
	if now_floor and _move_speed_current > 1.5 and _dash_timer <= 0.0:
		_stride_phase += delta * (7.2 + _move_speed_current * 0.48)
		var step_half := int(floor(_stride_phase / PI))
		if step_half != _last_step_half:
			_last_step_half = step_half
			footstep.emit()

	_land_dip = lerpf(_land_dip, 0.0, 1.0 - exp(-13.0 * delta))
	shake_intensity = maxf(0.0, shake_intensity - delta * 1.9)
	_fov_kick = lerpf(_fov_kick, 0.0, 1.0 - exp(-8.5 * delta))
	_recoil_pitch = lerpf(_recoil_pitch, 0.0, 1.0 - exp(-14.0 * delta))

	var strafe := 0.0
	if Input.is_physical_key_pressed(KEY_D):
		strafe -= 1.0
	if Input.is_physical_key_pressed(KEY_A):
		strafe += 1.0
	var tilt_target := strafe * (0.072 if _dash_timer > 0.0 else 0.024)
	_strafe_tilt = lerpf(_strafe_tilt, tilt_target, 1.0 - exp(-11.0 * delta))

	_apply_camera()


func _apply_camera() -> void:
	if _head_pivot == null or camera == null:
		return
	var walk_amp := minf(1.0, _move_speed_current / BASE_SPEED) if is_on_floor() else 0.0
	var bob_y := absf(sin(_stride_phase)) * 0.044 * walk_amp
	var sx := (randf() * 2.0 - 1.0) * shake_intensity * 0.065
	var sy := (randf() * 2.0 - 1.0) * shake_intensity * 0.065

	_head_pivot.position = Vector3(sx, EYE_HEIGHT + bob_y + _land_dip + sy, 0.0)
	_head_pivot.rotation = Vector3(clampf(pitch + _recoil_pitch, -1.28, 1.28), yaw, _strafe_tilt)
	camera.position = Vector3.ZERO
	var base_target := DASH_FOV if _dash_timer > 0.0 else BASE_FOV
	camera.fov = lerpf(camera.fov, clampf(base_target + _fov_kick, 56.0, 86.0), 0.24)
