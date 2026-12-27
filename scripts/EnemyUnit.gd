class_name EnemyUnit
extends CharacterBody3D

signal died_unit(enemy: EnemyUnit)
signal damaged_unit(world_pos: Vector3, amount: int, is_crit: bool, color: Color)
signal ranged_attack(origin: Vector3, target_pos: Vector3, damage: float)

var enemy_id := 0
var enemy_type := "minion"
var score_value := 100
var max_hp := 65.0
var hp := 65.0
var move_speed := 3.1
var attack_damage := 10.0
var attack_range := 2.05
var radius := 0.72
var is_ranged := false

var alive := true
var knock_vel := Vector3.ZERO
var wall_slam_bonus := 0.0
var burn_dps := 0.0
var burn_timer := 0.0
var burn_tick := 0.0
var force_timer := 0.0
var shock_timer := 0.0
var void_timer := 0.0
var stun_timer := 0.0
var slow_factor := 0.0
var slow_timer := 0.0
var flash_timer := 0.0
var levitate_timer := 0.0
var levitate_target_y := 0.0
var levitate_center := Vector3.ZERO

const WINDUP_DUR := 0.32

var _model: Node3D
var _anim_player: AnimationPlayer
var _meshes: Array[MeshInstance3D] = []
var _materials: Array[ShaderMaterial] = []
var _spawn_timer := 0.0
var _death_timer := 0.0
var _attack_cd := 0.8
var _windup_timer := 0.0
var _attack_anim_timer := 0.0
var _run_clip := ""
var _attack_clip := ""
var _death_clip := ""
var _current_clip := ""


func setup(eid: int, etype: String, cfg: Dictionary, scene: PackedScene, wave_scale: float) -> void:
	enemy_id = eid
	enemy_type = etype
	score_value = int(cfg["score"])
	max_hp = roundf(float(cfg["hp"]) * wave_scale)
	hp = max_hp
	move_speed = float(cfg["speed"])
	attack_damage = float(cfg["damage"])
	attack_range = float(cfg["attack_range"])
	radius = float(cfg["radius"])
	is_ranged = bool(cfg.get("ranged", false))

	# Layer 4 = Enemy, Mask 1 | 4 = Arena + other Enemies (never rigid-shoves Player on layer 2)
	collision_layer = 4
	collision_mask = 1 | 4
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius * 0.85
	cap.height = 1.9
	col.shape = cap
	col.position = Vector3(0.0, 0.95, 0.0)
	add_child(col)

	_model = scene.instantiate() as Node3D
	_model.scale = Vector3.ONE * float(cfg.get("scale", 1.0))
	add_child(_model)

	_collect_visuals(_model)
	_anim_player = _find_anim_player(_model)
	if _anim_player != null:
		var spawn_clip := _pick_clip(["Spawn_Ground_Skeletons", "Spawn_Ground"])
		_run_clip = _pick_clip(cfg["run_clips"])
		_attack_clip = _pick_clip(cfg["attack_clips"])
		_death_clip = _pick_clip(["Death_C_Skeletons", "Death_A"])

		# Explicitly enable LOOP_LINEAR on locomotion animations
		for lname in ["Running_A", "Running_B", "Walking_A", "Walking_D_Skeletons", "Idle", "Idle_Combat"]:
			if _anim_player.has_animation(lname):
				var anim := _anim_player.get_animation(lname)
				if anim != null:
					anim.loop_mode = Animation.LOOP_LINEAR

		if spawn_clip != "":
			_play_clip(spawn_clip)
			_spawn_timer = 0.95
		elif _run_clip != "":
			_play_clip(_run_clip)


const SHADER_ENEMY := preload("res://shaders/astral_enemy.gdshader")
const ATLAS_SKELETON := preload("res://models/enemies/obsidian_skeleton_atlas.png")

const CLASS_ACCENTS := {
	"minion": Color("#38bdf8"),
	"rogue": Color("#a855f7"),
	"warrior": Color("#f59e0b"),
	"mage": Color("#e879f9"),
}

