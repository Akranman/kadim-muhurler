class_name HandsViewModel
extends Node3D

const LEFT_HAND_SCENE := preload("res://models/hands/left.glb")
const RIGHT_HAND_SCENE := preload("res://models/hands/right.glb")

const SHADER_GAUNTLET := preload("res://shaders/obsidian_gauntlet.gdshader")
const SHADER_OUTLINE := preload("res://shaders/ink_outline.gdshader")
const SHADER_FLAME := preload("res://shaders/hand_flame.gdshader")

const FINGERS := ["index-finger", "middle-finger", "ring-finger", "pinky-finger"]

const SIGN_SNAP_DUR := 0.18
const SYNTH_TOTAL_DUR := 0.54
const SYNTH_HOLD_SPLIT := 0.28
const CAST_SINGLE_DUR := 0.34
const FUSION_DUR := 0.48

# Element palettes matching ss.png molten orange-gold fire by default
const ELEMENT_PALETTES := {
	0: {"color": Color("#38bdf8"), "core": Color("#bae6fd"), "mid": Color("#0ea5e9"), "edge": Color("#1d4ed8")}, # KUVVET
	1: {"color": Color("#ff6a12"), "core": Color("#ffe47a"), "mid": Color("#ff6e0c"), "edge": Color("#c21f04")}, # ALEV (ss.png default)
	2: {"color": Color("#facc15"), "core": Color("#fef9c3"), "mid": Color("#f59e0b"), "edge": Color("#b45309")}, # ŞOK
	3: {"color": Color("#a855f7"), "core": Color("#99f6e4"), "mid": Color("#7c3aed"), "edge": Color("#3b0764")}, # GÖLGE
}

