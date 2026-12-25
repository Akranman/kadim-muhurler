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

const COL_BG := Color(0.045, 0.06, 0.11, 0.86)
const COL_BG_SOLID := Color("#0b1020")
const COL_GOLD := Color("#d8b058")
const COL_GOLD_BRIGHT := Color("#f6d98a")
const COL_IVORY := Color("#f4f6fc")
const COL_MUTED := Color("#b0bdd6")
const COL_DIM := Color("#6f7e9c")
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
var _wave_label: Label
var _enemies_label: Label
var _timer_label: Label
var _score_label: Label
var _fps_label: Label
var _start_quality_btn: Button
var _pause_quality_btn: Button

var _crosshair_lines: Array[ColorRect] = []
var _hitmarker_rect: ColorRect
var _damage_flash: ColorRect
var _banner_panel: PanelContainer
var _banner_tier: Label
var _banner_name: Label
var _banner_desc: Label

var _left_slot: PanelContainer
var _left_name: Label
var _left_meta: Label
var _right_slot: PanelContainer
var _right_name: Label
var _right_meta: Label
var _fusion_panel: PanelContainer
var _fusion_title: Label
var _fusion_sub: Label

var _pending_left_lbl: Label
var _pending_left_panel: PanelContainer
var _pending_right_lbl: Label
var _pending_right_panel: PanelContainer
var _seal_buttons: Array[Button] = []
var _top_action_buttons: Array[Button] = []