static var _shared_body_mats: Dictionary = {}
static var _shared_eye_mats: Dictionary = {}

var _fx_body_mat: ShaderMaterial = null
var _using_fx_mat := false
var _last_flash_val := -1.0
var _last_burn_val := -1.0


static func _get_shared_body_mat(etype: String) -> ShaderMaterial:
	if _shared_body_mats.has(etype):
		return _shared_body_mats[etype] as ShaderMaterial
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_ENEMY
	smat.set_shader_parameter("albedo_tex", ATLAS_SKELETON)
	smat.set_shader_parameter("accent_color", CLASS_ACCENTS.get(etype, Color("#38bdf8")))
	smat.set_shader_parameter("hit_flash", 0.0)
	smat.set_shader_parameter("burn_amount", 0.0)
	_shared_body_mats[etype] = smat
	return smat


static func _get_shared_eye_mat(etype: String) -> StandardMaterial3D:
	if _shared_eye_mats.has(etype):
		return _shared_eye_mats[etype] as StandardMaterial3D
	var accent: Color = CLASS_ACCENTS.get(etype, Color("#38bdf8"))
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.albedo_color = accent.lightened(0.55)
	emat.emission_enabled = true
	emat.emission = accent
	emat.emission_energy_multiplier = 2.6
	_shared_eye_mats[etype] = emat
	return emat


