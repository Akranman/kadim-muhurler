class_name HandsViewModel
extends Node3D

const LEFT_HAND_SCENE := preload("res://models/hands/left.glb")
const RIGHT_HAND_SCENE := preload("res://models/hands/right.glb")

const FINGERS := ["index-finger", "middle-finger", "ring-finger", "pinky-finger"]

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
		"wrist_offset": Vector3(0.0, 0.02, -0.03),
		"wrist_rot": Vector3(-0.28, 0.0, 0.0),
		"fingers": {
			"thumb": [-0.08, -0.06, -0.05],
			"index-finger": [-0.06, -0.04, -0.03],
			"middle-finger": [-0.06, -0.04, -0.03],
			"ring-finger": [-0.06, -0.04, -0.03],
			"pinky-finger": [-0.06, -0.04, -0.03],
		},
		"spread": {"index-finger": 0.20, "middle-finger": 0.04, "ring-finger": -0.10, "pinky-finger": -0.24},
	},
	1: {
		# ALEV — Two-finger sword seal
		"wrist_offset": Vector3(0.0, 0.03, -0.04),
		"wrist_rot": Vector3(-0.14, 0.08, 0.08),
		"fingers": {
			"thumb": [0.55, 0.65, 0.45],
			"index-finger": [-0.04, -0.02, 0.0],
			"middle-finger": [-0.04, -0.02, 0.0],
			"ring-finger": [1.30, 1.40, 1.05],
			"pinky-finger": [1.35, 1.42, 1.08],
		},
		"spread": {"index-finger": -0.02, "middle-finger": 0.02, "ring-finger": -0.05, "pinky-finger": -0.08},
	},
	2: {
		# ŞOK — Lightning prong seal (index + pinky extended)
		"wrist_offset": Vector3(0.01, 0.025, -0.035),
		"wrist_rot": Vector3(-0.20, -0.06, -0.08),
		"fingers": {
			"thumb": [0.50, 0.55, 0.35],
			"index-finger": [-0.05, 0.02, 0.0],
			"middle-finger": [1.32, 1.42, 1.0],
			"ring-finger": [1.32, 1.42, 1.0],
			"pinky-finger": [-0.05, 0.02, 0.0],
		},
		"spread": {"index-finger": 0.16, "middle-finger": 0.0, "ring-finger": 0.0, "pinky-finger": -0.20},
	},
	3: {
		# GÖLGE — Void grasping claw
		"wrist_offset": Vector3(0.0, 0.015, -0.025),
		"wrist_rot": Vector3(-0.42, 0.0, 0.0),
		"fingers": {
			"thumb": [0.35, 0.50, 0.40],
			"index-finger": [0.58, 1.05, 0.92],
			"middle-finger": [0.62, 1.08, 0.95],
			"ring-finger": [0.64, 1.10, 0.95],
			"pinky-finger": [0.66, 1.10, 0.95],
		},
		"spread": {"index-finger": 0.22, "middle-finger": 0.04, "ring-finger": -0.10, "pinky-finger": -0.22},
	},
}

var left_rig: Dictionary = {}
var right_rig: Dictionary = {}
var _bridge_sprite: Sprite3D
var _glow_tex: GradientTexture2D

