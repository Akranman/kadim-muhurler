class_name HandsViewModel
extends Node3D

# Rebuilt v0.6.0 Hero-Stage 3/4 Hand Choreography:
# - Every single seal rotates BOTH hands into a dedicated hero-stage 3/4 basis so ALL 5 FINGERS are clearly visible.
# - Compact outer-knuckle flame tongues automatically dim during seal poses (amount_ratio=0.20) — zero obstruction!
# - Live 3D bone-tracked VFX: fingertip flame (ALEV), index<->pinky crackling lightning arc (ŞOK),
#   palm-up void singularity orb (GÖLGE), open-palm cyan ring (KUVVET), dual-palm synthesis tether,
#   and real volumetric spell_orb.gdshader spheres cradled in each hand.

const LEFT_HAND_SCENE := preload("res://models/hands/left.glb")
const RIGHT_HAND_SCENE := preload("res://models/hands/right.glb")

const SHADER_GAUNTLET := preload("res://shaders/obsidian_gauntlet.gdshader")
const SHADER_OUTLINE := preload("res://shaders/ink_outline.gdshader")
const SHADER_FLAME := preload("res://shaders/hand_flame.gdshader")
const SHADER_ORB := preload("res://shaders/spell_orb.gdshader")
const SHADER_MANDALA := preload("res://shaders/mandala_window.gdshader")

const TEX_GAUNTLET_LEFT := preload("res://models/hands/gauntlet_left_mask.png")
const TEX_GAUNTLET_RIGHT := preload("res://models/hands/gauntlet_right_mask.png")
const TEX_FLAME_ATLAS := preload("res://models/hands/stylized_flame_atlas.png")

const FINGERS := ["index-finger", "middle-finger", "ring-finger", "pinky-finger"]

const SIGN_SNAP_DUR := 0.20
const SYNTH_TOTAL_DUR := 0.46
const SYNTH_HOLD_SPLIT := 0.24
const CAST_SINGLE_DUR := 0.34
const FUSION_DUR := 0.48
const FLICK_DUR := 0.11

const ELEMENT_PALETTES := {
	0: {"color": Color("#38bdf8"), "core": Color("#e0f2fe"), "mid": Color("#0ea5e9"), "edge": Color("#1d4ed8"), "mode": 2.0}, # KUVVET
	1: {"color": Color("#ff6a12"), "core": Color("#ffdc40"), "mid": Color("#ff6206"), "edge": Color("#b81800"), "mode": 0.0}, # ALEV
	2: {"color": Color("#facc15"), "core": Color("#fef9c3"), "mid": Color("#f59e0b"), "edge": Color("#b45309"), "mode": 2.0}, # ŞOK
	3: {"color": Color("#a855f7"), "core": Color("#e9d5ff"), "mid": Color("#7c3aed"), "edge": Color("#3b0764"), "mode": 1.0}, # GÖLGE
}

