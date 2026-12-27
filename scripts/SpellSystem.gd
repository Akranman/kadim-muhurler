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
const SHADER_ZONE := preload("res://shaders/spell_zone.gdshader")
const SHADER_PILLAR := preload("res://shaders/spell_pillar.gdshader")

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

# Dedicated per-archetype runtime arrays (all cleaned in reset_spells())
var _projectiles: Array[Dictionary] = []
var _waves: Array[Dictionary] = []
var _ground_zones: Array[Dictionary] = []
var _sky_strikes: Array[Dictionary] = []
var _gravity_wells: Array[Dictionary] = []
var _meteors: Array[Dictionary] = []
var _vortexes: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _seeds: Array[Dictionary] = []
var _tethers: Array[Dictionary] = []
var _pillars: Array[Dictionary] = []
var _air_scars: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []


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

	for arr in [
		_projectiles, _waves, _ground_zones, _sky_strikes, _gravity_wells,
		_meteors, _vortexes, _beams, _seeds, _tethers, _pillars, _air_scars,
		_bolts, _rings, _bursts,
	]:
		for item in arr:
			for key in ["node", "sigil", "tether_mi"]:
				if item.has(key) and is_instance_valid(item[key]):
					(item[key] as Node).queue_free()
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
		banner_requested.emit(String(base_spell.get("archetype", "TEMEL BÜYÜ HAZIR")), base_spell["name"], base_spell["short"], base_spell["color"])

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

	var delivery := String(spell.get("delivery", "mortar"))
	if _hands != null:
		_hands.set_held_spells(left_spell, right_spell)
		_hands.trigger_single_cast(side, delivery)
	if _sound != null:
		match delivery:
			"wave":
				_sound.play("cast_wave")
			"chain", "sky_hammer":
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
	var seal_id := posmod(int(pending_val) if pending_val != null else active_seal, 4)
	var seal_cfg := SpellDefinitions.SEALS[seal_id]
	_quick_bolt_cd = QUICK_BOLT_COOLDOWN

	var col: Color = seal_cfg["color"]
	var aim := _get_aim(side)
	var origin: Vector3 = aim["origin"]
	var dir: Vector3 = aim["dir"]
	var dmg_mult := float(_stats_ref.get("base_damage_mult", 1.0)) * get_flow_multiplier()

	if _sound != null:
		_sound.play("quick_bolt")
	if _player != null:
		_player.add_recoil(0.012, 0.025)
		_player.add_fov_kick(0.9)

	match seal_id:
		0:
			# KUVVET: instant short-range kinetic palm shove — interrupts windups & deflects bolts
			if _hands != null:
				_hands.trigger_single_cast(side, "wave")
			_cast_quick_force_jab(origin, dir, col, dmg_mult)
		1:
			# ALEV: arcing ember snap bolt
			if _hands != null:
				_hands.trigger_single_cast(side, "mortar")
			var ember := {
				"id": "quick_bolt_flame",
				"name": "Kor Kıvılcımı",
				"element": "flame",
				"delivery": "quick_ember",
				"color": col,
				"secondary": Color("#fef08a"),
				"damage": roundf(18.0 * dmg_mult),
				"aoe_radius": 1.9,
				"knockback": 2.5,
				"burn_dps": 6.0,
				"burn_duration": 2.8,
				"chain_count": 0,
				"pull_radius": 0.0,
				"pull_duration": 0.0,
				"stun_duration": 0.0,
				"slow_factor": 0.0,
				"pierce": false,
				"speed": 30.0,
				"is_fusion": false,
				"is_quick": true,
			}
			_spawn_mortar(origin, dir, ember, 4.2, -16.0, false)
		2:
			# ŞOK: instant hitscan micro-lightning zap — 0.25s micro-stun
			if _hands != null:
				_hands.trigger_single_cast(side, "chain")
			var tgt := _find_aimed(origin, dir, 30.0, 2.2)
			var end_pt := tgt.global_position + Vector3(0.0, 1.1, 0.0) if tgt != null else (origin + dir * 24.0)
			_spawn_lightning(origin, end_pt, col, 0.20)
			_spawn_burst(end_pt, Color("#fef08a"), 6, 4.5, 0.18, 0.20)
			if tgt != null:
				_apply_hit(tgt, {
					"id": "quick_zap_shock",
					"element": "shock",
					"color": col,
					"damage": roundf(17.0 * dmg_mult),
					"knockback": 1.0,
					"stun_duration": 0.25,
					"is_quick": true,
				}, dir)
		3:
			# GÖLGE: dark-teal shadow hook ribbon pulling aimed enemy 3.5m closer & slowing
			if _hands != null:
				_hands.trigger_single_cast(side, "seed")
			var tgt := _find_aimed(origin, dir, 28.0, 2.4)
			var end_pt := tgt.global_position + Vector3(0.0, 1.1, 0.0) if tgt != null else (origin + dir * 22.0)
			_spawn_lightning(origin, end_pt, col, 0.24)
			if tgt != null:
				var pull_vec := _player.global_position - tgt.global_position
				pull_vec.y = 0.0
				if pull_vec.length() > 2.2:
					tgt.global_position += pull_vec.normalized() * minf(3.5, pull_vec.length() - 2.0)
				_apply_hit(tgt, {
					"id": "quick_hook_shadow",
					"element": "shadow",
					"color": col,
					"damage": roundf(16.0 * dmg_mult),
					"knockback": -3.0,
					"slow_factor": 0.45,
					"is_quick": true,
				}, -dir)
	return true


func _cast_quick_force_jab(origin: Vector3, dir: Vector3, col: Color, dmg_mult: float) -> void:
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	flat_dir = Vector3.FORWARD if flat_dir.length_squared() < 0.001 else flat_dir.normalized()
	var center := origin + flat_dir * 3.2
	_spawn_ring(center, col, 2.6, 0.24, false)
	if _enemies != null:
		_enemies.deflect_bolts_in_box(center, flat_dir, 3.0, 3.6, col)
		for e in _enemies.get_alive():
			var to_e := e.global_position - origin
			to_e.y = 0.0
			var d := to_e.length()
			if d <= 6.5 and (d < 2.2 or flat_dir.dot(to_e.normalized()) > 0.35):
				e.interrupt_windup()
				_apply_hit(e, {
					"id": "quick_jab_force",
					"element": "force",
					"color": col,
					"damage": roundf(16.0 * dmg_mult),
					"knockback": 15.0,
					"stun_duration": 0.25,
					"is_quick": true,
				}, flat_dir)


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
	var tier := "ÖZEL KOMBİNE · %s" % String(fusion.get("combo_tag", "")) if bool(fusion.get("is_signature", false)) else "KOMBİNE · %s" % String(fusion.get("combo_tag", ""))
	banner_requested.emit(tier, fusion["name"], fusion["short"], fusion["color"])
	_execute_spell(fusion, true, "center")
	_emit_state()
	return true


func get_predicted_fusion() -> Variant:
	if left_spell == null or right_spell == null:
		return null
	return SpellDefinitions.compose_fusion_spell(left_spell, right_spell)


func _get_preview_spell() -> Variant:
	if pending_left_seal != null and pending_right_seal == null:
		return SpellDefinitions.get_base_spell(int(pending_left_seal), active_seal)
	if pending_right_seal != null and pending_left_seal == null:
		return SpellDefinitions.get_base_spell(active_seal, int(pending_right_seal))
	return null