var _sway := Vector2.ZERO
var _bob_phase := 0.0
var _time := 0.0
var _seal_clasp_timer := 0.0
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
	_setup_lighting()

	left_rig = _build_hand_rig(LEFT_HAND_SCENE, true)
	right_rig = _build_hand_rig(RIGHT_HAND_SCENE, false)
	add_child(left_rig["anchor"])
	add_child(right_rig["anchor"])

	_bridge_sprite = Sprite3D.new()
	_bridge_sprite.texture = _glow_tex
	_bridge_sprite.pixel_size = 0.0022
	_bridge_sprite.modulate = Color(0.95, 0.81, 0.52, 0.0)
	_bridge_sprite.position = Vector3(0.0, -0.09, -0.32)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bmat.albedo_texture = _glow_tex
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
	env.ambient_light_energy = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var key := DirectionalLight3D.new()
	key.light_color = Color("#ffe7c2")
	key.light_energy = 1.65
	key.position = Vector3(0.6, 1.1, 0.8)
	key.look_at_from_position(key.position, Vector3(0.0, -0.1, -0.35), Vector3.UP)
	add_child(key)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#7cc4ff")
	rim.light_energy = 0.85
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
	var base_pos := Vector3(sign_val * 0.195, -0.145, -0.34)
	anchor.position = base_pos

	var pivot := Node3D.new()
	anchor.add_child(pivot)

	var model_root := scene.instantiate() as Node3D
	model_root.scale = Vector3.ONE * 1.22

	# Upright symmetrical FPS framing using orthonormal Basis (zero negative scale)
	var dir_fingers := Vector3(-sign_val * 0.14, 0.86, -0.49).normalized()
	var y_axis := -dir_fingers
	var dir_palm := Vector3(-sign_val * 0.62, 0.24, -0.74).normalized()
	var x_raw := dir_palm if is_left else -dir_palm
	var x_axis := (x_raw - y_axis * x_raw.dot(y_axis)).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	model_root.transform.basis = Basis(x_axis, y_axis, z_axis).scaled(Vector3.ONE * 1.22)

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
	orb_group.position = Vector3(-sign_val * 0.04, 0.115, -0.025)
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
	orb_core.pixel_size = 0.00072
	orb_core.material_override = core_mat
	orb_group.add_child(orb_core)

	var halo_mat := core_mat.duplicate() as StandardMaterial3D
	var orb_halo := Sprite3D.new()
	orb_halo.texture = _glow_tex
	orb_halo.pixel_size = 0.00155
	orb_halo.material_override = halo_mat
	orb_group.add_child(orb_halo)

	var palm_light := OmniLight3D.new()
	palm_light.light_energy = 0.0
	palm_light.omni_range = 1.4
	palm_light.omni_attenuation = 1.8
	palm_light.position = orb_group.position
	anchor.add_child(palm_light)

	var sparks := CPUParticles3D.new()
	sparks.amount = 14
	sparks.lifetime = 0.65
	sparks.emitting = false
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.045
	sparks.gravity = Vector3.ZERO
	sparks.orbit_velocity_min = 0.6
	sparks.orbit_velocity_max = 1.2
	sparks.initial_velocity_min = 0.02
	sparks.initial_velocity_max = 0.07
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
	_sway.x = clampf(_sway.x - rel.x * 0.00018, -0.026, 0.026)
	_sway.y = clampf(_sway.y + rel.y * 0.00018, -0.020, 0.020)


func set_pending_seals(left_seal: Variant, right_seal: Variant) -> void:
	left_seal_pose = "idle" if left_seal == null else int(left_seal)
	right_seal_pose = "idle" if right_seal == null else int(right_seal)


func set_held_spells(left_spell: Variant, right_spell: Variant) -> void:
	left_spell_color = left_spell["color"] if left_spell != null else null
	right_spell_color = right_spell["color"] if right_spell != null else null


func trigger_seal_clasp() -> void:
	_seal_clasp_timer = 0.28


func trigger_single_cast(side: String) -> void:
	if side == "left":
		_cast_left_timer = 0.28
	else:
		_cast_right_timer = 0.28


func trigger_fusion_cast(color: Color) -> void:
	_fusion_timer = 0.42
	_fusion_color = color


