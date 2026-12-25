class_name HandsViewModel
extends Node3D

const LEFT_HAND_SCENE := preload("res://models/hands/left.glb")
const RIGHT_HAND_SCENE := preload("res://models/hands/right.glb")

const FINGERS := ["index-finger", "middle-finger", "ring-finger", "pinky-finger"]

const SIGN_SNAP_DUR := 0.18
const SYNTH_TOTAL_DUR := 0.54
const SYNTH_HOLD_SPLIT := 0.28
const CAST_SINGLE_DUR := 0.34
const FUSION_DUR := 0.48

const SEAL_POSES := {
	"idle": {
		"wrist_offset": Vector3.ZERO,
		"wrist_rot": Vector3.ZERO,
		"fingers": {
			"thumb": [0.10, 0.12, 0.10],
			"index-finger": [0.18, 0.22, 0.14],
			"middle-finger": [0.22, 0.26, 0.16],
			"ring-finger": [0.28, 0.32, 0.20],
			"pinky-finger": [0.34, 0.36, 0.22],
		},
		"spread": {"index-finger": 0.04, "middle-finger": 0.0, "ring-finger": -0.04, "pinky-finger": -0.08},
	},
	0: {
		# KUVVET — Open palm thrust, fanned fingers
		"wrist_offset": Vector3(0.015, 0.028, -0.035),
		"wrist_rot": Vector3(-0.34, 0.05, 0.02),
		"fingers": {
			"thumb": [-0.10, -0.06, -0.04],
			"index-finger": [-0.08, -0.05, -0.03],
			"middle-finger": [-0.08, -0.05, -0.03],
			"ring-finger": [-0.08, -0.05, -0.03],
			"pinky-finger": [-0.08, -0.05, -0.03],
		},
		"spread": {"index-finger": 0.22, "middle-finger": 0.05, "ring-finger": -0.10, "pinky-finger": -0.26},
	},
	1: {
		# ALEV — Two-finger sword seal
		"wrist_offset": Vector3(0.018, 0.038, -0.045),
		"wrist_rot": Vector3(-0.16, 0.14, 0.12),
		"fingers": {
			"thumb": [0.65, 0.75, 0.55],
			"index-finger": [-0.06, -0.02, 0.0],
			"middle-finger": [-0.06, -0.02, 0.0],
			"ring-finger": [1.34, 1.44, 1.08],
			"pinky-finger": [1.38, 1.46, 1.12],
		},
		"spread": {"index-finger": -0.03, "middle-finger": 0.03, "ring-finger": -0.05, "pinky-finger": -0.08},
	},
	2: {
		# ŞOK — Lightning prong seal (index + pinky extended)
		"wrist_offset": Vector3(0.022, 0.034, -0.04),
		"wrist_rot": Vector3(-0.24, -0.10, -0.10),
		"fingers": {
			"thumb": [0.65, 0.75, 0.55],
			"index-finger": [-0.06, 0.02, 0.0],
			"middle-finger": [1.36, 1.44, 1.05],
			"ring-finger": [1.36, 1.44, 1.05],
			"pinky-finger": [-0.06, 0.02, 0.0],
		},
		"spread": {"index-finger": 0.18, "middle-finger": 0.0, "ring-finger": 0.0, "pinky-finger": -0.22},
	},
	3: {
		# GÖLGE — Void grasping claw
		"wrist_offset": Vector3(0.012, 0.022, -0.03),
		"wrist_rot": Vector3(-0.46, 0.04, 0.06),
		"fingers": {
			"thumb": [0.38, 0.52, 0.42],
			"index-finger": [0.60, 1.08, 0.94],
			"middle-finger": [0.64, 1.12, 0.96],
			"ring-finger": [0.66, 1.14, 0.96],
			"pinky-finger": [0.68, 1.14, 0.96],
		},
		"spread": {"index-finger": 0.24, "middle-finger": 0.05, "ring-finger": -0.10, "pinky-finger": -0.24},
	},
	"cradle": {
		# Active spell-holding palm cradle
		"wrist_offset": Vector3(0.018, -0.008, -0.02),
		"wrist_rot": Vector3(-0.34, -0.12, 0.36),
		"fingers": {
			"thumb": [0.22, 0.28, 0.18],
			"index-finger": [0.32, 0.44, 0.32],
			"middle-finger": [0.36, 0.48, 0.36],
			"ring-finger": [0.40, 0.52, 0.38],
			"pinky-finger": [0.44, 0.54, 0.40],
		},
		"spread": {"index-finger": 0.14, "middle-finger": 0.03, "ring-finger": -0.08, "pinky-finger": -0.18},
	},
	"cast_release": {
		# Open-palm blast projection for [Q] / [E]
		"wrist_offset": Vector3(0.01, 0.035, -0.09),
		"wrist_rot": Vector3(-0.52, 0.04, -0.06),
		"fingers": {
			"thumb": [-0.10, -0.06, -0.04],
			"index-finger": [-0.10, -0.06, -0.04],
			"middle-finger": [-0.10, -0.06, -0.04],
			"ring-finger": [-0.10, -0.06, -0.04],
			"pinky-finger": [-0.10, -0.06, -0.04],
		},
		"spread": {"index-finger": 0.22, "middle-finger": 0.05, "ring-finger": -0.10, "pinky-finger": -0.24},
	},
	"fusion_charge": {
		# Inward cupped compression during first 36% of [F]
		"wrist_offset": Vector3(0.11, 0.04, -0.03),
		"wrist_rot": Vector3(-0.26, 0.28, 0.44),
		"fingers": {
			"thumb": [0.42, 0.58, 0.46],
			"index-finger": [0.42, 0.62, 0.48],
			"middle-finger": [0.42, 0.62, 0.48],
			"ring-finger": [0.42, 0.62, 0.48],
			"pinky-finger": [0.42, 0.62, 0.48],
		},
		"spread": {"index-finger": 0.12, "middle-finger": 0.02, "ring-finger": -0.06, "pinky-finger": -0.14},
	},
	"fusion_blast": {
		# Twin-hand flared open projection during remaining 64% of [F]
		"wrist_offset": Vector3(0.08, 0.045, -0.13),
		"wrist_rot": Vector3(-0.56, 0.08, 0.12),
		"fingers": {
			"thumb": [-0.12, -0.08, -0.04],
			"index-finger": [-0.12, -0.08, -0.04],
			"middle-finger": [-0.12, -0.08, -0.04],
			"ring-finger": [-0.12, -0.08, -0.04],
			"pinky-finger": [-0.12, -0.08, -0.04],
		},
		"spread": {"index-finger": 0.26, "middle-finger": 0.07, "ring-finger": -0.10, "pinky-finger": -0.26},
	},
}

