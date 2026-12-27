extends Node3D

var arena: DungeonArena
var player: PlayerController
var menu_camera: Camera3D
var sound: SoundEngine
var enemies: EnemyManager
var spells: SpellSystem
var hands: HandsViewModel
var hud: HudController
var _vm_container: SubViewportContainer
var _vm_vp: SubViewport

const QUALITY_ORDER := ["low", "medium", "high", "ultra"]
var _quality_idx := 1 # Default: medium ("Dengeli")

var state := "menu" # menu | playing | paused | upgrade | grimoire | gameover
var score := 0
var kills := 0
var wave := 1
var wave_queue: Array[String] = []
var wave_spawn_timer := 0.0
var wave_breather := 0.0
var wave_clear_wait := 0.0
var menu_angle := 0.0
var _hitstop_timer := 0.0
var stats: Dictionary = {}


func _ready() -> void:
	stats = _default_stats()

	sound = SoundEngine.new()
	sound.name = "SoundEngine"
	add_child(sound)

	arena = DungeonArena.new()
	arena.name = "DungeonArena"
	add_child(arena)

	player = PlayerController.new()
	player.name = "PlayerController"
	add_child(player)
	player.configure_stats(stats)

	menu_camera = Camera3D.new()
	menu_camera.name = "MenuCamera"
	menu_camera.fov = 56.0
	menu_camera.near = 0.1
	menu_camera.far = 240.0
	menu_camera.position = Vector3(0.0, 9.5, 26.0)
	menu_camera.current = true
	add_child(menu_camera)
	menu_camera.look_at(Vector3(0.0, 3.0, -4.0), Vector3.UP)
	player.camera.current = false

	enemies = EnemyManager.new()
	enemies.name = "EnemyManager"
	add_child(enemies)

	# Isolated depth-free viewmodel SubViewport for rigged 3D FPS hands
	_vm_container = SubViewportContainer.new()
	_vm_container.name = "ViewmodelLayer"
	_vm_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vm_container.stretch = true
	_vm_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vm_container.visible = false
	var vm_canvas := CanvasLayer.new()
	vm_canvas.layer = 5
	vm_canvas.add_child(_vm_container)
	add_child(vm_canvas)

	_vm_vp = SubViewport.new()
	_vm_vp.transparent_bg = true
	_vm_vp.own_world_3d = true
	_vm_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vm_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_vm_vp.handle_input_locally = false
	_vm_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vm_container.add_child(_vm_vp)

	hands = HandsViewModel.new()
	hands.name = "HandsViewModel"
	_vm_vp.add_child(hands)

	spells = SpellSystem.new()
	spells.name = "SpellSystem"
	add_child(spells)
	spells.setup(player, enemies, hands, sound, stats)

	hud = HudController.new()
	hud.name = "HudController"
	add_child(hud)
	hud.set_camera(player.camera)

	# Signals wiring
	player.seal_select_requested.connect(func(id): spells.select_seal(id))
	player.seal_cycle_requested.connect(func(d): spells.cycle_seal(d))
	player.hand_sign_requested.connect(func(side): spells.sign_hand(side))
	player.cast_single_requested.connect(func(side): spells.cast_single(side))
	player.cast_fusion_requested.connect(func(): spells.cast_fusion())
	player.look_sway.connect(func(rel): hands.add_look_sway(rel))
	player.jumped.connect(func(): hands.trigger_jump_impulse())
	player.landed.connect(func(imp): hands.trigger_land_impulse(imp))
	player.dashed.connect(func(): sound.play("dash"))
	player.footstep.connect(func(): sound.play("footstep"))
	player.damaged.connect(func(_hp, _max):
		sound.play("hurt")
		hud.flash_damage()
	)
	player.died.connect(_trigger_gameover)

	enemies.enemy_killed.connect(func(val):
		score += val
		kills += 1
		hud.update_score(score)
	)
	enemies.enemy_killed_at.connect(func(wpos, _val, col):
		player.refund_dash_cooldown(0.35)
		sound.play("kill_shatter")
		spells.spawn_kill_burst(wpos, col)
		hud.flash_kill_hitmarker()
	)
	enemies.enemy_damaged.connect(func(wpos, amt, crit, col):
		hud.spawn_damage_number(wpos, amt, crit, col)
	)

	spells.state_changed.connect(func(st): hud.update_spell_state(st))
	spells.banner_requested.connect(func(tier, title, desc, col): hud.show_banner(tier, title, desc, col))
	spells.hit_confirmed.connect(func(crit): hud.flash_hitmarker(crit))
	spells.reaction_triggered.connect(func(wpos, title, col): hud.spawn_reaction_callout(wpos, title, col))
	spells.flow_changed.connect(func(val, mult, combo): hud.update_flow(val, mult, combo))
	spells.hitstop_requested.connect(func(dur): _hitstop_timer = maxf(_hitstop_timer, dur))

	hud.start_clicked.connect(start_new_run)
	hud.restart_clicked.connect(start_new_run)
	hud.resume_clicked.connect(resume_game)
	hud.grimoire_clicked.connect(toggle_grimoire)
	hud.pause_clicked.connect(toggle_pause)
	hud.seal_chip_clicked.connect(func(id):
		if state == "playing":
			spells.select_seal(id)
	)
	hud.upgrade_picked.connect(_on_upgrade_picked)
	hud.quality_cycle_requested.connect(_cycle_quality)
	_apply_quality("medium")


