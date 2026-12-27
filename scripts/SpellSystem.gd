class_name SpellSystem
extends Node3D

signal state_changed(state: Dictionary)
signal banner_requested(tier: String, title: String, desc: String, color: Color)
signal hit_confirmed(is_crit: bool)
signal reaction_triggered(world_pos: Vector3, title: String, color: Color)
signal flow_changed(flow_value: float, multiplier: float, combo_count: int)
signal hitstop_requested(duration: float)
signal kill_burst_requested(world_pos: Vector3, color: Color)

const SHADER_ORB := preload("res://shaders/spell_orb.gdshader")
const SHADER_WAVE := preload("res://shaders/spell_wave.gdshader")
const SHADER_MANDALA := preload("res://shaders/mandala_window.gdshader")

const QUICK_BOLT_COOLDOWN := 0.28
const FUSION_BUFFER_TIME := 0.14
const FLOW_DECAY_DELAY := 2.8
const FLOW_DECAY_RATE := 10.0

var active_seal := 0
var pending_left_seal: Variant = null
var pending_right_seal: Variant = null
var left_spell: Variant = null
var right_spell: Variant = null
var _next_replace_slot := "left"

var discovered_base: Dictionary = {}
var discovered_fusions: Dictionary = {}

# Kadim Akış (Flow Combo) state
var flow_value := 0.0
var combo_count := 0
var _flow_decay_wait := 0.0
var _last_flow_emit := -1.0
var _last_combo_emit := -1

var _quick_bolt_cd := 0.0
var _fusion_buffer_timer := 0.0

var _player: PlayerController
var _enemies: EnemyManager
var _hands: HandsViewModel
var _sound: SoundEngine
var _stats_ref: Dictionary = {}

var _glow_tex: GradientTexture2D
var _ring_tex: GradientTexture2D

var _projectiles: Array[Dictionary] = []
var _waves: Array[Dictionary] = []
var _vortexes: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _seeds: Array[Dictionary] = []


func _ready() -> void:
	_glow_tex = _create_glow_tex()
	_ring_tex = _create_ring_tex()


func setup(player: PlayerController, enemies: EnemyManager, hands: HandsViewModel, sound: SoundEngine, stats: Dictionary) -> void:
	_player = player
	_enemies = enemies
	_hands = hands
	_sound = sound
	_stats_ref = stats


func reset_spells() -> void:
	active_seal = 0
	pending_left_seal = null
	pending_right_seal = null
	left_spell = null
	right_spell = null
	_next_replace_slot = "left"

	flow_value = 0.0
	combo_count = 0
	_flow_decay_wait = 0.0
	_quick_bolt_cd = 0.0
	_fusion_buffer_timer = 0.0
	_last_flow_emit = -1.0
	_last_combo_emit = -1

	for arr in [_projectiles, _waves, _vortexes, _beams, _bolts, _rings, _bursts, _seeds]:
		for item in arr:
			if item.has("node") and is_instance_valid(item["node"]):
				(item["node"] as Node).queue_free()
		arr.clear()

	if _hands != null:
		_hands.set_pending_seals(null, null)
		_hands.set_held_spells(null, null)
		_hands.set_selected_seal(active_seal)
		_hands.set_flow_level(0.0)
	_emit_flow(true)
	_emit_state()


func get_flow_multiplier() -> float:
	if flow_value >= 85.0:
		return 1.65
	if flow_value >= 55.0:
		return 1.40
	if flow_value >= 25.0:
		return 1.20
	return 1.0


func _add_flow(amount: float, add_combo: int = 0) -> void:
	flow_value = clampf(flow_value + amount, 0.0, 100.0)
	combo_count += add_combo
	_flow_decay_wait = FLOW_DECAY_DELAY
	if _hands != null:
		_hands.set_flow_level(flow_value / 100.0)
	_emit_flow(false)


func _emit_flow(force: bool) -> void:
	if force or absf(flow_value - _last_flow_emit) >= 0.8 or combo_count != _last_combo_emit:
		_last_flow_emit = flow_value
		_last_combo_emit = combo_count
		flow_changed.emit(flow_value, get_flow_multiplier(), combo_count)


func select_seal(seal_id: int) -> void:
	var next := posmod(seal_id, 4)
	if next == active_seal:
		return
	active_seal = next
	if _hands != null:
		_hands.set_selected_seal(active_seal)
		_hands.trigger_seal_flick()
	if _sound != null:
		_sound.play("seal_select")
	_emit_state()


func cycle_seal(delta: int) -> void:
	select_seal(active_seal + delta)


func sign_hand(side: String) -> void:
	if side == "left":
		pending_left_seal = active_seal
	else:
		pending_right_seal = active_seal
	if _sound != null:
		_sound.play("seal_%d" % active_seal)

	if pending_left_seal != null and pending_right_seal != null:
		var l_seal := int(pending_left_seal)
		var r_seal := int(pending_right_seal)
		var base_spell := SpellDefinitions.get_base_spell(l_seal, r_seal)
		pending_left_seal = null
		pending_right_seal = null

		var target_slot := "left"
		if left_spell == null:
			left_spell = base_spell
			target_slot = "left"
			_next_replace_slot = "right"
		elif right_spell == null:
			right_spell = base_spell
			target_slot = "right"
			_next_replace_slot = "left"
		else:
			if _next_replace_slot == "left":
				left_spell = base_spell
				target_slot = "left"
				_next_replace_slot = "right"
			else:
				right_spell = base_spell
				target_slot = "right"
				_next_replace_slot = "left"

		discovered_base[base_spell["id"]] = true
		if _hands != null:
			_hands.set_pending_seals(null, null)
			_hands.set_held_spells(left_spell, right_spell)
			_hands.trigger_dual_seal_synthesis(l_seal, r_seal, target_slot, base_spell["color"])
			_hands.trigger_hand_sign(side, active_seal)
		if _sound != null:
			_sound.play("spell_formed")
		banner_requested.emit("TEMEL BÜYÜ HAZIR", base_spell["name"], base_spell["short"], base_spell["color"])

		if _fusion_buffer_timer > 0.0 and left_spell != null and right_spell != null:
			_fusion_buffer_timer = 0.0
			cast_fusion()
			return
	else:
		if _hands != null:
			_hands.set_pending_seals(pending_left_seal, pending_right_seal)
			_hands.set_held_spells(left_spell, right_spell)
			_hands.trigger_hand_sign(side, active_seal)
	_emit_state()