var _dmg_container: Control
var _floating_nums: Array[Dictionary] = []
var _banner_timer := 0.0
var _hitmarker_timer := 0.0
var _damage_flash_a := 0.0
var _fps_timer := 0.0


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

	# Floating 3D->2D damage numbers layer
	_dmg_container = Control.new()
	_dmg_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dmg_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_dmg_container)

	# Crosshair
	var ch := Control.new()
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(ch)
	var rects := [
		Rect2(-12, -1, 7, 2),
		Rect2(5, -1, 7, 2),
		Rect2(-1, -12, 2, 7),
		Rect2(-1, 5, 2, 7),
		Rect2(-2, -2, 4, 4),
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

	_hitmarker_rect = ColorRect.new()
	_hitmarker_rect.position = Vector2(-9, -9)
	_hitmarker_rect.size = Vector2(18, 18)
	_hitmarker_rect.pivot_offset = Vector2(9, 9)
	_hitmarker_rect.rotation_degrees = 45.0
	_hitmarker_rect.color = Color(1, 1, 1, 0)
	_hitmarker_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.add_child(_hitmarker_rect)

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

	# Vitals Card
	var vital_panel := PanelContainer.new()
	vital_panel.custom_minimum_size = Vector2(235, 0)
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
	score_panel.custom_minimum_size = Vector2(235, 0)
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

	# Combo Announcement Banner
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -210
	_banner_panel.offset_right = 210
	_banner_panel.offset_top = 92
	_banner_panel.offset_bottom = 166
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.05, 0.04, 0.92), COL_GOLD, 1, 10, 22, 8))
	_hud_root.add_child(_banner_panel)

	var bvbox := VBoxContainer.new()
	bvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_panel.add_child(bvbox)
	_banner_tier = Label.new()
	_banner_tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_tier.add_theme_font_size_override("font_size", 11)
	_banner_tier.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	bvbox.add_child(_banner_tier)
	_banner_name = Label.new()
	_banner_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_name.add_theme_font_size_override("font_size", 21)
	_banner_name.add_theme_color_override("font_color", COL_IVORY)
	bvbox.add_child(_banner_name)
	_banner_desc = Label.new()
	_banner_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_desc.add_theme_font_size_override("font_size", 12)
	_banner_desc.add_theme_color_override("font_color", COL_MUTED)
	bvbox.add_child(_banner_desc)

	# Bottom MarginContainer (Q / F / E Slots + Seal Bar)
	var bot_margin := MarginContainer.new()
	bot_margin.anchor_left = 0.0
	bot_margin.anchor_right = 1.0
	bot_margin.anchor_top = 1.0
	bot_margin.anchor_bottom = 1.0
	bot_margin.offset_left = 0.0
	bot_margin.offset_right = 0.0
	bot_margin.offset_top = -150.0
	bot_margin.offset_bottom = -10.0
	bot_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bot_margin.add_theme_constant_override("margin_left", 16)
	bot_margin.add_theme_constant_override("margin_right", 16)
	bot_margin.add_theme_constant_override("margin_bottom", 4)
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(bot_margin)

	var bot_vbox := VBoxContainer.new()
	bot_vbox.alignment = BoxContainer.ALIGNMENT_END
	bot_vbox.add_theme_constant_override("separation", 8)
	bot_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_margin.add_child(bot_vbox)

	var hands_row := HBoxContainer.new()
	hands_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hands_row.add_theme_constant_override("separation", 10)
	hands_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_vbox.add_child(hands_row)

	# Left Slot [Q]
	_left_slot = PanelContainer.new()
	_left_slot.custom_minimum_size = Vector2(240, 0)
	_left_slot.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 10, 14, 8))
	hands_row.add_child(_left_slot)
	var lv := VBoxContainer.new()
	_left_slot.add_child(lv)
	var lh := Label.new()
	lh.text = "[Q] SOL EL BÜYÜSÜ"
	lh.add_theme_font_size_override("font_size", 10)
	lh.add_theme_color_override("font_color", COL_GOLD)
	lv.add_child(lh)
	_left_name = Label.new()
	_left_name.text = "Boş"
	_left_name.add_theme_font_size_override("font_size", 15)
	_left_name.add_theme_color_override("font_color", COL_IVORY)
	lv.add_child(_left_name)
	_left_meta = Label.new()
	_left_meta.text = "İki el mühürlendiğinde dolar"
	_left_meta.add_theme_font_size_override("font_size", 11)
	_left_meta.add_theme_color_override("font_color", COL_MUTED)
	lv.add_child(_left_meta)

	# Center Fusion Bridge [F]
	_fusion_panel = PanelContainer.new()
	_fusion_panel.custom_minimum_size = Vector2(235, 0)
	_fusion_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 10, 14, 8))
	hands_row.add_child(_fusion_panel)
	var fv := VBoxContainer.new()
	fv.alignment = BoxContainer.ALIGNMENT_CENTER
	_fusion_panel.add_child(fv)
	_fusion_title = Label.new()
	_fusion_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fusion_title.text = "BİRLEŞİM BEKLENİYOR"
	_fusion_title.add_theme_font_size_override("font_size", 12)
	_fusion_title.add_theme_color_override("font_color", COL_MUTED)
	fv.add_child(_fusion_title)
	_fusion_sub = Label.new()
	_fusion_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fusion_sub.text = "İki elde de büyü tut [F]"
	_fusion_sub.add_theme_font_size_override("font_size", 11)
	_fusion_sub.add_theme_color_override("font_color", COL_DIM)
	fv.add_child(_fusion_sub)

	# Right Slot [E]
	_right_slot = PanelContainer.new()
	_right_slot.custom_minimum_size = Vector2(240, 0)
	_right_slot.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 10, 14, 8))
	hands_row.add_child(_right_slot)
	var rv := VBoxContainer.new()
	_right_slot.add_child(rv)
	var rh := Label.new()
	rh.text = "[E] SAĞ EL BÜYÜSÜ"
	rh.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rh.add_theme_font_size_override("font_size", 10)
	rh.add_theme_color_override("font_color", COL_GOLD)
	rv.add_child(rh)
	_right_name = Label.new()
	_right_name.text = "Boş"
	_right_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_right_name.add_theme_font_size_override("font_size", 15)
	_right_name.add_theme_color_override("font_color", COL_IVORY)
	rv.add_child(_right_name)
	_right_meta = Label.new()
	_right_meta.text = "2. temel büyü burada bekler"
	_right_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_right_meta.add_theme_font_size_override("font_size", 11)
	_right_meta.add_theme_color_override("font_color", COL_MUTED)
	rv.add_child(_right_meta)

	# Seals dock
	var seals_row := HBoxContainer.new()
	seals_row.alignment = BoxContainer.ALIGNMENT_CENTER
	seals_row.add_theme_constant_override("separation", 10)
	bot_vbox.add_child(seals_row)

	_pending_left_panel = PanelContainer.new()
	_pending_left_panel.custom_minimum_size = Vector2(130, 0)
	_pending_left_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 8, 10, 6))
	seals_row.add_child(_pending_left_panel)
	var plv := VBoxContainer.new()
	_pending_left_panel.add_child(plv)
	var plt := Label.new()
	plt.text = "SOL [LMB]"
	plt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plt.add_theme_font_size_override("font_size", 10)
	plt.add_theme_color_override("font_color", COL_DIM)
	plv.add_child(plt)
	_pending_left_lbl = Label.new()
	_pending_left_lbl.text = "—"
	_pending_left_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pending_left_lbl.add_theme_font_size_override("font_size", 12)
	_pending_left_lbl.add_theme_color_override("font_color", COL_IVORY)
	plv.add_child(_pending_left_lbl)

	var bar_panel := PanelContainer.new()
	bar_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 10, 8, 6))
	seals_row.add_child(bar_panel)
	var bar_h := HBoxContainer.new()
	bar_h.add_theme_constant_override("separation", 6)
	bar_panel.add_child(bar_h)

	for s in SpellDefinitions.SEALS:
		var sid: int = int(s["id"])
		var btn := Button.new()
		btn.text = "%d  %s  %s" % [sid + 1, s["symbol"], s["name"]]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(110, 38)
		btn.add_theme_font_size_override("font_size", 12)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(func(): seal_chip_clicked.emit(sid))
		bar_h.add_child(btn)
		_seal_buttons.append(btn)

	_pending_right_panel = PanelContainer.new()
	_pending_right_panel.custom_minimum_size = Vector2(130, 0)
	_pending_right_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 8, 10, 6))
	seals_row.add_child(_pending_right_panel)
	var prv := VBoxContainer.new()
	_pending_right_panel.add_child(prv)
	var prt := Label.new()
	prt.text = "SAĞ [RMB]"
	prt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prt.add_theme_font_size_override("font_size", 10)
	prt.add_theme_color_override("font_color", COL_DIM)
	prv.add_child(prt)
	_pending_right_lbl = Label.new()
	_pending_right_lbl.text = "—"
	_pending_right_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pending_right_lbl.add_theme_font_size_override("font_size", 12)
	_pending_right_lbl.add_theme_color_override("font_color", COL_IVORY)
	prv.add_child(_pending_right_lbl)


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
	card.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.08, 0.07, 0.96), COL_GOLD, 1, 14, 34, 32))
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
	sub.text = "Sol ve sağ elinle 4 kadim mührü birleştir, avucunda iki temel büyü tut ve [F] tuşuyla kombine büyüleri düşman dalgalarına sal! (Godot 4.3 · Hazır .glb Modeller)"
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
		["Q / E", "Tekli Büyü Ateşle"],
		["F", "İki Eli Birleştir & Ateşle"],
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
	title.text = "MÜHÜR KİTABI — TARİFLER & KEŞİFLER"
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
		l1.text = "%s  [%s + %s]" % [sp["name"], sa, sb]
		l1.add_theme_font_size_override("font_size", 13)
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
		l1.text = f["name"] if found else "??? (Keşfedilmedi)"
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
			b.add_theme_stylebox_override("normal", _make_style(Color(sc.r, sc.g, sc.b, 0.22), sc, 2, 8, 8, 4))
			b.add_theme_color_override("font_color", COL_IVORY)
		else:
			b.add_theme_stylebox_override("normal", _make_style(Color(1, 1, 1, 0.03), Color.TRANSPARENT, 1, 8, 8, 4))
			b.add_theme_color_override("font_color", COL_MUTED)

	var pl: Variant = st["pending_left_seal"]
	if pl != null:
		var s := SpellDefinitions.SEALS[int(pl)]
		_pending_left_lbl.text = "%s %s" % [s["symbol"], s["name"]]
		_pending_left_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, s["color"], 1, 8, 10, 6))
	else:
		_pending_left_lbl.text = "—"
		_pending_left_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 8, 10, 6))

	var pr: Variant = st["pending_right_seal"]
	if pr != null:
		var s := SpellDefinitions.SEALS[int(pr)]
		_pending_right_lbl.text = "%s %s" % [s["symbol"], s["name"]]
		_pending_right_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, s["color"], 1, 8, 10, 6))
	else:
		_pending_right_lbl.text = "—"
		_pending_right_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 8, 10, 6))

	var ls: Variant = st["left_spell"]
	if ls != null:
		_left_name.text = ls["name"]
		_left_meta.text = ls["short"]
		_left_slot.add_theme_stylebox_override("panel", _make_style(COL_BG, ls["color"], 2, 10, 14, 8))
	else:
		_left_name.text = "Boş"
		_left_meta.text = "İki el mühürlendiğinde dolar"
		_left_slot.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 10, 14, 8))

	var rs: Variant = st["right_spell"]
	if rs != null:
		_right_name.text = rs["name"]
		_right_meta.text = rs["short"]
		_right_slot.add_theme_stylebox_override("panel", _make_style(COL_BG, rs["color"], 2, 10, 14, 8))
	else:
		_right_name.text = "Boş"
		_right_meta.text = "2. temel büyü burada bekler"
		_right_slot.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 10, 14, 8))

	var pf: Variant = st["predicted_fusion"]
	if pf != null:
		_fusion_title.text = "[F] %s" % pf["name"]
		_fusion_title.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
		_fusion_sub.text = "BİRLEŞTİR & ATEŞLE!"
		_fusion_sub.add_theme_color_override("font_color", COL_IVORY)
		_fusion_panel.add_theme_stylebox_override("panel", _make_style(Color(0.24, 0.17, 0.07, 0.94), COL_GOLD_BRIGHT, 2, 10, 16, 8))
	else:
		_fusion_title.text = "BİRLEŞİM BEKLENİYOR"
		_fusion_title.add_theme_color_override("font_color", COL_MUTED)
		_fusion_sub.text = "İki elde de büyü tut [F]"
		_fusion_sub.add_theme_color_override("font_color", COL_DIM)
		_fusion_panel.add_theme_stylebox_override("panel", _make_style(COL_BG, COL_BORDER, 1, 10, 16, 8))


