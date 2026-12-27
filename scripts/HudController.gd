class_name HudController
extends CanvasLayer

signal start_clicked()
signal resume_clicked()
signal restart_clicked()
signal grimoire_clicked()
signal pause_clicked()
signal upgrade_picked(upgrade_id: String)
signal seal_chip_clicked(seal_id: int)
signal quality_cycle_requested()

const COL_BG := Color(0.045, 0.06, 0.11, 0.80)
const COL_BG_SOLID := Color("#0b1020")
const COL_GOLD := Color("#d8b058")
const COL_GOLD_BRIGHT := Color("#f6d98a")
const COL_IVORY := Color("#f4f6fc")
const COL_MUTED := Color("#b0bdd6")
const COL_DIM := Color("#7a8aa8")
const COL_BORDER := Color(0.70, 0.78, 0.96, 0.22)
const COL_DANGER := Color("#ef4444")

var _camera: Camera3D

var _start_overlay: ColorRect
var _hud_root: Control
var _upgrade_overlay: ColorRect
var _upgrade_box: HBoxContainer
var _grimoire_overlay: ColorRect
var _grimoire_list: VBoxContainer
var _pause_overlay: ColorRect
var _gameover_overlay: ColorRect
var _gameover_stats: Label

var _hp_bar: ProgressBar
var _hp_label: Label
var _dash_bar: ProgressBar
var _flow_bar: ProgressBar
var _flow_label: Label
var _wave_label: Label
var _enemies_label: Label
var _timer_label: Label
var _score_label: Label
var _fps_label: Label
var _start_quality_btn: Button
var _pause_quality_btn: Button

var _crosshair_lines: Array[ColorRect] = []
var _crosshair_base_pos: Array[Vector2] = []
var _crosshair_dirs: Array[Vector2] = []
var _ch_spread := 0.0
var _hitmarker_rect: ColorRect
var _damage_flash: ColorRect
var _banner_panel: PanelContainer
var _banner_tier: Label
var _banner_name: Label
var _banner_desc: Label

# Crosshair-adjacent diegetic hand wings (leaves bottom-left & bottom-right 100% open!)
var _left_wing: PanelContainer
var _left_wing_lbl: Label
var _left_wing_tag: Label
var _right_wing: PanelContainer
var _right_wing_lbl: Label
var _right_wing_tag: Label
var _fusion_pill: PanelContainer
var _fusion_pill_lbl: Label
var _fusion_sub_lbl: Label

var _seal_buttons: Array[Button] = []
var _top_action_buttons: Array[Button] = []

var _dmg_container: Control
var _enemy_bars: Array[Dictionary] = []
var _floating_nums: Array[Dictionary] = []
var _banner_timer := 0.0
var _hitmarker_timer := 0.0
var _hitmarker_dur := 0.14
var _damage_flash_a := 0.0
var _fps_timer := 0.0
var _pulse_time := 0.0
var _fusion_ready := false


func _ready() -> void:
	layer = 10
	_build_hud()
	_build_start_overlay()
	_build_upgrade_overlay()
	_build_grimoire_overlay()
	_build_pause_overlay()
	_build_gameover_overlay()
	show_start_screen()


func set_camera(cam: Camera3D) -> void:
	_camera = cam


func set_gameplay_cursor_captured(captured: bool) -> void:
	var mode := Control.MOUSE_FILTER_IGNORE if captured else Control.MOUSE_FILTER_STOP
	for b in _top_action_buttons:
		b.mouse_filter = mode
	for b in _seal_buttons:
		b.mouse_filter = mode