func cast_single(side: String) -> bool:
	var spell: Variant = left_spell if side == "left" else right_spell
	if spell == null:
		return _cast_quick_seal_bolt(side)

	if side == "left":
		left_spell = null
	else:
		right_spell = null

	var delivery := String(spell.get("delivery", "projectile"))
	if _hands != null:
		_hands.set_held_spells(left_spell, right_spell)
		_hands.trigger_single_cast(side, delivery)
	if _sound != null:
		match delivery:
			"wave":
				_sound.play("cast_wave")
			"chain":
				_sound.play("cast_chain")
			"beam":
				_sound.play("cast_beam")
			_:
				_sound.play("cast_single")
	_execute_spell(spell, false, side)
	_emit_state()
	return true


func _cast_quick_seal_bolt(side: String) -> bool:
	if _quick_bolt_cd > 0.0:
		return false
	var pending_val: Variant = pending_left_seal if side == "left" else pending_right_seal
	var seal_id := int(pending_val) if pending_val != null else active_seal
	var seal_cfg := SpellDefinitions.SEALS[posmod(seal_id, 4)]
	_quick_bolt_cd = QUICK_BOLT_COOLDOWN

	var col: Color = seal_cfg["color"]
	var sec := col.lightened(0.45)
	var elem := String(seal_cfg["key"])
	var bolt_spell := {
		"id": "quick_bolt_%s" % elem,
		"name": "Mühür Kıvılcımı",
		"element": elem,
		"delivery": "projectile",
		"color": col,
		"secondary": sec,
		"damage": roundf(18.0 * float(_stats_ref.get("base_damage_mult", 1.0)) * get_flow_multiplier()),
		"aoe_radius": 1.4,
		"knockback": 4.5 if elem == "force" else 1.5,
		"burn_dps": 5.0 if elem == "flame" else 0.0,
		"burn_duration": 2.4 if elem == "flame" else 0.0,
		"chain_count": 0,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"stun_duration": 0.22 if elem == "shock" else 0.0,
		"slow_factor": 0.25 if elem == "shadow" else 0.0,
		"pierce": false,
		"speed": 38.0,
		"is_fusion": false,
		"is_quick": true,
	}

	if _hands != null:
		_hands.trigger_single_cast(side, "projectile")
	if _sound != null:
		_sound.play("quick_bolt")
	if _player != null:
		_player.add_recoil(0.012, 0.025)
		_player.add_fov_kick(0.9)

	var aim := _get_aim(side)
	_spawn_projectile(aim["origin"], aim["dir"], bolt_spell, false)
	return true


func cast_fusion() -> bool:
	if left_spell == null or right_spell == null:
		_fusion_buffer_timer = FUSION_BUFFER_TIME
		return false

	_fusion_buffer_timer = 0.0
	var fusion := SpellDefinitions.compose_fusion_spell(left_spell, right_spell)
	left_spell = null
	right_spell = null
	discovered_fusions[fusion["id"]] = fusion

	if _hands != null:
		_hands.set_held_spells(null, null)
		_hands.trigger_fusion_cast(fusion["color"])
	if _sound != null:
		_sound.play("cast_fusion")
	_add_flow(14.0, 0)
	var tier := "★ ÖZEL KOMBİNE BÜYÜ" if bool(fusion.get("is_signature", false)) else "KOMBİNE BÜYÜ"
	banner_requested.emit(tier, fusion["name"], fusion["short"], fusion["color"])
	_execute_spell(fusion, true, "center")
	_emit_state()
	return true


func get_predicted_fusion() -> Variant:
	if left_spell == null or right_spell == null:
		return null
	return SpellDefinitions.compose_fusion_spell(left_spell, right_spell)


func _emit_state() -> void:
	state_changed.emit({
		"active_seal": active_seal,
		"pending_left_seal": pending_left_seal,
		"pending_right_seal": pending_right_seal,
		"left_spell": left_spell,
		"right_spell": right_spell,
		"predicted_fusion": get_predicted_fusion(),
	})


func _get_aim(side: String) -> Dictionary:
	var eye := _player.get_eye_position()
	var look_dir := _player.get_look_direction()
	var origin := _player.get_hand_world_origin(side)

	var target_pt := eye + look_dir * 45.0
	var world := get_world_3d()
	if world != null and world.direct_space_state != null:
		var query := PhysicsRayQueryParameters3D.create(eye, eye + look_dir * 65.0, 1 | 4)
		var hit: Dictionary = world.direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hp: Vector3 = hit["position"]
			if eye.distance_to(hp) >= 3.0:
				target_pt = hp

	var aim_dir := (target_pt - origin).normalized()
	return {"origin": origin, "dir": aim_dir}