func update_hands(delta: float, move_speed: float) -> void:
	_time += delta
	_bob_phase += delta * (6.2 + move_speed * 0.55)
	_sway *= exp(-10.0 * delta)

	_seal_clasp_timer = maxf(0.0, _seal_clasp_timer - delta)
	_cast_left_timer = maxf(0.0, _cast_left_timer - delta)
	_cast_right_timer = maxf(0.0, _cast_right_timer - delta)
	_fusion_timer = maxf(0.0, _fusion_timer - delta)

	_update_single_rig(left_rig, left_seal_pose, left_spell_color, delta, move_speed, _cast_left_timer)
	_update_single_rig(right_rig, right_seal_pose, right_spell_color, delta, move_speed, _cast_right_timer)

	var bmat := _bridge_sprite.material_override as StandardMaterial3D
	if _fusion_timer > 0.0:
		var p := sin((_fusion_timer / 0.42) * PI)
		bmat.albedo_color = Color(_fusion_color.r, _fusion_color.g, _fusion_color.b, p * 0.92)
		_bridge_sprite.scale = Vector3(1.5 * p, 1.2 * p, 1.0)
	elif _seal_clasp_timer > 0.0:
		var p := sin((_seal_clasp_timer / 0.28) * PI)
		bmat.albedo_color = Color(0.95, 0.81, 0.52, p * 0.78)
		_bridge_sprite.scale = Vector3(1.1 * p, 0.8 * p, 1.0)
	else:
		bmat.albedo_color = Color(1, 1, 1, 0)