func _make_style(bg: Color, border: Color, bw: int = 1, rad: int = 10, pad_h: int = 14, pad_v: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


func _make_gold_btn(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color("#14110c"))
	btn.add_theme_color_override("font_hover_color", Color("#0b0907"))
	btn.add_theme_stylebox_override("normal", _make_style(Color("#d4a853"), Color("#f7dc9f"), 1, 8, 28, 13))
	btn.add_theme_stylebox_override("hover", _make_style(Color("#e8c374"), Color("#fff0c4"), 1, 8, 28, 13))
	btn.add_theme_stylebox_override("pressed", _make_style(Color("#b5822a"), Color("#f2cf84"), 1, 8, 28, 13))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


func _make_mini_btn(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", COL_IVORY)
	btn.add_theme_stylebox_override("normal", _make_style(Color(0.95, 0.93, 0.9, 0.08), COL_BORDER, 1, 6, 10, 5))
	btn.add_theme_stylebox_override("hover", _make_style(Color(0.83, 0.66, 0.33, 0.18), COL_GOLD, 1, 6, 10, 5))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# Damage vignette flash
	_damage_flash = ColorRect.new()
	_damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_flash.color = Color(0.85, 0.14, 0.14, 0.0)
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_damage_flash)

	# Floating 3D->2D damage numbers & reaction callouts
	_dmg_container = Control.new()
	_dmg_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dmg_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_dmg_container)

	# Crosshair + diegetic side hand wings (SOL | + | SAĞ)
	var ch := Control.new()
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(ch)
	var rects := [
		Rect2(-13, -1, 7, 2),
		Rect2(6, -1, 7, 2),
		Rect2(-1, -13, 2, 7),
		Rect2(-1, 6, 2, 7),
		Rect2(-2, -2, 4, 4),
	]
	var dirs := [
		Vector2(-1, 0),
		Vector2(1, 0),
		Vector2(0, -1),
		Vector2(0, 1),
		Vector2.ZERO,
	]
	for idx in range(rects.size()):
		var r: Rect2 = rects[idx]
		var line := ColorRect.new()
		line.position = r.position
		line.size = r.size
		line.color = Color("#ff8a24") if idx == 4 else COL_GOLD_BRIGHT
		if idx == 4:
			line.pivot_offset = r.size * 0.5
			line.rotation_degrees = 45.0
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(line)
		_crosshair_lines.append(line)
		_crosshair_base_pos.append(r.position)
		_crosshair_dirs.append(dirs[idx])

	_hitmarker_rect = ColorRect.new()
	_hitmarker_rect.position = Vector2(-10, -10)
	_hitmarker_rect.size = Vector2(20, 20)
	_hitmarker_rect.pivot_offset = Vector2(10, 10)
	_hitmarker_rect.rotation_degrees = 45.0
	_hitmarker_rect.color = Color(1, 1, 1, 0)
	_hitmarker_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.add_child(_hitmarker_rect)

	# Diegetic Left Hand Wing (sits beside crosshair, grows leftward)
	_left_wing = PanelContainer.new()
	_left_wing.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_left_wing.position = Vector2(-50, -17)
	_left_wing.custom_minimum_size = Vector2(82, 34)
	_left_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_wing.add_theme_stylebox_override("panel", _make_style(Color(0.045, 0.06, 0.11, 0.48), COL_BORDER, 1, 8, 8, 3))
	ch.add_child(_left_wing)
	var lwv := VBoxContainer.new()
	lwv.add_theme_constant_override("separation", 0)
	lwv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_wing.add_child(lwv)
	_left_wing_tag = Label.new()
	_left_wing_tag.text = "SOL [LMB]"
	_left_wing_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_left_wing_tag.add_theme_font_size_override("font_size", 9)
	_left_wing_tag.add_theme_color_override("font_color", COL_DIM)
	lwv.add_child(_left_wing_tag)
	_left_wing_lbl = Label.new()
	_left_wing_lbl.text = "—"
	_left_wing_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_left_wing_lbl.add_theme_font_size_override("font_size", 11)
	_left_wing_lbl.add_theme_color_override("font_color", COL_IVORY)
	lwv.add_child(_left_wing_lbl)

	# Diegetic Right Hand Wing (sits beside crosshair, grows rightward)
	_right_wing = PanelContainer.new()
	_right_wing.grow_horizontal = Control.GROW_DIRECTION_END
	_right_wing.position = Vector2(50, -17)
	_right_wing.custom_minimum_size = Vector2(82, 34)
	_right_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_wing.add_theme_stylebox_override("panel", _make_style(Color(0.045, 0.06, 0.11, 0.48), COL_BORDER, 1, 8, 8, 3))
	ch.add_child(_right_wing)
	var rwv := VBoxContainer.new()
	rwv.add_theme_constant_override("separation", 0)
	rwv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_wing.add_child(rwv)
	_right_wing_tag = Label.new()
	_right_wing_tag.text = "SAĞ [RMB]"
	_right_wing_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_right_wing_tag.add_theme_font_size_override("font_size", 9)
	_right_wing_tag.add_theme_color_override("font_color", COL_DIM)
	rwv.add_child(_right_wing_tag)
	_right_wing_lbl = Label.new()
	_right_wing_lbl.text = "—"
	_right_wing_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_right_wing_lbl.add_theme_font_size_override("font_size", 11)
	_right_wing_lbl.add_theme_color_override("font_color", COL_IVORY)
	rwv.add_child(_right_wing_lbl)

	# Fusion Ready Pill below crosshair (hidden unless both hands hold spells!)
	_fusion_pill = PanelContainer.new()
	_fusion_pill.set_anchors_preset(Control.PRESET_CENTER)
	_fusion_pill.offset_left = -160
	_fusion_pill.offset_right = 160
	_fusion_pill.offset_top = 42
	_fusion_pill.offset_bottom = 82
	_fusion_pill.visible = false
	_fusion_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fusion_pill.add_theme_stylebox_override("panel", _make_style(Color(0.24, 0.17, 0.06, 0.90), COL_GOLD_BRIGHT, 2, 10, 12, 3))
	_hud_root.add_child(_fusion_pill)
	var fpv := VBoxContainer.new()
	fpv.add_theme_constant_override("separation", 0)
	fpv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fusion_pill.add_child(fpv)
	_fusion_pill_lbl = Label.new()
	_fusion_pill_lbl.text = "[F] BİRLEŞTİR"
	_fusion_pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fusion_pill_lbl.add_theme_font_size_override("font_size", 12)
	_fusion_pill_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	fpv.add_child(_fusion_pill_lbl)
	_fusion_sub_lbl = Label.new()
	_fusion_sub_lbl.text = ""
	_fusion_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fusion_sub_lbl.add_theme_font_size_override("font_size", 10)
	_fusion_sub_lbl.add_theme_color_override("font_color", COL_IVORY)
	fpv.add_child(_fusion_sub_lbl)

	# Pooled 16 floating enemy HP bars + elemental mark badges
	for _idx in range(16):
		var root_e := VBoxContainer.new()
		root_e.visible = false
		root_e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_e.add_theme_constant_override("separation", 1)
		root_e.custom_minimum_size = Vector2(58, 0)
		var marks_lbl := Label.new()
		marks_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marks_lbl.add_theme_font_size_override("font_size", 11)
		marks_lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
		marks_lbl.add_theme_constant_override("shadow_offset_x", 1)
		marks_lbl.add_theme_constant_override("shadow_offset_y", 1)
		root_e.add_child(marks_lbl)
		var hp_p := ProgressBar.new()
		hp_p.show_percentage = false
		hp_p.custom_minimum_size = Vector2(56, 5)
		hp_p.max_value = 100.0
		hp_p.value = 100.0
		hp_p.add_theme_stylebox_override("background", _make_style(Color(0.02, 0.02, 0.05, 0.78), Color(1, 1, 1, 0.16), 1, 2, 0, 0))
		hp_p.add_theme_stylebox_override("fill", _make_style(Color("#ef4444"), Color.TRANSPARENT, 0, 2, 0, 0))
		root_e.add_child(hp_p)
		_dmg_container.add_child(root_e)
		_enemy_bars.append({"root": root_e, "marks": marks_lbl, "bar": hp_p})

	# Top MarginContainer
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 20)
	top_margin.add_theme_constant_override("margin_right", 20)
	top_margin.add_theme_constant_override("margin_top", 14)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 18)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_row)

	# Vitals + Dash + Kadim Akış (Flow) Card
	var vital_panel := PanelContainer.new()
	vital_panel.custom_minimum_size = Vector2(246, 0)
	vital_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 10, 14, 10))
	top_row.add_child(vital_panel)

	var vvbox := VBoxContainer.new()
	vvbox.add_theme_constant_override("separation", 5)
	vital_panel.add_child(vvbox)

	var hp_hdr := HBoxContainer.new()
	vvbox.add_child(hp_hdr)
	var hp_cap := Label.new()
	hp_cap.text = "CAN"
	hp_cap.add_theme_font_size_override("font_size", 11)
	hp_cap.add_theme_color_override("font_color", COL_MUTED)
	hp_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_hdr.add_child(hp_cap)
	_hp_label = Label.new()
	_hp_label.text = "100 / 100"
	_hp_label.add_theme_font_size_override("font_size", 13)
	_hp_label.add_theme_color_override("font_color", COL_IVORY)
	hp_hdr.add_child(_hp_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(0, 10)
	_hp_bar.value = 100
	_hp_bar.add_theme_stylebox_override("background", _make_style(Color(0, 0, 0, 0.55), Color(1, 1, 1, 0.08), 1, 5, 0, 0))
	_hp_bar.add_theme_stylebox_override("fill", _make_style(COL_DANGER, Color(1, 0.45, 0.25, 0.4), 0, 5, 0, 0))
	vvbox.add_child(_hp_bar)

	var dash_row := HBoxContainer.new()
	dash_row.add_theme_constant_override("separation", 8)
	vvbox.add_child(dash_row)
	var d_lbl := Label.new()
	d_lbl.text = "ATILMA [SHIFT]"
	d_lbl.add_theme_font_size_override("font_size", 10)
	d_lbl.add_theme_color_override("font_color", COL_MUTED)
	dash_row.add_child(d_lbl)
	_dash_bar = ProgressBar.new()
	_dash_bar.show_percentage = false
	_dash_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dash_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dash_bar.custom_minimum_size = Vector2(0, 5)
	_dash_bar.value = 100
	_dash_bar.add_theme_stylebox_override("background", _make_style(Color(1, 1, 1, 0.1), Color.TRANSPARENT, 0, 3, 0, 0))
	_dash_bar.add_theme_stylebox_override("fill", _make_style(Color("#38bdf8"), Color.TRANSPARENT, 0, 3, 0, 0))
	dash_row.add_child(_dash_bar)

	var flow_row := HBoxContainer.new()
	flow_row.add_theme_constant_override("separation", 8)
	vvbox.add_child(flow_row)
	_flow_label = Label.new()
	_flow_label.text = "AKIŞ · x1.00"
	_flow_label.add_theme_font_size_override("font_size", 10)
	_flow_label.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	flow_row.add_child(_flow_label)
	_flow_bar = ProgressBar.new()
	_flow_bar.show_percentage = false
	_flow_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flow_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_flow_bar.custom_minimum_size = Vector2(0, 5)
	_flow_bar.value = 0
	_flow_bar.add_theme_stylebox_override("background", _make_style(Color(1, 1, 1, 0.08), Color.TRANSPARENT, 0, 3, 0, 0))
	_flow_bar.add_theme_stylebox_override("fill", _make_style(Color("#f59e0b"), Color.TRANSPARENT, 0, 3, 0, 0))
	flow_row.add_child(_flow_bar)

	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(sp1)

	# Wave Badge
	var wave_panel := PanelContainer.new()
	wave_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_GOLD, 1, 10, 18, 9))
	top_row.add_child(wave_panel)
	var wvbox := VBoxContainer.new()
	wvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	wave_panel.add_child(wvbox)
	var whbox := HBoxContainer.new()
	whbox.alignment = BoxContainer.ALIGNMENT_CENTER
	whbox.add_theme_constant_override("separation", 10)
	wvbox.add_child(whbox)
	_wave_label = Label.new()
	_wave_label.text = "DALGA 1"
	_wave_label.add_theme_font_size_override("font_size", 16)
	_wave_label.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	whbox.add_child(_wave_label)
	_enemies_label = Label.new()
	_enemies_label.text = "0 düşman"
	_enemies_label.add_theme_font_size_override("font_size", 12)
	_enemies_label.add_theme_color_override("font_color", COL_IVORY)
	whbox.add_child(_enemies_label)
	_timer_label = Label.new()
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 11)
	_timer_label.add_theme_color_override("font_color", COL_MUTED)
	wvbox.add_child(_timer_label)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(sp2)

	# Score & Actions
	var score_panel := PanelContainer.new()
	score_panel.custom_minimum_size = Vector2(236, 0)
	score_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 10, 14, 9))
	top_row.add_child(score_panel)
	var svbox := VBoxContainer.new()
	svbox.add_theme_constant_override("separation", 6)
	score_panel.add_child(svbox)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	svbox.add_child(srow)
	_fps_label = Label.new()
	_fps_label.text = "-- FPS"
	_fps_label.add_theme_font_size_override("font_size", 11)
	_fps_label.add_theme_color_override("font_color", Color("#7dd3fc"))
	srow.add_child(_fps_label)
	var sc_cap := Label.new()
	sc_cap.text = "SKOR"
	sc_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sc_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_cap.add_theme_font_size_override("font_size", 11)
	sc_cap.add_theme_color_override("font_color", COL_MUTED)
	srow.add_child(sc_cap)
	_score_label = Label.new()
	_score_label.text = "0"
	_score_label.add_theme_font_size_override("font_size", 15)
	_score_label.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	srow.add_child(_score_label)

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_END
	act_row.add_theme_constant_override("separation", 6)
	svbox.add_child(act_row)
	var g_btn := _make_mini_btn("[TAB / K] Kitap")
	g_btn.pressed.connect(func(): grimoire_clicked.emit())
	act_row.add_child(g_btn)
	_top_action_buttons.append(g_btn)
	var p_btn := _make_mini_btn("[ESC / P] Duraklat")
	p_btn.pressed.connect(func(): pause_clicked.emit())
	act_row.add_child(p_btn)
	_top_action_buttons.append(p_btn)

	# Combo Announcement Banner (compact below wave card)
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -205
	_banner_panel.offset_right = 205
	_banner_panel.offset_top = 86
	_banner_panel.offset_bottom = 152
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.05, 0.04, 0.90), COL_GOLD, 1, 10, 20, 7))
	_hud_root.add_child(_banner_panel)

	var bvbox := VBoxContainer.new()
	bvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_panel.add_child(bvbox)
	_banner_tier = Label.new()
	_banner_tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_tier.add_theme_font_size_override("font_size", 10)
	_banner_tier.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	bvbox.add_child(_banner_tier)
	_banner_name = Label.new()
	_banner_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_name.add_theme_font_size_override("font_size", 19)
	_banner_name.add_theme_color_override("font_color", COL_IVORY)
	bvbox.add_child(_banner_name)
	_banner_desc = Label.new()
	_banner_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_desc.add_theme_font_size_override("font_size", 11)
	_banner_desc.add_theme_color_override("font_color", COL_MUTED)
	bvbox.add_child(_banner_desc)

	# Ultra-slim centered bottom 4-seal bar (~428x44px)
	# Leaves bottom-left & bottom-right 100% open for hero gauntlets, 3D cuffs & forearms!
	var seal_dock := PanelContainer.new()
	seal_dock.anchor_left = 0.5
	seal_dock.anchor_right = 0.5
	seal_dock.anchor_top = 1.0
	seal_dock.anchor_bottom = 1.0
	seal_dock.offset_left = -218
	seal_dock.offset_right = 218
	seal_dock.offset_top = -54
	seal_dock.offset_bottom = -10
	seal_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_dock.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.055, 0.10, 0.72), COL_BORDER, 1, 10, 6, 4))
	_hud_root.add_child(seal_dock)

	var bar_h := HBoxContainer.new()
	bar_h.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_h.add_theme_constant_override("separation", 6)
	bar_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_dock.add_child(bar_h)

	for s in SpellDefinitions.SEALS:
		var sid: int = int(s["id"])
		var btn := Button.new()
		btn.text = "%d %s %s" % [sid + 1, s["symbol"], s["name"]]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(101, 34)
		btn.add_theme_font_size_override("font_size", 11)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(func(): seal_chip_clicked.emit(sid))
		bar_h.add_child(btn)
		_seal_buttons.append(btn)