func _collect_visuals(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.extra_cull_margin = 1.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = null
		var body_mat := _get_shared_body_mat(enemy_type)
		var surf_cnt := mi.mesh.get_surface_count() if mi.mesh != null else 1
		mi.set_surface_override_material(0, body_mat)
		if surf_cnt > 1:
			mi.set_surface_override_material(1, _get_shared_eye_mat(enemy_type))
		_meshes.append(mi)
		_materials.append(body_mat)
	for child in node.get_children():
		_collect_visuals(child)


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var res := _find_anim_player(child)
		if res != null:
			return res
	return null


func _pick_clip(preferred: Array) -> String:
	if _anim_player == null:
		return ""
	for n in preferred:
		var s := String(n)
		if _anim_player.has_animation(s):
			return s
	var all := _anim_player.get_animation_list()
	return all[0] if all.size() > 0 else ""


func _play_clip(clip_name: String, blend: float = 0.16) -> void:
	if _anim_player == null or clip_name == "" or _current_clip == clip_name:
		return
	if _anim_player.has_animation(clip_name):
		_anim_player.play(clip_name, blend)
		_current_clip = clip_name


func apply_element_mark(elem: String, dur: float) -> void:
	if not alive or dur <= 0.0:
		return
	match elem:
		"force":
			force_timer = maxf(force_timer, dur)
		"flame":
			burn_timer = maxf(burn_timer, dur)
		"shock":
			shock_timer = maxf(shock_timer, dur)
		"shadow":
			void_timer = maxf(void_timer, dur)


func consume_reaction(incoming_elem: String) -> String:
	if not alive:
		return ""
	match incoming_elem:
		"shock":
			if burn_timer > 0.0:
				burn_timer = 0.0
				return "overload"
			if force_timer > 0.0:
				force_timer = 0.0
				return "arc_launch"
		"flame":
			if shock_timer > 0.0:
				shock_timer = 0.0
				return "overload"
			if void_timer > 0.0:
				void_timer = 0.0
				return "eclipse"
		"force":
			if void_timer > 0.0:
				void_timer = 0.0
				return "shatter"
			if shock_timer > 0.0:
				shock_timer = 0.0
				return "arc_launch"
		"shadow":
			if force_timer > 0.0:
				force_timer = 0.0
				return "shatter"
			if burn_timer > 0.0:
				burn_timer = 0.0
				return "eclipse"
	return ""


func apply_levitate(dur: float, target_y: float, center: Vector3) -> void:
	if not alive or dur <= 0.0:
		return
	levitate_timer = maxf(levitate_timer, dur)
	levitate_target_y = target_y
	levitate_center = center
	_windup_timer = 0.0
	stun_timer = maxf(stun_timer, dur)


func slam_down(down_vel: float = -22.0) -> void:
	levitate_timer = 0.0
	velocity.y = down_vel


func interrupt_windup() -> void:
	_windup_timer = 0.0


func is_winding_up() -> bool:
	return _windup_timer > 0.0


func get_active_marks() -> Array[String]:
	var marks: Array[String] = []
	if force_timer > 0.0:
		marks.append("force")
	if burn_timer > 0.0:
		marks.append("flame")
	if shock_timer > 0.0:
		marks.append("shock")
	if void_timer > 0.0:
		marks.append("shadow")
	return marks


func apply_damage(amount: float, opts: Dictionary = {}) -> void:
	if not alive or amount <= 0.0:
		return
	var final_dmg := maxf(1.0, roundf(amount))
	hp -= final_dmg
	flash_timer = 0.12

	var kb_strength := float(opts.get("knockback_strength", 0.0))
	if opts.has("knockback_dir") and kb_strength != 0.0:
		var kb_dir: Vector3 = opts["knockback_dir"]
		knock_vel.x += kb_dir.x * kb_strength
		knock_vel.z += kb_dir.z * kb_strength
		wall_slam_bonus = maxf(wall_slam_bonus, float(opts.get("wall_slam_bonus", 0.0)))

	if bool(opts.get("pop_up", false)) and (is_on_floor() or velocity.y < 1.5):
		velocity.y = 3.2

	var b_dps := float(opts.get("burn_dps", 0.0))
	var b_dur := float(opts.get("burn_duration", 0.0))
	if b_dps > 0.0 and b_dur > 0.0:
		burn_dps = maxf(burn_dps, b_dps)
		burn_timer = maxf(burn_timer, b_dur)

	var st := float(opts.get("stun_duration", 0.0))
	if st > 0.0:
		stun_timer = maxf(stun_timer, st)

	var sf := float(opts.get("slow_factor", 0.0))
	var sd := float(opts.get("slow_duration", 0.0))
	if sf > 0.0 and sd > 0.0:
		slow_factor = maxf(slow_factor, sf)
		slow_timer = maxf(slow_timer, sd)

	var col: Color = opts.get("color", Color("#f4efe6"))
	var is_crit := bool(opts.get("is_crit", false))
	damaged_unit.emit(global_position + Vector3(0.0, 2.0, 0.0), int(final_dmg), is_crit, col)

	if hp <= 0.0:
		_die()


func _die() -> void:
	if not alive:
		return
	alive = false
	_death_timer = 1.6
	collision_layer = 0
	collision_mask = 0
	_play_clip(_death_clip, 0.1)
	died_unit.emit(self)


func tick_ai(delta: float, player: PlayerController) -> bool:
	# Returns false when ready to queue_free()
	if not alive:
		_death_timer -= delta
		if _death_timer <= 0.45:
			global_position.y -= delta * 1.4
		return _death_timer > 0.0

	# Shader hit flash / windup telegraph / burn magma overlay (cached to avoid redundant uniform uploads)
	var target_flash := 0.0
	var target_burn := 0.0
	if flash_timer > 0.0:
		flash_timer -= delta
		target_flash = 1.0
	elif _windup_timer > 0.0:
		target_flash = 0.55
	elif burn_timer > 0.0:
		target_burn = 0.85

	if target_flash != _last_flash_val or target_burn != _last_burn_val:
		_last_flash_val = target_flash
		_last_burn_val = target_burn
		var needs_fx := (target_flash > 0.0 or target_burn > 0.0)
		var shared_mat := _get_shared_body_mat(enemy_type)
		if needs_fx:
			if _fx_body_mat == null:
				_fx_body_mat = shared_mat.duplicate() as ShaderMaterial
			_fx_body_mat.set_shader_parameter("hit_flash", target_flash)
			_fx_body_mat.set_shader_parameter("burn_amount", target_burn)
			if not _using_fx_mat:
				for mi in _meshes:
					mi.set_surface_override_material(0, _fx_body_mat)
				_using_fx_mat = true
		elif _using_fx_mat:
			for mi in _meshes:
				mi.set_surface_override_material(0, shared_mat)
			_using_fx_mat = false

	force_timer = maxf(0.0, force_timer - delta)
	shock_timer = maxf(0.0, shock_timer - delta)
	void_timer = maxf(0.0, void_timer - delta)

	if burn_timer > 0.0:
		burn_timer -= delta
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 0.5
			apply_damage(maxf(2.0, burn_dps * 0.5), {"color": Color("#f97316")})
			if not alive:
				return true

	if slow_timer > 0.0:
		slow_timer -= delta
		if slow_timer <= 0.0:
			slow_factor = 0.0

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)

	if _spawn_timer > 0.0:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0 and _run_clip != "":
			_play_clip(_run_clip)
		return true

	# Face player (+Z forward on KayKit Skeleton GLBs)
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	if dist > 0.02 and _model != null:
		_model.rotation.y = atan2(to_p.x, to_p.z)

	var move_vec := Vector3.ZERO
	if stun_timer > 0.0:
		stun_timer -= delta
		_windup_timer = 0.0
	elif _windup_timer > 0.0:
		_windup_timer -= delta
		if _windup_timer <= 0.0:
			_attack_cd = 2.4 if is_ranged else 1.35
			if is_ranged:
				ranged_attack.emit(global_position + Vector3(0.0, 1.45, 0.0), player.get_eye_position() - Vector3(0.0, 0.2, 0.0), attack_damage)
			elif dist <= attack_range + 1.15:
				player.take_damage(attack_damage)
	elif dist > attack_range:
		var dir := to_p.normalized()
		move_vec = dir * (move_speed * (1.0 - slow_factor))
		if _attack_anim_timer <= 0.0 and _run_clip != "":
			_play_clip(_run_clip)
	elif _attack_cd <= 0.0:
		_windup_timer = WINDUP_DUR
		_attack_anim_timer = 0.65
		if _attack_clip != "":
			_play_clip(_attack_clip, 0.1)

	if levitate_timer > 0.0:
		levitate_timer = maxf(0.0, levitate_timer - delta)
		var to_wc := levitate_center - global_position
		to_wc.y = 0.0
		if to_wc.length() > 0.25:
			var pull_step := minf(to_wc.length(), 6.0 * delta)
			global_position += to_wc.normalized() * pull_step
		global_position.y = lerpf(global_position.y, levitate_target_y, 1.0 - exp(-9.0 * delta))
		velocity = Vector3.ZERO
		knock_vel *= exp(-12.0 * delta)
		global_position.x = clampf(global_position.x, -DungeonArena.PLAYABLE_LIMIT, DungeonArena.PLAYABLE_LIMIT)
		global_position.z = clampf(global_position.z, -DungeonArena.PLAYABLE_LIMIT, DungeonArena.PLAYABLE_LIMIT)
		return true

	var prev_kb := knock_vel.length()
	velocity.x = move_vec.x + knock_vel.x
	velocity.z = move_vec.z + knock_vel.z
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif velocity.y <= 0.0:
		velocity.y = -0.1

	move_and_slide()

	if is_on_wall() and prev_kb > 8.5 and wall_slam_bonus > 0.0:
		var bonus := wall_slam_bonus
		wall_slam_bonus = 0.0
		apply_damage(bonus, {"is_crit": true, "color": Color("#38bdf8")})

	knock_vel *= exp(-8.5 * delta)
	global_position.x = clampf(global_position.x, -DungeonArena.PLAYABLE_LIMIT, DungeonArena.PLAYABLE_LIMIT)
	global_position.z = clampf(global_position.z, -DungeonArena.PLAYABLE_LIMIT, DungeonArena.PLAYABLE_LIMIT)
	return true