func _emit_state() -> void:
	state_changed.emit({
		"active_seal": active_seal,
		"pending_left_seal": pending_left_seal,
		"pending_right_seal": pending_right_seal,
		"left_spell": left_spell,
		"right_spell": right_spell,
		"predicted_fusion": get_predicted_fusion(),
		"preview_spell": _get_preview_spell(),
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
	return {"origin": origin, "dir": aim_dir, "target": target_pt}


func _raycast_ground_point(max_dist: float) -> Vector3:
	var eye := _player.get_eye_position()
	var look_dir := _player.get_look_direction()
	var pt := eye + look_dir * minf(16.0, max_dist)
	var world := get_world_3d()
	if world != null and world.direct_space_state != null:
		var query := PhysicsRayQueryParameters3D.create(eye, eye + look_dir * max_dist, 1 | 4)
		var hit: Dictionary = world.direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			pt = hit["position"]
	# Also check plane y=0 if aiming downward
	if look_dir.y < -0.05:
		var t := -eye.y / look_dir.y
		if t > 2.0 and t < max_dist and eye.distance_to(pt) > t:
			pt = eye + look_dir * t
	return Vector3(
		clampf(pt.x, -DungeonArena.PLAYABLE_LIMIT + 1.5, DungeonArena.PLAYABLE_LIMIT - 1.5),
		0.0,
		clampf(pt.z, -DungeonArena.PLAYABLE_LIMIT + 1.5, DungeonArena.PLAYABLE_LIMIT - 1.5)
	)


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
			_player.add_recoil(0.068, 0.17)
			_player.add_fov_kick(5.0)
		elif delivery in ["wave", "lance", "meteor", "supernova"]:
			_player.add_recoil(0.036, 0.09)
			_player.add_fov_kick(2.6)
		elif delivery in ["sky_hammer", "gravity_crush"]:
			_player.add_recoil(0.028, 0.07)
			_player.add_fov_kick(2.0)
		else:
			_player.add_recoil(0.020, 0.05)
			_player.add_fov_kick(1.4)

	var aim := _get_aim(side)
	var origin: Vector3 = aim["origin"]
	var dir: Vector3 = aim["dir"]

	match delivery:
		"wave":
			_cast_wave(origin, dir, eff)
		"mortar":
			_spawn_mortar(origin, dir, eff, 6.2, -17.5, is_fusion)
		"chain":
			_cast_chain(origin, dir, eff)
		"travelling_vortex":
			_spawn_travelling_vortex(origin, dir, eff)
		"lance":
			_spawn_lance(origin, dir, eff)
		"sky_hammer":
			_cast_sky_hammer(_raycast_ground_point(float(eff.get("range", 34.0))), eff, 0.20)
		"gravity_crush":
			_cast_gravity_crush(_raycast_ground_point(float(eff.get("range", 30.0))), eff)
		"beam":
			_start_beam(eff, side)
		"seed":
			_spawn_seed_dart(origin, dir, eff)
		"swarm":
			_spawn_swarm(origin, dir, eff)
		"meteor":
			_cast_meteor(_raycast_ground_point(float(eff.get("range", 34.0))), eff)
		"supernova":
			_cast_supernova(_raycast_ground_point(float(eff.get("range", 32.0))), eff)
		_:
			_spawn_mortar(origin, dir, eff, 5.2, -16.5, is_fusion)


# --- Texture & Procedural Mesh Builders (ZERO primitive 3D meshes!) ---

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
	mi.extra_cull_margin = 2.0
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
	mi.extra_cull_margin = 2.0
	return mi


func _make_zone_quad(radius: float, primary: Color, secondary: Color, zmode: float, intensity: float = 1.25) -> Dictionary:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(radius * 2.0, radius * 2.0)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_ZONE
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("secondary_color", secondary)
	mat.set_shader_parameter("mode", zmode)
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("intensity", intensity)
	quad.material = mat
	mi.mesh = quad
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	return {"node": mi, "mat": mat}


func _build_tapered_blade_mesh(length: float, radius: float) -> ImmediateMesh:
	# Pure procedural 4-sided diamond spear/dagger aligned pointing along -Z
	var im := ImmediateMesh.new()
	var tip := Vector3(0.0, 0.0, -length * 0.65)
	var tail := Vector3(0.0, 0.0, length * 0.35)
	var r0 := Vector3(radius, 0.0, 0.0)
	var r1 := Vector3(0.0, radius, 0.0)
	var r2 := Vector3(-radius, 0.0, 0.0)
	var r3 := Vector3(0.0, -radius, 0.0)
	var ring := [r0, r1, r2, r3]
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		im.surface_add_vertex(tip)
		im.surface_add_vertex(b)
		im.surface_add_vertex(a)
		im.surface_add_vertex(tail)
		im.surface_add_vertex(a)
		im.surface_add_vertex(b)
	im.surface_end()
	return im


func _make_blade_node(length: float, radius: float, color: Color, core_col: Color) -> Node3D:
	var root := Node3D.new()
	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	outer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	outer_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	outer_mat.albedo_color = Color(color.r, color.g, color.b, 0.94)
	var outer_mi := MeshInstance3D.new()
	outer_mi.mesh = _build_tapered_blade_mesh(length, radius)
	outer_mi.material_override = outer_mat
	outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(outer_mi)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_mat.albedo_color = core_col
	var core_mi := MeshInstance3D.new()
	core_mi.mesh = _build_tapered_blade_mesh(length * 0.88, radius * 0.45)
	core_mi.material_override = core_mat
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core_mi)
	return root


func _spawn_pillar(pos: Vector3, height: float, width: float, core_col: Color, outer_col: Color, pmode: float, dur: float) -> void:
	var root := Node3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_PILLAR
	mat.set_shader_parameter("core_color", core_col)
	mat.set_shader_parameter("outer_color", outer_col)
	mat.set_shader_parameter("mode", pmode)
	mat.set_shader_parameter("progress", 0.0)

	# Crossed perpendicular quads for crisp 3D volume from any angle
	for rot_y in [0.0, 90.0]:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(width, height)
		q.material = mat
		mi.mesh = q
		mi.position = Vector3(0.0, height * 0.5, 0.0)
		mi.rotation_degrees = Vector3(0.0, rot_y, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
		root.add_child(mi)

	add_child(root)
	root.global_position = Vector3(pos.x, 0.0, pos.z)
	_pillars.append({"node": root, "mat": mat, "age": 0.0, "dur": dur})


func _spawn_ground_zone(pos: Vector3, radius: float, primary: Color, secondary: Color, zmode: float, dur: float, spell: Dictionary) -> void:
	var zd := _make_zone_quad(radius, primary, secondary, zmode, 1.32)
	var node: MeshInstance3D = zd["node"]
	add_child(node)
	node.global_position = Vector3(pos.x, 0.08 + (_ground_zones.size() % 5) * 0.012, pos.z)
	_ground_zones.append({
		"node": node,
		"mat": zd["mat"],
		"pos": Vector3(pos.x, 0.0, pos.z),
		"radius": radius,
		"spell": spell,
		"age": 0.0,
		"dur": dur,
		"tick": 0.12,
	})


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


func _build_jagged_pts(a: Vector3, b: Vector3, segs: int = 10, amp: float = 0.24) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var pt := a.lerp(b, t)
		if i > 0 and i < segs:
			var env := sin(t * PI)
			pt += Vector3(randf_range(-amp, amp), randf_range(-amp, amp), randf_range(-amp, amp)) * env
		pts.append(pt)
	return pts


func _spawn_lightning(a: Vector3, b: Vector3, color: Color, dur: float = 0.28, hw_outer: float = 0.085, hw_core: float = 0.028) -> void:
	var pts := _build_jagged_pts(a, b, 10, 0.24)
	var root := Node3D.new()
	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	outer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	outer_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	outer_mat.albedo_color = Color(color.r, color.g, color.b, 0.94)
	var outer_mi := MeshInstance3D.new()
	outer_mi.mesh = _build_ribbon_mesh(pts, hw_outer)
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
	core_mi.mesh = _build_ribbon_mesh(pts, hw_core)
	core_mi.material_override = core_mat
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core_mi)

	add_child(root)
	_bolts.append({"node": root, "mat": outer_mat, "core_mat": core_mat, "age": 0.0, "dur": dur})


func _spawn_air_scar(a: Vector3, b: Vector3, color: Color, half_w: float = 0.22, dur: float = 0.70) -> void:
	var pts := PackedVector3Array()
	for i in range(9):
		pts.append(a.lerp(b, float(i) / 8.0))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.90)
	var mi := MeshInstance3D.new()
	mi.mesh = _build_ribbon_mesh(pts, half_w)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_air_scars.append({"node": mi, "mat": mat, "age": 0.0, "dur": dur})