func _default_stats() -> Dictionary:
	return {
		"base_damage_mult": 1.0,
		"fusion_damage_mult": 1.0,
		"aoe_mult": 1.0,
		"burn_mult": 1.0,
		"pull_mult": 1.0,
		"knockback_mult": 1.0,
		"wall_slam_bonus": 20.0,
		"extra_chains": 0,
		"move_speed_mult": 1.0,
		"dash_cooldown_mult": 1.0,
	}


func _apply_quality(preset: String) -> void:
	var label := arena.apply_quality_preset(preset, get_viewport(), _vm_vp)
	hud.set_quality_label(label)
	if state == "playing":
		hud.show_banner("GRAFİK AYARI", label, "F3 ile Ultra Performans / Dengeli / Yüksek / Ultra arasında geçiş yap", Color("#7dd3fc"))


func _cycle_quality() -> void:
	_quality_idx = (_quality_idx + 1) % QUALITY_ORDER.size()
	_apply_quality(QUALITY_ORDER[_quality_idx])


func _input(event: InputEvent) -> void:
	# Always handle F3, Tab/K, and Escape/P reliably across states
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F3:
			get_viewport().set_input_as_handled()
			_cycle_quality()
			return
		elif event.physical_keycode == KEY_TAB or event.physical_keycode == KEY_K:
			if state in ["playing", "paused", "grimoire"]:
				get_viewport().set_input_as_handled()
				toggle_grimoire()
				return
		elif event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_P:
			if state in ["playing", "paused", "grimoire"]:
				get_viewport().set_input_as_handled()
				toggle_pause()
				return

	if state == "playing":
		player.handle_gameplay_input(event)


func start_new_run() -> void:
	var fresh := _default_stats()
	for k in fresh.keys():
		stats[k] = fresh[k]
	score = 0
	kills = 0
	wave = 1
	wave_clear_wait = 0.0
	_hitstop_timer = 0.0
	hud.update_score(0)
	player.reset_player()
	menu_camera.current = false
	player.camera.current = true
	hud.set_camera(player.camera)
	enemies.reset_all()
	spells.reset_spells()
	_vm_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vm_container.visible = true
	hud.show_hud()
	state = "playing"
	player.set_playing(true)
	hud.set_gameplay_cursor_captured(true)

	# Queue Wave 1 + immediate welcoming skeleton pair ~28.7m ahead in the grand hall
	_queue_wave(1)
	enemies.spawn_enemy("minion", Vector3(-6.5, 0.0, -12.0), 1.0)
	enemies.spawn_enemy("minion", Vector3(6.5, 0.0, -12.0), 1.0)
	wave_breather = 5.0
	hud.update_wave(1, enemies.get_alive_count() + wave_queue.size(), "Mühürlerini dene — sonraki grup 5s")


func _pick_far_spawn_point() -> Vector3:
	var candidates: Array[Vector3] = []
	var farthest := arena.spawn_points[0]
	var best_dist := -1.0
	for sp in arena.spawn_points:
		var d := sp.distance_to(player.global_position)
		if d > best_dist:
			best_dist = d
			farthest = sp
		if d >= 20.0:
			candidates.append(sp)
	if candidates.size() > 0:
		return candidates[randi() % candidates.size()]
	return farthest


func _queue_wave(wave_num: int) -> void:
	wave = wave_num
	var total := 4 + wave_num * 2
	wave_queue.clear()
	for _i in range(total):
		var r := randf()
		if wave_num >= 3 and r > 0.78:
			wave_queue.append("mage")
		elif wave_num >= 2 and r > 0.56:
			wave_queue.append("warrior")
		elif r > 0.65:
			wave_queue.append("rogue")
		else:
			wave_queue.append("minion")
	wave_spawn_timer = 0.8


func toggle_pause() -> void:
	if state == "playing":
		state = "paused"
		player.set_playing(false)
		hud.set_gameplay_cursor_captured(false)
		hud.set_grimoire_open(false)
		hud.set_paused(true)
	elif state == "paused" or state == "grimoire":
		resume_game()


