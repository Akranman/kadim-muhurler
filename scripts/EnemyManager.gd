class_name EnemyManager
extends Node3D

signal enemy_killed(score_value: int)
signal enemy_killed_at(world_pos: Vector3, score_value: int, color: Color)
signal enemy_damaged(world_pos: Vector3, amount: int, is_crit: bool, color: Color)

const SKELETON_SCENES := {
	"minion": preload("res://models/enemies/Skeleton_Minion.glb"),
	"rogue": preload("res://models/enemies/Skeleton_Rogue.glb"),
	"warrior": preload("res://models/enemies/Skeleton_Warrior.glb"),
	"mage": preload("res://models/enemies/Skeleton_Mage.glb"),
}

const ARCHETYPES := {
	"minion": {
		"hp": 65.0,
		"speed": 3.1,
		"damage": 10.0,
		"radius": 0.72,
		"attack_range": 2.1,
		"score": 100,
		"scale": 1.0,
		"run_clips": ["Running_A", "Walking_D_Skeletons"],
		"attack_clips": ["Unarmed_Melee_Attack_Punch_A", "1H_Melee_Attack_Chop"],
	},
	"rogue": {
		"hp": 52.0,
		"speed": 4.4,
		"damage": 12.0,
		"radius": 0.65,
		"attack_range": 2.0,
		"score": 140,
		"scale": 0.96,
		"run_clips": ["Running_B", "Running_A"],
		"attack_clips": ["1H_Melee_Attack_Slice_Horizontal", "Dualwield_Melee_Attack_Slice"],
	},
	"warrior": {
		"hp": 135.0,
		"speed": 2.65,
		"damage": 18.0,
		"radius": 0.88,
		"attack_range": 2.35,
		"score": 210,
		"scale": 1.15,
		"run_clips": ["Walking_A", "Running_A"],
		"attack_clips": ["2H_Melee_Attack_Chop", "1H_Melee_Attack_Chop"],
	},
	"mage": {
		"hp": 78.0,
		"speed": 2.4,
		"damage": 13.0,
		"radius": 0.72,
		"attack_range": 14.5,
		"ranged": true,
		"score": 220,
		"scale": 1.02,
		"run_clips": ["Walking_A", "Walking_D_Skeletons"],
		"attack_clips": ["Spellcast_Shoot", "Spellcasting"],
	},
}

var enemies: Array[EnemyUnit] = []
var _bolts: Array[Dictionary] = []
var _next_id := 1
var _bolt_tex: GradientTexture2D


func _ready() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.45, Color(0.2, 0.85, 0.6, 0.85))
	grad.set_color(grad.get_point_count() - 1, Color(0.2, 0.85, 0.6, 0.0))
	_bolt_tex = GradientTexture2D.new()
	_bolt_tex.fill = GradientTexture2D.FILL_RADIAL
	_bolt_tex.fill_from = Vector2(0.5, 0.5)
	_bolt_tex.fill_to = Vector2(1.0, 0.5)
	_bolt_tex.gradient = grad
	_bolt_tex.width = 64
	_bolt_tex.height = 64


func reset_all() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for b in _bolts:
		if is_instance_valid(b["sprite"]):
			(b["sprite"] as Node).queue_free()
	_bolts.clear()


func spawn_enemy(etype: String, pos: Vector3, wave_scale: float = 1.0) -> EnemyUnit:
	var cfg: Dictionary = ARCHETYPES.get(etype, ARCHETYPES["minion"])
	var scene: PackedScene = SKELETON_SCENES.get(etype, SKELETON_SCENES["minion"])
	var unit := EnemyUnit.new()
	add_child(unit)
	unit.global_position = pos
	unit.setup(_next_id, etype, cfg, scene, wave_scale)
	_next_id += 1
	unit.died_unit.connect(_on_unit_died)
	unit.damaged_unit.connect(func(wpos, amt, crit, col): enemy_damaged.emit(wpos, amt, crit, col))
	unit.ranged_attack.connect(_spawn_mage_bolt)
	enemies.append(unit)
	return unit


func _on_unit_died(unit: EnemyUnit) -> void:
	enemy_killed.emit(unit.score_value)
	var col: Color = EnemyUnit.CLASS_ACCENTS.get(unit.enemy_type, Color("#38bdf8"))
	enemy_killed_at.emit(unit.global_position, unit.score_value, col)


func _spawn_mage_bolt(origin: Vector3, target_pos: Vector3, dmg: float) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = _bolt_tex
	sprite.pixel_size = 0.013
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = _bolt_tex
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sprite.material_override = mat
	add_child(sprite)
	sprite.global_position = origin
	var dir := (target_pos - origin).normalized()
	_bolts.append({"sprite": sprite, "vel": dir * 11.5, "dmg": dmg, "age": 0.0})


func get_alive() -> Array[EnemyUnit]:
	var res: Array[EnemyUnit] = []
	for e in enemies:
		if is_instance_valid(e) and e.alive:
			res.append(e)
	return res


func get_alive_count() -> int:
	var c := 0
	for e in enemies:
		if is_instance_valid(e) and e.alive:
			c += 1
	return c


func find_nearest(origin: Vector3, max_dist: float, exclude_ids: Dictionary = {}) -> EnemyUnit:
	var best: EnemyUnit = null
	var best_d := max_dist
	for e in enemies:
		if not is_instance_valid(e) or not e.alive or exclude_ids.has(e.enemy_id):
			continue
		var d := e.global_position.distance_to(origin)
		if d < best_d:
			best_d = d
			best = e
	return best


func tick_enemies(delta: float, player: PlayerController) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		if not is_instance_valid(e):
			enemies.remove_at(i)
			continue
		var keep := e.tick_ai(delta, player)
		if not keep:
			e.queue_free()
			enemies.remove_at(i)

	var p_pos := player.get_eye_position()
	for i in range(_bolts.size() - 1, -1, -1):
		var b: Dictionary = _bolts[i]
		var sp: Sprite3D = b["sprite"]
		b["age"] = float(b["age"]) + delta
		sp.global_position += (b["vel"] as Vector3) * delta
		var hit_p := sp.global_position.distance_to(p_pos) < 0.95
		var out := float(b["age"]) > 5.0 or absf(sp.global_position.x) > DungeonArena.ARENA_HALF_SIZE or absf(sp.global_position.z) > DungeonArena.ARENA_HALF_SIZE or sp.global_position.y < 0.1
		if hit_p:
			player.take_damage(float(b["dmg"]))
			sp.queue_free()
			_bolts.remove_at(i)
		elif out:
			sp.queue_free()
			_bolts.remove_at(i)