func _spawn_tether(e_a: EnemyUnit, e_b: EnemyUnit, color: Color, dur: float = 0.65, snap_dmg: float = 16.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.95)
	var mi := MeshInstance3D.new()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	add_child(mi)
	_tethers.append({
		"node": mi,
		"mat": mat,
		"a": e_a,
		"b": e_b,
		"color": color,
		"age": 0.0,
		"dur": dur,
		"snap_dmg": snap_dmg,
	})


# --- 10 Distinct Base Spells + 2 Signature Spectacles ---

# 1. KINETIC WAVE: wide shockwall deflecting enemy bolts & interrupting windups
func _cast_wave(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	flat_dir = Vector3.FORWARD if flat_dir.length_squared() < 0.001 else flat_dir.normalized()

	var is_fus := bool(spell.get("is_fusion", false))
	var wave_width := 10.0 if is_fus else 6.8
	var wave_len := 4.8 if is_fus else 3.4
	var start_pos := Vector3(origin.x, maxf(0.85, origin.y - 0.15), origin.z) + flat_dir * 1.4
	var max_dist := maxf(12.0, float(spell.get("range", 14.0)))
	var speed := maxf(24.0, float(spell.get("speed", 28.0)))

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

	_spawn_burst(start_pos, spell["color"], 22 if is_fus else 14, 10.0, 0.36, 0.32)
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
		"payload_fired": false,
	})


# 2. FIREBALL MORTAR: parabolic gravity bomb -> fire geyser + persistent lava pool
func _spawn_mortar(origin: Vector3, dir: Vector3, spell: Dictionary, arc_boost: float = 6.2, gravity_y: float = -17.5, is_fus_light: bool = false) -> void:
	var root := Node3D.new()
	var is_fus := bool(spell.get("is_fusion", false))
	var is_quick := bool(spell.get("is_quick", false))
	var orb_size := 2.1 if is_fus else (0.58 if is_quick else 1.25)
	var core_col: Color = Color.WHITE.lerp(spell.get("secondary", Color("#fef08a")), 0.45)
	root.add_child(_make_orb_quad(orb_size, spell["color"], core_col, 0.0, 1.38 if is_fus else 1.24))
	if is_fus_light:
		var l := OmniLight3D.new()
		l.light_color = spell["color"]
		l.light_energy = 3.2
		l.omni_range = 9.0
		l.shadow_enabled = false
		root.add_child(l)
	add_child(root)
	root.global_position = origin

	var spd := float(spell.get("speed", 22.0))
	var vel := dir * spd
	vel.y += arc_boost
	_projectiles.append({
		"node": root,
		"kind": "mortar",
		"vel": vel,
		"gravity": gravity_y,
		"spell": spell,
		"age": 0.0,
		"hit_ids": {},
		"trail": 0.0,
	})