var left_rig: Dictionary = {}
var right_rig: Dictionary = {}
var _bridge_sprite: Sprite3D
var _glow_tex: GradientTexture2D
var _ring_tex: GradientTexture2D

var _sway := Vector2.ZERO
var _bob_phase := 0.0
var _time := 0.0
var _air_offset_y := 0.0
var _land_bounce_y := 0.0

var _sign_left_timer := 0.0
var _sign_right_timer := 0.0
var _synthesis_timer := 0.0
var _synth_left_seal := 0
var _synth_right_seal := 0
var _synth_target_slot := "left"
var _synth_color := Color("#f2cf84")

var _cast_left_timer := 0.0
var _cast_right_timer := 0.0
var _fusion_timer := 0.0
var _fusion_color := Color("#f2cf84")

var left_seal_pose: Variant = "idle"
var right_seal_pose: Variant = "idle"
var left_spell_color: Variant = null
var right_spell_color: Variant = null


func _ready() -> void:
	_glow_tex = _create_glow_tex()
	_ring_tex = _create_ring_tex()
	_setup_lighting()

	left_rig = _build_hand_rig(LEFT_HAND_SCENE, true)
	right_rig = _build_hand_rig(RIGHT_HAND_SCENE, false)
	add_child(left_rig["anchor"])
	add_child(right_rig["anchor"])

	_bridge_sprite = Sprite3D.new()
	_bridge_sprite.texture = _glow_tex
	_bridge_sprite.pixel_size = 0.0024
	_bridge_sprite.position = Vector3(0.0, -0.09, -0.32)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bmat.albedo_texture = _glow_tex
	bmat.albedo_color = Color(0.95, 0.81, 0.52, 0.0)
	bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_bridge_sprite.material_override = bmat
	add_child(_bridge_sprite)