func _execute_spell(spell: Dictionary, is_fusion: bool, side: String) -> void:
	var flow_mult := get_flow_multiplier()
	var dmg_mult := (float(_stats_ref.get("fusion_damage_mult", 1.0)) if is_fusion else 1.0) * float(_stats_ref.get("base_damage_mult", 1.0)) * flow_mult
	var eff := spell.duplicate(true)
	eff["element"] = SpellDefinitions.get_primary_element(spell)
	eff["damage"] = roundf(float(spell["damage"]) * dmg_mult)
	eff["aoe_radius"] = float(spell.get("aoe_radius", 0.0)) * float(_stats_ref.get("aoe_mult", 1.0))
	eff["pull_radius"] = float(spell.get("pull_radius", 0.0)) * float(_stats_ref.get("pull_mult", 1.0))
	eff["burn_dps"] = float(spell.get("burn_dps", 0.0)) * float(_stats_ref.get("burn_mult", 1.0)) * flow_mult
	eff["knockback"] = float(spell.get("knockback", 0.0)) * float(_stats_ref.get("knockback_mult", 1.0))
	var base_ch := int(spell.get("chain_count", 0))
	eff["chain_count"] = base_ch + int(_stats_ref.get("extra_chains", 0)) if base_ch > 0 else 0
	eff["is_fusion"] = is_fusion

	var delivery := String(eff["delivery"])
	if _player != null:
		if is_fusion:
			_player.add_recoil(0.065, 0.17)
			_player.add_fov_kick(4.8)
		elif delivery == "wave" or delivery == "lance":
			_player.add_recoil(0.032, 0.08)
			_player.add_fov_kick(2.4)
		else:
			_player.add_recoil(0.020, 0.05)
			_player.add_fov_kick(1.4)

	var aim := _get_aim(side)
	var origin: Vector3 = aim["origin"]
	var dir: Vector3 = aim["dir"]

	match delivery:
		"wave":
			_cast_wave(origin, dir, eff)
		"chain":
			_cast_chain(origin, dir, eff)
		"beam":
			_start_beam(eff, side)
		"homing":
			_spawn_homing(origin, dir, eff)
		_:
			_spawn_projectile(origin, dir, eff, false)


func _create_glow_tex() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.add_point(0.28, Color(1, 1, 1, 0.85))
	grad.set_offset(grad.get_point_count() - 1, 1.0)
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0))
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
	grad.set_color(0, Color(1, 1, 1, 0.0))
	grad.add_point(0.66, Color(1, 1, 1, 0.0))
	grad.add_point(0.82, Color(1, 1, 1, 0.95))
	grad.set_offset(grad.get_point_count() - 1, 1.0)
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = grad
	tex.width = 128
	tex.height = 128
	return tex


func _make_orb_quad(size: float, outer_col: Color, core_col: Color, orb_mode: float, intensity: float = 1.25) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_ORB
	mat.set_shader_parameter("outer_color", outer_col)
	mat.set_shader_parameter("core_color", core_col)
	mat.set_shader_parameter("mode", orb_mode)
	mat.set_shader_parameter("intensity", intensity)
	quad.material = mat
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.5
	return mi


func _make_mandala_ring(size: float, primary: Color, accent: Color, spin: float = 1.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_MANDALA
	mat.set_shader_parameter("mode", 1)
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("accent_color", accent)
	mat.set_shader_parameter("spin_speed", spin)
	mat.set_shader_parameter("emission_boost", 1.25)
	quad.material = mat
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.5
	return mi


func _delivery_to_orb_mode(delivery: String, elem: String) -> float:
	if delivery in ["vortex", "crush", "seed", "supernova"] or elem == "shadow":
		return 1.0
	if delivery in ["wave", "chain", "hammer", "homing"] or elem in ["shock", "force"]:
		return 2.0
	return 0.0


func _spawn_ring(pos: Vector3, color: Color, max_r: float, dur: float = 0.44, horizontal: bool = true) -> void:
	var mesh_inst := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = _ring_tex
	mat.albedo_color = Color(color.r, color.g, color.b, 0.95)
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat
	mesh_inst.mesh = quad
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_inst)
	mesh_inst.global_position = Vector3(pos.x, maxf(0.14, pos.y), pos.z)
	if horizontal:
		mesh_inst.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	elif _player != null:
		mesh_inst.look_at(_player.get_eye_position(), Vector3.UP)
	mesh_inst.scale = Vector3.ONE * 0.3
	_rings.append({"node": mesh_inst, "mat": mat, "max_r": max_r, "age": 0.0, "dur": dur})


func _spawn_burst(pos: Vector3, color: Color, amount: int = 24, speed: float = 8.0, life: float = 0.52, size: float = 0.32) -> void:
	if _bursts.size() >= 14:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = life
	p.spread = 180.0
	p.gravity = Vector3(0.0, -7.5, 0.0)
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _glow_tex
	mat.albedo_color = color
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	p.mesh = q
	add_child(p)
	p.global_position = pos
	p.emitting = true
	_bursts.append({"node": p, "age": 0.0, "dur": life + 0.15})


func spawn_kill_burst(world_pos: Vector3, color: Color) -> void:
	var c := world_pos + Vector3(0.0, 1.0, 0.0)
	_spawn_ring(c, color, 2.8, 0.34, true)
	_spawn_burst(c, color.lightened(0.2), 20, 9.0, 0.45, 0.30)


func _build_ribbon_mesh(pts: PackedVector3Array, half_width: float) -> ImmediateMesh:
	var im := ImmediateMesh.new()
	if pts.size() < 2:
		return im
	var eye := _player.get_eye_position() if _player != null else Vector3.ZERO
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(pts.size()):
		var pt := pts[i]
		var seg_dir: Vector3
		if i == 0:
			seg_dir = pts[1] - pts[0]
		elif i == pts.size() - 1:
			seg_dir = pts[i] - pts[i - 1]
		else:
			seg_dir = pts[i + 1] - pts[i - 1]
		seg_dir = Vector3.FORWARD if seg_dir.length_squared() < 0.0001 else seg_dir.normalized()
		var cam_dir := eye - pt
		var cam_dist := cam_dir.length()
		cam_dir = Vector3.UP if cam_dist < 0.0001 else (cam_dir / cam_dist)
		var side := seg_dir.cross(cam_dir)
		side = Vector3.RIGHT if side.length_squared() < 0.0001 else side.normalized()
		side *= minf(half_width, maxf(0.008, cam_dist * 0.014))
		im.surface_add_vertex(pt - side)
		im.surface_add_vertex(pt + side)
	im.surface_end()
	return im