func _build_start_overlay() -> void:
	_start_overlay = ColorRect.new()
	_start_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_overlay.color = Color(0.04, 0.036, 0.03, 0.78)
	add_child(_start_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	card.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.08, 0.07, 0.96), COL_GOLD, 1, 14, 34, 30))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(v)

	var title := Label.new()
	title.text = "KADİM MÜHÜRLER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", COL_IVORY)
	v.add_child(title)

	var sub := Label.new()
	sub.text = "10 benzersiz fiziksel büyü, canlı tarif önizlemesi ve çift fazlı füzyonlarla düşman dalgalarını parçala! (v0.7.0 · Godot 4.3)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", COL_MUTED)
	v.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)

	var hints := [
		["Scroll / Orta Tık / 1-4", "Mühür Değiştir"],
		["Sol Tık / Sağ Tık", "Sol / Sağ El Mühürle"],
		["Q / E", "Büyü veya Mühür Kıvılcımı"],
		["F / R", "İki Eli Birleştir & Ateşle"],
		["WASD · Shift · Space", "Hareket · Atılma · Zıpla"],
		["Tab / K · Esc / P", "Mühür Kitabı · Duraklat"],
	]
	for h in hints:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", _make_style(Color(1, 1, 1, 0.04), COL_BORDER, 1, 8, 12, 8))
		var bv := VBoxContainer.new()
		box.add_child(bv)
		var kl := Label.new()
		kl.text = h[0]
		kl.add_theme_font_size_override("font_size", 12)
		kl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
		bv.add_child(kl)
		var dl := Label.new()
		dl.text = h[1]
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", COL_MUTED)
		bv.add_child(dl)
		grid.add_child(box)

	_start_quality_btn = _make_mini_btn("Grafik: Dengeli [F3]")
	_start_quality_btn.pressed.connect(func(): quality_cycle_requested.emit())
	v.add_child(_start_quality_btn)

	var start_btn := _make_gold_btn("OYUNA BAŞLA")
	start_btn.pressed.connect(func(): start_clicked.emit())
	v.add_child(start_btn)