func _setup_lighting() -> void:
	var cam := Camera3D.new()
	cam.name = "ViewmodelCamera"
	cam.fov = 50.0
	cam.near = 0.01
	cam.far = 5.0
	cam.current = true
	add_child(cam)

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#dfd3c3")
	env.ambient_light_energy = 0.98
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var key := DirectionalLight3D.new()
	key.light_color = Color("#ffe7c2")
	key.light_energy = 1.72
	key.position = Vector3(0.6, 1.1, 0.8)
	key.look_at_from_position(key.position, Vector3(0.0, -0.1, -0.35), Vector3.UP)
	add_child(key)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#7cc4ff")
	rim.light_energy = 0.92
	rim.position = Vector3(-0.9, 0.4, -0.6)
	rim.look_at_from_position(rim.position, Vector3(0.0, -0.1, -0.35), Vector3.UP)
	add_child(rim)


func _create_glow_tex() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.32, Color(1.0, 1.0, 1.0, 0.72))
	grad.set_offset(grad.get_point_count() - 1, 1.0)
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = grad
	tex.width = 128
	tex.height = 128
	return tex


func _create_ring_tex() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.58, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.72, Color(1.0, 1.0, 1.0, 0.92))
	grad.add_point(0.84, Color(1.0, 1.0, 1.0, 0.35))
	grad.add_point(0.92, Color(1.0, 1.0, 1.0, 0.85))
	grad.set_offset(grad.get_point_count() - 1, 1.0)
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = grad
	tex.width = 128
	tex.height = 128
	return tex


func _find_first_of_type(root: Node, target_class: String) -> Node:
	if root.is_class(target_class):
		return root
	for child in root.get_children():
		var res := _find_first_of_type(child, target_class)
		if res != null:
			return res
	return null


func _collect_meshes(root: Node, out_list: Array[MeshInstance3D]) -> void:
	if root is MeshInstance3D:
		out_list.append(root)
	for child in root.get_children():
		_collect_meshes(child, out_list)