func _spawn_lightning(a: Vector3, b: Vector3, color: Color, dur: float = 0.28) -> void:
	var pts := PackedVector3Array()
	var segs := 10
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var pt := a.lerp(b, t)
		if i > 0 and i < segs:
			var env := sin(t * PI)
			pt += Vector3(randf_range(-0.24, 0.24), randf_range(-0.24, 0.24), randf_range(-0.24, 0.24)) * env
		pts.append(pt)

	var root := Node3D.new()
	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	outer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	outer_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	outer_mat.albedo_color = Color(color.r, color.g, color.b, 0.94)
	var outer_mi := MeshInstance3D.new()
	outer_mi.mesh = _build_ribbon_mesh(pts, 0.085)
	outer_mi.material_override = outer_mat
	outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(outer_mi)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	core_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.98)
	var core_mi := MeshInstance3D.new()
	core_mi.mesh = _build_ribbon_mesh(pts, 0.028)
	core_mi.material_override = core_mat
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core_mi)

	add_child(root)
	_bolts.append({"node": root, "mat": outer_mat, "core_mat": core_mat, "age": 0.0, "dur": dur})


func _cast_wave(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	flat_dir = flat_dir.normalized()

	var is_fus := bool(spell.get("is_fusion", false))
	var wave_width := 8.8 if is_fus else 5.8
	var wave_len := 4.4 if is_fus else 3.2
	var start_pos := Vector3(origin.x, maxf(0.85, origin.y - 0.15), origin.z) + flat_dir * 1.4
	var max_dist := maxf(10.0, float(spell.get("range", 14.0)))
	var speed := maxf(24.0, float(spell.get("speed", 28.0)))

	# Horizontal curved crescent shockwave wall using spell_wave.gdshader
	var root := Node3D.new()
	var wmat := ShaderMaterial.new()
	wmat.shader = SHADER_WAVE
	wmat.set_shader_parameter("primary_color", spell["color"])
	wmat.set_shader_parameter("secondary_color", spell["secondary"])
	wmat.set_shader_parameter("progress", 0.0)

	var quad := QuadMesh.new()
	quad.size = Vector2(wave_width, wave_len)
	quad.material = wmat
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	root.add_child(mi)

	# Secondary angled crescent fin for dramatic 3D volume readable from FPS eye height
	var fin_mi := MeshInstance3D.new()
	var fin_quad := QuadMesh.new()
	fin_quad.size = Vector2(wave_width * 0.96, wave_len * 0.88)
	fin_quad.material = wmat
	fin_mi.mesh = fin_quad
	fin_mi.rotation_degrees = Vector3(-44.0, 0.0, 0.0)
	fin_mi.position = Vector3(0.0, 0.55, -0.22)
	fin_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fin_mi)

	add_child(root)
	root.global_position = start_pos
	root.look_at(start_pos + flat_dir, Vector3.UP)

	_spawn_burst(start_pos, spell["color"], 28 if is_fus else 16, 10.0, 0.38, 0.34)
	_waves.append({
		"node": root,
		"mat": wmat,
		"dir": flat_dir,
		"speed": speed,
		"half_w": wave_width * 0.52,
		"dist": 0.0,
		"max_dist": max_dist,
		"spell": spell,
		"hit_ids": {},
		"chained": false,
	})


func _cast_chain(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var first := _find_aimed(origin, dir, float(spell.get("range", 28.0)), 3.0)
	if first == null:
		var miss := origin + dir * 20.0
		_spawn_lightning(origin, miss, spell["color"], 0.25)
		_spawn_burst(miss, spell["color"], 12, 4.5, 0.25, 0.26)
		return
	var visited := {first.enemy_id: true}
	var pt := first.global_position + Vector3(0.0, 1.15, 0.0)
	_spawn_lightning(origin, pt, spell["color"], 0.32)
	_spawn_burst(pt, spell["secondary"], 14, 6.5, 0.30, 0.28)
	_apply_hit(first, spell, dir)
	_perform_chains(first, spell, visited)


func _perform_chains(src: EnemyUnit, spell: Dictionary, visited: Dictionary) -> void:
	var cur := src
	var rem := int(spell.get("chain_count", 0))
	while rem > 0:
		var nxt := _enemies.find_nearest(cur.global_position, 11.5, visited)
		if nxt == null:
			break
		visited[nxt.enemy_id] = true
		var a := cur.global_position + Vector3(0.0, 1.15, 0.0)
		var b := nxt.global_position + Vector3(0.0, 1.15, 0.0)
		_spawn_lightning(a, b, spell["color"], 0.28)
		_spawn_burst(b, spell["color"], 8, 4.5, 0.24, 0.24)
		var copy := spell.duplicate(true)
		copy["damage"] = roundf(float(spell["damage"]) * 0.88)
		_apply_hit(nxt, copy, (b - a).normalized(), true)
		cur = nxt
		rem -= 1


func _start_beam(spell: Dictionary, side: String = "center") -> void:
	var root := Node3D.new()
	var outer_mi := MeshInstance3D.new()
	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	outer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	outer_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var scol: Color = spell["color"]
	outer_mat.albedo_color = Color(scol.r, scol.g, scol.b, 0.84)
	outer_mi.material_override = outer_mat
	outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(outer_mi)

	var core_mi := MeshInstance3D.new()
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	core_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.98)
	core_mi.material_override = core_mat
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core_mi)

	var end_orb := _make_orb_quad(2.2 if bool(spell["is_fusion"]) else 1.25, spell["secondary"], Color.WHITE, 2.0, 1.35)
	root.add_child(end_orb)
	add_child(root)
	_beams.append({
		"node": root,
		"outer_mi": outer_mi,
		"core_mi": core_mi,
		"end_orb": end_orb,
		"spell": spell,
		"side": side,
		"age": 0.0,
		"dur": 1.15 if bool(spell["is_fusion"]) else 0.90,
		"tick": 0.0,
	})


