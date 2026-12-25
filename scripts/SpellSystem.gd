class_name SpellSystem
extends Node3D

signal state_changed(state: Dictionary)
signal banner_requested(tier: String, title: String, desc: String, color: Color)
signal hit_confirmed(is_crit: bool)

var active_seal := 0
var pending_left_seal: Variant = null
var pending_right_seal: Variant = null
var left_spell: Variant = null
var right_spell: Variant = null
var _next_replace_slot := "left"

var discovered_base: Dictionary = {}
var discovered_fusions: Dictionary = {}

var _player: PlayerController
var _enemies: EnemyManager
var _hands: HandsViewModel
var _sound: SoundEngine
var _stats_ref: Dictionary = {}

var _glow_tex: GradientTexture2D
var _ring_tex: GradientTexture2D

var _projectiles: Array[Dictionary] = []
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

	for arr in [_projectiles, _vortexes, _beams, _bolts, _rings, _bursts, _seeds]:
		for item in arr:
			if item.has("node") and is_instance_valid(item["node"]):
				(item["node"] as Node).queue_free()
		arr.clear()

	if _hands != null:
		_hands.set_pending_seals(null, null)
		_hands.set_held_spells(null, null)
		_hands.set_selected_seal(1)
	_emit_state()


func select_seal(seal_id: int) -> void:
	var next := posmod(seal_id, 4)
	if next == active_seal:
		return
	active_seal = next
	if _hands != null:
		_hands.set_selected_seal(active_seal)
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
	else:
		if _hands != null:
			_hands.set_pending_seals(pending_left_seal, pending_right_seal)
			_hands.set_held_spells(left_spell, right_spell)
			_hands.trigger_hand_sign(side, active_seal)
	_emit_state()


func cast_single(side: String) -> bool:
	var spell: Variant = left_spell if side == "left" else right_spell
	if spell == null:
		return false
	if side == "left":
		left_spell = null
	else:
		right_spell = null

	if _hands != null:
		_hands.set_held_spells(left_spell, right_spell)
		_hands.trigger_single_cast(side)
	if _sound != null:
		_sound.play("cast_single")
	_execute_spell(spell, false, side)
	_emit_state()
	return true


func cast_fusion() -> bool:
	if left_spell == null or right_spell == null:
		return false
	var fusion := SpellDefinitions.compose_fusion_spell(left_spell, right_spell)
	left_spell = null
	right_spell = null
	discovered_fusions[fusion["id"]] = fusion

	if _hands != null:
		_hands.set_held_spells(null, null)
		_hands.trigger_fusion_cast(fusion["color"])
	if _sound != null:
		_sound.play("cast_fusion")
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
	var right := look_dir.cross(Vector3.UP).normalized()
	var off := -0.28 if side == "left" else (0.28 if side == "right" else 0.0)
	var origin := eye + look_dir * 0.78 + right * off + Vector3(0.0, -0.20, 0.0)

	var target_pt := eye + look_dir * 45.0
	var world := get_world_3d()
	if world != null and world.direct_space_state != null:
		var query := PhysicsRayQueryParameters3D.create(eye, eye + look_dir * 65.0, 1 | 4)
		var hit: Dictionary = world.direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hp: Vector3 = hit["position"]
			if eye.distance_to(hp) >= 3.5:
				target_pt = hp

	var aim_dir := (target_pt - origin).normalized()
	return {"origin": origin, "dir": aim_dir}


func _execute_spell(spell: Dictionary, is_fusion: bool, side: String) -> void:
	var dmg_mult := (float(_stats_ref.get("fusion_damage_mult", 1.0)) if is_fusion else 1.0) * float(_stats_ref.get("base_damage_mult", 1.0))
	var eff := spell.duplicate(true)
	eff["damage"] = roundf(float(spell["damage"]) * dmg_mult)
	eff["aoe_radius"] = float(spell.get("aoe_radius", 0.0)) * float(_stats_ref.get("aoe_mult", 1.0))
	eff["pull_radius"] = float(spell.get("pull_radius", 0.0)) * float(_stats_ref.get("pull_mult", 1.0))
	eff["burn_dps"] = float(spell.get("burn_dps", 0.0)) * float(_stats_ref.get("burn_mult", 1.0))
	eff["knockback"] = float(spell.get("knockback", 0.0)) * float(_stats_ref.get("knockback_mult", 1.0))
	var base_ch := int(spell.get("chain_count", 0))
	eff["chain_count"] = base_ch + int(_stats_ref.get("extra_chains", 0)) if base_ch > 0 else 0
	eff["is_fusion"] = is_fusion

	if _player != null:
		_player.add_shake(0.14 if is_fusion else 0.05)

	var aim := _get_aim(side)
	var origin: Vector3 = aim["origin"]
	var dir: Vector3 = aim["dir"]

	match String(eff["delivery"]):
		"wave":
			_cast_wave(origin, dir, eff)
		"chain":
			_cast_chain(origin, dir, eff)
		"beam":
			_start_beam(eff)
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