# Verified WebXR glTF anatomy (left.glb / right.glb):
#   local -Y = fingers direction (wrist -> middle tip)
#   local -Z = pinky -> index (across knuckles)
#   left palm normal  = +X   |   right palm normal = -X
# So _make_hand_basis(is_left, dir_fingers, dir_palm, sc) ALWAYS produces det > 0!
const POSE_DEFS := {
	"idle": {
		"pos": Vector3(0.255, -0.095, -0.40),
		"dir_fingers": Vector3(-0.28, 0.72, -0.64),
		"dir_palm": Vector3(-0.56, 0.24, -0.79),
		"scale": 1.12,
		"fingers": {
			"thumb": [0.62, 0.78, 0.56],
			"index-finger": [1.08, 1.32, 0.96],
			"middle-finger": [1.14, 1.36, 1.00],
			"ring-finger": [1.20, 1.40, 1.04],
			"pinky-finger": [1.24, 1.42, 1.08],
		},
		"spread": {"index-finger": 0.02, "middle-finger": 0.0, "ring-finger": -0.03, "pinky-finger": -0.06},
	},
	0: {
		# KUVVET — Hero-stage WIDE OPEN 5-finger palm push facing outward!
		"pos": Vector3(0.188, -0.064, -0.39),
		"dir_fingers": Vector3(-0.08, 0.96, -0.26),
		"dir_palm": Vector3(-0.34, 0.08, -0.93),
		"scale": 1.00,
		"fingers": {
			"thumb": [-0.22, -0.14, -0.08],
			"index-finger": [-0.10, -0.06, -0.04],
			"middle-finger": [-0.10, -0.06, -0.04],
			"ring-finger": [-0.10, -0.06, -0.04],
			"pinky-finger": [-0.10, -0.06, -0.04],
		},
		"spread": {"index-finger": 0.36, "middle-finger": 0.10, "ring-finger": -0.14, "pinky-finger": -0.38},
	},
	1: {
		# ALEV — Hero-stage vertical 2-finger sword seal (palm 3/4 facing camera so fingers pop!)
		"pos": Vector3(0.145, -0.056, -0.35),
		"dir_fingers": Vector3(-0.08, 0.98, -0.18),
		"dir_palm": Vector3(-0.34, 0.10, 0.93),
		"scale": 1.12,
		"fingers": {
			"thumb": [0.76, 0.92, 0.68],
			"index-finger": [-0.08, -0.02, 0.0],
			"middle-finger": [-0.08, -0.02, 0.0],
			"ring-finger": [1.46, 1.54, 1.18],
			"pinky-finger": [1.48, 1.56, 1.20],
		},
		"spread": {"index-finger": -0.02, "middle-finger": 0.02, "ring-finger": -0.04, "pinky-finger": -0.08},
	},
	2: {
		# ŞOK — Hero-stage diagonal lightning horn fork (index + pinky wide, live electric arc between tips!)
		"pos": Vector3(0.155, -0.056, -0.35),
		"dir_fingers": Vector3(-0.28, 0.92, -0.24),
		"dir_palm": Vector3(-0.30, 0.20, 0.93),
		"scale": 1.12,
		"fingers": {
			"thumb": [0.78, 0.90, 0.64],
			"index-finger": [-0.10, 0.0, 0.0],
			"middle-finger": [1.48, 1.54, 1.14],
			"ring-finger": [1.48, 1.54, 1.14],
			"pinky-finger": [-0.10, 0.0, 0.0],
		},
		"spread": {"index-finger": 0.28, "middle-finger": 0.0, "ring-finger": 0.0, "pinky-finger": -0.32},
	},
	3: {
		# GÖLGE — Hero-stage palm-UP cupped void claw cradling a spinning singularity!
		"pos": Vector3(0.150, -0.068, -0.36),
		"dir_fingers": Vector3(-0.16, 0.34, -0.92),
		"dir_palm": Vector3(-0.24, 0.88, 0.40),
		"scale": 1.12,
		"fingers": {
			"thumb": [0.46, 0.66, 0.56],
			"index-finger": [0.58, 1.06, 0.94],
			"middle-finger": [0.62, 1.10, 0.96],
			"ring-finger": [0.66, 1.14, 0.98],
			"pinky-finger": [0.70, 1.16, 0.98],
		},
		"spread": {"index-finger": 0.26, "middle-finger": 0.06, "ring-finger": -0.10, "pinky-finger": -0.26},
	},
	"cradle": {
		# Relaxed 3/4 palm-UP spell-holding cradle showcasing a swirling 3D elemental orb
		"pos": Vector3(0.215, -0.074, -0.38),
		"dir_fingers": Vector3(-0.14, 0.56, -0.82),
		"dir_palm": Vector3(-0.22, 0.72, 0.66),
		"scale": 1.08,
		"fingers": {
			"thumb": [0.20, 0.30, 0.18],
			"index-finger": [0.28, 0.42, 0.28],
			"middle-finger": [0.32, 0.46, 0.30],
			"ring-finger": [0.36, 0.50, 0.32],
			"pinky-finger": [0.40, 0.52, 0.34],
		},
		"spread": {"index-finger": 0.26, "middle-finger": 0.06, "ring-finger": -0.10, "pinky-finger": -0.28},
	},
	"cast_release": {
		"pos": Vector3(0.145, -0.032, -0.44),
		"dir_fingers": Vector3(-0.10, 0.88, -0.46),
		"dir_palm": Vector3(-0.18, 0.46, -0.87),
		"scale": 1.18,
		"fingers": {
			"thumb": [-0.14, -0.08, -0.04],
			"index-finger": [-0.12, -0.06, -0.04],
			"middle-finger": [-0.12, -0.06, -0.04],
			"ring-finger": [-0.12, -0.06, -0.04],
			"pinky-finger": [-0.12, -0.06, -0.04],
		},
		"spread": {"index-finger": 0.24, "middle-finger": 0.06, "ring-finger": -0.10, "pinky-finger": -0.26},
	},
	"fusion_charge": {
		# Both hands slam inward framing a giant swirling center fusion core!
		"pos": Vector3(0.062, -0.052, -0.34),
		"dir_fingers": Vector3(0.02, 0.56, -0.82),
		"dir_palm": Vector3(-0.92, 0.34, 0.18),
		"scale": 1.16,
		"fingers": {
			"thumb": [0.42, 0.58, 0.46],
			"index-finger": [0.42, 0.60, 0.48],
			"middle-finger": [0.44, 0.62, 0.48],
			"ring-finger": [0.46, 0.64, 0.50],
			"pinky-finger": [0.48, 0.66, 0.50],
		},
		"spread": {"index-finger": 0.14, "middle-finger": 0.02, "ring-finger": -0.06, "pinky-finger": -0.16},
	},
	"fusion_blast": {
		"pos": Vector3(0.155, -0.025, -0.45),
		"dir_fingers": Vector3(-0.18, 0.86, -0.48),
		"dir_palm": Vector3(-0.26, 0.48, -0.84),
		"scale": 1.18,
		"fingers": {
			"thumb": [-0.14, -0.08, -0.04],
			"index-finger": [-0.14, -0.08, -0.04],
			"middle-finger": [-0.14, -0.08, -0.04],
			"ring-finger": [-0.14, -0.08, -0.04],
			"pinky-finger": [-0.14, -0.08, -0.04],
		},
		"spread": {"index-finger": 0.28, "middle-finger": 0.08, "ring-finger": -0.12, "pinky-finger": -0.28},
	},
}

var left_rig: Dictionary = {}
var right_rig: Dictionary = {}

var _cam: Camera3D
var _glow_tex: GradientTexture2D
var _tether_mesh: ImmediateMesh
var _tether_mat: StandardMaterial3D
var _fusion_orb_mi: MeshInstance3D
var _fusion_orb_mat: ShaderMaterial

var _sway := Vector2.ZERO
var _bob_phase := 0.0
var _time := 0.0
var _air_offset_y := 0.0
var _land_bounce_y := 0.0
var _flow_level := 0.0
var _flick_timer := 0.0

var _sign_left_timer := 0.0
var _sign_right_timer := 0.0
var _synthesis_timer := 0.0
var _synth_left_seal := 0
var _synth_right_seal := 0
var _synth_target_slot := "left"
var _synth_color := Color("#f2cf84")

var _cast_left_timer := 0.0
var _cast_right_timer := 0.0
var _cast_left_delivery := "projectile"
var _cast_right_delivery := "projectile"
var _fusion_timer := 0.0
var _fusion_color := Color("#f2cf84")

var _selected_seal_id := 1
var left_seal_pose: Variant = "idle"
var right_seal_pose: Variant = "idle"
var left_spell_color: Variant = null
var right_spell_color: Variant = null
var left_spell_mode := 0.0
var right_spell_mode := 0.0
var left_spell_delivery := ""
var right_spell_delivery := ""


func _ready() -> void:
	_glow_tex = _create_glow_tex()
	_setup_lighting()

	left_rig = _build_hand_rig(LEFT_HAND_SCENE, true)
	right_rig = _build_hand_rig(RIGHT_HAND_SCENE, false)
	add_child(left_rig["anchor"])
	add_child(right_rig["anchor"])

	# Live dual-palm energy tether ribbon (ImmediateMesh — zero primitive 3D meshes!)
	_tether_mesh = ImmediateMesh.new()
	_tether_mat = StandardMaterial3D.new()
	_tether_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tether_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tether_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_tether_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tether_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_tether_mat.albedo_color = Color(1.0, 0.9, 0.5, 0.0)
	var tether_mi := MeshInstance3D.new()
	tether_mi.mesh = _tether_mesh
	tether_mi.material_override = _tether_mat
	tether_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tether_mi.extra_cull_margin = 4.0
	add_child(tether_mi)

	# Central fusion compression orb (spell_orb.gdshader on QuadMesh)
	_fusion_orb_mat = ShaderMaterial.new()
	_fusion_orb_mat.shader = SHADER_ORB
	_fusion_orb_mat.set_shader_parameter("core_color", Color("#fff6cc"))
	_fusion_orb_mat.set_shader_parameter("outer_color", Color("#ff6a12"))
	_fusion_orb_mat.set_shader_parameter("mode", 0.0)
	_fusion_orb_mat.set_shader_parameter("intensity", 1.55)
	var fquad := QuadMesh.new()
	fquad.size = Vector2(0.16, 0.16)
	fquad.material = _fusion_orb_mat
	_fusion_orb_mi = MeshInstance3D.new()
	_fusion_orb_mi.mesh = fquad
	_fusion_orb_mi.position = Vector3(0.0, -0.04, -0.34)
	_fusion_orb_mi.visible = false
	_fusion_orb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fusion_orb_mi)