func _spawn_homing(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var cnt := maxi(1, int(spell.get("homing_count", 4)))
	for i in range(cnt):
		var spread := (float(i) - float(cnt - 1) * 0.5) * 0.24
		var ldir := dir.rotated(Vector3.UP, spread)
		ldir.y += 0.14 + float(i % 2) * 0.08
		_spawn_projectile(origin, ldir.normalized(), spell, true)


func _spawn_projectile(origin: Vector3, dir: Vector3, spell: Dictionary, is_homing: bool) -> void:
	var root := Node3D.new()
	var is_fus := bool(spell.get("is_fusion", false))
	var is_quick := bool(spell.get("is_quick", false))
	var delivery := String(spell.get("delivery", "projectile"))
	var elem := String(spell.get("element", SpellDefinitions.get_primary_element(spell)))
	var orb_mode := _delivery_to_orb_mode(delivery, elem)
	var orb_size := 2.05 if is_fus else (0.58 if is_quick else (1.45 if delivery in ["vortex", "supernova"] else 1.05))
	var core_col: Color = Color.WHITE.lerp(spell["secondary"], 0.35)
	root.add_child(_make_orb_quad(orb_size, spell["color"], core_col, orb_mode, 1.38 if is_fus else 1.24))

	if not is_quick:
		var halo := _make_mandala_ring(orb_size * 1.18, spell["color"], spell["secondary"], 2.4 if is_fus else 1.6)
		halo.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		root.add_child(halo)

	if is_fus:
		var l := OmniLight3D.new()
		l.light_color = spell["color"]
		l.light_energy = 3.4
		l.omni_range = 9.0
		l.shadow_enabled = false
		root.add_child(l)

	add_child(root)
	root.global_position = origin

	_projectiles.append({
		"node": root,
		"vel": dir * float(spell.get("speed", 25.0)),
		"spell": spell,
		"is_homing": is_homing,
		"age": 0.0,
		"hit_ids": {},
		"trail": 0.0,
	})


func _spawn_vortex(center: Vector3, spell: Dictionary) -> void:
	var root := Node3D.new()
	var pos := Vector3(center.x, 1.25, center.z)
	var is_fus := bool(spell.get("is_fusion", false))
	var orb_size := 4.4 if is_fus else 2.9
	root.add_child(_make_orb_quad(orb_size, spell["color"], spell["secondary"], 1.0, 1.4))

	var rune := _make_mandala_ring(orb_size * 1.35, spell["color"], spell["secondary"], 1.4)
	rune.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	rune.position = Vector3(0.0, -0.95, 0.0)
	root.add_child(rune)

	var l := OmniLight3D.new()
	l.light_color = spell["color"]
	l.light_energy = 4.5 if is_fus else 2.6
	l.omni_range = 14.0
	l.shadow_enabled = false
	root.add_child(l)

	var p := CPUParticles3D.new()
	p.amount = 48 if is_fus else 30
	p.lifetime = 1.15
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 2.8 if is_fus else 1.9
	p.emission_ring_inner_radius = 0.7
	p.emission_ring_height = 0.9
	p.gravity = Vector3.ZERO
	p.radial_accel_min = -4.2
	p.radial_accel_max = -2.2
	p.orbit_velocity_min = 0.9
	p.orbit_velocity_max = 1.6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _glow_tex
	mat.albedo_color = spell["secondary"]
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(0.32 if is_fus else 0.24, 0.32 if is_fus else 0.24)
	q.material = mat
	p.mesh = q
	root.add_child(p)
	add_child(root)
	root.global_position = pos

	_vortexes.append({
		"node": root,
		"rune": rune,
		"pos": pos,
		"spell": spell,
		"age": 0.0,
		"dur": maxf(1.2, float(spell.get("pull_duration", 2.8))),
		"tick": 0.0,
		"detonate": String(spell["delivery"]) == "supernova" or is_fus,
	})


func _detonate_at(pos: Vector3, spell: Dictionary) -> void:
	var is_fus := bool(spell.get("is_fusion", false))
	var is_quick := bool(spell.get("is_quick", false))
	var r := maxf(1.6 if is_quick else 2.6, float(spell.get("aoe_radius", 4.0)))
	_spawn_ring(pos, spell["color"], r, 0.56 if is_fus else (0.28 if is_quick else 0.42), true)
	if is_fus:
		_spawn_ring(pos, spell["secondary"], r * 0.72, 0.35, false)
	_spawn_burst(pos, spell["color"], 46 if is_fus else (10 if is_quick else 24), 12.0 if is_fus else 8.0, 0.62 if is_fus else 0.40, 0.44 if is_fus else 0.28)

	var first_hit: EnemyUnit = null
	for e in _enemies.get_alive():
		var d := e.global_position.distance_to(pos)
		if d <= r + e.radius:
			var push := e.global_position - pos
			push.y = 0.0
			if push.length_squared() < 0.001:
				push = Vector3(randf() - 0.5, 0.0, randf() - 0.5)
			push = push.normalized()
			var falloff := clampf(1.0 - (d / (r + 1.5)) * 0.4, 0.55, 1.0)
			var copy := spell.duplicate(true)
			copy["damage"] = roundf(float(spell["damage"]) * falloff)
			_apply_hit(e, copy, push)
			if first_hit == null:
				first_hit = e

	if int(spell.get("chain_count", 0)) > 0 and first_hit != null:
		_perform_chains(first_hit, spell, {first_hit.enemy_id: true})


func _trigger_reaction(enemy: EnemyUnit, reaction_id: String, push_dir: Vector3, base_dmg: float) -> float:
	if not SpellDefinitions.REACTIONS.has(reaction_id):
		return base_dmg
	var rcfg: Dictionary = SpellDefinitions.REACTIONS[reaction_id]
	var rpos := enemy.global_position + Vector3(0.0, 1.25, 0.0)
	var rcol: Color = rcfg["color"]
	var title: String = rcfg["title"]

	reaction_triggered.emit(rpos + Vector3(0.0, 0.9, 0.0), title, rcol)
	hitstop_requested.emit(float(rcfg.get("hitstop", 0.032)))
	_add_flow(16.0, 1)
	if _sound != null:
		_sound.play("reaction")
	if _player != null:
		_player.add_shake(0.11)
		_player.add_fov_kick(2.0)

	var out_dmg := base_dmg
	match reaction_id:
		"overload":
			var rad := float(rcfg["radius"])
			_spawn_ring(rpos, rcol, rad, 0.40, true)
			_spawn_burst(rpos, rcol, 24, 10.5, 0.42, 0.34)
			var kb := float(rcfg["knockback"])
			var splash_dmg := float(rcfg["damage"]) * get_flow_multiplier()
			for other in _enemies.get_alive():
				if other.enemy_id == enemy.enemy_id:
					continue
				if other.global_position.distance_to(enemy.global_position) <= rad:
					var p := other.global_position - enemy.global_position
					p.y = 0.0
					p = Vector3(1.0, 0.0, 0.0) if p.length_squared() < 0.001 else p.normalized()
					other.apply_damage(splash_dmg, {
						"is_crit": true,
						"color": rcol,
						"knockback_dir": p,
						"knockback_strength": kb,
						"pop_up": true,
						"wall_slam_bonus": float(_stats_ref.get("wall_slam_bonus", 20.0)),
					})
		"shatter":
			out_dmg = roundf(base_dmg * float(rcfg["damage_mult"]))
			_spawn_ring(rpos, rcol, float(rcfg["radius"]), 0.36, false)
			_spawn_burst(rpos, rcol, 26, 11.5, 0.45, 0.30)
		"eclipse":
			var pr := float(rcfg["pull_radius"])
			_spawn_ring(rpos, rcol, pr * 0.85, 0.48, true)
			_spawn_burst(rpos, rcol, 20, 7.5, 0.42, 0.32)
			for other in _enemies.get_alive():
				var to_c := enemy.global_position - other.global_position
				to_c.y = 0.0
				var d := to_c.length()
				if d > 0.4 and d <= pr:
					other.global_position += to_c.normalized() * minf(2.6, d * 0.55)
					other.apply_damage(10.0 * get_flow_multiplier(), {
						"color": rcol,
						"burn_dps": float(rcfg["burn_dps"]),
						"burn_duration": float(rcfg["burn_duration"]),
					})
			enemy.apply_element_mark("flame", float(rcfg["burn_duration"]))
		"arc_launch":
			var cur := enemy
			var vis := {enemy.enemy_id: true}
			var rem := int(rcfg["chain_count"])
			var cdmg := float(rcfg["damage"]) * get_flow_multiplier()
			while rem > 0:
				var nxt := _enemies.find_nearest(cur.global_position, 10.5, vis)
				if nxt == null:
					break
				vis[nxt.enemy_id] = true
				var a := cur.global_position + Vector3(0.0, 1.15, 0.0)
				var b := nxt.global_position + Vector3(0.0, 1.15, 0.0)
				_spawn_lightning(a, b, rcol, 0.28)
				nxt.apply_damage(cdmg, {
					"is_crit": true,
					"color": rcol,
					"stun_duration": float(rcfg["stun_duration"]),
					"pop_up": true,
				})
				cur = nxt
				rem -= 1
	return out_dmg


func _apply_hit(enemy: EnemyUnit, spell: Dictionary, push_dir: Vector3, skip_reaction: bool = false) -> void:
	if not is_instance_valid(enemy) or not enemy.alive:
		return
	var is_fus := bool(spell.get("is_fusion", false))
	var is_quick := bool(spell.get("is_quick", false))
	var elem := String(spell.get("element", SpellDefinitions.get_primary_element(spell)))
	var dmg := float(spell["damage"])
	var is_crit := is_fus

	if not skip_reaction:
		var rx := enemy.consume_reaction(elem)
		if rx != "":
			dmg = _trigger_reaction(enemy, rx, push_dir, dmg)
			is_crit = true
		enemy.apply_element_mark(elem, 3.6 if not is_quick else 3.0)

	var was_alive := enemy.alive
	enemy.apply_damage(dmg, {
		"is_crit": is_crit,
		"color": spell["color"],
		"knockback_dir": push_dir,
		"knockback_strength": float(spell.get("knockback", 0.0)),
		"pop_up": is_fus or float(spell.get("knockback", 0.0)) >= 14.0,
		"burn_dps": float(spell.get("burn_dps", 0.0)),
		"burn_duration": float(spell.get("burn_duration", 0.0)),
		"stun_duration": float(spell.get("stun_duration", 0.0)),
		"slow_factor": float(spell.get("slow_factor", 0.0)),
		"slow_duration": 2.5 if float(spell.get("slow_factor", 0.0)) > 0.0 else 0.0,
		"wall_slam_bonus": float(_stats_ref.get("wall_slam_bonus", 20.0)),
	})

	_add_flow(4.5 if is_quick else (10.0 if is_fus else 7.0), 1)
	hit_confirmed.emit(is_crit)
	if _sound != null:
		_sound.play("crit_hit" if is_crit else "hit")
	if was_alive and not enemy.alive:
		kill_burst_requested.emit(enemy.global_position, spell["color"])
		_add_flow(12.0, 0)


func _find_aimed(origin: Vector3, dir: Vector3, max_dist: float, rad: float) -> EnemyUnit:
	var best: EnemyUnit = null
	var best_score := INF
	for e in _enemies.get_alive():
		var c := e.global_position + Vector3(0.0, 1.05, 0.0)
		var to_e := c - origin
		var proj := to_e.dot(dir)
		if proj < 0.0 or proj > max_dist:
			continue
		var closest := origin + dir * proj
		var perp := closest.distance_to(c)
		if perp <= rad + e.radius:
			var sc := perp * 3.0 + proj * 0.1
			if sc < best_score:
				best_score = sc
				best = e
	return best


func tick_spells(delta: float) -> void:
	_quick_bolt_cd = maxf(0.0, _quick_bolt_cd - delta)
	_fusion_buffer_timer = maxf(0.0, _fusion_buffer_timer - delta)

	if _flow_decay_wait > 0.0:
		_flow_decay_wait -= delta
	elif flow_value > 0.0:
		flow_value = maxf(0.0, flow_value - FLOW_DECAY_RATE * delta)
		if flow_value <= 0.01:
			combo_count = 0
		if _hands != null:
			_hands.set_flow_level(flow_value / 100.0)
		_emit_flow(false)

	# 1. Projectiles
	for i in range(_projectiles.size() - 1, -1, -1):
		var p: Dictionary = _projectiles[i]
		var node: Node3D = p["node"]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= 4.6:
			node.queue_free()
			_projectiles.remove_at(i)
			continue

		var sp: Dictionary = p["spell"]
		if bool(p["is_homing"]) or String(sp["delivery"]) == "seed":
			var tgt := _enemies.find_nearest(node.global_position, 26.0, p["hit_ids"])
			if tgt != null:
				var desired := (tgt.global_position + Vector3(0.0, 1.05, 0.0) - node.global_position).normalized() * float(sp.get("speed", 22.0))
				p["vel"] = (p["vel"] as Vector3).lerp(desired, 1.0 - exp(-8.0 * delta))

		node.global_position += (p["vel"] as Vector3) * delta
		p["trail"] = float(p["trail"]) - delta
		if float(p["trail"]) <= 0.0:
			p["trail"] = 0.15
			_spawn_burst(node.global_position, sp["color"], 3, 1.5, 0.18, 0.24)

		var out := node.global_position.y <= 0.15 or absf(node.global_position.x) >= DungeonArena.PLAYABLE_LIMIT or absf(node.global_position.z) >= DungeonArena.PLAYABLE_LIMIT
		var hit: EnemyUnit = null
		for e in _enemies.get_alive():
			if (p["hit_ids"] as Dictionary).has(e.enemy_id):
				continue
			var ec := e.global_position + Vector3(0.0, 1.05, 0.0)
			if node.global_position.distance_to(ec) <= e.radius + (1.15 if bool(sp.get("is_fusion", false)) else 0.85):
				hit = e
				break

		if hit != null:
			p["hit_ids"][hit.enemy_id] = true
			if String(sp["delivery"]) == "seed":
				var s_orb := _make_orb_quad(0.88, sp["color"], sp["secondary"], 1.0, 1.35)
				add_child(s_orb)
				s_orb.global_position = hit.global_position + Vector3(0.0, 1.55, 0.0)
				_seeds.append({"node": s_orb, "enemy": hit, "spell": sp, "timer": 1.3})
				node.queue_free()
				_projectiles.remove_at(i)
				continue
			if String(sp["delivery"]) == "vortex" or String(sp["delivery"]) == "supernova":
				_spawn_vortex(node.global_position, sp)
				if String(sp["delivery"]) == "vortex":
					var copy := sp.duplicate(true)
					copy["damage"] = roundf(float(sp["damage"]) * 0.45)
					_detonate_at(node.global_position, copy)
				node.queue_free()
				_projectiles.remove_at(i)
				continue
			if bool(sp.get("pierce", false)):
				_apply_hit(hit, sp, (p["vel"] as Vector3).normalized())
				_spawn_burst(node.global_position, sp["color"], 12, 6.0, 0.28, 0.28)
				if int(sp.get("chain_count", 0)) > 0:
					_perform_chains(hit, sp, {hit.enemy_id: true})
				continue
			_detonate_at(node.global_position, sp)
			node.queue_free()
			_projectiles.remove_at(i)
		elif out:
			var clamped := Vector3(node.global_position.x, maxf(0.25, node.global_position.y), node.global_position.z)
			if String(sp["delivery"]) == "vortex" or String(sp["delivery"]) == "supernova":
				_spawn_vortex(clamped, sp)
			else:
				_detonate_at(clamped, sp)
			node.queue_free()
			_projectiles.remove_at(i)

	# 2. Moving crescent shockwaves (spell_wave.gdshader)
	for i in range(_waves.size() - 1, -1, -1):
		var w: Dictionary = _waves[i]
		var wnode: Node3D = w["node"]
		var wdir: Vector3 = w["dir"]
		var step := float(w["speed"]) * delta
		wnode.global_position += wdir * step
		w["dist"] = float(w["dist"]) + step
		var prog := clampf(float(w["dist"]) / float(w["max_dist"]), 0.0, 1.0)
		(w["mat"] as ShaderMaterial).set_shader_parameter("progress", prog)
		wnode.scale = Vector3(1.0 + prog * 0.55, 1.0, 1.0 + prog * 0.25)

		var sp: Dictionary = w["spell"]
		var hw := float(w["half_w"]) * (1.0 + prog * 0.55)
		var right_v := wdir.cross(Vector3.UP).normalized()
		for e in _enemies.get_alive():
			if (w["hit_ids"] as Dictionary).has(e.enemy_id):
				continue
			var rel := e.global_position - wnode.global_position
			rel.y = 0.0
			var fwd_d := absf(rel.dot(wdir))
			var lat_d := absf(rel.dot(right_v))
			if fwd_d <= 1.8 + e.radius and lat_d <= hw + e.radius:
				w["hit_ids"][e.enemy_id] = true
				_apply_hit(e, sp, wdir)
				if int(sp.get("chain_count", 0)) > 0 and not bool(w["chained"]):
					w["chained"] = true
					_perform_chains(e, sp, {e.enemy_id: true})

		if float(w["dist"]) >= float(w["max_dist"]):
			wnode.queue_free()
			_waves.remove_at(i)

	# 3. Vortexes
	for i in range(_vortexes.size() - 1, -1, -1):
		var v: Dictionary = _vortexes[i]
		v["age"] = float(v["age"]) + delta
		v["tick"] = float(v["tick"]) - delta
		var vpos: Vector3 = v["pos"]
		var sp: Dictionary = v["spell"]
		var pr := maxf(4.0, float(sp.get("pull_radius", 7.5)))
		if v.has("rune") and is_instance_valid(v["rune"]):
			(v["rune"] as Node3D).rotation.y += delta * 2.4
		for e in _enemies.get_alive():
			var to_c := vpos - e.global_position
			to_c.y = 0.0
			var d := to_c.length()
			if d > 0.35 and d <= pr:
				var str_val := (11.5 if bool(sp.get("is_fusion", false)) else 7.8) * (1.0 - d / (pr + 2.0))
				e.global_position += to_c.normalized() * (str_val * delta)

		if float(v["tick"]) <= 0.0:
			v["tick"] = 0.45
			var one: EnemyUnit = null
			for e in _enemies.get_alive():
				if e.global_position.distance_to(vpos) <= float(sp.get("aoe_radius", 4.8)):
					e.apply_element_mark(String(sp.get("element", "shadow")), 2.0)
					e.apply_damage(maxf(8.0, float(sp.get("burn_dps", 14.0)) * 0.55), {
						"color": sp["color"],
						"stun_duration": 0.18,
						"slow_factor": float(sp.get("slow_factor", 0.45)),
						"slow_duration": 0.7,
					})
					one = e
			if int(sp.get("chain_count", 0)) > 0 and one != null:
				var cc := sp.duplicate(true)
				cc["damage"] = roundf(float(sp["damage"]) * 0.4)
				cc["chain_count"] = 3
				_perform_chains(one, cc, {one.enemy_id: true})

		if float(v["age"]) >= float(v["dur"]):
			if bool(v["detonate"]):
				_detonate_at(vpos, sp)
			else:
				_spawn_burst(vpos, sp["color"], 20, 6.0, 0.35, 0.30)
			(v["node"] as Node).queue_free()
			_vortexes.remove_at(i)

	# 4. Cursed Seeds
	for i in range(_seeds.size() - 1, -1, -1):
		var sd: Dictionary = _seeds[i]
		sd["timer"] = float(sd["timer"]) - delta
		var enemy: EnemyUnit = sd["enemy"]
		var node: MeshInstance3D = sd["node"]
		if is_instance_valid(enemy) and enemy.alive:
			node.global_position = enemy.global_position + Vector3(0.0, 1.55, 0.0)
			for other in _enemies.get_alive():
				if other.enemy_id == enemy.enemy_id:
					continue
				var d := other.global_position.distance_to(enemy.global_position)
				if d < 6.0 and d > 0.8:
					other.global_position += (enemy.global_position - other.global_position).normalized() * (3.2 * delta)
		if float(sd["timer"]) <= 0.0 or not is_instance_valid(enemy) or not enemy.alive:
			_detonate_at(node.global_position, sd["spell"])
			node.queue_free()
			_seeds.remove_at(i)

	# 5. Sweeping Plasma Beams (thick camera-facing dual ribbons originating from casting hand)
	for i in range(_beams.size() - 1, -1, -1):
		var b: Dictionary = _beams[i]
		b["age"] = float(b["age"]) + delta
		b["tick"] = float(b["tick"]) - delta
		var aim := _get_aim(String(b.get("side", "center")))
		var origin: Vector3 = aim["origin"]
		var dir: Vector3 = aim["dir"]
		var sp: Dictionary = b["spell"]
		var rng := float(sp.get("range", 36.0))
		var end_pt := origin + dir * rng
		var is_fus := bool(sp.get("is_fusion", false))
		var pts := PackedVector3Array()
		for k in range(14):
			var t := float(k) / 13.0
			var jitter := 0.09 if is_fus else 0.055
			var pt := origin.lerp(end_pt, t) + Vector3(randf_range(-jitter, jitter), randf_range(-jitter, jitter), randf_range(-jitter, jitter))
			pts.append(pt)

		var outer_mi: MeshInstance3D = b["outer_mi"]
		var core_mi: MeshInstance3D = b["core_mi"]
		var outer_hw := 0.36 if is_fus else 0.22
		outer_mi.mesh = _build_ribbon_mesh(pts, outer_hw)
		core_mi.mesh = _build_ribbon_mesh(pts, outer_hw * 0.42)
		(b["end_orb"] as MeshInstance3D).global_position = end_pt

		if float(b["tick"]) <= 0.0:
			b["tick"] = 0.17
			for e in _enemies.get_alive():
				var ec := e.global_position + Vector3(0.0, 1.05, 0.0)
				var proj := (ec - origin).dot(dir)
				if proj < 0.0 or proj > rng:
					continue
				var closest := origin + dir * proj
				if closest.distance_to(ec) <= float(sp.get("aoe_radius", 1.6)) + e.radius:
					_apply_hit(e, sp, dir)
					_spawn_burst(closest, sp["secondary"], 6, 5.0, 0.2, 0.24)

		if float(b["age"]) >= float(b["dur"]):
			(b["node"] as Node).queue_free()
			_beams.remove_at(i)

	# 6. Shockwave rings
	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["age"] = float(r["age"]) + delta
		var t := minf(1.0, float(r["age"]) / float(r["dur"]))
		var ease_v := 1.0 - pow(1.0 - t, 3.0)
		var mesh_inst: MeshInstance3D = r["node"]
		mesh_inst.scale = Vector3.ONE * (0.3 + ease_v * float(r["max_r"]))
		var mat: StandardMaterial3D = r["mat"]
		mat.albedo_color.a = (1.0 - t) * 0.92
		if float(r["age"]) >= float(r["dur"]):
			mesh_inst.queue_free()
			_rings.remove_at(i)

	# 7. Lightning bolts
	for i in range(_bolts.size() - 1, -1, -1):
		var l: Dictionary = _bolts[i]
		l["age"] = float(l["age"]) + delta
		var alpha_v := maxf(0.0, 1.0 - float(l["age"]) / float(l["dur"]))
		var mat: StandardMaterial3D = l["mat"]
		mat.albedo_color.a = alpha_v * 0.94
		if l.has("core_mat"):
			var cmat: StandardMaterial3D = l["core_mat"]
			cmat.albedo_color.a = alpha_v * 0.98
		if float(l["age"]) >= float(l["dur"]):
			(l["node"] as Node).queue_free()
			_bolts.remove_at(i)

	# 8. Particle bursts
	for i in range(_bursts.size() - 1, -1, -1):
		var bs: Dictionary = _bursts[i]
		bs["age"] = float(bs["age"]) + delta
		if float(bs["age"]) >= float(bs["dur"]):
			(bs["node"] as Node).queue_free()
			_bursts.remove_at(i)