const SEAL_POSES := {
	"idle": {
		"wrist_offset": Vector3.ZERO,
		"wrist_rot": Vector3.ZERO,
		"fingers": {
			"thumb": [0.16, 0.20, 0.14],
			"index-finger": [0.24, 0.28, 0.18],
			"middle-finger": [0.28, 0.32, 0.20],
			"ring-finger": [0.34, 0.38, 0.24],
			"pinky-finger": [0.40, 0.42, 0.26],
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
		"wrist_offset": Vector3(0.08, 0.045, -0.09),
		"wrist_rot": Vector3(-0.20, 0.08, 0.12),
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
var _crack_tex: ImageTexture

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

var _selected_seal_id := 1
var left_seal_pose: Variant = "idle"
var right_seal_pose: Variant = "idle"
var left_spell_color: Variant = null
var right_spell_color: Variant = null


func _ready() -> void:
	_glow_tex = _create_glow_tex()
	_ring_tex = _create_ring_tex()
	_crack_tex = _create_voronoi_crack_tex()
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
	cam.fov = 52.0
	cam.near = 0.01
	cam.far = 5.0
	cam.current = true
	add_child(cam)

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#566890")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Single key light + lifted cool astral ambient for fast GL Compatibility rendering
	var key := DirectionalLight3D.new()
	key.light_color = Color("#ffe2be")
	key.light_energy = 1.35
	key.look_at_from_position(Vector3(0.6, 1.1, 0.8), Vector3(0.0, -0.1, -0.35), Vector3.UP)
	add_child(key)


func _create_voronoi_crack_tex() -> ImageTexture:
	const SIZE := 128
	const CELLS := 5
	var pts := PackedVector2Array()
	pts.resize(CELLS * CELLS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4041337
	for cy in range(CELLS):
		for cx in range(CELLS):
			pts[cy * CELLS + cx] = Vector2(
				(float(cx) + rng.randf_range(0.16, 0.84)) / float(CELLS),
				(float(cy) + rng.randf_range(0.16, 0.84)) / float(CELLS)
			)

	var data := PackedByteArray()
	data.resize(SIZE * SIZE)
	var inv_size := 1.0 / float(SIZE)
	var f_cells := float(CELLS)
	for py in range(SIZE):
		var v := (float(py) + 0.5) * inv_size
		var cy := int(floor(v * f_cells)) % CELLS
		var row_off := py * SIZE
		for px in range(SIZE):
			var u := (float(px) + 0.5) * inv_size
			var cx := int(floor(u * f_cells)) % CELLS
			var d1 := 99.0
			var d2 := 99.0
			for oy in range(-1, 2):
				var ny := (cy + oy + CELLS) % CELLS
				for ox in range(-1, 2):
					var nx := (cx + ox + CELLS) % CELLS
					var p := pts[ny * CELLS + nx]
					var dx := absf(u - p.x)
					if dx > 0.5:
						dx = 1.0 - dx
					var dy := absf(v - p.y)
					if dy > 0.5:
						dy = 1.0 - dy
					var dd := dx * dx + dy * dy
					if dd < d1:
						d2 = d1
						d1 = dd
					elif dd < d2:
						d2 = dd
			var edge := clampf((sqrt(d2) - sqrt(d1)) * f_cells, 0.0, 1.0)
			data[row_off + px] = int(roundf(edge * 255.0))

	var img := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_L8, data)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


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
	# Prominent lower-left / lower-right framing displaying both gold wrist cuff & obsidian fist
	var base_pos := Vector3(sign_val * 0.22, -0.162, -0.35)
	anchor.position = base_pos

	var pivot := Node3D.new()
	anchor.add_child(pivot)

	var model_root := scene.instantiate() as Node3D

	var dir_fingers := Vector3(-sign_val * 0.16, 0.85, -0.50).normalized()
	var y_axis := -dir_fingers
	var dir_palm := Vector3(-sign_val * 0.62, 0.26, -0.74).normalized()
	var x_raw := dir_palm if is_left else -dir_palm
	var x_axis := (x_raw - y_axis * x_raw.dot(y_axis)).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	model_root.transform.basis = Basis(x_axis, y_axis, z_axis).scaled(Vector3.ONE * 1.32)

	pivot.add_child(model_root)

	# Stylized Obsidian Gauntlet Shader + Comic Ink Contour Outline
	var gauntlet_mat := ShaderMaterial.new()
	gauntlet_mat.shader = SHADER_GAUNTLET
	gauntlet_mat.set_shader_parameter("crack_tex", _crack_tex)
	var default_pal: Dictionary = ELEMENT_PALETTES[1]
	gauntlet_mat.set_shader_parameter("element_color", default_pal["color"])
	gauntlet_mat.set_shader_parameter("element_core", default_pal["core"])
	gauntlet_mat.set_shader_parameter("glow_strength", 1.55)

	var outline_mat := ShaderMaterial.new()
	outline_mat.shader = SHADER_OUTLINE
	outline_mat.set_shader_parameter("outline_width", 0.0022)
	outline_mat.set_shader_parameter("outline_color", Color(0.02, 0.025, 0.055, 1.0))
	gauntlet_mat.next_pass = outline_mat

	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(model_root, meshes)
	for m in meshes:
		m.extra_cull_margin = 2.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = gauntlet_mat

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

	# Stylized comic GPU flames licking tightly up behind the obsidian knuckles
	var hand_flames := GPUParticles3D.new()
	hand_flames.name = "HandFlamesGPU"
	hand_flames.amount = 14
	hand_flames.lifetime = 0.44
	hand_flames.preprocess = 0.25
	hand_flames.amount_ratio = 0.80
	hand_flames.emitting = true
	hand_flames.local_coords = true
	hand_flames.position = Vector3(-sign_val * 0.018, 0.088, -0.052)
	hand_flames.visibility_aabb = AABB(Vector3(-0.3, -0.2, -0.3), Vector3(0.6, 0.6, 0.6))

	var fp_mat := ParticleProcessMaterial.new()
	fp_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fp_mat.emission_box_extents = Vector3(0.032, 0.010, 0.014)
	fp_mat.direction = Vector3(-sign_val * 0.08, 1.0, -0.14)
	fp_mat.spread = 20.0
	fp_mat.initial_velocity_min = 0.12
	fp_mat.initial_velocity_max = 0.24
	fp_mat.gravity = Vector3(0.0, 0.22, 0.0)
	fp_mat.scale_min = 0.72
	fp_mat.scale_max = 1.24
	var fgrad := Gradient.new()
	fgrad.set_offset(0, 0.0)
	fgrad.set_color(0, Color(1, 1, 1, 0.96))
	fgrad.add_point(0.65, Color(1, 1, 1, 0.82))
	fgrad.set_offset(fgrad.get_point_count() - 1, 1.0)
	fgrad.set_color(fgrad.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var fcurve := GradientTexture1D.new()
	fcurve.gradient = fgrad
	fp_mat.color_ramp = fcurve
	hand_flames.process_material = fp_mat

	var flame_shader_mat := ShaderMaterial.new()
	flame_shader_mat.shader = SHADER_FLAME
	flame_shader_mat.set_shader_parameter("core_color", default_pal["core"])
	flame_shader_mat.set_shader_parameter("mid_color", default_pal["mid"])
	flame_shader_mat.set_shader_parameter("edge_color", default_pal["edge"])
	flame_shader_mat.set_shader_parameter("emission_boost", 1.06)
	var fquad := QuadMesh.new()
	fquad.size = Vector2(0.068, 0.086)
	fquad.material = flame_shader_mat
	hand_flames.draw_pass_1 = fquad
	pivot.add_child(hand_flames)

	# Held spell palm orb (additive radial sprites + light + GPU sparks)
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
	orb_core.pixel_size = 0.00072
	orb_core.material_override = core_mat
	orb_group.add_child(orb_core)

	var halo_mat := core_mat.duplicate() as StandardMaterial3D
	var orb_halo := Sprite3D.new()
	orb_halo.texture = _glow_tex
	orb_halo.pixel_size = 0.00155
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
	seal_ring.pixel_size = 0.00145
	seal_ring.position = Vector3(-sign_val * 0.03, 0.10, -0.055)
	seal_ring.material_override = ring_mat
	anchor.add_child(seal_ring)

	# 12-particle GPU orbiting sparks per hand
	var sparks := GPUParticles3D.new()
	sparks.name = "PalmSparksGPU"
	sparks.amount = 12
	sparks.lifetime = 0.65
	sparks.emitting = false
	sparks.visibility_aabb = AABB(Vector3(-0.3, -0.3, -0.3), Vector3(0.6, 0.6, 0.6))
	var sp_pmat := ParticleProcessMaterial.new()
	sp_pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	sp_pmat.emission_sphere_radius = 0.048
	sp_pmat.gravity = Vector3.ZERO
	sp_pmat.orbit_velocity_min = 0.65
	sp_pmat.orbit_velocity_max = 1.45
	sp_pmat.initial_velocity_min = 0.03
	sp_pmat.initial_velocity_max = 0.09
	sp_pmat.color = default_pal["core"]
	sparks.process_material = sp_pmat
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.albedo_texture = _glow_tex
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var squad := QuadMesh.new()
	squad.size = Vector2(0.020, 0.020)
	squad.material = smat
	sparks.draw_pass_1 = squad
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
		"gauntlet_mat": gauntlet_mat,
		"hand_flames": hand_flames,
		"flame_mat": flame_shader_mat,
		"orb_core": orb_core,
		"core_mat": core_mat,
		"orb_halo": orb_halo,
		"halo_mat": halo_mat,
		"seal_ring": seal_ring,
		"ring_mat": ring_mat,
		"sparks": sparks,
		"spark_mat": smat,
		"cur_emissive": default_pal["color"],
		"cur_core": default_pal["core"],
		"emissive_power": 2.4,
	}


func get_bone_count(is_left: bool) -> int:
	var rig := left_rig if is_left else right_rig
	var skel: Skeleton3D = rig.get("skeleton")
	return skel.get_bone_count() if skel != null else 0


func set_selected_seal(seal_id: int) -> void:
	_selected_seal_id = posmod(seal_id, 4)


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


func trigger_hand_sign(side: String, seal_id: int) -> void:
	_selected_seal_id = posmod(seal_id, 4)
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

	if _synthesis_timer > 0.0:
		var elapsed := SYNTH_TOTAL_DUR - _synthesis_timer
		if elapsed >= SYNTH_HOLD_SPLIT:
			var c_t := (elapsed - SYNTH_HOLD_SPLIT) / (SYNTH_TOTAL_DUR - SYNTH_HOLD_SPLIT)
			var p := sin(c_t * PI)
			tx += -sign_val * 0.095 * p
			ty += 0.048 * p
			rz += sign_val * 0.38 * p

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
			tz -= 0.11 * push
			rx -= 0.14 * push

	var anchor: Node3D = rig["anchor"]
	var pivot: Node3D = rig["pivot"]
	var palpha := 1.0 - exp(-18.0 * delta)
	anchor.position = anchor.position.lerp(Vector3(tx, ty, tz), palpha)
	pivot.rotation = pivot.rotation.lerp(Vector3(rx, ry, rz), palpha)

	# Drive obsidian gauntlet shader veins, gold rim, and GPU flames from active pose/seal
	var showing_seal := pose_key is int
	var pal: Dictionary = ELEMENT_PALETTES.get(_selected_seal_id, ELEMENT_PALETTES[1])
	var target_col: Color = pal["color"]
	var target_core: Color = pal["core"]
	var flame_mid: Color = pal["mid"]
	var flame_edge: Color = pal["edge"]
	var target_power := 1.45
	var flame_ratio := 0.72

	if showing_seal:
		var seal_pal: Dictionary = ELEMENT_PALETTES.get(int(pose_key), ELEMENT_PALETTES[1])
		target_col = seal_pal["color"]
		target_core = seal_pal["core"]
		flame_mid = seal_pal["mid"]
		flame_edge = seal_pal["edge"]
		target_power = 1.95
		flame_ratio = 1.0
	elif pose_key is String and (pose_key == "fusion_charge" or pose_key == "fusion_blast"):
		target_col = _fusion_color
		target_core = Color(1.0, 0.96, 0.78)
		flame_mid = _fusion_color
		flame_edge = _fusion_color.darkened(0.45)
		target_power = 2.35
		flame_ratio = 1.0
	elif spell_color != null:
		target_col = spell_color
		target_core = (spell_color as Color).lightened(0.55)
		flame_mid = spell_color
		flame_edge = (spell_color as Color).darkened(0.45)
		target_power = 1.85 + sin(_time * 5.2) * 0.18
		flame_ratio = 0.92

	rig["cur_emissive"] = (rig["cur_emissive"] as Color).lerp(target_col, palpha)
	rig["cur_core"] = (rig["cur_core"] as Color).lerp(target_core, palpha)
	rig["emissive_power"] = lerpf(rig["emissive_power"], target_power, palpha)

	var gmat: ShaderMaterial = rig["gauntlet_mat"]
	gmat.set_shader_parameter("element_color", rig["cur_emissive"])
	gmat.set_shader_parameter("element_core", rig["cur_core"])
	gmat.set_shader_parameter("glow_strength", rig["emissive_power"])

	var hand_flames: GPUParticles3D = rig["hand_flames"]
	hand_flames.amount_ratio = lerpf(hand_flames.amount_ratio, flame_ratio, palpha)
	var fmat: ShaderMaterial = rig["flame_mat"]
	fmat.set_shader_parameter("core_color", rig["cur_core"])
	fmat.set_shader_parameter("mid_color", flame_mid)
	fmat.set_shader_parameter("edge_color", flame_edge)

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
	var sparks: GPUParticles3D = rig["sparks"]
	var spark_mat: StandardMaterial3D = rig["spark_mat"]

	if showing_seal:
		var c: Color = SpellDefinitions.SEALS[int(pose_key)]["color"]
		core_mat.albedo_color = Color(1.0, 1.0, 1.0, lerpf(core_mat.albedo_color.a, 0.32, palpha))
		halo_mat.albedo_color = Color(c.r, c.g, c.b, lerpf(halo_mat.albedo_color.a, 0.42, palpha))
		(rig["orb_core"] as Sprite3D).scale = Vector3.ONE * 0.72
		(rig["orb_halo"] as Sprite3D).scale = Vector3.ONE * 0.82
		spark_mat.albedo_color = Color(c.r, c.g, c.b, 0.80)
		sparks.emitting = true
	elif spell_color != null:
		var c: Color = spell_color
		var pulse := 1.0 + sin(_time * 7.4 + (0.0 if is_left else 1.7)) * 0.14
		core_mat.albedo_color = Color(1.0, 1.0, 1.0, lerpf(core_mat.albedo_color.a, 0.88, palpha))
		halo_mat.albedo_color = Color(c.r, c.g, c.b, lerpf(halo_mat.albedo_color.a, 0.62, palpha))
		(rig["orb_core"] as Sprite3D).scale = Vector3.ONE * pulse
		(rig["orb_halo"] as Sprite3D).scale = Vector3.ONE * (pulse * 1.18)
		spark_mat.albedo_color = Color(c.r, c.g, c.b, 0.92)
		sparks.emitting = true
	else:
		core_mat.albedo_color = Color(1, 1, 1, lerpf(core_mat.albedo_color.a, 0.0, palpha))
		halo_mat.albedo_color = Color(1, 1, 1, lerpf(halo_mat.albedo_color.a, 0.0, palpha))
		sparks.emitting = false