func _update_single_rig(rig: Dictionary, pose_key: Variant, spell_color: Variant, delta: float, move_speed: float, cast_timer: float) -> void:
	if rig.is_empty():
		return
	var is_left: bool = rig["is_left"]
	var sign_val: float = rig["sign"]
	var pose: Dictionary = SEAL_POSES.get(pose_key, SEAL_POSES["idle"])
	var alpha := 1.0 - exp(-16.0 * delta)

	var skel: Skeleton3D = rig["skeleton"]
	if skel != null and rig["g_rest"].has("wrist"):
		var cur_delta: Dictionary = rig["cur_delta"]
		var fingers_dict: Dictionary = pose["fingers"]
		var spread_dict: Dictionary = pose["spread"]

		# Update target finger deltas (negative local X curls toward palm on both left & right GLBs)
		var thumb_angles: Array = fingers_dict["thumb"]
		var thumb_names := ["thumb-metacarpal", "thumb-phalanx-proximal", "thumb-phalanx-distal"]
		var thumb_spread := 0.16 * sign_val if pose_key is int and pose_key == 0 else (0.22 * sign_val if pose_key is int and pose_key == 3 else -0.08 * sign_val)
		for i in range(3):
			var bn: String = thumb_names[i]
			if cur_delta.has(bn):
				var tgt := Quaternion.from_euler(Vector3(-float(thumb_angles[i]), thumb_spread if i == 0 else 0.0, 0.0))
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
					var tgt := Quaternion.from_euler(Vector3(-float(angs[i]), sp if i == 0 else 0.0, 0.0))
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
	var bob_x := sin(_bob_phase) * 0.011 * walk_amp
	var bob_y := absf(cos(_bob_phase)) * 0.012 * walk_amp

	var tx := bp.x + woff.x * -sign_val + idle_x + bob_x + _sway.x
	var ty := bp.y + woff.y + idle_y - bob_y + _sway.y
	var tz := bp.z + woff.z

	var rx := wrot.x
	var ry := wrot.y * -sign_val
	var rz := wrot.z * -sign_val

	if _seal_clasp_timer > 0.0:
		var p := sin((_seal_clasp_timer / 0.28) * PI)
		tx += -sign_val * 0.088 * p
		ty += 0.045 * p
		rz += sign_val * 0.36 * p

	if cast_timer > 0.0:
		var p := sin((cast_timer / 0.28) * PI)
		tz -= 0.14 * p
		ty += 0.05 * p
		rx -= 0.38 * p

	if _fusion_timer > 0.0:
		var norm := 1.0 - _fusion_timer / 0.42
		if norm < 0.45:
			var pull := norm / 0.45
			tx = lerpf(tx, sign_val * 0.055, pull)
			ty += 0.055 * pull
			tz -= 0.03 * pull
			rz += sign_val * 0.42 * pull
		else:
			var push := sin(((norm - 0.45) / 0.55) * PI)
			tx = lerpf(tx, sign_val * 0.075, push)
			ty += 0.05 * push
			tz -= 0.18 * push
			rx -= 0.42 * push

	var anchor: Node3D = rig["anchor"]
	var pivot: Node3D = rig["pivot"]
	var palpha := 1.0 - exp(-15.0 * delta)
	anchor.position = anchor.position.lerp(Vector3(tx, ty, tz), palpha)
	pivot.rotation = pivot.rotation.lerp(Vector3(rx, ry, rz), palpha)

	# Emissive glow & palm spell orb
	var active_col: Variant = null
	var target_power := 0.0
	if spell_color != null:
		active_col = spell_color
		target_power = 0.28 + sin(_time * 5.2) * 0.06
	elif pose_key is int:
		active_col = SpellDefinitions.SEALS[pose_key]["color"]
		target_power = 0.34

	rig["emissive_power"] = lerpf(rig["emissive_power"], target_power, palpha)
	if active_col != null:
		rig["cur_emissive"] = (rig["cur_emissive"] as Color).lerp(active_col, palpha)
	var smat: StandardMaterial3D = rig["skin_mat"]
	smat.emission = rig["cur_emissive"]
	smat.emission_energy_multiplier = rig["emissive_power"]

	var core_mat: StandardMaterial3D = rig["core_mat"]
	var halo_mat: StandardMaterial3D = rig["halo_mat"]
	var palm_light: OmniLight3D = rig["palm_light"]
	var sparks: CPUParticles3D = rig["sparks"]
	var spark_mat: StandardMaterial3D = rig["spark_mat"]

	if spell_color != null:
		var c: Color = spell_color
		var pulse := 1.0 + sin(_time * 7.4 + (0.0 if is_left else 1.7)) * 0.14
		core_mat.albedo_color = Color(1.0, 1.0, 1.0, lerpf(core_mat.albedo_color.a, 0.92, palpha))
		halo_mat.albedo_color = Color(c.r, c.g, c.b, lerpf(halo_mat.albedo_color.a, 0.62, palpha))
		(rig["orb_core"] as Sprite3D).scale = Vector3.ONE * pulse
		(rig["orb_halo"] as Sprite3D).scale = Vector3.ONE * (pulse * 1.15)
		palm_light.light_color = c
		palm_light.light_energy = lerpf(palm_light.light_energy, 1.35 * pulse, palpha)
		spark_mat.albedo_color = Color(c.r, c.g, c.b, 0.9)
		sparks.emitting = true
	elif pose_key is int:
		var c: Color = SpellDefinitions.SEALS[pose_key]["color"]
		core_mat.albedo_color = Color(1.0, 1.0, 1.0, lerpf(core_mat.albedo_color.a, 0.25, palpha))
		halo_mat.albedo_color = Color(c.r, c.g, c.b, lerpf(halo_mat.albedo_color.a, 0.35, palpha))
		(rig["orb_core"] as Sprite3D).scale = Vector3.ONE * 0.65
		(rig["orb_halo"] as Sprite3D).scale = Vector3.ONE * 0.72
		palm_light.light_color = c
		palm_light.light_energy = lerpf(palm_light.light_energy, 0.65, palpha)
		spark_mat.albedo_color = Color(c.r, c.g, c.b, 0.6)
		sparks.emitting = true
	else:
		core_mat.albedo_color = Color(1, 1, 1, lerpf(core_mat.albedo_color.a, 0.0, palpha))
		halo_mat.albedo_color = Color(1, 1, 1, lerpf(halo_mat.albedo_color.a, 0.0, palpha))
		palm_light.light_energy = lerpf(palm_light.light_energy, 0.0, palpha)
		sparks.emitting = false