func _build_hand_rig(scene: PackedScene, is_left: bool) -> Dictionary:
	var sign_val := -1.0 if is_left else 1.0
	var anchor := Node3D.new()
	var base_pos := Vector3(sign_val * 0.205, -0.15, -0.35)
	anchor.position = base_pos

	var pivot := Node3D.new()
	anchor.add_child(pivot)

	var model_root := scene.instantiate() as Node3D

	# Upright symmetrical FPS framing using orthonormal Basis (zero negative scale)
	var dir_fingers := Vector3(-sign_val * 0.14, 0.86, -0.49).normalized()
	var y_axis := -dir_fingers
	var dir_palm := Vector3(-sign_val * 0.62, 0.24, -0.74).normalized()
	var x_raw := dir_palm if is_left else -dir_palm
	var x_axis := (x_raw - y_axis * x_raw.dot(y_axis)).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	model_root.transform.basis = Basis(x_axis, y_axis, z_axis).scaled(Vector3.ONE * 1.24)

	pivot.add_child(model_root)

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color("#d8a282")
	skin_mat.roughness = 0.54
	skin_mat.metallic = 0.08
	skin_mat.emission_enabled = true
	skin_mat.emission = Color.BLACK
	skin_mat.emission_energy_multiplier = 0.0

	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(model_root, meshes)
	for m in meshes:
		m.extra_cull_margin = 2.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = skin_mat

	var skel := _find_first_of_type(model_root, "Skeleton3D") as Skeleton3D
	var bone_idx: Dictionary = {}
	var g_rest: Dictionary = {}
	var local_rest: Dictionary = {}
	var cur_delta: Dictionary = {}
	var chains: Array[Array] = [
		["wrist", "thumb-metacarpal", "thumb-phalanx-proximal", "thumb-phalanx-distal", "thumb-tip"],
	]
	for f in FINGERS:
		chains.append([
			"wrist",
			"%s-metacarpal" % f,
			"%s-phalanx-proximal" % f,
			"%s-phalanx-intermediate" % f,
			"%s-phalanx-distal" % f,
			"%s-tip" % f,
		])

	if skel != null:
		for i in range(skel.get_bone_count()):
			var bname := skel.get_bone_name(i)
			bone_idx[bname] = i
			g_rest[bname] = skel.get_bone_global_rest(i)
			cur_delta[bname] = Quaternion.IDENTITY

		for chain in chains:
			for ci in range(1, chain.size()):
				var p_name: String = chain[ci - 1]
				var c_name: String = chain[ci]
				if g_rest.has(p_name) and g_rest.has(c_name):
					local_rest[c_name] = (g_rest[p_name] as Transform3D).affine_inverse() * (g_rest[c_name] as Transform3D)

	# Held spell palm orb (additive radial sprites + light + orbiting sparks)
	var orb_group := Node3D.new()
	orb_group.position = Vector3(-sign_val * 0.036, 0.112, -0.025)
	anchor.add_child(orb_group)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	core_mat.albedo_texture = _glow_tex
	core_mat.albedo_color = Color(1, 1, 1, 0)
	core_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var orb_core := Sprite3D.new()
	orb_core.texture = _glow_tex
	orb_core.pixel_size = 0.00078
	orb_core.material_override = core_mat
	orb_group.add_child(orb_core)

	var halo_mat := core_mat.duplicate() as StandardMaterial3D
	var orb_halo := Sprite3D.new()
	orb_halo.texture = _glow_tex
	orb_halo.pixel_size = 0.00168
	orb_halo.material_override = halo_mat
	orb_group.add_child(orb_halo)

	# Spinning geometric seal rune ring displayed in front of palm during seal gestures
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_mat.albedo_texture = _ring_tex
	ring_mat.albedo_color = Color(1, 1, 1, 0)
	ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var seal_ring := Sprite3D.new()
	seal_ring.texture = _ring_tex
	seal_ring.pixel_size = 0.0014
	seal_ring.position = Vector3(-sign_val * 0.03, 0.10, -0.055)
	seal_ring.material_override = ring_mat
	anchor.add_child(seal_ring)

	var palm_light := OmniLight3D.new()
	palm_light.light_energy = 0.0
	palm_light.omni_range = 1.5
	palm_light.omni_attenuation = 1.8
	palm_light.position = orb_group.position
	anchor.add_child(palm_light)

	var sparks := CPUParticles3D.new()
	sparks.amount = 16
	sparks.lifetime = 0.65
	sparks.emitting = false
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.048
	sparks.gravity = Vector3.ZERO
	sparks.orbit_velocity_min = 0.65
	sparks.orbit_velocity_max = 1.35
	sparks.initial_velocity_min = 0.02
	sparks.initial_velocity_max = 0.075
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.albedo_texture = _glow_tex
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var squad := QuadMesh.new()
	squad.size = Vector2(0.024, 0.024)
	squad.material = smat
	sparks.mesh = squad
	orb_group.add_child(sparks)

	return {
		"is_left": is_left,
		"sign": sign_val,
		"anchor": anchor,
		"pivot": pivot,
		"base_pos": base_pos,
		"skeleton": skel,
		"bone_idx": bone_idx,
		"g_rest": g_rest,
		"local_rest": local_rest,
		"cur_delta": cur_delta,
		"chains": chains,
		"skin_mat": skin_mat,
		"orb_core": orb_core,
		"core_mat": core_mat,
		"orb_halo": orb_halo,
		"halo_mat": halo_mat,
		"seal_ring": seal_ring,
		"ring_mat": ring_mat,
		"palm_light": palm_light,
		"sparks": sparks,
		"spark_mat": smat,
		"cur_emissive": Color.BLACK,
		"emissive_power": 0.0,
	}


func get_bone_count(is_left: bool) -> int:
	var rig := left_rig if is_left else right_rig
	var skel: Skeleton3D = rig.get("skeleton")
	return skel.get_bone_count() if skel != null else 0


func add_look_sway(rel: Vector2) -> void:
	_sway.x = clampf(_sway.x - rel.x * 0.00018, -0.028, 0.028)
	_sway.y = clampf(_sway.y + rel.y * 0.00018, -0.022, 0.022)


func trigger_jump_impulse() -> void:
	_air_offset_y = -0.026


func trigger_land_impulse(impact: float) -> void:
	_land_bounce_y = -0.036 * clampf(impact, 0.2, 1.0)


func set_pending_seals(left_seal: Variant, right_seal: Variant) -> void:
	left_seal_pose = "idle" if left_seal == null else int(left_seal)
	right_seal_pose = "idle" if right_seal == null else int(right_seal)


func set_held_spells(left_spell: Variant, right_spell: Variant) -> void:
	left_spell_color = left_spell["color"] if left_spell != null else null
	right_spell_color = right_spell["color"] if right_spell != null else null


func trigger_hand_sign(side: String, _seal_id: int) -> void:
	if _synthesis_timer <= 0.0:
		pass
	if side == "left":
		_sign_left_timer = SIGN_SNAP_DUR
	else:
		_sign_right_timer = SIGN_SNAP_DUR