func _build_upgrade_overlay() -> void:
	_upgrade_overlay = ColorRect.new()
	_upgrade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_upgrade_overlay.color = Color(0.04, 0.036, 0.03, 0.85)
	_upgrade_overlay.visible = false
	add_child(_upgrade_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_upgrade_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 0)
	card.add_theme_stylebox_override("panel", _make_style(COL_BG_SOLID, COL_GOLD, 1, 14, 28, 26))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var t := Label.new()
	t.text = "DALGA TAMAMLANDI — KADİM LÜTUF SEÇ"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	v.add_child(t)

	_upgrade_box = HBoxContainer.new()
	_upgrade_box.add_theme_constant_override("separation", 12)
	v.add_child(_upgrade_box)


func _build_grimoire_overlay() -> void:
	_grimoire_overlay = ColorRect.new()
	_grimoire_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grimoire_overlay.color = Color(0.04, 0.036, 0.03, 0.88)
	_grimoire_overlay.visible = false
	add_child(_grimoire_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grimoire_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 520)
	card.add_theme_stylebox_override("panel", _make_style(COL_BG_SOLID, COL_GOLD, 1, 14, 26, 22))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var title := Label.new()
	title.text = "MÜHÜR KİTABI — TARİFLER & REAKSİYONLAR"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	hdr.add_child(title)
	var close_btn := _make_mini_btn("Kapat [TAB / K]")
	close_btn.pressed.connect(func(): grimoire_clicked.emit())
	hdr.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	_grimoire_list = VBoxContainer.new()
	_grimoire_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grimoire_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_grimoire_list)