func _setup_lighting() -> void:
	_cam = Camera3D.new()
	_cam.name = "ViewmodelCamera"
	_cam.fov = 54.0
	_cam.near = 0.01
	_cam.far = 5.0
	_cam.current = true
	add_child(_cam)

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#627292")
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Single key light + lifted cool-slate ambient so both palms, fingers, and gold cuffs read cleanly
	var key := DirectionalLight3D.new()
	key.light_color = Color("#fff2dc")
	key.light_energy = 1.35
	key.look_at_from_position(Vector3(0.55, 1.0, 1.1), Vector3(0.0, -0.08, -0.35), Vector3.UP)
	add_child(key)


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
	tex.width = 64
	tex.height = 64
	return tex


static func _make_hand_basis(is_left: bool, dir_fingers: Vector3, dir_palm: Vector3, sc: float) -> Basis:
	var sign_val := -1.0 if is_left else 1.0
	var df := Vector3(-sign_val * dir_fingers.x, dir_fingers.y, dir_fingers.z).normalized()
	var dp := Vector3(-sign_val * dir_palm.x, dir_palm.y, dir_palm.z).normalized()
	var y_axis := -df
	var x_raw := dp if is_left else -dp
	var proj := x_raw - y_axis * x_raw.dot(y_axis)
	if proj.length_squared() < 0.0001:
		proj = Vector3.RIGHT if is_left else Vector3.LEFT
	var x_axis := proj.normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	return Basis(x_axis, y_axis, z_axis).scaled(Vector3.ONE * sc)