func trigger_dual_seal_synthesis(left_seal: int, right_seal: int, target_slot: String, spell_color: Color) -> void:
	_synthesis_timer = SYNTH_TOTAL_DUR
	_synth_left_seal = left_seal
	_synth_right_seal = right_seal
	_synth_target_slot = target_slot
	_synth_color = spell_color


func trigger_single_cast(side: String) -> void:
	_synthesis_timer = 0.0
	if side == "left":
		_cast_left_timer = CAST_SINGLE_DUR
	else:
		_cast_right_timer = CAST_SINGLE_DUR


func trigger_fusion_cast(color: Color) -> void:
	_synthesis_timer = 0.0
	_cast_left_timer = 0.0
	_cast_right_timer = 0.0
	_fusion_timer = FUSION_DUR
	_fusion_color = color


func _resolve_effective_pose(is_left: bool) -> Variant:
	if _fusion_timer > 0.0:
		var norm := 1.0 - _fusion_timer / FUSION_DUR
		return "fusion_charge" if norm < 0.36 else "fusion_blast"

	var cast_t := _cast_left_timer if is_left else _cast_right_timer
	if cast_t > 0.0:
		var norm := 1.0 - cast_t / CAST_SINGLE_DUR
		if norm >= 0.25:
			return "cast_release"

	if _synthesis_timer > 0.0:
		var elapsed := SYNTH_TOTAL_DUR - _synthesis_timer
		if elapsed < SYNTH_HOLD_SPLIT:
			return _synth_left_seal if is_left else _synth_right_seal
		var has_spell: bool = (left_spell_color != null) if is_left else (right_spell_color != null)
		return "cradle" if has_spell else "idle"

	var pending_pose: Variant = left_seal_pose if is_left else right_seal_pose
	if pending_pose is int:
		return pending_pose

	var has_held: bool = (left_spell_color != null) if is_left else (right_spell_color != null)
	if has_held:
		return "cradle"
	return "idle"


func get_effective_pose_keys() -> Dictionary:
	return {
		"left": _resolve_effective_pose(true),
		"right": _resolve_effective_pose(false),
	}


func update_hands(delta: float, move_speed: float, vertical_vel: float = 0.0, is_dashing: bool = false) -> void:
	_time += delta
	_bob_phase += delta * (6.2 + move_speed * 0.55)
	_sway *= exp(-10.0 * delta)
	_air_offset_y = lerpf(_air_offset_y, clampf(-vertical_vel * 0.0032, -0.025, 0.025), 1.0 - exp(-10.0 * delta))
	_land_bounce_y = lerpf(_land_bounce_y, 0.0, 1.0 - exp(-12.0 * delta))

	_sign_left_timer = maxf(0.0, _sign_left_timer - delta)
	_sign_right_timer = maxf(0.0, _sign_right_timer - delta)
	_synthesis_timer = maxf(0.0, _synthesis_timer - delta)
	_cast_left_timer = maxf(0.0, _cast_left_timer - delta)
	_cast_right_timer = maxf(0.0, _cast_right_timer - delta)
	_fusion_timer = maxf(0.0, _fusion_timer - delta)

	var left_eff: Variant = _resolve_effective_pose(true)
	var right_eff: Variant = _resolve_effective_pose(false)

	_update_single_rig(left_rig, left_eff, left_spell_color, delta, move_speed, _sign_left_timer, _cast_left_timer, is_dashing)
	_update_single_rig(right_rig, right_eff, right_spell_color, delta, move_speed, _sign_right_timer, _cast_right_timer, is_dashing)

	var bmat := _bridge_sprite.material_override as StandardMaterial3D
	if _fusion_timer > 0.0:
		var norm := 1.0 - _fusion_timer / FUSION_DUR
		var p := sin(minf(1.0, norm / 0.45) * PI) if norm < 0.36 else maxf(0.0, 1.0 - (norm - 0.36) / 0.64)
		bmat.albedo_color = Color(_fusion_color.r, _fusion_color.g, _fusion_color.b, p * 0.95)
		_bridge_sprite.scale = Vector3(1.65 * (0.4 + p), 1.3 * (0.4 + p), 1.0)
	elif _synthesis_timer > 0.0:
		var elapsed := SYNTH_TOTAL_DUR - _synthesis_timer
		if elapsed >= SYNTH_HOLD_SPLIT:
			var c_t := (elapsed - SYNTH_HOLD_SPLIT) / (SYNTH_TOTAL_DUR - SYNTH_HOLD_SPLIT)
			var p := sin(c_t * PI)
			bmat.albedo_color = Color(_synth_color.r, _synth_color.g, _synth_color.b, p * 0.88)
			_bridge_sprite.scale = Vector3(1.25 * p, 0.95 * p, 1.0)
		else:
			var h_t := elapsed / SYNTH_HOLD_SPLIT
			bmat.albedo_color = Color(_synth_color.r, _synth_color.g, _synth_color.b, h_t * 0.36)
			_bridge_sprite.scale = Vector3(0.75 * h_t, 0.55 * h_t, 1.0)
	else:
		bmat.albedo_color = Color(1, 1, 1, 0)