func _build_pause_overlay() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.04, 0.036, 0.03, 0.80)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(400, 0)
	card.add_theme_stylebox_override("panel", _make_style(COL_BG_SOLID, COL_GOLD, 1, 14, 30, 28))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	var t := Label.new()
	t.text = "DURAKLATILDI"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 26)
	t.add_theme_color_override("font_color", COL_IVORY)
	v.add_child(t)
	var res := _make_gold_btn("DEVAM ET")
	res.pressed.connect(func(): resume_clicked.emit())
	v.add_child(res)
	_pause_quality_btn = _make_mini_btn("Grafik: Dengeli [F3]")
	_pause_quality_btn.pressed.connect(func(): quality_cycle_requested.emit())
	v.add_child(_pause_quality_btn)
	var rst := _make_mini_btn("YENİDEN BAŞLA")
	rst.pressed.connect(func(): restart_clicked.emit())
	v.add_child(rst)


func _build_gameover_overlay() -> void:
	_gameover_overlay = ColorRect.new()
	_gameover_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.color = Color(0.04, 0.025, 0.02, 0.86)
	_gameover_overlay.visible = false
	add_child(_gameover_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(440, 0)
	card.add_theme_stylebox_override("panel", _make_style(COL_BG_SOLID, COL_DANGER, 1, 14, 30, 28))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	var t := Label.new()
	t.text = "MÜHÜRLER SÖNDÜ — DÜŞTÜN"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", COL_DANGER)
	v.add_child(t)
	_gameover_stats = Label.new()
	_gameover_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gameover_stats.add_theme_font_size_override("font_size", 15)
	_gameover_stats.add_theme_color_override("font_color", COL_IVORY)
	v.add_child(_gameover_stats)
	var retry := _make_gold_btn("TEKRAR OYNA")
	retry.pressed.connect(func(): restart_clicked.emit())
	v.add_child(retry)


func show_start_screen() -> void:
	_start_overlay.visible = true
	_hud_root.visible = false
	_upgrade_overlay.visible = false
	_grimoire_overlay.visible = false
	_pause_overlay.visible = false
	_gameover_overlay.visible = false


func show_hud() -> void:
	_start_overlay.visible = false
	_hud_root.visible = true
	_upgrade_overlay.visible = false
	_grimoire_overlay.visible = false
	_pause_overlay.visible = false
	_gameover_overlay.visible = false


func set_paused(paused: bool) -> void:
	_pause_overlay.visible = paused


func set_grimoire_open(open: bool) -> void:
	_grimoire_overlay.visible = open


func render_grimoire(discovered_base: Dictionary, discovered_fusions: Dictionary) -> void:
	for c in _grimoire_list.get_children():
		c.queue_free()

	var h0 := Label.new()
	h0.text = "ELEMENT REAKSİYONLARI (DÜŞMAN ÜZERİNDE İŞARET + 2. ELEMENT)"
	h0.add_theme_font_size_override("font_size", 14)
	h0.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_grimoire_list.add_child(h0)

	var g0 := GridContainer.new()
	g0.columns = 2
	g0.add_theme_constant_override("h_separation", 8)
	g0.add_theme_constant_override("v_separation", 6)
	_grimoire_list.add_child(g0)
	var rx_rows := [
		["AŞIRI YÜK! (ALEV + ŞOK)", "Alan patlaması & geri savurma", Color("#fb923c")],
		["PARÇALANMA! (GÖLGE + KUVVET)", "1.75× kritik hasar patlaması", Color("#7dd3fc")],
		["TUTULMA! (GÖLGE + ALEV)", "Düşmanları çeker ve 4s yakar", Color("#e879f9")],
		["ARK FIRTINA! (KUVVET + ŞOK)", "2 hedefe zincir yıldırım + sersemletme", Color("#fde047")],
	]
	for rx in rx_rows:
		var rp := PanelContainer.new()
		rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rp.add_theme_stylebox_override("panel", _make_style(Color(1, 1, 1, 0.04), rx[2], 1, 8, 10, 6))
		var rv := VBoxContainer.new()
		rp.add_child(rv)
		var rl1 := Label.new()
		rl1.text = rx[0]
		rl1.add_theme_font_size_override("font_size", 12)
		rl1.add_theme_color_override("font_color", rx[2])
		rv.add_child(rl1)
		var rl2 := Label.new()
		rl2.text = rx[1]
		rl2.add_theme_font_size_override("font_size", 11)
		rl2.add_theme_color_override("font_color", COL_MUTED)
		rv.add_child(rl2)
		g0.add_child(rp)

	var h1 := Label.new()
	h1.text = "1. AŞAMA — 10 TEMEL BÜYÜ (SOL TIK + SAĞ TIK)"
	h1.add_theme_font_size_override("font_size", 14)
	h1.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_grimoire_list.add_child(h1)

	var g1 := GridContainer.new()
	g1.columns = 2
	g1.add_theme_constant_override("h_separation", 8)
	g1.add_theme_constant_override("v_separation", 8)
	_grimoire_list.add_child(g1)

	for sp in SpellDefinitions.get_base_spell_list():
		var pair: Array = sp["pair"]
		var sa: String = SpellDefinitions.SEALS[int(pair[0])]["name"]
		var sb: String = SpellDefinitions.SEALS[int(pair[1])]["name"]
		var found := discovered_base.has(sp["id"])
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", _make_style(Color(1, 1, 1, 0.04), COL_GOLD if found else COL_BORDER, 1, 8, 10, 7))
		var pv := VBoxContainer.new()
		p.add_child(pv)
		var l1 := Label.new()
		l1.text = "%s  [%s + %s] · %s" % [sp["name"], sa, sb, String(sp.get("archetype", ""))]
		l1.add_theme_font_size_override("font_size", 12)
		l1.add_theme_color_override("font_color", sp["color"])
		pv.add_child(l1)
		var l2 := Label.new()
		l2.text = sp["short"]
		l2.add_theme_font_size_override("font_size", 11)
		l2.add_theme_color_override("font_color", COL_MUTED)
		pv.add_child(l2)
		g1.add_child(p)

	var h2 := Label.new()
	h2.text = "2. AŞAMA — 12 ÖZEL KOMBİNE BÜYÜ ([F] TUŞU) — %d KEŞİF" % discovered_fusions.size()
	h2.add_theme_font_size_override("font_size", 14)
	h2.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_grimoire_list.add_child(h2)

	var g2 := GridContainer.new()
	g2.columns = 2
	g2.add_theme_constant_override("h_separation", 8)
	g2.add_theme_constant_override("v_separation", 8)
	_grimoire_list.add_child(g2)

	for fk in SpellDefinitions.SIGNATURE_FUSIONS.keys():
		var f: Dictionary = SpellDefinitions.SIGNATURE_FUSIONS[fk]
		var found := discovered_fusions.has(f["id"])
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", _make_style(Color(1, 1, 1, 0.04), COL_GOLD if found else COL_BORDER, 1, 8, 10, 7))
		var pv := VBoxContainer.new()
		p.add_child(pv)
		var l1 := Label.new()
		l1.text = ("%s · %s" % [f["name"], String(f.get("combo_tag", ""))]) if found else "??? (Keşfedilmedi)"
		l1.add_theme_font_size_override("font_size", 13)
		l1.add_theme_color_override("font_color", f["color"] if found else COL_MUTED)
		pv.add_child(l1)
		var l2 := Label.new()
		l2.text = f["short"]
		l2.add_theme_font_size_override("font_size", 11)
		l2.add_theme_color_override("font_color", COL_MUTED)
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pv.add_child(l2)
		g2.add_child(p)


func show_upgrades(choices: Array[Dictionary]) -> void:
	for c in _upgrade_box.get_children():
		c.queue_free()
	for u in choices:
		var uid: String = u["id"]
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(220, 150)
		btn.text = "%s\n\n%s\n\n%s" % [u["tag"], u["name"], u["desc"]]
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", COL_IVORY)
		btn.add_theme_stylebox_override("normal", _make_style(Color(1, 1, 1, 0.05), COL_BORDER, 1, 10, 14, 14))
		btn.add_theme_stylebox_override("hover", _make_style(Color(0.83, 0.66, 0.33, 0.16), COL_GOLD_BRIGHT, 1, 10, 14, 14))
		btn.pressed.connect(func():
			_upgrade_overlay.visible = false
			upgrade_picked.emit(uid)
		)
		_upgrade_box.add_child(btn)
	_upgrade_overlay.visible = true


func show_gameover(wave: int, score: int, kills: int, fusions: int) -> void:
	_gameover_stats.text = "Dalga: %d   ·   Skor: %d\nÖldürme: %d   ·   Kombine Keşif: %d" % [wave, score, kills, fusions]
	_gameover_overlay.visible = true


func update_vitals(hp: float, max_hp: float, dash_ratio: float) -> void:
	_hp_label.text = "%d / %d" % [ceili(hp), int(max_hp)]
	_hp_bar.value = clampf((hp / maxf(1.0, max_hp)) * 100.0, 0.0, 100.0)
	_dash_bar.value = clampf(dash_ratio * 100.0, 0.0, 100.0)


func update_flow(flow_value: float, multiplier: float, combo_count: int) -> void:
	if _flow_bar == null or _flow_label == null:
		return
	_flow_bar.value = clampf(flow_value, 0.0, 100.0)
	if combo_count > 0:
		_flow_label.text = "AKIŞ · x%.2f · %d kombo" % [multiplier, combo_count]
	else:
		_flow_label.text = "AKIŞ · x%.2f" % multiplier
	var col := Color("#7dd3fc")
	if multiplier >= 1.6:
		col = Color("#fb7185")
	elif multiplier >= 1.35:
		col = Color("#fb923c")
	elif multiplier >= 1.15:
		col = Color("#facc15")
	_flow_label.add_theme_color_override("font_color", col if flow_value > 0.0 else COL_MUTED)
	_flow_bar.add_theme_stylebox_override("fill", _make_style(col, Color.TRANSPARENT, 0, 3, 0, 0))


func update_wave(wave: int, enemies_left: int, timer_msg: String = "") -> void:
	_wave_label.text = "DALGA %d" % wave
	_enemies_label.text = "%d düşman" % enemies_left
	_timer_label.text = timer_msg


func update_score(score: int) -> void:
	_score_label.text = str(score)


func update_spell_state(st: Dictionary) -> void:
	var active: int = int(st["active_seal"])
	var seal_col: Color = SpellDefinitions.SEALS[active]["color"]
	for l in _crosshair_lines:
		l.color = seal_col

	for i in range(_seal_buttons.size()):
		var b := _seal_buttons[i]
		var sc: Color = SpellDefinitions.SEALS[i]["color"]
		if i == active:
			b.add_theme_stylebox_override("normal", _make_style(Color(sc.r, sc.g, sc.b, 0.28), sc, 2, 7, 6, 3))
			b.add_theme_color_override("font_color", COL_IVORY)
		else:
			b.add_theme_stylebox_override("normal", _make_style(Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.06), 1, 7, 6, 3))
			b.add_theme_color_override("font_color", COL_MUTED)

	var pl: Variant = st["pending_left_seal"]
	var pr: Variant = st["pending_right_seal"]
	var ls: Variant = st["left_spell"]
	var rs: Variant = st["right_spell"]
	var prev: Variant = st.get("preview_spell", null)

	# Left diegetic wing beside crosshair
	if ls != null:
		_left_wing_tag.text = "[Q] ATEŞLE · %s" % String(ls.get("archetype", ""))
		_left_wing_tag.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
		_left_wing_lbl.text = ls["name"]
		_left_wing_lbl.add_theme_color_override("font_color", ls["color"])
		_left_wing.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.13, 0.84), ls["color"], 2, 8, 10, 4))
	elif pl != null:
		var s := SpellDefinitions.SEALS[int(pl)]
		_left_wing_tag.text = "SOL MÜHÜR"
		_left_wing_tag.add_theme_color_override("font_color", s["color"])
		_left_wing_lbl.text = String(s["name"])
		_left_wing_lbl.add_theme_color_override("font_color", COL_IVORY)
		_left_wing.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.13, 0.80), s["color"], 1, 8, 10, 4))
	elif pr != null and prev != null:
		_left_wing_tag.text = String(prev.get("archetype", "TARİF ÖNİZLEME"))
		_left_wing_tag.add_theme_color_override("font_color", prev["color"])
		_left_wing_lbl.text = "LMB > %s" % prev["name"]
		_left_wing_lbl.add_theme_color_override("font_color", prev["color"])
		_left_wing.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.13, 0.72), prev["color"], 1, 8, 10, 4))
	else:
		_left_wing_tag.text = "SOL [LMB]"
		_left_wing_tag.add_theme_color_override("font_color", COL_DIM)
		_left_wing_lbl.text = "[Q] Hızlı Atış"
		_left_wing_lbl.add_theme_color_override("font_color", COL_MUTED)
		_left_wing.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.055, 0.10, 0.50), COL_BORDER, 1, 8, 10, 4))

	# Right diegetic wing beside crosshair
	if rs != null:
		_right_wing_tag.text = "[E] ATEŞLE · %s" % String(rs.get("archetype", ""))
		_right_wing_tag.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
		_right_wing_lbl.text = rs["name"]
		_right_wing_lbl.add_theme_color_override("font_color", rs["color"])
		_right_wing.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.13, 0.84), rs["color"], 2, 8, 10, 4))
	elif pr != null:
		var s := SpellDefinitions.SEALS[int(pr)]
		_right_wing_tag.text = "SAĞ MÜHÜR"
		_right_wing_tag.add_theme_color_override("font_color", s["color"])
		_right_wing_lbl.text = String(s["name"])
		_right_wing_lbl.add_theme_color_override("font_color", COL_IVORY)
		_right_wing.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.13, 0.80), s["color"], 1, 8, 10, 4))
	elif pl != null and prev != null:
		_right_wing_tag.text = String(prev.get("archetype", "TARİF ÖNİZLEME"))
		_right_wing_tag.add_theme_color_override("font_color", prev["color"])
		_right_wing_lbl.text = "RMB > %s" % prev["name"]
		_right_wing_lbl.add_theme_color_override("font_color", prev["color"])
		_right_wing.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.13, 0.72), prev["color"], 1, 8, 10, 4))
	else:
		_right_wing_tag.text = "SAĞ [RMB]"
		_right_wing_tag.add_theme_color_override("font_color", COL_DIM)
		_right_wing_lbl.text = "[E] Hızlı Atış"
		_right_wing_lbl.add_theme_color_override("font_color", COL_MUTED)
		_right_wing.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.055, 0.10, 0.50), COL_BORDER, 1, 8, 10, 4))

	var pf: Variant = st["predicted_fusion"]
	_fusion_ready = (pf != null)
	if pf != null:
		_fusion_pill_lbl.text = "[F] BİRLEŞTİR · %s" % pf["name"]
		if _fusion_sub_lbl != null:
			_fusion_sub_lbl.text = String(pf.get("combo_tag", ""))
		_fusion_pill.add_theme_stylebox_override("panel", _make_style(Color(0.24, 0.16, 0.06, 0.92), pf["color"], 2, 10, 14, 4))
		_fusion_pill.visible = true
	else:
		_fusion_pill.visible = false