func resume_game() -> void:
	state = "playing"
	hud.set_paused(false)
	hud.set_grimoire_open(false)
	player.set_playing(true)
	hud.set_gameplay_cursor_captured(true)


func toggle_grimoire() -> void:
	if state == "playing" or state == "paused":
		state = "grimoire"
		player.set_playing(false)
		hud.set_gameplay_cursor_captured(false)
		hud.set_paused(false)
		hud.render_grimoire(spells.discovered_base, spells.discovered_fusions)
		hud.set_grimoire_open(true)
	elif state == "grimoire":
		resume_game()


func _trigger_wave_complete() -> void:
	state = "upgrade"
	player.set_playing(false)
	hud.set_gameplay_cursor_captured(false)
	var pool := SpellDefinitions.UPGRADES.duplicate(true)
	pool.shuffle()
	var choices: Array[Dictionary] = []
	for i in range(mini(3, pool.size())):
		choices.append(pool[i])
	hud.show_upgrades(choices)


func _on_upgrade_picked(upgrade_id: String) -> void:
	SpellDefinitions.apply_upgrade(upgrade_id, stats, player)
	var picked_name := upgrade_id
	var picked_desc := ""
	for u in SpellDefinitions.UPGRADES:
		if u["id"] == upgrade_id:
			picked_name = u["name"]
			picked_desc = u["desc"]
			break
	hud.show_banner("LÜTUF ALINDI", picked_name, picked_desc, Color("#f2cf84"))
	_queue_wave(wave + 1)
	wave_breather = 2.0
	resume_game()


func _trigger_gameover() -> void:
	state = "gameover"
	_vm_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	player.set_playing(false)
	hud.set_gameplay_cursor_captured(false)
	hud.show_gameover(wave, score, kills, spells.discovered_fusions.size())


func _physics_process(delta: float) -> void:
	if state != "playing":
		return
	var dt := minf(0.05, delta)
	var combat_dt := dt
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
		combat_dt = dt * 0.06
	spells.tick_spells(combat_dt)
	enemies.tick_enemies(combat_dt, player)

	# Gentle soft horizontal separation so enemies never overlap into the player camera
	var ppos := player.global_position
	for e in enemies.get_alive():
		var diff := e.global_position - ppos
		diff.y = 0.0
		var dist := diff.length()
		if dist < 0.95:
			var push_dir := diff.normalized() if dist > 0.001 else Vector3(0.0, 0.0, -1.0)
			var push := (0.95 - dist) * 0.55
			e.global_position.x = clampf(e.global_position.x + push_dir.x * push, -DungeonArena.PLAYABLE_LIMIT, DungeonArena.PLAYABLE_LIMIT)
			e.global_position.z = clampf(e.global_position.z + push_dir.z * push, -DungeonArena.PLAYABLE_LIMIT, DungeonArena.PLAYABLE_LIMIT)


func _process(delta: float) -> void:
	var dt := minf(0.05, delta)
	if state == "menu":
		menu_angle += dt * 0.14
		var cam_pos := Vector3(sin(menu_angle) * 26.0, 9.5, cos(menu_angle) * 26.0)
		menu_camera.global_position = cam_pos
		menu_camera.look_at(Vector3(0.0, 3.0, -4.0), Vector3.UP)
		return

	if state != "playing":
		return

	hands.update_hands(dt, player.get_move_speed(), player.get_vertical_velocity(), player.is_dashing())
	hud.update_vitals(player.hp, player.max_hp, player.get_dash_ready_ratio())
	hud.update_enemy_indicators(enemies.get_alive())

	if wave_breather > 0.0:
		wave_breather -= dt
	elif wave_queue.size() > 0:
		wave_spawn_timer -= dt
		if wave_spawn_timer <= 0.0 and enemies.get_alive_count() < 12:
			var etype: String = wave_queue.pop_front()
			var sp := _pick_far_spawn_point()
			var spawn_pos := sp + Vector3(randf_range(-1.6, 1.6), 0.0, randf_range(-1.6, 1.6))
			enemies.spawn_enemy(etype, spawn_pos, 1.0 + float(wave - 1) * 0.16)
			wave_spawn_timer = maxf(0.65, 1.65 - float(wave) * 0.1)

	var remaining := enemies.get_alive_count() + wave_queue.size()
	var msg := "Yeni akın: %ds" % ceili(wave_breather) if wave_breather > 0.0 and wave_queue.size() > 0 else ""
	hud.update_wave(wave, remaining, msg)

	if remaining == 0:
		if enemies.enemies.is_empty():
			_trigger_wave_complete()
		else:
			wave_clear_wait += dt
			if wave_clear_wait >= 1.1:
				wave_clear_wait = 0.0
				_trigger_wave_complete()