# 3. CHAIN LIGHTNING: forked multi-branch arcs + living electric tethers
func _cast_chain(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var first := _find_aimed(origin, dir, float(spell.get("range", 30.0)), 3.2)
	if first == null:
		var miss := origin + dir * 20.0
		_spawn_lightning(origin, miss, spell["color"], 0.25)
		_spawn_lightning(origin.lerp(miss, 0.55), miss + Vector3(1.6, 0.8, 0.0), spell["secondary"], 0.20, 0.05, 0.02)
		_spawn_burst(miss, spell["color"], 12, 4.5, 0.25, 0.26)
		return
	var visited := {first.enemy_id: true}
	var pt := first.global_position + Vector3(0.0, 1.15, 0.0)
	_spawn_lightning(origin, pt, spell["color"], 0.34)
	_spawn_lightning(origin.lerp(pt, 0.5), pt + Vector3(1.4, 0.9, 0.4), spell["secondary"], 0.22, 0.045, 0.018)
	_spawn_lightning(origin.lerp(pt, 0.55), pt + Vector3(-1.3, 0.5, -0.5), spell["secondary"], 0.22, 0.045, 0.018)
	_spawn_burst(pt, spell["secondary"], 14, 6.5, 0.30, 0.28)
	_apply_hit(first, spell, dir)
	_perform_chains(first, spell, visited, true)
	if bool(spell.get("is_fusion", false)):
		_trigger_fusion_payloads(spell, pt, dir)


func _perform_chains(src: EnemyUnit, spell: Dictionary, visited: Dictionary, spawn_tethers: bool = false) -> void:
	var cur := src
	var rem := int(spell.get("chain_count", 0))
	while rem > 0:
		var nxt := _enemies.find_nearest(cur.global_position, 12.0, visited)
		if nxt == null:
			break
		visited[nxt.enemy_id] = true
		var a := cur.global_position + Vector3(0.0, 1.15, 0.0)
		var b := nxt.global_position + Vector3(0.0, 1.15, 0.0)
		_spawn_lightning(a, b, spell["color"], 0.28)
		_spawn_burst(b, spell["color"], 8, 4.5, 0.22, 0.22)
		if spawn_tethers:
			_spawn_tether(cur, nxt, spell["color"], 0.65, roundf(float(spell["damage"]) * 0.38))
		var copy := spell.duplicate(true)
		copy["damage"] = roundf(float(spell["damage"]) * 0.88)
		_apply_hit(nxt, copy, (b - a).normalized(), true)
		cur = nxt
		rem -= 1


# 4. TRAVELLING VORTEX: slow moving black hole dragging enemies along its path
func _spawn_travelling_vortex(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	flat_dir = Vector3.FORWARD if flat_dir.length_squared() < 0.001 else flat_dir.normalized()
	var pos := Vector3(origin.x, 1.35, origin.z) + flat_dir * 2.2
	_create_vortex_entity(pos, flat_dir * float(spell.get("speed", 5.8)), spell, false)


func _create_vortex_entity(pos: Vector3, vel: Vector3, spell: Dictionary, is_supernova: bool) -> void:
	var root := Node3D.new()
	var is_fus := bool(spell.get("is_fusion", false))
	var orb_size := 4.4 if (is_fus or is_supernova) else 3.0
	root.add_child(_make_orb_quad(orb_size, spell["color"], spell["secondary"], 1.0, 1.42))

	var acc_ring := _make_mandala_ring(orb_size * 1.45, spell["color"], spell["secondary"], 2.2)
	acc_ring.rotation_degrees = Vector3(-68.0, 0.0, 18.0)
	root.add_child(acc_ring)

	var floor_swirl := _make_zone_quad(orb_size * 1.35, spell["color"], spell["secondary"], 2.0, 1.3)
	var floor_node: MeshInstance3D = floor_swirl["node"]
	floor_node.position = Vector3(0.0, -pos.y + 0.12, 0.0)
	root.add_child(floor_node)

	var l := OmniLight3D.new()
	l.light_color = spell["color"]
	l.light_energy = 4.2 if (is_fus or is_supernova) else 2.5
	l.omni_range = 14.0
	l.shadow_enabled = false
	root.add_child(l)

	add_child(root)
	root.global_position = pos

	_vortexes.append({
		"node": root,
		"rune": acc_ring,
		"floor_mat": floor_swirl["mat"],
		"pos": pos,
		"vel": vel,
		"spell": spell,
		"age": 0.0,
		"dur": 1.10 if is_supernova else maxf(1.8, float(spell.get("pull_duration", 3.6))),
		"tick": 0.15,
		"is_supernova": is_supernova,
		"payload_fired": false,
	})


# 5. MAGMA LANCE: 74 m/s elongated 3D blazing spear piercing all enemies + air scar
func _spawn_lance(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var is_fus := bool(spell.get("is_fusion", false))
	var root := _make_blade_node(4.4 if is_fus else 3.4, 0.34 if is_fus else 0.24, spell["color"], spell.get("secondary", Color("#fef08a")))
	add_child(root)
	root.global_position = origin
	root.look_at(origin + dir, Vector3.UP)
	_spawn_burst(origin, spell["color"], 12, 6.0, 0.25, 0.26)
	_projectiles.append({
		"node": root,
		"kind": "lance",
		"start_pos": origin,
		"dir": dir,
		"vel": dir * maxf(68.0, float(spell.get("speed", 74.0))),
		"spell": spell,
		"age": 0.0,
		"hit_ids": {},
		"trail": 0.0,
		"scar_timer": 0.04,
		"payload_fired": false,
	})


# 6. STORM HAMMER: sky-drop target sigil -> 0.20s delay -> 18m vertical thunder pillar + sky-launch!
func _cast_sky_hammer(target_pos: Vector3, spell: Dictionary, delay: float = 0.20) -> void:
	var rad := maxf(3.8, float(spell.get("aoe_radius", 5.4)))
	var zd := _make_zone_quad(rad, spell["color"], spell["secondary"], 1.0, 1.35)
	var node: MeshInstance3D = zd["node"]
	add_child(node)
	node.global_position = Vector3(target_pos.x, 0.12, target_pos.z)
	_sky_strikes.append({
		"node": node,
		"mat": zd["mat"],
		"pos": Vector3(target_pos.x, 0.0, target_pos.z),
		"radius": rad,
		"delay": delay,
		"max_delay": maxf(0.05, delay),
		"spell": spell,
	})


# 7. GRAVITY CRUSH: Phase 1 levitates enemies off floor (0.48s) -> Phase 2 violent floor slam!
func _cast_gravity_crush(target_pos: Vector3, spell: Dictionary) -> void:
	var rad := maxf(4.8, float(spell.get("aoe_radius", 6.2)))
	var zd := _make_zone_quad(rad, spell["color"], spell["secondary"], 1.0, 1.40)
	var node: MeshInstance3D = zd["node"]
	add_child(node)
	node.global_position = Vector3(target_pos.x, 0.12, target_pos.z)
	_gravity_wells.append({
		"node": node,
		"mat": zd["mat"],
		"pos": Vector3(target_pos.x, 0.0, target_pos.z),
		"radius": rad,
		"age": 0.0,
		"lift_dur": 0.48,
		"slammed": false,
		"spell": spell,
	})


# 8. PLASMA BEAM: core ribbon + 2 counter-rotating helical ribbons tracking aim!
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
	outer_mat.albedo_color = Color(scol.r, scol.g, scol.b, 0.86)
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

	var helix_a := MeshInstance3D.new()
	var helix_b := MeshInstance3D.new()
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	hmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var sec: Color = spell.get("secondary", Color("#f97316"))
	hmat.albedo_color = Color(sec.r, sec.g, sec.b, 0.90)
	helix_a.material_override = hmat
	helix_b.material_override = hmat
	helix_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	helix_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(helix_a)
	root.add_child(helix_b)

	var is_fus_beam := bool(spell.get("is_fusion", false))
	var end_orb := _make_orb_quad(2.3 if is_fus_beam else 1.35, spell["secondary"], Color.WHITE, 2.0, 1.35)
	root.add_child(end_orb)
	add_child(root)
	_beams.append({
		"node": root,
		"outer_mi": outer_mi,
		"core_mi": core_mi,
		"helix_a": helix_a,
		"helix_b": helix_b,
		"end_orb": end_orb,
		"spell": spell,
		"side": side,
		"age": 0.0,
		"dur": 1.30 if is_fus_beam else 1.15,
		"tick": 0.0,
		"payload_tick": 0.25,
	})


# 9. INFERNAL SEED: rapid dart -> pulsing crimson parasite cage + pull-tethers + contagion hop!
func _spawn_seed_dart(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var root := Node3D.new()
	root.add_child(_make_orb_quad(0.95, spell["color"], spell["secondary"], 1.0, 1.38))
	add_child(root)
	root.global_position = origin
	_projectiles.append({
		"node": root,
		"kind": "seed",
		"vel": dir * maxf(30.0, float(spell.get("speed", 34.0))),
		"spell": spell,
		"age": 0.0,
		"hit_ids": {},
		"trail": 0.0,
	})


func _attach_seed_cage(enemy: EnemyUnit, spell: Dictionary, hops_left: int) -> void:
	var root := Node3D.new()
	root.add_child(_make_orb_quad(1.15, spell["color"], spell["secondary"], 1.0, 1.42))
	var ring := _make_mandala_ring(1.65, spell["color"], spell["secondary"], 3.0)
	ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root.add_child(ring)
	var tether_mi := MeshInstance3D.new()
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	tmat.albedo_color = Color(0.96, 0.25, 0.37, 0.90)
	tether_mi.material_override = tmat
	tether_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tether_mi.extra_cull_margin = 6.0
	add_child(tether_mi)
	add_child(root)
	root.global_position = enemy.global_position + Vector3(0.0, 1.45, 0.0)
	_seeds.append({
		"node": root,
		"ring": ring,
		"tether_mi": tether_mi,
		"enemy": enemy,
		"spell": spell,
		"timer": 1.4,
		"hops_left": hops_left,
	})


# 10. SHADOW SPARK SWARM: 5 curved lateral S-steering phantom daggers!
func _spawn_swarm(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var cnt := maxi(5, int(spell.get("homing_count", 5)))
	var spd := maxf(24.0, float(spell.get("speed", 26.0)))
	for i in range(cnt):
		var frac := float(i) / float(maxi(1, cnt - 1)) - 0.5 # -0.5..0.5
		var spread := frac * 1.9 # ~+-55 degrees fan!
		var ldir := dir.rotated(Vector3.UP, spread)
		ldir.y += 0.26 + float(i % 2) * 0.14
		ldir = ldir.normalized()

		var blade := _make_blade_node(1.95, 0.088, spell["color"], spell.get("color", Color("#5eead4")).lightened(0.25))
		add_child(blade)
		blade.global_position = origin
		blade.look_at(origin + ldir, Vector3.UP)
		_projectiles.append({
			"node": blade,
			"kind": "swarm",
			"vel": ldir * spd,
			"curve_sign": -1.0 if i % 2 == 0 else 1.0,
			"spell": spell,
			"age": 0.0,
			"hit_ids": {},
			"trail": 0.0,
		})


# 11. SIGNATURE: SOLAR METEOR — colossal diagonal falling meteor + comet tail + crater!
func _cast_meteor(target_pos: Vector3, spell: Dictionary) -> void:
	var rad := maxf(7.5, float(spell.get("aoe_radius", 10.0)))
	var zd := _make_zone_quad(rad, spell["color"], spell["secondary"], 1.0, 1.45)
	var sigil: MeshInstance3D = zd["node"]
	add_child(sigil)
	sigil.global_position = Vector3(target_pos.x, 0.14, target_pos.z)

	var start_pos := target_pos + Vector3(6.8, 11.5, -3.2)
	var meteor_root := Node3D.new()
	meteor_root.add_child(_make_orb_quad(4.6, spell["color"], spell["secondary"], 0.0, 1.65))
	var ring := _make_mandala_ring(5.2, spell["secondary"], spell["color"], 3.2)
	meteor_root.add_child(ring)
	var l := OmniLight3D.new()
	l.light_color = spell["color"]
	l.light_energy = 4.6
	l.omni_range = 16.0
	l.shadow_enabled = false
	meteor_root.add_child(l)
	add_child(meteor_root)
	meteor_root.global_position = start_pos

	_meteors.append({
		"node": meteor_root,
		"sigil": sigil,
		"sigil_mat": zd["mat"],
		"start_pos": start_pos,
		"target_pos": Vector3(target_pos.x, 0.0, target_pos.z),
		"radius": rad,
		"age": 0.0,
		"dur": 0.65,
		"spell": spell,
	})


# 12. SIGNATURE: SUPERNOVA — stationary levitating vacuum -> massive explosion + geyser + lava!
func _cast_supernova(target_pos: Vector3, spell: Dictionary) -> void:
	var pos := Vector3(target_pos.x, 2.0, target_pos.z)
	_create_vortex_entity(pos, Vector3.ZERO, spell, true)
	var pr := maxf(8.5, float(spell.get("pull_radius", 11.0)))
	for e in _enemies.get_alive():
		if e.global_position.distance_to(target_pos) <= pr:
			e.apply_levitate(0.95, 2.6, pos)


# --- Compositional Dual-Phase Fusion Payload Dispatcher ---

func _trigger_fusion_payloads(spell: Dictionary, impact_pos: Vector3, dir: Vector3) -> void:
	var payloads: Variant = spell.get("payloads", [])
	if not (payloads is Array):
		return
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	flat_dir = Vector3.FORWARD if flat_dir.length_squared() < 0.001 else flat_dir.normalized()

	var sub_sp := spell.duplicate(true)
	sub_sp["is_fusion"] = false
	sub_sp["payloads"] = []
	sub_sp["damage"] = roundf(float(spell["damage"]) * 0.52)

	for raw_p in (payloads as Array):
		var p_name := String(raw_p)
		match p_name:
			"mortar":
				_spawn_pillar(impact_pos, 11.0, 3.8, Color("#fef08a"), spell["color"], 1.0, 0.52)
				_spawn_ground_zone(impact_pos, maxf(4.8, float(spell.get("aoe_radius", 5.5)) * 0.78), spell["color"], spell["secondary"], 0.0, maxf(4.0, float(spell.get("zone_duration", 4.5))), sub_sp)
			"sky_hammer":
				var r_off := flat_dir.cross(Vector3.UP).normalized() * 3.4
				_cast_sky_hammer(impact_pos + r_off, sub_sp, 0.16)
				_cast_sky_hammer(impact_pos - r_off, sub_sp, 0.28)
			"sky_hammer_line":
				for k in range(5):
					var lp := impact_pos + flat_dir * (float(k - 1) * 4.0)
					_cast_sky_hammer(lp, sub_sp, 0.10 + float(k) * 0.11)
			"gravity_crush":
				_cast_gravity_crush(impact_pos, sub_sp)
			"wave", "wave_nova":
				_spawn_ring(impact_pos, spell["color"], 9.5, 0.48, true)
				_spawn_ring(impact_pos, spell["secondary"], 6.8, 0.34, true)
				for e in _enemies.get_alive():
					var p := e.global_position - impact_pos
					p.y = 0.0
					if p.length() <= 9.2:
						var pd := Vector3.FORWARD if p.length_squared() < 0.001 else p.normalized()
						_apply_hit(e, sub_sp, pd, true)
			"travelling_vortex":
				var vsp := sub_sp.duplicate(true)
				vsp["pull_duration"] = 2.0
				_create_vortex_entity(Vector3(impact_pos.x, 1.35, impact_pos.z), flat_dir * 3.5, vsp, false)
			"swarm":
				var sw_sp := sub_sp.duplicate(true)
				sw_sp["homing_count"] = 4
				_spawn_swarm(impact_pos + Vector3(0.0, 1.4, 0.0), flat_dir, sw_sp)
			"chain":
				var nearest := _enemies.find_nearest(impact_pos, 12.0)
				if nearest != null:
					_perform_chains(nearest, sub_sp, {nearest.enemy_id: true}, true)
			"lance":
				_spawn_lance(impact_pos + Vector3(0.0, 1.2, 0.0) - flat_dir * 1.2, flat_dir, sub_sp)
			"seed":
				var tgt := _enemies.find_nearest(impact_pos, 10.0)
				if tgt != null:
					_attach_seed_cage(tgt, sub_sp, 1)


# --- Damage, Detonation & Elemental Reactions ---

func _detonate_at(pos: Vector3, spell: Dictionary) -> void:
	var is_fus := bool(spell.get("is_fusion", false))
	var is_quick := bool(spell.get("is_quick", false))
	var r := maxf(1.8 if is_quick else 2.8, float(spell.get("aoe_radius", 4.0)))
	_spawn_ring(pos, spell["color"], r, 0.56 if is_fus else (0.28 if is_quick else 0.42), true)
	if is_fus:
		_spawn_ring(pos, spell["secondary"], r * 0.72, 0.35, false)
	_spawn_burst(pos, spell["color"], 42 if is_fus else (10 if is_quick else 22), 11.5 if is_fus else 8.0, 0.58 if is_fus else 0.40, 0.42 if is_fus else 0.28)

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
		_perform_chains(first_hit, spell, {first_hit.enemy_id: true}, true)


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
		"color": spell.get("color", Color.WHITE),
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
		kill_burst_requested.emit(enemy.global_position, spell.get("color", Color.WHITE))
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


# --- Main Simulation Loop ---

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

	_tick_projectiles(delta)
	_tick_waves(delta)
	_tick_ground_zones(delta)
	_tick_sky_strikes(delta)
	_tick_gravity_wells(delta)
	_tick_meteors(delta)
	_tick_vortexes(delta)
	_tick_seeds(delta)
	_tick_beams(delta)
	_tick_tethers(delta)
	_tick_pillars(delta)
	_tick_air_scars(delta)
	_tick_rings_bolts_bursts(delta)


func _tick_projectiles(delta: float) -> void:
	for i in range(_projectiles.size() - 1, -1, -1):
		var p: Dictionary = _projectiles[i]
		var node: Node3D = p["node"]
		var kind := String(p["kind"])
		var sp: Dictionary = p["spell"]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= 4.4:
			node.queue_free()
			_projectiles.remove_at(i)
			continue

		var vel: Vector3 = p["vel"]
		if kind == "mortar":
			vel.y += float(p.get("gravity", -17.5)) * delta
			p["vel"] = vel
		elif kind == "swarm":
			var age := float(p["age"])
			var tgt := _enemies.find_nearest(node.global_position, 28.0, p["hit_ids"])
			if tgt != null and age > 0.14:
				var desired := (tgt.global_position + Vector3(0.0, 1.05, 0.0) - node.global_position).normalized() * maxf(24.0, float(sp.get("speed", 26.0)))
				vel = vel.lerp(desired, 1.0 - exp(-9.5 * delta))
			elif age <= 0.24:
				# Curved lateral S-arc before diving in!
				var side_v := vel.cross(Vector3.UP)
				if side_v.length_squared() > 0.001:
					vel += side_v.normalized() * (float(p.get("curve_sign", 1.0)) * 22.0 * delta)
			p["vel"] = vel
			if vel.length_squared() > 0.1:
				node.look_at(node.global_position + vel.normalized(), Vector3.UP)
		elif kind == "seed":
			var tgt := _enemies.find_nearest(node.global_position, 24.0, p["hit_ids"])
			if tgt != null:
				var desired := (tgt.global_position + Vector3(0.0, 1.1, 0.0) - node.global_position).normalized() * float(sp.get("speed", 34.0))
				vel = vel.lerp(desired, 1.0 - exp(-7.5 * delta))
				p["vel"] = vel

		var prev_pos := node.global_position
		node.global_position += vel * delta
		if kind == "lance":
			p["scar_timer"] = float(p["scar_timer"]) - delta
			if float(p["scar_timer"]) <= 0.0:
				p["scar_timer"] = 0.035
				_spawn_air_scar(prev_pos, node.global_position, sp["color"], 0.28 if bool(sp.get("is_fusion", false)) else 0.18, 0.70)
		else:
			p["trail"] = float(p["trail"]) - delta
			if float(p["trail"]) <= 0.0:
				p["trail"] = 0.15
				_spawn_burst(node.global_position, sp["color"], 3, 1.4, 0.18, 0.22)

		var out := node.global_position.y <= 0.15 or absf(node.global_position.x) >= DungeonArena.PLAYABLE_LIMIT or absf(node.global_position.z) >= DungeonArena.PLAYABLE_LIMIT
		var hit: EnemyUnit = null
		for e in _enemies.get_alive():
			if (p["hit_ids"] as Dictionary).has(e.enemy_id):
				continue
			var ec := e.global_position + Vector3(0.0, 1.05, 0.0)
			var hit_r := 1.15 if bool(sp.get("is_fusion", false)) else (0.95 if kind == "lance" else 0.85)
			if node.global_position.distance_to(ec) <= e.radius + hit_r:
				hit = e
				break

		if hit != null:
			p["hit_ids"][hit.enemy_id] = true
			if kind == "seed":
				_attach_seed_cage(hit, sp, 1)
				if bool(sp.get("is_fusion", false)):
					_trigger_fusion_payloads(sp, hit.global_position, vel.normalized())
				node.queue_free()
				_projectiles.remove_at(i)
				continue
			if kind == "lance":
				_apply_hit(hit, sp, vel.normalized())
				_spawn_burst(node.global_position, sp["color"], 12, 6.5, 0.28, 0.28)
				if int(sp.get("chain_count", 0)) > 0:
					_perform_chains(hit, sp, {hit.enemy_id: true}, true)
				if bool(sp.get("is_fusion", false)) and not bool(p.get("payload_fired", false)):
					p["payload_fired"] = true
					_trigger_fusion_payloads(sp, node.global_position, vel.normalized())
				continue
			if kind == "mortar":
				var ipos := Vector3(node.global_position.x, 0.0, node.global_position.z)
				_detonate_at(node.global_position, sp)
				if not bool(sp.get("is_quick", false)):
					_spawn_pillar(ipos, 10.5 if bool(sp.get("is_fusion", false)) else 7.2, 3.6 if bool(sp.get("is_fusion", false)) else 2.6, Color("#fef08a"), sp["color"], 1.0, 0.48)
					_spawn_ground_zone(ipos, maxf(3.8, float(sp.get("aoe_radius", 4.8)) * 0.85), sp["color"], sp["secondary"], 0.0, maxf(4.0, float(sp.get("zone_duration", 4.5))), sp)
				if bool(sp.get("is_fusion", false)):
					_trigger_fusion_payloads(sp, ipos, vel.normalized())
				node.queue_free()
				_projectiles.remove_at(i)
				continue
			# Swarm dagger impact
			_detonate_at(node.global_position, sp)
			if bool(sp.get("is_fusion", false)):
				_trigger_fusion_payloads(sp, node.global_position, vel.normalized())
			node.queue_free()
			_projectiles.remove_at(i)
		elif out:
			var clamped := Vector3(node.global_position.x, maxf(0.15, node.global_position.y), node.global_position.z)
			if kind == "mortar":
				var ipos := Vector3(clamped.x, 0.0, clamped.z)
				_detonate_at(clamped, sp)
				if not bool(sp.get("is_quick", false)):
					_spawn_pillar(ipos, 10.5 if bool(sp.get("is_fusion", false)) else 7.2, 3.6 if bool(sp.get("is_fusion", false)) else 2.6, Color("#fef08a"), sp["color"], 1.0, 0.48)
					_spawn_ground_zone(ipos, maxf(3.8, float(sp.get("aoe_radius", 4.8)) * 0.85), sp["color"], sp["secondary"], 0.0, maxf(4.0, float(sp.get("zone_duration", 4.5))), sp)
				if bool(sp.get("is_fusion", false)):
					_trigger_fusion_payloads(sp, ipos, vel.normalized())
			elif kind == "lance":
				_spawn_air_scar(p["start_pos"], clamped, sp["color"], 0.25, 0.70)
				_spawn_burst(clamped, sp["color"], 14, 7.0, 0.30, 0.28)
			else:
				_detonate_at(clamped, sp)
			node.queue_free()
			_projectiles.remove_at(i)


func _tick_waves(delta: float) -> void:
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
		if _enemies != null:
			_enemies.deflect_bolts_in_box(wnode.global_position, wdir, hw, 2.6, sp["color"])
			for e in _enemies.get_alive():
				if (w["hit_ids"] as Dictionary).has(e.enemy_id):
					continue
				var rel := e.global_position - wnode.global_position
				rel.y = 0.0
				if absf(rel.dot(wdir)) <= 2.0 + e.radius and absf(rel.dot(right_v)) <= hw + e.radius:
					w["hit_ids"][e.enemy_id] = true
					e.interrupt_windup()
					_apply_hit(e, sp, wdir)
					if int(sp.get("chain_count", 0)) > 0 and not bool(w["chained"]):
						w["chained"] = true
						_perform_chains(e, sp, {e.enemy_id: true}, true)
					if bool(sp.get("is_fusion", false)) and not bool(w["payload_fired"]):
						w["payload_fired"] = true
						_trigger_fusion_payloads(sp, e.global_position, wdir)

		if float(w["dist"]) >= float(w["max_dist"]):
			wnode.queue_free()
			_waves.remove_at(i)


func _tick_ground_zones(delta: float) -> void:
	for i in range(_ground_zones.size() - 1, -1, -1):
		var z: Dictionary = _ground_zones[i]
		z["age"] = float(z["age"]) + delta
		var prog := clampf(float(z["age"]) / float(z["dur"]), 0.0, 1.0)
		(z["mat"] as ShaderMaterial).set_shader_parameter("progress", prog)
		z["tick"] = float(z["tick"]) - delta
		if float(z["tick"]) <= 0.0:
			z["tick"] = 0.50
			var zpos: Vector3 = z["pos"]
			var rad: float = float(z["radius"])
			var sp: Dictionary = z["spell"]
			var tick_dmg := maxf(8.0, float(sp.get("burn_dps", 12.0)) * 0.72)
			var one: EnemyUnit = null
			for e in _enemies.get_alive():
				if e.global_position.distance_to(zpos) <= rad + e.radius:
					e.apply_element_mark(String(sp.get("element", "flame")), 2.2)
					e.apply_damage(tick_dmg, {
						"color": sp["color"],
						"burn_dps": float(sp.get("burn_dps", 10.0)),
						"burn_duration": 2.4,
					})
					one = e
			if int(sp.get("chain_count", 0)) > 0 and one != null:
				_perform_chains(one, sp, {one.enemy_id: true}, false)
		if float(z["age"]) >= float(z["dur"]):
			(z["node"] as Node).queue_free()
			_ground_zones.remove_at(i)


func _tick_sky_strikes(delta: float) -> void:
	for i in range(_sky_strikes.size() - 1, -1, -1):
		var s: Dictionary = _sky_strikes[i]
		s["delay"] = float(s["delay"]) - delta
		var prog := clampf(1.0 - float(s["delay"]) / float(s["max_delay"]), 0.0, 1.0)
		(s["mat"] as ShaderMaterial).set_shader_parameter("progress", prog * 0.7)
		if float(s["delay"]) <= 0.0:
			var pos: Vector3 = s["pos"]
			var rad: float = float(s["radius"])
			var sp: Dictionary = s["spell"]
			_spawn_pillar(pos, 18.0, 4.2 if bool(sp.get("is_fusion", false)) else 3.2, Color("#fffce0"), sp.get("secondary", Color("#facc15")), 0.0, 0.44)
			_spawn_ring(pos, sp["color"], rad, 0.38, true)
			_spawn_burst(pos + Vector3(0.0, 1.0, 0.0), sp["secondary"], 28, 12.0, 0.48, 0.36)
			if _player != null:
				_player.add_shake(0.10)
			if _sound != null:
				_sound.play("crit_hit")
			var first: EnemyUnit = null
			for e in _enemies.get_alive():
				if e.global_position.distance_to(pos) <= rad + e.radius:
					var push := e.global_position - pos
					push.y = 0.0
					push = Vector3.FORWARD if push.length_squared() < 0.001 else push.normalized()
					e.velocity.y = 8.8
					_apply_hit(e, sp, push)
					if first == null:
						first = e
			if int(sp.get("chain_count", 0)) > 0 and first != null:
				_perform_chains(first, sp, {first.enemy_id: true}, true)
			if bool(sp.get("is_fusion", false)):
				_trigger_fusion_payloads(sp, pos, Vector3.FORWARD)
			(s["node"] as Node).queue_free()
			_sky_strikes.remove_at(i)


func _tick_gravity_wells(delta: float) -> void:
	for i in range(_gravity_wells.size() - 1, -1, -1):
		var gw: Dictionary = _gravity_wells[i]
		gw["age"] = float(gw["age"]) + delta
		var age := float(gw["age"])
		var lift_dur := float(gw["lift_dur"])
		var pos: Vector3 = gw["pos"]
		var rad: float = float(gw["radius"])
		var sp: Dictionary = gw["spell"]
		(gw["mat"] as ShaderMaterial).set_shader_parameter("progress", clampf(age / (lift_dur + 0.35), 0.0, 1.0))

		if age < lift_dur:
			for e in _enemies.get_alive():
				if e.global_position.distance_to(pos) <= rad + 1.4:
					e.apply_levitate(0.50, 3.4, pos)
		elif not bool(gw["slammed"]):
			gw["slammed"] = true
			_spawn_ring(pos, sp["color"], rad * 1.15, 0.44, true)
			_spawn_burst(pos + Vector3(0.0, 0.4, 0.0), sp["color"], 30, 11.0, 0.46, 0.34)
			if _player != null:
				_player.add_shake(0.13)
			if _sound != null:
				_sound.play("crit_hit")
			for e in _enemies.get_alive():
				if e.global_position.distance_to(pos) <= rad + e.radius + 0.6:
					e.slam_down(-22.0)
					var push := e.global_position - pos
					push.y = 0.0
					push = Vector3.FORWARD if push.length_squared() < 0.001 else push.normalized()
					_apply_hit(e, sp, push)
			if bool(sp.get("is_fusion", false)):
				_trigger_fusion_payloads(sp, pos, Vector3.FORWARD)
		if age >= lift_dur + 0.35:
			(gw["node"] as Node).queue_free()
			_gravity_wells.remove_at(i)


func _tick_meteors(delta: float) -> void:
	for i in range(_meteors.size() - 1, -1, -1):
		var m: Dictionary = _meteors[i]
		m["age"] = float(m["age"]) + delta
		var t := clampf(float(m["age"]) / float(m["dur"]), 0.0, 1.0)
		var ease_t := t * t
		var sp_start: Vector3 = m["start_pos"]
		var sp_end: Vector3 = m["target_pos"]
		var node: Node3D = m["node"]
		var prev := node.global_position
		node.global_position = sp_start.lerp(sp_end + Vector3(0.0, 1.4, 0.0), ease_t)
		_spawn_air_scar(prev, node.global_position, (m["spell"] as Dictionary)["color"], 0.65, 0.45)
		(m["sigil_mat"] as ShaderMaterial).set_shader_parameter("progress", t * 0.78)
		if t >= 1.0:
			var sp: Dictionary = m["spell"]
			var pls: Array = sp.get("payloads", [])
			_detonate_at(sp_end + Vector3(0.0, 0.6, 0.0), sp)
			if not pls.has("mortar"):
				_spawn_pillar(sp_end, 16.0, 5.4, Color("#fffce0"), sp["color"], 1.0, 0.72)
				_spawn_ground_zone(sp_end, 7.5, sp["color"], sp["secondary"], 0.0, maxf(5.0, float(sp.get("zone_duration", 5.5))), sp)
			_trigger_fusion_payloads(sp, sp_end, Vector3.FORWARD)
			if _player != null:
				_player.add_shake(0.24)
			(m["sigil"] as Node).queue_free()
			node.queue_free()
			_meteors.remove_at(i)


func _tick_vortexes(delta: float) -> void:
	for i in range(_vortexes.size() - 1, -1, -1):
		var v: Dictionary = _vortexes[i]
		v["age"] = float(v["age"]) + delta
		v["tick"] = float(v["tick"]) - delta
		var vel: Vector3 = v["vel"]
		var vpos: Vector3 = (v["pos"] as Vector3) + vel * delta
		vpos.x = clampf(vpos.x, -DungeonArena.PLAYABLE_LIMIT + 2.0, DungeonArena.PLAYABLE_LIMIT - 2.0)
		vpos.z = clampf(vpos.z, -DungeonArena.PLAYABLE_LIMIT + 2.0, DungeonArena.PLAYABLE_LIMIT - 2.0)
		v["pos"] = vpos
		var node: Node3D = v["node"]
		node.global_position = vpos
		var prog := clampf(float(v["age"]) / float(v["dur"]), 0.0, 1.0)
		(v["floor_mat"] as ShaderMaterial).set_shader_parameter("progress", prog)
		if v.has("rune") and is_instance_valid(v["rune"]):
			(v["rune"] as Node3D).rotation.y += delta * 2.8

		var sp: Dictionary = v["spell"]
		var pr := maxf(4.8, float(sp.get("pull_radius", 8.4)))
		for e in _enemies.get_alive():
			var to_c := vpos - e.global_position
			to_c.y = 0.0
			var d := to_c.length()
			if d > 0.35 and d <= pr:
				var str_val := (12.0 if (bool(sp.get("is_fusion", false)) or bool(v["is_supernova"])) else 8.8) * (1.0 - d / (pr + 2.0))
				e.global_position += to_c.normalized() * (str_val * delta)

		if float(v["tick"]) <= 0.0:
			v["tick"] = 0.42
			var one: EnemyUnit = null
			for e in _enemies.get_alive():
				if e.global_position.distance_to(vpos) <= float(sp.get("aoe_radius", 4.8)):
					e.apply_element_mark(String(sp.get("element", "shadow")), 2.2)
					e.apply_damage(maxf(8.0, float(sp.get("burn_dps", 14.0)) * 0.58), {
						"color": sp["color"],
						"stun_duration": 0.18,
						"slow_factor": float(sp.get("slow_factor", 0.45)),
						"slow_duration": 0.7,
					})
					one = e
			if int(sp.get("chain_count", 0)) > 0 and one != null:
				var cc := sp.duplicate(true)
				cc["damage"] = roundf(float(sp["damage"]) * 0.42)
				cc["chain_count"] = 3
				_perform_chains(one, cc, {one.enemy_id: true}, true)

		if float(v["age"]) >= float(v["dur"]):
			var gpos := Vector3(vpos.x, 0.0, vpos.z)
			if bool(v["is_supernova"]):
				_detonate_at(vpos, sp)
				_spawn_ring(vpos, sp["secondary"], 11.0, 0.55, true)
				_spawn_pillar(gpos, 15.0, 5.0, Color("#fffce0"), sp["color"], 1.0, 0.65)
				_spawn_ground_zone(gpos, 7.2, sp["secondary"], sp["color"], 0.0, 5.0, sp)
			else:
				_detonate_at(vpos, sp)
			if bool(sp.get("is_fusion", false)):
				_trigger_fusion_payloads(sp, gpos, vel.normalized() if vel.length_squared() > 0.01 else Vector3.FORWARD)
			node.queue_free()
			_vortexes.remove_at(i)


func _tick_seeds(delta: float) -> void:
	for i in range(_seeds.size() - 1, -1, -1):
		var sd: Dictionary = _seeds[i]
		sd["timer"] = float(sd["timer"]) - delta
		var enemy: EnemyUnit = sd["enemy"]
		var node: Node3D = sd["node"]
		var tether_mi: MeshInstance3D = sd["tether_mi"]
		var host_alive := is_instance_valid(enemy) and enemy.alive
		if host_alive:
			var cpos := enemy.global_position + Vector3(0.0, 1.45, 0.0)
			node.global_position = cpos
			if is_instance_valid(sd["ring"]):
				(sd["ring"] as Node3D).rotation.y += delta * 4.0
			var t_pts := PackedVector3Array()
			for other in _enemies.get_alive():
				if other.enemy_id == enemy.enemy_id:
					continue
				var d := other.global_position.distance_to(enemy.global_position)
				if d < 6.8 and d > 0.7:
					other.global_position += (enemy.global_position - other.global_position).normalized() * (3.6 * delta)
					t_pts.append(cpos)
					t_pts.append(other.global_position + Vector3(0.0, 1.1, 0.0))
			if t_pts.size() >= 2:
				var im := ImmediateMesh.new()
				im.surface_begin(Mesh.PRIMITIVE_LINES)
				for pt in t_pts:
					im.surface_add_vertex(pt)
				im.surface_end()
				tether_mi.mesh = im
				tether_mi.visible = true
			else:
				tether_mi.visible = false

		if float(sd["timer"]) <= 0.0 or not host_alive:
			var blast_pos := node.global_position
			var sp: Dictionary = sd["spell"]
			_detonate_at(blast_pos, sp)
			var hops := int(sd.get("hops_left", 0))
			if hops > 0:
				var exclude := {enemy.enemy_id: true} if is_instance_valid(enemy) else {}
				var next_tgt := _enemies.find_nearest(blast_pos, 9.5, exclude)
				if next_tgt != null:
					_spawn_lightning(blast_pos, next_tgt.global_position + Vector3(0.0, 1.2, 0.0), sp["color"], 0.25, 0.06, 0.02)
					_attach_seed_cage(next_tgt, sp, hops - 1)
			tether_mi.queue_free()
			node.queue_free()
			_seeds.remove_at(i)


func _tick_beams(delta: float) -> void:
	for i in range(_beams.size() - 1, -1, -1):
		var b: Dictionary = _beams[i]
		b["age"] = float(b["age"]) + delta
		b["tick"] = float(b["tick"]) - delta
		b["payload_tick"] = float(b["payload_tick"]) - delta
		var aim := _get_aim(String(b.get("side", "center")))
		var origin: Vector3 = aim["origin"]
		var dir: Vector3 = aim["dir"]
		var sp: Dictionary = b["spell"]
		var rng := float(sp.get("range", 34.0))
		var end_pt := origin + dir * rng
		var is_fus := bool(sp.get("is_fusion", false))

		var right_b := dir.cross(Vector3.UP)
		right_b = Vector3.RIGHT if right_b.length_squared() < 0.001 else right_b.normalized()
		var up_b := right_b.cross(dir).normalized()
		var phase := float(b["age"]) * 18.0
		var helix_rad := 0.50 if is_fus else 0.34

		var pts := PackedVector3Array()
		var ha_pts := PackedVector3Array()
		var hb_pts := PackedVector3Array()
		for k in range(16):
			var t := float(k) / 15.0
			var base_pt := origin.lerp(end_pt, t)
			var jitter := 0.07 if is_fus else 0.04
			pts.append(base_pt + Vector3(randf_range(-jitter, jitter), randf_range(-jitter, jitter), randf_range(-jitter, jitter)) * sin(t * PI))
			var ang := t * 14.0 - phase
			var rad_t := helix_rad * sin(t * PI)
			ha_pts.append(base_pt + (right_b * cos(ang) + up_b * sin(ang)) * rad_t)
			hb_pts.append(base_pt + (right_b * cos(ang + PI) + up_b * sin(ang + PI)) * rad_t)

		var outer_hw := 0.24 if is_fus else 0.14
		(b["outer_mi"] as MeshInstance3D).mesh = _build_ribbon_mesh(pts, outer_hw)
		(b["core_mi"] as MeshInstance3D).mesh = _build_ribbon_mesh(pts, outer_hw * 0.42)
		(b["helix_a"] as MeshInstance3D).mesh = _build_ribbon_mesh(ha_pts, 0.055 if is_fus else 0.036)
		(b["helix_b"] as MeshInstance3D).mesh = _build_ribbon_mesh(hb_pts, 0.055 if is_fus else 0.036)
		(b["end_orb"] as MeshInstance3D).global_position = end_pt

		if float(b["tick"]) <= 0.0:
			b["tick"] = 0.18
			for e in _enemies.get_alive():
				var ec := e.global_position + Vector3(0.0, 1.05, 0.0)
				var proj := (ec - origin).dot(dir)
				if proj < 0.0 or proj > rng:
					continue
				var closest := origin + dir * proj
				if closest.distance_to(ec) <= float(sp.get("aoe_radius", 1.7)) + e.radius:
					_apply_hit(e, sp, dir)
					_spawn_burst(closest, sp["secondary"], 5, 4.5, 0.2, 0.22)

		if is_fus and float(b["payload_tick"]) <= 0.0:
			b["payload_tick"] = 0.45
			_trigger_fusion_payloads(sp, _raycast_ground_point(rng), dir)

		if float(b["age"]) >= float(b["dur"]):
			(b["node"] as Node).queue_free()
			_beams.remove_at(i)


func _tick_tethers(delta: float) -> void:
	for i in range(_tethers.size() - 1, -1, -1):
		var t: Dictionary = _tethers[i]
		t["age"] = float(t["age"]) + delta
		var ea: EnemyUnit = t["a"]
		var eb: EnemyUnit = t["b"]
		var mi: MeshInstance3D = t["node"]
		var alive_both := is_instance_valid(ea) and ea.alive and is_instance_valid(eb) and eb.alive
		if alive_both:
			var pts := _build_jagged_pts(ea.global_position + Vector3(0.0, 1.15, 0.0), eb.global_position + Vector3(0.0, 1.15, 0.0), 8, 0.22)
			mi.mesh = _build_ribbon_mesh(pts, 0.045)
			(t["mat"] as StandardMaterial3D).albedo_color.a = maxf(0.2, 1.0 - float(t["age"]) / float(t["dur"]))
		if float(t["age"]) >= float(t["dur"]) or not alive_both:
			if alive_both:
				var dmg := float(t.get("snap_dmg", 16.0))
				ea.apply_damage(dmg, {"color": t["color"]})
				eb.apply_damage(dmg, {"color": t["color"]})
			mi.queue_free()
			_tethers.remove_at(i)


func _tick_pillars(delta: float) -> void:
	for i in range(_pillars.size() - 1, -1, -1):
		var pl: Dictionary = _pillars[i]
		pl["age"] = float(pl["age"]) + delta
		var prog := clampf(float(pl["age"]) / float(pl["dur"]), 0.0, 1.0)
		(pl["mat"] as ShaderMaterial).set_shader_parameter("progress", prog)
		if prog >= 1.0:
			(pl["node"] as Node).queue_free()
			_pillars.remove_at(i)


func _tick_air_scars(delta: float) -> void:
	for i in range(_air_scars.size() - 1, -1, -1):
		var sc: Dictionary = _air_scars[i]
		sc["age"] = float(sc["age"]) + delta
		var alpha_v := maxf(0.0, 1.0 - float(sc["age"]) / float(sc["dur"]))
		(sc["mat"] as StandardMaterial3D).albedo_color.a = alpha_v * 0.90
		if float(sc["age"]) >= float(sc["dur"]):
			(sc["node"] as Node).queue_free()
			_air_scars.remove_at(i)


func _tick_rings_bolts_bursts(delta: float) -> void:
	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["age"] = float(r["age"]) + delta
		var t := minf(1.0, float(r["age"]) / float(r["dur"]))
		var ease_v := 1.0 - pow(1.0 - t, 3.0)
		var mesh_inst: MeshInstance3D = r["node"]
		mesh_inst.scale = Vector3.ONE * (0.3 + ease_v * float(r["max_r"]))
		(r["mat"] as StandardMaterial3D).albedo_color.a = (1.0 - t) * 0.92
		if float(r["age"]) >= float(r["dur"]):
			mesh_inst.queue_free()
			_rings.remove_at(i)

	for i in range(_bolts.size() - 1, -1, -1):
		var l: Dictionary = _bolts[i]
		l["age"] = float(l["age"]) + delta
		var alpha_v := maxf(0.0, 1.0 - float(l["age"]) / float(l["dur"]))
		(l["mat"] as StandardMaterial3D).albedo_color.a = alpha_v * 0.94
		if l.has("core_mat"):
			(l["core_mat"] as StandardMaterial3D).albedo_color.a = alpha_v * 0.98
		if float(l["age"]) >= float(l["dur"]):
			(l["node"] as Node).queue_free()
			_bolts.remove_at(i)

	for i in range(_bursts.size() - 1, -1, -1):
		var bs: Dictionary = _bursts[i]
		bs["age"] = float(bs["age"]) + delta
		if float(bs["age"]) >= float(bs["dur"]):
			(bs["node"] as Node).queue_free()
			_bursts.remove_at(i)