func get_pose_basis(is_left: bool, pose_key: Variant) -> Basis:
	var pdef: Dictionary = POSE_DEFS.get(pose_key, POSE_DEFS["idle"])
	return _make_hand_basis(is_left, pdef["dir_fingers"], pdef["dir_palm"], 1.0)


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
	var idle_def: Dictionary = POSE_DEFS["idle"]
	var ip: Vector3 = idle_def["pos"]
	var base_pos := Vector3(sign_val * ip.x, ip.y, ip.z)

	var anchor := Node3D.new()
	anchor.position = base_pos

	var pivot := Node3D.new()
	anchor.add_child(pivot)

	var model_root := scene.instantiate() as Node3D
	var start_q := _make_hand_basis(is_left, idle_def["dir_fingers"], idle_def["dir_palm"], 1.0).get_rotation_quaternion()
	var start_sc: float = float(idle_def["scale"])
	model_root.transform.basis = Basis(start_q).scaled(Vector3.ONE * start_sc)
	pivot.add_child(model_root)

	# Stylized Obsidian Gauntlet Shader (512x512 baked RGB mask) + thin comic ink contour
	var gauntlet_mat := ShaderMaterial.new()
	gauntlet_mat.shader = SHADER_GAUNTLET
	gauntlet_mat.set_shader_parameter("detail_mask", TEX_GAUNTLET_LEFT if is_left else TEX_GAUNTLET_RIGHT)
	var default_pal: Dictionary = ELEMENT_PALETTES[1]
	gauntlet_mat.set_shader_parameter("element_color", default_pal["color"])
	gauntlet_mat.set_shader_parameter("element_core", default_pal["core"])
	gauntlet_mat.set_shader_parameter("glow_strength", 1.48)

	var outline_mat := ShaderMaterial.new()
	outline_mat.shader = SHADER_OUTLINE
	outline_mat.set_shader_parameter("outline_width", 0.0018)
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

	# Compact outer-rim comic GPU flames (10 tongues, dims to 0.20 during seal poses so fingers are 100% clear!)
	var hand_flames := GPUParticles3D.new()
	hand_flames.name = "HandFlamesGPU"
	hand_flames.amount = 10
	hand_flames.lifetime = 0.40
	hand_flames.preprocess = 0.25
	hand_flames.amount_ratio = 0.85
	hand_flames.emitting = true
	hand_flames.local_coords = true
	hand_flames.position = Vector3(sign_val * 0.015, 0.042, -0.052)
	hand_flames.visibility_aabb = AABB(Vector3(-0.3, -0.2, -0.3), Vector3(0.6, 0.6, 0.6))

	var fp_mat := ParticleProcessMaterial.new()
	fp_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fp_mat.emission_box_extents = Vector3(0.028, 0.008, 0.010)
	fp_mat.direction = Vector3(-sign_val * 0.06, 1.0, -0.08)
	fp_mat.spread = 16.0
	fp_mat.initial_velocity_min = 0.08
	fp_mat.initial_velocity_max = 0.16
	fp_mat.gravity = Vector3(0.0, 0.16, 0.0)
	fp_mat.scale_min = 0.72
	fp_mat.scale_max = 1.15
	var fgrad := Gradient.new()
	fgrad.set_offset(0, 0.0)
	fgrad.set_color(0, Color(1, 1, 1, 0.96))
	fgrad.add_point(0.65, Color(1, 1, 1, 0.84))
	fgrad.set_offset(fgrad.get_point_count() - 1, 1.0)
	fgrad.set_color(fgrad.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var fcurve := GradientTexture1D.new()
	fcurve.gradient = fgrad
	fp_mat.color_ramp = fcurve
	hand_flames.process_material = fp_mat

	var flame_shader_mat := ShaderMaterial.new()
	flame_shader_mat.shader = SHADER_FLAME
	flame_shader_mat.set_shader_parameter("flame_tex", TEX_FLAME_ATLAS)
	flame_shader_mat.set_shader_parameter("core_color", default_pal["core"])
	flame_shader_mat.set_shader_parameter("mid_color", default_pal["mid"])
	flame_shader_mat.set_shader_parameter("edge_color", default_pal["edge"])
	flame_shader_mat.set_shader_parameter("emission_boost", 1.02)
	var fquad := QuadMesh.new()
	fquad.size = Vector2(0.036, 0.048)
	fquad.material = flame_shader_mat
	hand_flames.draw_pass_1 = fquad
	pivot.add_child(hand_flames)

	# Dedicated fingertip flame crest for Seal 1 (ALEV 2-finger sword seal, bone-tracked live!)
	var tip_flame_mat := ShaderMaterial.new()
	tip_flame_mat.shader = SHADER_FLAME
	tip_flame_mat.set_shader_parameter("flame_tex", TEX_FLAME_ATLAS)
	tip_flame_mat.set_shader_parameter("core_color", ELEMENT_PALETTES[1]["core"])
	tip_flame_mat.set_shader_parameter("mid_color", ELEMENT_PALETTES[1]["mid"])
	tip_flame_mat.set_shader_parameter("edge_color", ELEMENT_PALETTES[1]["edge"])
	tip_flame_mat.set_shader_parameter("emission_boost", 1.08)
	var tip_fq := QuadMesh.new()
	tip_fq.size = Vector2(0.056, 0.082)
	tip_fq.material = tip_flame_mat
	var tip_flame := MeshInstance3D.new()
	tip_flame.mesh = tip_fq
	tip_flame.visible = false
	tip_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tip_flame)

	# Dedicated live 3D crackling arc for Seal 2 (ŞOK: index-tip <-> pinky-tip!)
	var arc_mesh := ImmediateMesh.new()
	var arc_mat := StandardMaterial3D.new()
	arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arc_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	arc_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	arc_mat.albedo_color = Color("#fef08a")
	var arc_mi := MeshInstance3D.new()
	arc_mi.mesh = arc_mesh
	arc_mi.material_override = arc_mat
	arc_mi.visible = false
	arc_mi.extra_cull_margin = 4.0
	arc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(arc_mi)

	# Real volumetric 3D spell orb (cradled in hand or inside GÖLGE void claw!)
	var orb_mat := ShaderMaterial.new()
	orb_mat.shader = SHADER_ORB
	orb_mat.set_shader_parameter("core_color", default_pal["core"])
	orb_mat.set_shader_parameter("outer_color", default_pal["color"])
	orb_mat.set_shader_parameter("mode", 0.0)
	orb_mat.set_shader_parameter("intensity", 1.25)
	var oquad := QuadMesh.new()
	oquad.size = Vector2(0.068, 0.068)
	oquad.material = orb_mat
	var spell_orb := MeshInstance3D.new()
	spell_orb.mesh = oquad
	spell_orb.visible = false
	spell_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spell_orb)

	# Crisp geometric cyan/gold seal rune ring (mode == 1) hovering in front of open palm during seals
	var ring_mat := ShaderMaterial.new()
	ring_mat.shader = SHADER_MANDALA
	ring_mat.set_shader_parameter("mode", 1)
	ring_mat.set_shader_parameter("primary_color", Color("#7dd3fc"))
	ring_mat.set_shader_parameter("accent_color", Color("#f6d98a"))
	ring_mat.set_shader_parameter("spin_speed", 1.2)
	ring_mat.set_shader_parameter("emission_boost", 1.25)
	var rquad := QuadMesh.new()
	rquad.size = Vector2(0.115, 0.115)
	rquad.material = ring_mat
	var seal_ring := MeshInstance3D.new()
	seal_ring.mesh = rquad
	seal_ring.visible = false
	seal_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seal_ring)

	# 12 orbiting palm sparks (kept strictly 12 per verify_v050.gd!)
	var sparks := GPUParticles3D.new()
	sparks.name = "PalmSparksGPU"
	sparks.amount = 12
	sparks.lifetime = 0.58
	sparks.emitting = false
	sparks.visibility_aabb = AABB(Vector3(-0.3, -0.3, -0.3), Vector3(0.6, 0.6, 0.6))
	var sp_pmat := ParticleProcessMaterial.new()
	sp_pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	sp_pmat.emission_sphere_radius = 0.042
	sp_pmat.gravity = Vector3.ZERO
	sp_pmat.orbit_velocity_min = 0.75
	sp_pmat.orbit_velocity_max = 1.65
	sp_pmat.initial_velocity_min = 0.02
	sp_pmat.initial_velocity_max = 0.07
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
	squad.size = Vector2(0.015, 0.015)
	squad.material = smat
	sparks.draw_pass_1 = squad
	add_child(sparks)

	return {
		"is_left": is_left,
		"sign": sign_val,
		"anchor": anchor,
		"pivot": pivot,
		"model_root": model_root,
		"cur_quat": start_q,
		"cur_scale": start_sc,
		"skeleton": skel,
		"bone_idx": bone_idx,
		"g_rest": g_rest,
		"local_rest": local_rest,
		"cur_delta": cur_delta,
		"chains": chains,
		"gauntlet_mat": gauntlet_mat,
		"hand_flames": hand_flames,
		"flame_mat": flame_shader_mat,
		"tip_flame": tip_flame,
		"tip_flame_mat": tip_flame_mat,
		"arc_mi": arc_mi,
		"arc_mesh": arc_mesh,
		"arc_mat": arc_mat,
		"spell_orb": spell_orb,
		"orb_mat": orb_mat,
		"seal_ring": seal_ring,
		"ring_mat": ring_mat,
		"sparks": sparks,
		"spark_mat": smat,
		"cur_emissive": default_pal["color"],
		"cur_core": default_pal["core"],
		"emissive_power": 1.48,
	}


func _get_bone_vm_pos(rig: Dictionary, bone_name: String) -> Vector3:
	var skel: Skeleton3D = rig.get("skeleton")
	var bidx: Dictionary = rig.get("bone_idx", {})
	if skel == null or not bidx.has(bone_name):
		return (rig["anchor"] as Node3D).position
	var idx: int = bidx[bone_name]
	var pose: Transform3D = skel.get_bone_global_pose(idx)
	return skel.transform * pose.origin


func _get_bone_vm_world(rig: Dictionary, bone_name: String) -> Vector3:
	var skel: Skeleton3D = rig.get("skeleton")
	var bidx: Dictionary = rig.get("bone_idx", {})
	if skel == null or not bidx.has(bone_name):
		return (rig["anchor"] as Node3D).position
	var idx: int = bidx[bone_name]
	var pose: Transform3D = skel.get_bone_global_pose(idx)
	return (rig["model_root"] as Node3D).transform * (skel.transform * pose.origin)