func _make_sprite(color: Color, pixel_size: float, alpha: float = 0.95) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = _glow_tex
	s.pixel_size = pixel_size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = _glow_tex
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	s.material_override = mat
	return s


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
			seg_dir = (pts[1] - pts[0])
		elif i == pts.size() - 1:
			seg_dir = (pts[i] - pts[i - 1])
		else:
			seg_dir = (pts[i + 1] - pts[i - 1])
		if seg_dir.length_squared() < 0.0001:
			seg_dir = Vector3.FORWARD
		else:
			seg_dir = seg_dir.normalized()
		var cam_dir := (eye - pt)
		if cam_dir.length_squared() < 0.0001:
			cam_dir = Vector3.UP
		else:
			cam_dir = cam_dir.normalized()
		var side := seg_dir.cross(cam_dir)
		if side.length_squared() < 0.0001:
			side = Vector3.RIGHT
		else:
			side = side.normalized()
		side *= half_width
		im.surface_add_vertex(pt - side)
		im.surface_add_vertex(pt + side)
	im.surface_end()
	return im


func _spawn_lightning(a: Vector3, b: Vector3, color: Color, dur: float = 0.26) -> void:
	var pts := PackedVector3Array()
	var segs := 10
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var pt := a.lerp(b, t)
		if i > 0 and i < segs:
			pt += Vector3(randf_range(-0.24, 0.24), randf_range(-0.24, 0.24), randf_range(-0.24, 0.24))
		pts.append(pt)

	var root := Node3D.new()
	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	outer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	outer_mat.albedo_color = Color(color.r, color.g, color.b, 0.92)
	var outer_mi := MeshInstance3D.new()
	outer_mi.mesh = _build_ribbon_mesh(pts, 0.14)
	outer_mi.material_override = outer_mat
	root.add_child(outer_mi)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.98)
	var core_mi := MeshInstance3D.new()
	core_mi.mesh = _build_ribbon_mesh(pts, 0.055)
	core_mi.material_override = core_mat
	root.add_child(core_mi)

	add_child(root)
	_bolts.append({"node": root, "mat": outer_mat, "core_mat": core_mat, "age": 0.0, "dur": dur})