func update_enemy_indicators(alive_enemies: Array) -> void:
	var used := 0
	if _camera != null:
		var cam_pos := _camera.global_position
		for raw_e in alive_enemies:
			if used >= _enemy_bars.size():
				break
			var e := raw_e as EnemyUnit
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var marks: Array[String] = e.get_active_marks()
			var winding := e.is_winding_up()
			var damaged := e.hp < e.max_hp - 0.1
			if not (damaged or marks.size() > 0 or winding):
				continue
			var head_pos := e.global_position + Vector3(0.0, 2.35, 0.0)
			if cam_pos.distance_to(head_pos) > 38.0 or _camera.is_position_behind(head_pos):
				continue
			var slot: Dictionary = _enemy_bars[used]
			used += 1
			var root_e: VBoxContainer = slot["root"]
			var m_lbl: Label = slot["marks"]
			var bar: ProgressBar = slot["bar"]
			var sp := _camera.unproject_position(head_pos)
			root_e.position = sp + Vector2(-29.0, -22.0)
			root_e.visible = true
			bar.value = clampf((e.hp / maxf(1.0, e.max_hp)) * 100.0, 0.0, 100.0)
			var badges: Array[String] = []
			if winding:
				badges.append("!")
			for mk in marks:
				match mk:
					"force":
						badges.append("KUV")
					"flame":
						badges.append("ALV")
					"shock":
						badges.append("ŞOK")
					"shadow":
						badges.append("GÖL")
			m_lbl.text = " ".join(badges)
			if winding:
				m_lbl.add_theme_color_override("font_color", Color("#ef4444"))
			elif marks.size() > 0:
				var first_mk := marks[0]
				var mc := Color("#38bdf8") if first_mk == "force" else (Color("#f97316") if first_mk == "flame" else (Color("#facc15") if first_mk == "shock" else Color("#2dd4bf")))
				m_lbl.add_theme_color_override("font_color", mc)
			else:
				m_lbl.add_theme_color_override("font_color", COL_IVORY)

	for i in range(used, _enemy_bars.size()):
		(_enemy_bars[i]["root"] as Control).visible = false