func _update_single_rig(
	rig: Dictionary,
	pose_key: Variant,
	spell_color: Variant,
	delta: float,
	move_speed: float,
	sign_timer: float,
	cast_timer: float,
	is_dashing: bool
) -> void:
	if rig.is_empty():
		return
	var is_left: bool = rig["is_left"]
	var sign_val: float = rig["sign"]
	var pose: Dictionary = SEAL_POSES.get(pose_key, SEAL_POSES["idle"])
	var finger_speed := 26.0 if (sign_timer > 0.0 or cast_timer > 0.0 or _fusion_timer > 0.0) else 16.0
	var alpha := 1.0 - exp(-finger_speed * delta)
	var breathe := 0.04 * sin(_time * 4.2 + (0.0 if is_left else 1.3)) if (pose_key is String and pose_key == "cradle") else 0.0

	var skel: Skeleton3D = rig["skeleton"]
	if skel != null and rig["g_rest"].has("wrist"):
		var cur_delta: Dictionary = rig["cur_delta"]
		var fingers_dict: Dictionary = pose["fingers"]
		var spread_dict: Dictionary = pose["spread"]

		# Thumb curl across palm: compound X + Y + Z rotation tailored to left/right GLB rest axes
		var thumb_angles: Array = fingers_dict["thumb"]
		var thumb_names := ["thumb-metacarpal", "thumb-phalanx-proximal", "thumb-phalanx-distal"]
		var thumb_spread := 0.16 * sign_val if (pose_key is int and pose_key == 0) else (0.22 * sign_val if (pose_key is int and pose_key == 3) else -0.06 * sign_val)
		for i in range(3):
			var bn: String = thumb_names[i]
			if cur_delta.has(bn):
				var c_val := float(thumb_angles[i]) + breathe * 0.5
				var tgt: Quaternion
				if i == 0:
					tgt = Quaternion.from_euler(Vector3(-c_val * 0.55, thumb_spread - sign_val * c_val * 0.45, -sign_val * c_val * 0.20))
				else:
					tgt = Quaternion.from_euler(Vector3(-c_val * 0.78, -sign_val * c_val * 0.68, 0.0))
				cur_delta[bn] = (cur_delta[bn] as Quaternion).slerp(tgt, alpha)

		for f in FINGERS:
			var angs: Array = fingers_dict[f]
			var sp: float = float(spread_dict.get(f, 0.0)) * (1.0 if is_left else -1.0)
			var jnames := [
				"%s-phalanx-proximal" % f,
				"%s-phalanx-intermediate" % f,
				"%s-phalanx-distal" % f,
			]
			for i in range(3):
				var bn: String = jnames[i]
				if cur_delta.has(bn):
					var f_ang := float(angs[i]) + breathe
					var tgt := Quaternion.from_euler(Vector3(-f_ang, sp if i == 0 else 0.0, 0.0))
					cur_delta[bn] = (cur_delta[bn] as Quaternion).slerp(tgt, alpha)

		# Forward Kinematics evaluation top-down from wrist (since GLB bones are flat parent=-1)
		var g_pose: Dictionary = {"wrist": rig["g_rest"]["wrist"]}
		var bone_idx: Dictionary = rig["bone_idx"]
		var local_rest: Dictionary = rig["local_rest"]

		var wi: int = bone_idx["wrist"]
		var wt: Transform3D = g_pose["wrist"]
		skel.set_bone_pose_position(wi, wt.origin)
		skel.set_bone_pose_rotation(wi, wt.basis.get_rotation_quaternion())

		for chain in rig["chains"]:
			for ci in range(1, chain.size()):
				var p_name: String = chain[ci - 1]
				var c_name: String = chain[ci]
				if not g_pose.has(p_name) or not local_rest.has(c_name):
					continue
				var lr: Transform3D = local_rest[c_name]
				var dq: Quaternion = cur_delta.get(c_name, Quaternion.IDENTITY)
				var step := Transform3D(lr.basis * Basis(dq), lr.origin)
				var gp: Transform3D = (g_pose[p_name] as Transform3D) * step
				g_pose[c_name] = gp
				var idx: int = bone_idx[c_name]
				skel.set_bone_pose_position(idx, gp.origin)
				skel.set_bone_pose_rotation(idx, gp.basis.get_rotation_quaternion())

	# Procedural anchor motion
	var bp: Vector3 = rig["base_pos"]
	var woff: Vector3 = pose["wrist_offset"]
	var wrot: Vector3 = pose["wrist_rot"]
	var idle_x := sin(_time * 1.45 + (0.0 if is_left else 1.1)) * 0.005
	var idle_y := cos(_time * 1.85 + (0.0 if is_left else 0.7)) * 0.006
	var walk_amp := minf(1.0, move_speed / 7.5)
	var bob_x := sin(_bob_phase) * 0.012 * walk_amp
	var bob_y := absf(cos(_bob_phase)) * 0.014 * walk_amp

	var tx := bp.x + woff.x * -sign_val + idle_x + bob_x + _sway.x
	var ty := bp.y + woff.y + idle_y - bob_y + _sway.y + _air_offset_y + _land_bounce_y
	var tz := bp.z + woff.z

	var rx := wrot.x
	var ry := wrot.y * -sign_val
	var rz := wrot.z * -sign_val

	if is_dashing:
		tz += 0.038
		ty -= 0.018
		rx += 0.16

	# Snappy mudra sign wind-up & pop
	if sign_timer > 0.0:
		var snorm := 1.0 - sign_timer / SIGN_SNAP_DUR
		if snorm < 0.35:
			var dip := sin((snorm / 0.35) * PI)
			ty -= 0.036 * dip
			rx += 0.22 * dip
		else:
			var pop := sin(((snorm - 0.35) / 0.65) * PI)
			ty += 0.042 * pop
			tz -= 0.025 * pop
			rz += sign_val * 0.18 * pop

	# Stage 2 of Dual-Seal Synthesis: Resonance Clasp sweep inward
	if _synthesis_timer > 0.0:
		var elapsed := SYNTH_TOTAL_DUR - _synthesis_timer
		if elapsed >= SYNTH_HOLD_SPLIT:
			var c_t := (elapsed - SYNTH_HOLD_SPLIT) / (SYNTH_TOTAL_DUR - SYNTH_HOLD_SPLIT)
			var p := sin(c_t * PI)
			tx += -sign_val * 0.095 * p
			ty += 0.048 * p
			rz += sign_val * 0.38 * p

	# Expressive Single Cast [Q]/[E]: pull-back wind-up -> forward blast thrust
	if cast_timer > 0.0:
		var norm := 1.0 - cast_timer / CAST_SINGLE_DUR
		if norm < 0.25:
			var wu := sin((norm / 0.25) * PI * 0.5)
			tz += 0.04 * wu
			rx += 0.18 * wu
		else:
			var push := sin(((norm - 0.25) / 0.75) * PI)
			tz -= 0.15 * push
			ty += 0.045 * push
			rx -= 0.44 * push

	# Expressive Two-Hand Fusion Cast [F]: inward compression -> twin blast release
	if _fusion_timer > 0.0:
		var norm := 1.0 - _fusion_timer / FUSION_DUR
		if norm < 0.36:
			var pull := norm / 0.36
			tx = lerpf(tx, sign_val * 0.06, pull)
			ty += 0.055 * pull
			tz -= 0.02 * pull
			rz += sign_val * 0.42 * pull
		else:
			var push := sin(((norm - 0.36) / 0.64) * PI)
			tx = lerpf(tx, sign_val * 0.085, push)
			ty += 0.052 * push
			tz -= 0.185 * push
			rx -= 0.46 * push

	var anchor: Node3D = rig["anchor"]
	var pivot: Node3D = rig["pivot"]
	var palpha := 1.0 - exp(-18.0 * delta)
	anchor.position = anchor.position.lerp(Vector3(tx, ty, tz), palpha)
	pivot.rotation = pivot.rotation.lerp(Vector3(rx, ry, rz), palpha)

	# Emissive glow, spinning seal rune ring, & palm spell orb
	var active_col: Variant = null
	var target_power := 0.0
	var showing_seal := pose_key is int
	if showing_seal:
		active_col = SpellDefinitions.SEALS[int(pose_key)]["color"]
		target_power = 0.38
	elif pose_key is String and (pose_key == "fusion_charge" or pose_key == "fusion_blast"):
		active_col = _fusion_color
		target_power = 0.46
	elif spell_color != null:
		active_col = spell_color
		target_power = 0.28 + sin(_time * 5.2) * 0.06

	rig["emissive_power"] = lerpf(rig["emissive_power"], target_power, palpha)
	if active_col != null:
		rig["cur_emissive"] = (rig["cur_emissive"] as Color).lerp(active_col, palpha)
	var smat: StandardMaterial3D = rig["skin_mat"]
	smat.emission = rig["cur_emissive"]
	smat.emission_energy_multiplier = rig["emissive_power"]

	var seal_ring: Sprite3D = rig["seal_ring"]
	var ring_mat: StandardMaterial3D = rig["ring_mat"]
	if showing_seal:
		var sc: Color = SpellDefinitions.SEALS[int(pose_key)]["color"]
		ring_mat.albedo_color = Color(sc.r, sc.g, sc.b, lerpf(ring_mat.albedo_color.a, 0.85, palpha))
		seal_ring.rotation.z += delta * 2.6 * sign_val
		var rpulse := 1.0 + sin(_time * 8.0) * 0.08
		seal_ring.scale = Vector3.ONE * rpulse
	else:
		ring_mat.albedo_color = Color(ring_mat.albedo_color.r, ring_mat.albedo_color.g, ring_mat.albedo_color.b, lerpf(ring_mat.albedo_color.a, 0.0, palpha))

	var core_mat: StandardMaterial3D = rig["core_mat"]
	var halo_mat: StandardMaterial3D = rig["halo_mat"]
	var palm_light: OmniLight3D = rig["palm_light"]
	var sparks: CPUParticles3D = rig["sparks"]
	var spark_mat: StandardMaterial3D = rig["spark_mat"]

	if showing_seal:
		var c: Color = SpellDefinitions.SEALS[int(pose_key)]["color"]
		core_mat.albedo_color = Color(1.0, 1.0, 1.0, lerpf(core_mat.albedo_color.a, 0.35, palpha))
		halo_mat.albedo_color = Color(c.r, c.g, c.b, lerpf(halo_mat.albedo_color.a, 0.45, palpha))
		(rig["orb_core"] as Sprite3D).scale = Vector3.ONE * 0.72
		(rig["orb_halo"] as Sprite3D).scale = Vector3.ONE * 0.82
		palm_light.light_color = c
		palm_light.light_energy = lerpf(palm_light.light_energy, 0.85, palpha)
		spark_mat.albedo_color = Color(c.r, c.g, c.b, 0.75)
		sparks.emitting = true
	elif spell_color != null:
		var c: Color = spell_color
		var pulse := 1.0 + sin(_time * 7.4 + (0.0 if is_left else 1.7)) * 0.14
		core_mat.albedo_color = Color(1.0, 1.0, 1.0, lerpf(core_mat.albedo_color.a, 0.92, palpha))
		halo_mat.albedo_color = Color(c.r, c.g, c.b, lerpf(halo_mat.albedo_color.a, 0.65, palpha))
		(rig["orb_core"] as Sprite3D).scale = Vector3.ONE * pulse
		(rig["orb_halo"] as Sprite3D).scale = Vector3.ONE * (pulse * 1.18)
		palm_light.light_color = c
		palm_light.light_energy = lerpf(palm_light.light_energy, 1.45 * pulse, palpha)
		spark_mat.albedo_color = Color(c.r, c.g, c.b, 0.92)
		sparks.emitting = true
	else:
		core_mat.albedo_color = Color(1, 1, 1, lerpf(core_mat.albedo_color.a, 0.0, palpha))
		halo_mat.albedo_color = Color(1, 1, 1, lerpf(halo_mat.albedo_color.a, 0.0, palpha))
		palm_light.light_energy = lerpf(palm_light.light_energy, 0.0, palpha)
		sparks.emitting = false