func _cast_wave(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	flat_dir = flat_dir.normalized()
	var center := origin + flat_dir * 2.5
	center.y = maxf(1.0, center.y)
	_spawn_ring(center, spell["color"], 8.0 if bool(spell["is_fusion"]) else 5.2, 0.36, false)
	_spawn_burst(center, spell["color"], 40 if bool(spell["is_fusion"]) else 24, 11.0, 0.42, 0.38)

	var hits: Array[EnemyUnit] = []
	var visited := {}
	var r := float(spell.get("range", 12.0))
	for e in _enemies.get_alive():
		var to_e := e.global_position - origin
		to_e.y = 0.0
		var d := to_e.length()
		if d > r:
			continue
		var en := to_e.normalized()
		var ang := acos(clampf(flat_dir.dot(en), -1.0, 1.0))
		if ang <= float(spell.get("cone_angle", 0.78)) or d < 2.6:
			hits.append(e)
			visited[e.enemy_id] = true
			_apply_hit(e, spell, en)

	if int(spell["chain_count"]) > 0 and hits.size() > 0:
		_perform_chains(hits[0], spell, visited)


func _cast_chain(origin: Vector3, dir: Vector3, spell: Dictionary) -> void:
	var first := _find_aimed(origin, dir, float(spell.get("range", 28.0)), 2.8)
	if first == null:
		var miss := origin + dir * 18.0
		_spawn_lightning(origin, miss, spell["color"], 0.24)
		_spawn_burst(miss, spell["color"], 12, 4.0, 0.25, 0.26)
		return
	var visited := {first.enemy_id: true}
	var pt := first.global_position + Vector3(0.0, 1.15, 0.0)
	_spawn_lightning(origin, pt, spell["color"], 0.30)
	_spawn_burst(pt, spell["secondary"], 14, 6.0, 0.3, 0.28)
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
		_spawn_burst(b, spell["color"], 10, 4.5, 0.24, 0.24)
		var copy := spell.duplicate(true)
		copy["damage"] = roundf(float(spell["damage"]) * 0.88)
		_apply_hit(nxt, copy, (b - a).normalized())
		cur = nxt
		rem -= 1


func _start_beam(spell: Dictionary) -> void:
	var root := Node3D.new()
	var outer_mi := MeshInstance3D.new()
	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	outer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	outer_mat.albedo_color = Color((spell["color"] as Color).r, (spell["color"] as Color).g, (spell["color"] as Color).b, 0.78)
	outer_mi.material_override = outer_mat
	root.add_child(outer_mi)

	var core_mi := MeshInstance3D.new()
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.96)
	core_mi.material_override = core_mat
	root.add_child(core_mi)

	var end_glow := _make_sprite(spell["secondary"], 0.024 if bool(spell["is_fusion"]) else 0.015, 0.95)
	root.add_child(end_glow)
	add_child(root)
	_beams.append({
		"node": root,
		"outer_mi": outer_mi,
		"core_mi": core_mi,
		"end_glow": end_glow,
		"spell": spell,
		"age": 0.0,
		"dur": 1.15 if bool(spell["is_fusion"]) else 0.9,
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
	var sm := 1.6 if is_fus else 1.0
	root.add_child(_make_sprite(spell["secondary"], 0.018 * sm, 0.36))
	root.add_child(_make_sprite(spell["color"], 0.013 * sm, 0.78))
	root.add_child(_make_sprite(Color.WHITE, 0.006 * sm, 0.98))
	if is_fus:
		var l := OmniLight3D.new()
		l.light_color = spell["color"]
		l.light_energy = 3.2
		l.omni_range = 8.5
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
	var pos := Vector3(center.x, 1.2, center.z)
	var is_fus := bool(spell.get("is_fusion", false))
	root.add_child(_make_sprite(spell["secondary"], 0.036 if is_fus else 0.025, 0.42))
	root.add_child(_make_sprite(spell["color"], 0.028 if is_fus else 0.019, 0.75))
	var l := OmniLight3D.new()
	l.light_color = spell["color"]
	l.light_energy = 4.6 if is_fus else 2.6
	l.omni_range = 14.0
	root.add_child(l)

	var p := CPUParticles3D.new()
	p.amount = 65 if is_fus else 42
	p.lifetime = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 2.8 if is_fus else 1.9
	p.emission_ring_inner_radius = 0.7
	p.emission_ring_height = 0.9
	p.gravity = Vector3.ZERO
	p.radial_accel_min = -4.0
	p.radial_accel_max = -2.2
	p.orbit_velocity_min = 0.8
	p.orbit_velocity_max = 1.5
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _glow_tex
	mat.albedo_color = spell["secondary"]
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(0.36 if is_fus else 0.25, 0.36 if is_fus else 0.25)
	q.material = mat
	p.mesh = q
	root.add_child(p)
	add_child(root)
	root.global_position = pos

	_vortexes.append({
		"node": root,
		"pos": pos,
		"spell": spell,
		"age": 0.0,
		"dur": maxf(1.2, float(spell.get("pull_duration", 2.8))),
		"tick": 0.0,
		"detonate": String(spell["delivery"]) == "supernova" or is_fus,
	})


func _detonate_at(pos: Vector3, spell: Dictionary) -> void:
	var r := maxf(2.4, float(spell.get("aoe_radius", 4.0)))
	var is_fus := bool(spell.get("is_fusion", false))
	_spawn_ring(pos, spell["color"], r, 0.56 if is_fus else 0.42, true)
	if is_fus:
		_spawn_ring(pos, spell["secondary"], r * 0.72, 0.35, false)
	_spawn_burst(pos, spell["color"], 50 if is_fus else 28, 12.0 if is_fus else 8.5, 0.65 if is_fus else 0.45, 0.46 if is_fus else 0.30)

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


func _apply_hit(enemy: EnemyUnit, spell: Dictionary, push_dir: Vector3) -> void:
	var is_crit := bool(spell.get("is_fusion", false))
	enemy.apply_damage(float(spell["damage"]), {
		"is_crit": is_crit,
		"color": spell["color"],
		"knockback_dir": push_dir,
		"knockback_strength": float(spell.get("knockback", 0.0)),
		"burn_dps": float(spell.get("burn_dps", 0.0)),
		"burn_duration": float(spell.get("burn_duration", 0.0)),
		"stun_duration": float(spell.get("stun_duration", 0.0)),
		"slow_factor": float(spell.get("slow_factor", 0.0)),
		"slow_duration": 2.5 if float(spell.get("slow_factor", 0.0)) > 0.0 else 0.0,
		"wall_slam_bonus": float(_stats_ref.get("wall_slam_bonus", 20.0)),
	})
	hit_confirmed.emit(is_crit)
	if _sound != null:
		_sound.play("crit_hit" if is_crit else "hit")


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
			if node.global_position.distance_to(ec) <= e.radius + (1.15 if bool(sp.get("is_fusion", false)) else 0.8):
				hit = e
				break

		if hit != null:
			p["hit_ids"][hit.enemy_id] = true
			if String(sp["delivery"]) == "seed":
				var s_spr := _make_sprite(sp["color"], 0.015, 0.96)
				add_child(s_spr)
				s_spr.global_position = hit.global_position + Vector3(0.0, 1.5, 0.0)
				_seeds.append({"node": s_spr, "enemy": hit, "spell": sp, "timer": 1.3})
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

	# 2. Vortexes
	for i in range(_vortexes.size() - 1, -1, -1):
		var v: Dictionary = _vortexes[i]
		v["age"] = float(v["age"]) + delta
		v["tick"] = float(v["tick"]) - delta
		var vpos: Vector3 = v["pos"]
		var sp: Dictionary = v["spell"]
		var pr := maxf(4.0, float(sp.get("pull_radius", 7.5)))
		for e in _enemies.get_alive():
			var to_c := vpos - e.global_position
			to_c.y = 0.0
			var d := to_c.length()
			if d > 0.35 and d <= pr:
				var str_val := (11.0 if bool(sp.get("is_fusion", false)) else 7.5) * (1.0 - d / (pr + 2.0))
				e.global_position += to_c.normalized() * (str_val * delta)

		if float(v["tick"]) <= 0.0:
			v["tick"] = 0.45
			var one: EnemyUnit = null
			for e in _enemies.get_alive():
				if e.global_position.distance_to(vpos) <= float(sp.get("aoe_radius", 4.8)):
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
				_spawn_burst(vpos, sp["color"], 22, 6.0, 0.35, 0.3)
			(v["node"] as Node).queue_free()
			_vortexes.remove_at(i)

	# 3. Cursed Seeds
	for i in range(_seeds.size() - 1, -1, -1):
		var sd: Dictionary = _seeds[i]
		sd["timer"] = float(sd["timer"]) - delta
		var enemy: EnemyUnit = sd["enemy"]
		var node: Sprite3D = sd["node"]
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

	# 4. Sweeping Plasma Beams (thick camera-facing dual ribbons)
	for i in range(_beams.size() - 1, -1, -1):
		var b: Dictionary = _beams[i]
		b["age"] = float(b["age"]) + delta
		b["tick"] = float(b["tick"]) - delta
		var aim := _get_aim("center")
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
		var outer_hw := 0.34 if is_fus else 0.20
		outer_mi.mesh = _build_ribbon_mesh(pts, outer_hw)
		core_mi.mesh = _build_ribbon_mesh(pts, outer_hw * 0.42)
		(b["end_glow"] as Sprite3D).global_position = end_pt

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

	# 5. Shockwave rings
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

	# 6. Lightning bolts
	for i in range(_bolts.size() - 1, -1, -1):
		var l: Dictionary = _bolts[i]
		l["age"] = float(l["age"]) + delta
		var alpha_v := maxf(0.0, 1.0 - float(l["age"]) / float(l["dur"]))
		var mat: StandardMaterial3D = l["mat"]
		mat.albedo_color.a = alpha_v * 0.92
		if l.has("core_mat"):
			var cmat: StandardMaterial3D = l["core_mat"]
			cmat.albedo_color.a = alpha_v * 0.98
		if float(l["age"]) >= float(l["dur"]):
			(l["node"] as Node).queue_free()
			_bolts.remove_at(i)

	# 7. Particle bursts
	for i in range(_bursts.size() - 1, -1, -1):
		var bs: Dictionary = _bursts[i]
		bs["age"] = float(bs["age"]) + delta
		if float(bs["age"]) >= float(bs["dur"]):
			(bs["node"] as Node).queue_free()
			_bursts.remove_at(i)