func show_banner(tier: String, title: String, desc: String, color: Color) -> void:
	_banner_tier.text = tier
	_banner_tier.add_theme_color_override("font_color", color)
	_banner_name.text = title
	_banner_desc.text = desc
	_banner_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.05, 0.04, 0.92), color, 1, 10, 22, 8))
	_banner_panel.visible = true
	_banner_timer = 2.4


func flash_hitmarker() -> void:
	_hitmarker_timer = 0.12
	_hitmarker_rect.color = Color(1.0, 0.95, 0.85, 0.88)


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
	})


func set_quality_label(label: String) -> void:
	var txt := "Grafik: %s [F3]" % label
	if _start_quality_btn != null:
		_start_quality_btn.text = txt
	if _pause_quality_btn != null:
		_pause_quality_btn.text = txt


func _process(delta: float) -> void:
	_fps_timer += delta
	if _fps_timer >= 0.25:
		_fps_timer = 0.0
		if _fps_label != null:
			var fps := Engine.get_frames_per_second()
			_fps_label.text = "%d FPS" % fps
			_fps_label.add_theme_color_override("font_color", Color("#4ade80") if fps >= 55 else (Color("#facc15") if fps >= 30 else Color("#f87171")))

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false

	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= delta
		_hitmarker_rect.color.a = maxf(0.0, _hitmarker_timer / 0.12 * 0.88)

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
		var wp: Vector3 = (it["pos"] as Vector3) + Vector3(0.0, delta * 1.45, 0.0)
		it["pos"] = wp
		if _camera != null and not _camera.is_position_behind(wp):
			var sp := _camera.unproject_position(wp)
			lbl.visible = true
			lbl.position = sp + Vector2(float(it["jx"]) - 12.0, -10.0)
			lbl.modulate.a = 1.0 - float(it["age"]) / float(it["dur"])
		else:
			lbl.visible = false