func _bone_local_to_vm(rig: Dictionary, bone_name: String) -> Vector3:
	var skel: Skeleton3D = rig.get("skeleton")
	var bidx: Dictionary = rig.get("bone_idx", {})
	if skel == null or not bidx.has(bone_name):
		return (rig["anchor"] as Node3D).position
	var idx: int = bidx[bone_name]
	# Compute exact transform chain from viewmodel root -> anchor -> pivot -> model_root -> skel -> bone
	var xform := (rig["anchor"] as Node3D).transform * (rig["pivot"] as Node3D).transform * (rig["model_root"] as Node3D).transform
	var n: Node = skel
	var chain: Array[Transform3D] = []
	while n != null and n != rig["model_root"]:
		if n is Node3D:
			chain.append((n as Node3D).transform)
		n = n.get_parent()
	chain.reverse()
	for t in chain:
		xform = xform * t
	return xform * skel.get_bone_global_pose(idx).origin


func _draw_lightning_ribbon(im: ImmediateMesh, a: Vector3, b: Vector3, half_w: float, segs: int, jitter: float, seed_off: float) -> void:
	im.clear_surfaces()
	var diff := b - a
	if diff.length_squared() < 0.00001:
		return
	var dir := diff.normalized()
	var side := dir.cross(Vector3.BACK)
	if side.length_squared() < 0.0001:
		side = dir.cross(Vector3.UP)
	side = side.normalized() * half_w
	var up_n := side.normalized().cross(dir).normalized()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var pt := a.lerp(b, t)
		if i > 0 and i < segs:
			var w1 := sin(_time * 42.0 + float(i) * 4.7 + seed_off)
			var w2 := cos(_time * 36.0 + float(i) * 6.3 - seed_off)
			pt += side.normalized() * (w1 * jitter) + up_n * (w2 * jitter * 0.65)
		im.surface_add_vertex(pt - side)
		im.surface_add_vertex(pt + side)
	im.surface_end()


func get_bone_count(is_left: bool) -> int:
	var rig := left_rig if is_left else right_rig
	var skel: Skeleton3D = rig.get("skeleton")
	return skel.get_bone_count() if skel != null else 0


func set_selected_seal(seal_id: int) -> void:
	_selected_seal_id = posmod(seal_id, 4)


func trigger_seal_flick() -> void:
	_flick_timer = FLICK_DUR


func set_flow_level(flow_ratio: float) -> void:
	_flow_level = clampf(flow_ratio, 0.0, 1.0)


func add_look_sway(rel: Vector2) -> void:
	_sway.x = clampf(_sway.x - rel.x * 0.00016, -0.026, 0.026)
	_sway.y = clampf(_sway.y + rel.y * 0.00016, -0.020, 0.020)


func trigger_jump_impulse() -> void:
	_air_offset_y = -0.024


func trigger_land_impulse(impact: float) -> void:
	_land_bounce_y = -0.032 * clampf(impact, 0.2, 1.0)


func set_pending_seals(left_seal: Variant, right_seal: Variant) -> void:
	left_seal_pose = "idle" if left_seal == null else int(left_seal)
	right_seal_pose = "idle" if right_seal == null else int(right_seal)


func set_held_spells(left_spell: Variant, right_spell: Variant) -> void:
	left_spell_color = left_spell["color"] if left_spell != null else null
	right_spell_color = right_spell["color"] if right_spell != null else null
	left_spell_delivery = String(left_spell.get("delivery", "")) if left_spell != null else ""
	right_spell_delivery = String(right_spell.get("delivery", "")) if right_spell != null else ""
	left_spell_mode = _delivery_to_orb_mode(left_spell_delivery) if left_spell != null else 0.0
	right_spell_mode = _delivery_to_orb_mode(right_spell_delivery) if right_spell != null else 0.0


func _delivery_to_orb_mode(delivery: String) -> float:
	if delivery in ["vortex", "travelling_vortex", "crush", "seed", "supernova"]:
		return 1.0
	if delivery in ["wave", "chain", "hammer", "sky_hammer", "gravity_crush", "homing", "swarm"]:
		return 2.0
	return 0.0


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


func trigger_single_cast(side: String, delivery: String = "projectile") -> void:
	_synthesis_timer = 0.0
	if side == "left":
		_cast_left_timer = CAST_SINGLE_DUR
		_cast_left_delivery = delivery
	else:
		_cast_right_timer = CAST_SINGLE_DUR
		_cast_right_delivery = delivery


func trigger_fusion_cast(color: Color) -> void:
	_synthesis_timer = 0.0
	_cast_left_timer = 0.0
	_cast_right_timer = 0.0
	_fusion_timer = FUSION_DUR
	_fusion_color = color


func _resolve_effective_pose(is_left: bool) -> Variant:
	if _fusion_timer > 0.0:
		var norm := 1.0 - _fusion_timer / FUSION_DUR
		return "fusion_charge" if norm < 0.375 else "fusion_blast"

	var cast_t := _cast_left_timer if is_left else _cast_right_timer
	if cast_t > 0.0:
		var norm := 1.0 - cast_t / CAST_SINGLE_DUR
		if norm >= 0.22:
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
	_bob_phase += delta * (6.4 + move_speed * 0.52)
	_sway *= exp(-10.0 * delta)
	_air_offset_y = lerpf(_air_offset_y, clampf(-vertical_vel * 0.0028, -0.022, 0.022), 1.0 - exp(-10.0 * delta))
	_land_bounce_y = lerpf(_land_bounce_y, 0.0, 1.0 - exp(-12.0 * delta))
	_flick_timer = maxf(0.0, _flick_timer - delta)

	_sign_left_timer = maxf(0.0, _sign_left_timer - delta)
	_sign_right_timer = maxf(0.0, _sign_right_timer - delta)
	_synthesis_timer = maxf(0.0, _synthesis_timer - delta)
	_cast_left_timer = maxf(0.0, _cast_left_timer - delta)
	_cast_right_timer = maxf(0.0, _cast_right_timer - delta)
	_fusion_timer = maxf(0.0, _fusion_timer - delta)

	var left_eff: Variant = _resolve_effective_pose(true)
	var right_eff: Variant = _resolve_effective_pose(false)

	_update_single_rig(left_rig, left_eff, left_spell_color, left_spell_mode, delta, move_speed, _sign_left_timer, _cast_left_timer, _cast_left_delivery, is_dashing, left_spell_delivery)
	_update_single_rig(right_rig, right_eff, right_spell_color, right_spell_mode, delta, move_speed, _sign_right_timer, _cast_right_timer, _cast_right_delivery, is_dashing, right_spell_delivery)

	# Dual-palm live energy tether during synthesis & fusion charge!
	var l_palm := _bone_local_to_vm(left_rig, "middle-finger-metacarpal")
	var r_palm := _bone_local_to_vm(right_rig, "middle-finger-metacarpal")
	if _fusion_timer > 0.0:
		var norm := 1.0 - _fusion_timer / FUSION_DUR
		if norm < 0.375:
			var charge_t := norm / 0.375
			_fusion_orb_mi.visible = true
			_fusion_orb_mi.position = (l_palm + r_palm) * 0.5 + Vector3(0.0, 0.015, -0.025)
			var sc := 0.55 + charge_t * 0.95
			_fusion_orb_mi.scale = Vector3.ONE * sc
			_fusion_orb_mat.set_shader_parameter("outer_color", _fusion_color)
			_fusion_orb_mat.set_shader_parameter("core_color", Color("#fff9d6"))
			_fusion_orb_mat.set_shader_parameter("intensity", 1.3 + charge_t * 0.65)
			_tether_mat.albedo_color = Color(_fusion_color.r, _fusion_color.g, _fusion_color.b, 0.90)
			_draw_lightning_ribbon(_tether_mesh, l_palm, r_palm, 0.009, 10, 0.014, 0.5)
		else:
			var blast_t := (norm - 0.375) / 0.625
			_fusion_orb_mi.visible = blast_t < 0.30
			_fusion_orb_mi.scale = Vector3.ONE * (1.5 + blast_t * 2.2)
			_tether_mesh.clear_surfaces()
	elif _synthesis_timer > 0.0:
		_fusion_orb_mi.visible = false
		var elapsed := SYNTH_TOTAL_DUR - _synthesis_timer
		var p := sin(clampf(elapsed / SYNTH_TOTAL_DUR, 0.0, 1.0) * PI)
		_tether_mat.albedo_color = Color(_synth_color.r, _synth_color.g, _synth_color.b, 0.88 * p)
		_draw_lightning_ribbon(_tether_mesh, l_palm, r_palm, 0.007 * (0.4 + 0.6 * p), 10, 0.012, 1.7)
	else:
		_fusion_orb_mi.visible = false
		_tether_mesh.clear_surfaces()