func show_banner(tier: String, title: String, desc: String, color: Color) -> void:
	_banner_tier.text = tier
	_banner_tier.add_theme_color_override("font_color", color)
	_banner_name.text = title
	_banner_desc.text = desc
	_banner_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.05, 0.04, 0.90), color, 1, 10, 20, 7))
	_banner_panel.visible = true
	_banner_timer = 2.2


func flash_hitmarker(is_crit: bool = false) -> void:
	_hitmarker_dur = 0.16 if is_crit else 0.12
	_hitmarker_timer = _hitmarker_dur
	_ch_spread = maxf(_ch_spread, 5.5 if is_crit else 3.2)
	_hitmarker_rect.color = Color("#fde047") if is_crit else Color(1.0, 0.95, 0.85, 0.88)


func flash_kill_hitmarker() -> void:
	_hitmarker_dur = 0.22
	_hitmarker_timer = _hitmarker_dur
	_ch_spread = maxf(_ch_spread, 7.5)
	_hitmarker_rect.color = Color("#f43f5e")


func flash_damage() -> void:
	_damage_flash_a = 0.36


func spawn_damage_number(world_pos: Vector3, value: int, is_crit: bool, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = "%d!" % value if is_crit else str(value)
	lbl.add_theme_font_size_override("font_size", 22 if is_crit else 16)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dmg_container.add_child(lbl)
	_floating_nums.append({
		"lbl": lbl,
		"pos": world_pos,
		"jx": randf_range(-20.0, 20.0),
		"age": 0.0,
		"dur": 0.78,
		"rise": 1.45,
	})


func spawn_reaction_callout(world_pos: Vector3, title: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dmg_container.add_child(lbl)
	_floating_nums.append({
		"lbl": lbl,
		"pos": world_pos,
		"jx": -46.0,
		"age": 0.0,
		"dur": 1.15,
		"rise": 1.9,
	})


func set_quality_label(label: String) -> void:
	var txt := "Grafik: %s [F3]" % label
	if _start_quality_btn != null:
		_start_quality_btn.text = txt
	if _pause_quality_btn != null:
		_pause_quality_btn.text = txt


func _process(delta: float) -> void:
	_pulse_time += delta
	_fps_timer += delta
	if _fps_timer >= 0.25:
		_fps_timer = 0.0
		if _fps_label != null:
			var fps := Engine.get_frames_per_second()
			_fps_label.text = "%d FPS" % fps
			_fps_label.add_theme_color_override("font_color", Color("#4ade80") if fps >= 55 else (Color("#facc15") if fps >= 30 else Color("#f87171")))

	if _ch_spread > 0.01:
		_ch_spread = maxf(0.0, _ch_spread - delta * 24.0)
	for i in range(_crosshair_lines.size()):
		_crosshair_lines[i].position = _crosshair_base_pos[i] + _crosshair_dirs[i] * _ch_spread

	if _fusion_ready and _fusion_pill != null and _fusion_pill.visible:
		_fusion_pill.modulate.a = 0.85 + sin(_pulse_time * 6.5) * 0.15

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false

	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= delta
		_hitmarker_rect.color.a = maxf(0.0, _hitmarker_timer / maxf(0.01, _hitmarker_dur) * 0.92)

	if _damage_flash_a > 0.0:
		_damage_flash_a = maxf(0.0, _damage_flash_a - delta * 1.1)
		_damage_flash.color.a = _damage_flash_a

	for i in range(_floating_nums.size() - 1, -1, -1):
		var it: Dictionary = _floating_nums[i]
		it["age"] = float(it["age"]) + delta
		var lbl: Label = it["lbl"]
		if float(it["age"]) >= float(it["dur"]):
			lbl.queue_free()
			_floating_nums.remove_at(i)
			continue
		var wp: Vector3 = (it["pos"] as Vector3) + Vector3(0.0, delta * float(it.get("rise", 1.45)), 0.0)
		it["pos"] = wp
		if _camera != null and not _camera.is_position_behind(wp):
			var sp := _camera.unproject_position(wp)
			lbl.visible = true
			lbl.position = sp + Vector2(float(it["jx"]), -10.0)
			lbl.modulate.a = 1.0 - float(it["age"]) / float(it["dur"])
		else:
			lbl.visible = false