func _update_single_rig(
	rig: Dictionary,
	pose_key: Variant,
	spell_color: Variant,
	spell_mode: float,
	delta: float,
	move_speed: float,
	sign_timer: float,
	cast_timer: float,
	cast_delivery: String,
	is_dashing: bool,
	held_delivery: String = ""
) -> void:
	if rig.is_empty():
		return
	var is_left: bool = rig["is_left"]
	var sign_val: float = rig["sign"]
	var pdef: Dictionary = POSE_DEFS.get(pose_key, POSE_DEFS["idle"])
	var showing_seal := pose_key is int
	var speed_k := 26.0 if (sign_timer > 0.0 or cast_timer > 0.0 or _fusion_timer > 0.0) else 16.0
	var alpha := 1.0 - exp(-speed_k * delta)
	var breathe := 0.032 * sin(_time * 4.0 + (0.0 if is_left else 1.3)) if (pose_key is String and pose_key == "cradle") else 0.0

	# 1. Animate all 25 WebXR bones smoothly
	var skel: Skeleton3D = rig["skeleton"]
	if skel != null and rig["g_rest"].has("wrist"):
		var cur_delta: Dictionary = rig["cur_delta"]
		var fingers_dict: Dictionary = pdef["fingers"]
		var spread_dict: Dictionary = pdef["spread"]

		var thumb_angles: Array = fingers_dict["thumb"]
		var thumb_names := ["thumb-metacarpal", "thumb-phalanx-proximal", "thumb-phalanx-distal"]
		var thumb_spread := 0.22 * sign_val if (showing_seal and int(pose_key) == 0) else (0.24 * sign_val if (showing_seal and int(pose_key) == 3) else -0.06 * sign_val)
		for i in range(3):
			var bn: String = thumb_names[i]
			if cur_delta.has(bn):
				var c_val := float(thumb_angles[i]) + breathe * 0.4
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

	# 2. Interpolate Hero-Stage position AND per-pose 3/4 basis orientation!
	var bp: Vector3 = pdef["pos"]
	var idle_x := sin(_time * 1.45 + (0.0 if is_left else 1.1)) * 0.004
	var idle_y := cos(_time * 1.85 + (0.0 if is_left else 0.7)) * 0.005
	var walk_amp := minf(1.0, move_speed / 8.0)
	var bob_x := sin(_bob_phase) * 0.011 * walk_amp
	var bob_y := absf(cos(_bob_phase)) * 0.012 * walk_amp

	var tx := sign_val * bp.x + idle_x + bob_x + _sway.x
	var ty := bp.y + idle_y - bob_y + _sway.y + _air_offset_y + _land_bounce_y
	var tz := bp.z
	var prx := 0.0
	var pry := 0.0
	var prz := 0.0

	if is_dashing:
		tz += 0.036
		ty -= 0.016
		prx += 0.14

	if _flick_timer > 0.0:
		var fl := sin((_flick_timer / FLICK_DUR) * PI)
		prz += sign_val * 0.14 * fl
		ty += 0.012 * fl

	if sign_timer > 0.0:
		var snorm := 1.0 - sign_timer / SIGN_SNAP_DUR
		if snorm < 0.30:
			var dip := sin((snorm / 0.30) * PI)
			ty -= 0.026 * dip
			prx += 0.18 * dip
		else:
			var pop := sin(((snorm - 0.30) / 0.70) * PI)
			ty += 0.026 * pop
			tz -= 0.020 * pop
			prz += sign_val * 0.10 * pop

	if _synthesis_timer > 0.0:
		var elapsed := SYNTH_TOTAL_DUR - _synthesis_timer
		if elapsed < SYNTH_HOLD_SPLIT:
			# Pull BOTH sealed hands close to center screen so you watch them combine!
			var h_t := elapsed / SYNTH_HOLD_SPLIT
			tx = lerpf(tx, sign_val * 0.090, h_t)
			ty = lerpf(ty, -0.052, h_t * 0.7)
		else:
			var c_t := (elapsed - SYNTH_HOLD_SPLIT) / (SYNTH_TOTAL_DUR - SYNTH_HOLD_SPLIT)
			var p := sin(c_t * PI)
			tx = lerpf(tx, sign_val * 0.11, p * 0.6)
			ty += 0.022 * p

	if cast_timer > 0.0:
		var norm := 1.0 - cast_timer / CAST_SINGLE_DUR
		if cast_delivery == "wave":
			var push := sin(norm * PI)
			tz -= 0.14 * push
			ty += 0.025 * push
			prx -= 0.18 * push
		elif cast_delivery == "beam" or cast_delivery == "chain":
			var hold := sin(minf(1.0, norm / 0.25) * PI * 0.5) * (1.0 - smoothstep(0.75, 1.0, norm))
			tz -= 0.11 * hold
			tx += sin(_time * 48.0) * 0.005 * hold
			ty += cos(_time * 52.0) * 0.005 * hold
		elif cast_delivery == "sky_hammer":
			if norm < 0.35:
				var up_t := sin((norm / 0.35) * PI * 0.5)
				ty += 0.085 * up_t
				prx += 0.24 * up_t
			else:
				var slam := sin(((norm - 0.35) / 0.65) * PI)
				ty -= 0.068 * slam
				tz -= 0.075 * slam
				prx -= 0.42 * slam
		elif cast_delivery == "gravity_crush":
			if norm < 0.45:
				var lift := sin((norm / 0.45) * PI * 0.5)
				ty += 0.072 * lift
				prx -= 0.14 * lift
			else:
				var crush := sin(((norm - 0.45) / 0.55) * PI)
				ty -= 0.082 * crush
				prx -= 0.36 * crush
		elif cast_delivery == "lance":
			var thrust := sin(norm * PI)
			tz -= 0.19 * thrust
			ty += 0.015 * thrust
			prx -= 0.08 * thrust
		else:
			if norm < 0.22:
				var wu := sin((norm / 0.22) * PI * 0.5)
				tz += 0.042 * wu
				prx += 0.18 * wu
			else:
				var push := sin(((norm - 0.22) / 0.78) * PI)
				tz -= 0.15 * push
				ty += 0.032 * push
				prx -= 0.34 * push

	if _fusion_timer > 0.0:
		var norm := 1.0 - _fusion_timer / FUSION_DUR
		if norm < 0.375:
			var pull := norm / 0.375
			tx = lerpf(tx, sign_val * 0.058, pull)
			ty = lerpf(ty, -0.048, pull)
			tz -= 0.015 * pull
		else:
			var push := sin(((norm - 0.375) / 0.625) * PI)
			tz -= 0.12 * push
			ty += 0.036 * push
			prx -= 0.18 * push

	var anchor: Node3D = rig["anchor"]
	var pivot: Node3D = rig["pivot"]
	var model_root: Node3D = rig["model_root"]
	var palpha := 1.0 - exp(-18.0 * delta)
	anchor.position = anchor.position.lerp(Vector3(tx, ty, tz), palpha)
	pivot.rotation = pivot.rotation.lerp(Vector3(prx, pry, prz), palpha)

	var tgt_q := _make_hand_basis(is_left, pdef["dir_fingers"], pdef["dir_palm"], 1.0).get_rotation_quaternion()
	var tgt_sc: float = float(pdef["scale"])
	var cur_q: Quaternion = (rig["cur_quat"] as Quaternion).slerp(tgt_q, palpha)
	var cur_sc: float = lerpf(float(rig["cur_scale"]), tgt_sc, palpha)
	rig["cur_quat"] = cur_q
	rig["cur_scale"] = cur_sc
	model_root.transform.basis = Basis(cur_q).scaled(Vector3.ONE * cur_sc)

	# 3. Drive shader veins, compact rim flames, and live bone-tracked seal VFX!
	var pal: Dictionary = ELEMENT_PALETTES.get(_selected_seal_id, ELEMENT_PALETTES[1])
	var target_col: Color = pal["color"]
	var target_core: Color = pal["core"]
	var flame_mid: Color = pal["mid"]
	var flame_edge: Color = pal["edge"]
	var target_power := 1.38 + _flow_level * 0.45
	var flame_ratio := 0.72
	var flame_boost := 1.0

	if showing_seal:
		var sp: Dictionary = ELEMENT_PALETTES.get(int(pose_key), ELEMENT_PALETTES[1])
		target_col = sp["color"]
		target_core = sp["core"]
		flame_mid = sp["mid"]
		flame_edge = sp["edge"]
		target_power = 1.68 + _flow_level * 0.35
		flame_ratio = 0.20 # Keep all 5 fingers 100% unobstructed during seal gestures!
		flame_boost = 0.85
	elif pose_key is String and (pose_key == "fusion_charge" or pose_key == "fusion_blast"):
		target_col = _fusion_color
		target_core = Color("#fff8d6")
		flame_mid = _fusion_color
		flame_edge = _fusion_color.darkened(0.45)
		target_power = 2.05
		flame_ratio = 0.85
		flame_boost = 1.05
	elif spell_color != null:
		target_col = spell_color
		target_core = (spell_color as Color).lightened(0.52)
		flame_mid = spell_color
		flame_edge = (spell_color as Color).darkened(0.45)
		target_power = 1.60 + _flow_level * 0.35 + sin(_time * 5.2) * 0.14
		flame_ratio = 0.30
		flame_boost = 0.90

	if _flick_timer > 0.0:
		target_power += 0.55

	rig["cur_emissive"] = (rig["cur_emissive"] as Color).lerp(target_col, palpha)
	rig["cur_core"] = (rig["cur_core"] as Color).lerp(target_core, palpha)
	rig["emissive_power"] = lerpf(float(rig["emissive_power"]), target_power, palpha)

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
	fmat.set_shader_parameter("emission_boost", flame_boost)

	# Bone-tracked live per-seal VFX!
	var tip_flame: MeshInstance3D = rig["tip_flame"]
	var arc_mi: MeshInstance3D = rig["arc_mi"]
	var arc_mesh: ImmediateMesh = rig["arc_mesh"]
	var spell_orb: MeshInstance3D = rig["spell_orb"]
	var orb_mat: ShaderMaterial = rig["orb_mat"]
	var seal_ring: MeshInstance3D = rig["seal_ring"]
	var ring_mat: ShaderMaterial = rig["ring_mat"]
	var sparks: GPUParticles3D = rig["sparks"]
	var spark_mat: StandardMaterial3D = rig["spark_mat"]

	var palm_pos := _bone_local_to_vm(rig, "middle-finger-metacarpal") + Vector3(0.0, 0.015, 0.020)
	var palm_up_pos := _bone_local_to_vm(rig, "middle-finger-metacarpal") + Vector3(0.0, 0.056, -0.008)
	sparks.position = palm_up_pos

	tip_flame.visible = false
	arc_mi.visible = false
	seal_ring.visible = false
	spell_orb.visible = false

	if showing_seal:
		var sid := int(pose_key)
		var sp: Dictionary = ELEMENT_PALETTES.get(sid, ELEMENT_PALETTES[1])
		var sc_col: Color = sp["color"]
		spark_mat.albedo_color = Color(sc_col.r, sc_col.g, sc_col.b, 0.85)
		sparks.emitting = true

		if sid == 0:
			# KUVVET: crisp cyan geometric halo framing the wide-open pushing palm
			seal_ring.visible = true
			seal_ring.position = palm_pos + Vector3(-sign_val * 0.012, 0.056, -0.038)
			seal_ring.scale = Vector3.ONE * 1.25
			seal_ring.rotation.z += delta * 2.4 * sign_val
			ring_mat.set_shader_parameter("primary_color", Color("#38bdf8"))
			ring_mat.set_shader_parameter("accent_color", Color("#e0f2fe"))
			ring_mat.set_shader_parameter("emission_boost", 1.25)
		elif sid == 1:
			# ALEV: blazing comic fingertip flame right above index+middle sword tips!
			var idx_tip := _bone_local_to_vm(rig, "index-finger-tip")
			var mid_tip := _bone_local_to_vm(rig, "middle-finger-tip")
			tip_flame.visible = true
			tip_flame.position = (idx_tip + mid_tip) * 0.5 + Vector3(0.0, 0.028, -0.005)
			var f_pulse := 0.94 + sin(_time * 12.0) * 0.09
			tip_flame.scale = Vector3.ONE * f_pulse
		elif sid == 2:
			# ŞOK: LIVE crackling 3D electric arc connecting index-finger-tip <-> pinky-finger-tip!
			var idx_tip := _bone_local_to_vm(rig, "index-finger-tip")
			var pnk_tip := _bone_local_to_vm(rig, "pinky-finger-tip")
			arc_mi.visible = true
			(rig["arc_mat"] as StandardMaterial3D).albedo_color = Color("#fef08a")
			_draw_lightning_ribbon(arc_mesh, idx_tip, pnk_tip, 0.0048, 8, 0.010, 0.0 if is_left else 3.1)
		elif sid == 3:
			# GÖLGE: spinning void singularity right inside cupped palm-up claw!
			spell_orb.visible = true
			spell_orb.position = palm_up_pos
			var pulse := 0.88 + sin(_time * 6.5) * 0.08
			spell_orb.scale = Vector3.ONE * pulse
			orb_mat.set_shader_parameter("core_color", Color("#e9d5ff"))
			orb_mat.set_shader_parameter("outer_color", Color("#a855f7"))
			orb_mat.set_shader_parameter("mode", 1.0)
			orb_mat.set_shader_parameter("intensity", 1.35)
	elif spell_color != null:
		# Holding a forged base spell: visually distinct VFX per archetype!
		var c: Color = spell_color
		var pulse := 0.95 + sin(_time * 6.8 + (0.0 if is_left else 1.7)) * 0.10
		spell_orb.visible = true
		spell_orb.position = palm_up_pos
		spell_orb.scale = Vector3.ONE * pulse
		orb_mat.set_shader_parameter("core_color", c.lightened(0.55))
		orb_mat.set_shader_parameter("outer_color", c)
		orb_mat.set_shader_parameter("mode", spell_mode)
		orb_mat.set_shader_parameter("intensity", 1.32 + _flow_level * 0.25)

		seal_ring.visible = true
		seal_ring.position = palm_up_pos + Vector3(0.0, -0.004, -0.006)
		seal_ring.scale = Vector3.ONE * (0.76 * pulse)
		ring_mat.set_shader_parameter("primary_color", c)
		ring_mat.set_shader_parameter("accent_color", c.lightened(0.6))
		ring_mat.set_shader_parameter("emission_boost", 0.98)

		if held_delivery in ["sky_hammer", "gravity_crush"]:
			# Horizontal orbiting storm anvil / gravity halo
			seal_ring.rotation.x = deg_to_rad(68.0)
			seal_ring.rotation.z += delta * 2.5 * sign_val
			ring_mat.set_shader_parameter("spin_speed", 2.0)
			arc_mesh.clear_surfaces()
		elif held_delivery in ["travelling_vortex", "seed"]:
			# Dark singularity with fast swirling halo
			seal_ring.rotation.x = deg_to_rad(28.0)
			seal_ring.rotation.z += delta * 3.8 * sign_val
			ring_mat.set_shader_parameter("spin_speed", 2.8)
			orb_mat.set_shader_parameter("mode", 1.0)
			arc_mesh.clear_surfaces()
		elif held_delivery == "chain":
			# Live crackling electric arc leaping between index-tip and pinky-tip above orb!
			seal_ring.rotation.x = 0.0
			seal_ring.rotation.z += delta * 2.2 * sign_val
			ring_mat.set_shader_parameter("spin_speed", 1.6)
			var idx_tip := _bone_local_to_vm(rig, "index-finger-tip")
			var pnk_tip := _bone_local_to_vm(rig, "pinky-finger-tip")
			arc_mi.visible = true
			(rig["arc_mat"] as StandardMaterial3D).albedo_color = Color("#fef08a")
			_draw_lightning_ribbon(arc_mesh, idx_tip + Vector3(0.0, 0.026, 0.0), pnk_tip + Vector3(0.0, 0.026, 0.0), 0.0062, 8, 0.013, 0.2 if is_left else 2.8)
		elif held_delivery == "lance":
			# Glowing vertical molten spear-spire rising directly out of palm!
			seal_ring.rotation.x = deg_to_rad(68.0)
			seal_ring.rotation.z += delta * 2.0 * sign_val
			ring_mat.set_shader_parameter("spin_speed", 1.4)
			arc_mi.visible = true
			(rig["arc_mat"] as StandardMaterial3D).albedo_color = Color("#fef08a")
			_draw_lightning_ribbon(arc_mesh, palm_up_pos + Vector3(0.0, -0.01, 0.0), palm_up_pos + Vector3(0.0, 0.125, -0.01), 0.0055, 6, 0.0018, 0.0)
		else:
			seal_ring.rotation.x = 0.0
			seal_ring.rotation.z += delta * 1.9 * sign_val
			ring_mat.set_shader_parameter("spin_speed", 1.4)
			if held_delivery == "mortar":
				hand_flames.amount_ratio = lerpf(hand_flames.amount_ratio, 0.58, palpha)
			arc_mesh.clear_surfaces()

		spark_mat.albedo_color = Color(c.r, c.g, c.b, 0.92)
		sparks.emitting = true
	else:
		seal_ring.rotation.x = 0.0
		sparks.emitting = false
		arc_mesh.clear_surfaces()
