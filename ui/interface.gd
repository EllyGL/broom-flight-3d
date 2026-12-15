extends CanvasLayer
## UI receives game state from its owner. It stays live while the world is paused.

signal new_requested
signal continue_requested
signal level_requested(index: int)
signal resume_requested
signal retry_requested
signal menu_requested
signal settings_changed(sensitivity: float, volume: float, low: bool)
signal next_requested

const NightArt := preload("res://ui/night_art.gd")
const DESIGN_SIZE := Vector2(1280, 720)
const BRASS := Color("d9af73")
const SEA := Color("75d7ca")
const PAPER := Color("f6ecd4")
const DIM := Color("a7bcba")
const EMBER := Color("ffa087")
const VIOLET := Color("d0aff7")
const MISSIONS := ["古灵阁一条街", "霍格沃兹外小镇", "霍格沃兹"]
const CHAPTER_ACCENTS := [BRASS, SEA, VIOLET]
const BRIEFS := ["穿越遭到突袭的金库长街，为撤离队伍打开通路。", "低空掠过山谷屋脊，守护小镇的撤离路线。", "迎战围攻魔法城堡的部队，掩护最后一批撤离者。"]
const CONTROL_HINT := "WASD 飞行  ·  空格 / Ctrl 升降  ·  Shift 加速  ·  左键 魔法弹  ·  右键 护盾  ·  Esc 暂停"

var _design: Control
var _art: NightArt
var _hud: Control
var _screen: Control
var _font: SystemFont
var _display_font: SystemFont
var _mono: SystemFont
var _screen_mode := ""
var _settings_from := "menu"
var _mission := 0
var _unlocked := 0
var _resume := -1
var _finished := false
var _sensitivity := 1.0
var _volume := 0.8
var _low := true
var _fit := 1.0
var _controls := {}
var _setting_widgets := {}
var _title_card: Control

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC", "WenQuanYi Zen Hei", "SimHei"])
	_display_font = SystemFont.new()
	_display_font.font_names = _font.font_names
	_display_font.font_weight = 700
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Consolas", "Noto Sans CJK SC", "DejaVu Sans Mono", "Menlo"])
	_design = _surface(self)
	_art = NightArt.new()
	_art.art_font = _font
	_design.add_child(_art)
	_hud = _surface(_design)
	_build_hud()
	_fit_design()
	get_viewport().size_changed.connect(_fit_design)
	show_menu(_unlocked, _resume, _finished)

func _fit_design() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	_fit = maxf(0.01, minf(viewport_size.x / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y))
	_design.scale = Vector2.ONE * _fit
	_design.position = (viewport_size - DESIGN_SIZE * _fit) * 0.5

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		return
	if _screen_mode == "settings":
		get_viewport().set_input_as_handled()
		_back_from_settings()
	elif _screen_mode == "levels":
		get_viewport().set_input_as_handled()
		show_menu(_unlocked, _resume, _finished)

func _surface(parent: Node) -> Control:
	var control := Control.new()
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.size = DESIGN_SIZE
	parent.add_child(control)
	return control

func _place(control: Control, parent: Node, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
	parent.add_child(control)

func _text(parent: Node, value: String, rect: Rect2, pixels: int, color: Color = PAPER, options: Dictionary = {}) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", options.get("font", _font))
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.text = value
	label.horizontal_alignment = options.get("align", HORIZONTAL_ALIGNMENT_LEFT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if options.get("wrap", false):
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(label, parent, rect)
	return label

func _style(fill: Color, stroke: Color, radius := 8, border := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border)
	return style

func _panel(parent: Node, rect: Rect2, accent: Color = BRASS, opacity := 0.92) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := _style(Color(0.027, 0.072, 0.105, opacity), Color(accent, opacity * 0.39))
	style.shadow_color = Color(0.008, 0.022, 0.04, opacity * 0.68)
	style.shadow_size = 6
	panel.add_theme_stylebox_override("panel", style)
	_place(panel, parent, rect)
	return panel

func _rule(parent: Node, rect: Rect2, color: Color) -> void:
	var bar := ColorRect.new()
	bar.color = color
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(bar, parent, rect)

func _button(parent: Node, value: String, rect: Rect2, action: Callable, primary := false, disabled := false) -> Button:
	var button := Button.new()
	button.text = value
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", _display_font if primary else _font)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("152128") if primary else PAPER)
	button.add_theme_color_override("font_hover_color", Color("152128") if primary else Color("fff0d0"))
	button.add_theme_color_override("font_pressed_color", Color("152128") if primary else PAPER)
	button.add_theme_color_override("font_focus_color", Color("152128") if primary else PAPER)
	button.add_theme_color_override("font_disabled_color", Color("789096"))
	button.add_theme_stylebox_override("normal", _style(BRASS if primary else Color("102536"), BRASS if primary else Color("506365")))
	button.add_theme_stylebox_override("hover", _style(Color("f1cb90") if primary else Color("1c3847"), Color("f3c990"), 8, 2))
	button.add_theme_stylebox_override("pressed", _style(Color("bf975e") if primary else Color("274653"), SEA))
	button.add_theme_stylebox_override("disabled", _style(Color("0b1d2a"), Color("2b404c")))
	button.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), SEA, 8, 2))
	button.disabled = disabled
	button.pressed.connect(action)
	_place(button, parent, rect)
	return button

func _meter(parent: Node, rect: Rect2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _style(Color("233844"), Color.TRANSPARENT, 3, 0))
	bar.add_theme_stylebox_override("fill", _style(color, Color.TRANSPARENT, 3, 0))
	_place(bar, parent, rect)
	return bar

func _mode(screen_mode: String, art_mode: String) -> void:
	_screen_mode = screen_mode
	_art.mode = art_mode
	_art.queue_redraw()
	_hud.visible = screen_mode == "game"
	_setting_widgets.clear()
	if _title_card != null:
		_title_card.queue_free()
		_title_card = null
	if _screen != null:
		_design.remove_child(_screen)
		_screen.queue_free()
		_screen = null
	if screen_mode != "game":
		_screen = _surface(_design)
	elif _art.chip_time > 0.0:
		_make_title_card()

func _process(_delta: float) -> void:
	if _title_card != null:
		_title_card.modulate.a = minf(1.0, maxf(0.0, minf(_art.chip_time * 2.0, (3.1 - _art.chip_time) * 2.5)))
		if _art.chip_time <= 0.0:
			_title_card.queue_free()
			_title_card = null

func show_menu(unlocked: int = 0, resume_index: int = -1, completed: bool = false) -> void:
	_unlocked = clampi(unlocked, 0, 2)
	_resume = -1 if resume_index < 0 else clampi(resume_index, 0, _unlocked)
	_finished = completed
	if _design == null:
		return
	_mode("menu", "menu")
	_text(_screen, "巫师世界  /  撤离行动", Rect2(76, 82, 430, 30), 17, SEA)
	_rule(_screen, Rect2(78, 126, 42, 2), BRASS)
	_text(_screen, "扫帚突围", Rect2(70, 140, 530, 111), 82, PAPER, {"font": _display_font})
	_text(_screen, "骑上扫帚，掩护巫师撤离。", Rect2(79, 264, 476, 36), 23, PAPER)
	_text(_screen, "麻瓜清洗部队突袭了金库街。\n一路穿过城镇，守住魔法城堡。", Rect2(80, 313, 500, 65), 18, DIM, {"wrap": true})
	_button(_screen, "开始行动", Rect2(80, 421, 196, 51), func() -> void: new_requested.emit(), true)
	_button(_screen, "继续行动", Rect2(290, 421, 196, 51), func() -> void: continue_requested.emit(), false, _resume < 0)
	_button(_screen, "任务选择", Rect2(80, 484, 196, 51), _show_levels)
	_button(_screen, "设置", Rect2(290, 484, 196, 51), func() -> void: _show_settings("menu"))
	var state := "全部任务已完成" if _finished else ("可继续 · " + MISSIONS[_resume] if _resume >= 0 else "已解锁 %d / 03 项任务" % [_unlocked + 1])
	_text(_screen, state, Rect2(81, 553, 430, 36), 16, DIM)
	_rule(_screen, Rect2(79, 633, 389, 1), Color(BRASS, 0.36))
	_text(_screen, "架空同人飞行游戏", Rect2(80, 643, 440, 32), 15, DIM)

func _show_levels() -> void:
	_mode("levels", "overlay")
	_text(_screen, "任务选择", Rect2(73, 87, 800, 76), 47, PAPER, {"font": _display_font})
	_text(_screen, "完成当前任务后可解锁下一项", Rect2(77, 170, 780, 34), 18, DIM)
	for i in range(MISSIONS.size()):
		var x := 76.0 + i * 380.0
		var accent: Color = CHAPTER_ACCENTS[i] if i <= _unlocked else DIM
		var card := _panel(_screen, Rect2(x, 246, 368, 258), accent)
		_rule(card, Rect2(21, 28, 38, 2), accent)
		_text(card, "%02d" % [i + 1], Rect2(223, 24, 121, 83), 58, Color(accent, 0.37), {"align": HORIZONTAL_ALIGNMENT_RIGHT, "font": _mono})
		_text(card, MISSIONS[i], Rect2(21, 107, 327, 45), 28, PAPER, {"font": _display_font})
		_text(card, BRIEFS[i], Rect2(22, 151, 319, 45), 15, DIM, {"wrap": true})
		var available := i <= _unlocked
		_button(card, "进入任务" if available else "未解锁", Rect2(22, 204, 323, 37), func() -> void: level_requested.emit(i), available, not available)
	_button(_screen, "返回主菜单", Rect2(76, 608, 190, 45), func() -> void: show_menu(_unlocked, _resume, _finished))
	_text(_screen, "Esc 返回", Rect2(282, 612, 170, 35), 15, DIM)

func show_game() -> void:
	_mode("game", "game")

func show_mission(index: int) -> void:
	_mission = clampi(index, 0, 2)
	_art.chapter = _mission
	_art.chip_time = 3.1
	update_hud({"index": _mission})
	_make_title_card()

func _make_title_card() -> void:
	if _title_card != null:
		_title_card.queue_free()
	var accent: Color = CHAPTER_ACCENTS[_mission]
	_title_card = _surface(_design)
	_title_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := _panel(_title_card, Rect2(352, 172, 576, 118), accent, 0.90)
	var border := panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	border.border_color = Color(accent, 0.8)
	border.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", border)
	_text(_title_card, "任 务  %02d   /   03" % [_mission + 1], Rect2(380, 180, 520, 23), 14, Color(accent, 0.9), {"align": HORIZONTAL_ALIGNMENT_CENTER})
	_text(_title_card, MISSIONS[_mission], Rect2(362, 205, 556, 45), 34, PAPER, {"align": HORIZONTAL_ALIGNMENT_CENTER, "font": _display_font})
	_text(_title_card, BRIEFS[_mission], Rect2(375, 250, 530, 25), 15, DIM, {"align": HORIZONTAL_ALIGNMENT_CENTER})

func show_pause() -> void:
	_mode("pause", "overlay")
	var card := _panel(_screen, Rect2(397, 104, 486, 466))
	_modal_heading(card, "行动暂停", MISSIONS[_mission], BRASS)
	_button(card, "继续飞行", Rect2(42, 166, 402, 49), func() -> void: resume_requested.emit(), true)
	_button(card, "重试任务", Rect2(42, 226, 402, 47), func() -> void: retry_requested.emit())
	_button(card, "设置", Rect2(42, 283, 402, 47), func() -> void: _show_settings("pause"))
	_button(card, "返回主菜单", Rect2(42, 340, 402, 47), func() -> void: menu_requested.emit())
	_text(card, "Esc 继续飞行", Rect2(42, 409, 402, 27), 15, DIM, {"align": HORIZONTAL_ALIGNMENT_CENTER})
	_text(_screen, CONTROL_HINT, Rect2(140, 623, 1000, 28), 15, DIM, {"align": HORIZONTAL_ALIGNMENT_CENTER})

func _modal_heading(card: Control, title: String, subtitle: String, accent: Color) -> void:
	_rule(card, Rect2(card.size.x * 0.5 - 21.0, 25, 42, 2), accent)
	_text(card, title, Rect2(28, 42, card.size.x - 56.0, 65), 42, PAPER, {"font": _display_font, "align": HORIZONTAL_ALIGNMENT_CENTER})
	_text(card, subtitle, Rect2(30, 113, card.size.x - 60.0, 34), 17, accent, {"align": HORIZONTAL_ALIGNMENT_CENTER})

func _show_settings(from: String) -> void:
	_settings_from = from
	_mode("settings", "overlay")
	var card := _panel(_screen, Rect2(340, 99, 600, 504))
	_modal_heading(card, "设置", "操作  /  音频  /  画面", BRASS)
	var mouse := _slider(card, "鼠标灵敏度", 172, 0.35, 2.5, 0.05)
	var audio := _slider(card, "主音量", 241, 0.0, 1.0, 0.01)
	var graphics := _button(card, "", Rect2(373, 321, 186, 42), func() -> void: _apply_setting(_sensitivity, _volume, not _low))
	_text(card, "低画质模式", Rect2(42, 315, 312, 28), 18)
	_text(card, "减少场景特效以提高流畅度", Rect2(43, 346, 322, 22), 14, DIM)
	_setting_widgets = {"mouse": mouse, "audio": audio, "graphics": graphics}
	_sync_setting_widgets()
	mouse.slider.value_changed.connect(func(value: float) -> void: _apply_setting(value, _volume, _low))
	audio.slider.value_changed.connect(func(value: float) -> void: _apply_setting(_sensitivity, value, _low))
	_rule(card, Rect2(42, 393, 516, 1), Color(BRASS, 0.26))
	_button(card, "返回", Rect2(212, 425, 176, 47), _back_from_settings, true)

func _slider(parent: Control, title: String, y: float, minimum: float, maximum: float, interval: float) -> Dictionary:
	_text(parent, title, Rect2(41, y, 224, 25), 18)
	var readout := _text(parent, "", Rect2(465, y, 93, 25), 17, SEA, {"align": HORIZONTAL_ALIGNMENT_RIGHT, "font": _mono})
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = interval
	slider.add_theme_stylebox_override("slider", _style(Color("243d4b"), Color.TRANSPARENT, 4, 0))
	slider.add_theme_stylebox_override("grabber_area", _style(BRASS, Color.TRANSPARENT, 4, 0))
	slider.add_theme_stylebox_override("grabber_area_highlight", _style(SEA, Color.TRANSPARENT, 4, 0))
	_place(slider, parent, Rect2(42, y + 29, 516, 19))
	return {"slider": slider, "readout": readout}

func _back_from_settings() -> void:
	if _settings_from == "pause":
		show_pause()
	else:
		show_menu(_unlocked, _resume, _finished)

func _apply_setting(sensitivity: float, volume: float, low: bool) -> void:
	set_settings(sensitivity, volume, low)
	settings_changed.emit(_sensitivity, _volume, _low)

func set_settings(sensitivity: float, volume: float, low: bool) -> void:
	_sensitivity = clampf(sensitivity, 0.35, 2.5)
	_volume = clampf(volume, 0.0, 1.0)
	_low = low
	_sync_setting_widgets()

func _sync_setting_widgets() -> void:
	if _setting_widgets.is_empty():
		return
	_setting_widgets.mouse.slider.set_value_no_signal(_sensitivity)
	_setting_widgets.audio.slider.set_value_no_signal(_volume)
	_setting_widgets.mouse.readout.text = "%.2f×" % [_sensitivity]
	_setting_widgets.audio.readout.text = "%d%%" % [roundi(_volume * 100.0)]
	_setting_widgets.graphics.text = "已开启" if _low else "已关闭"

func show_victory(index: int) -> void:
	_mission = clampi(index, 0, 2)
	var final := _mission == 2
	_mode("victory", "overlay")
	var accent: Color = CHAPTER_ACCENTS[_mission]
	var card := _panel(_screen, Rect2(352, 163, 576, 374), accent)
	_modal_heading(card, "行动完成" if final else "任务完成", MISSIONS[_mission], accent)
	var report := "最后一批撤离者已安全离开。" if final else "撤离航线已打开。下一项任务已解锁。"
	_text(card, report, Rect2(37, 170, 502, 47), 20, DIM, {"align": HORIZONTAL_ALIGNMENT_CENTER})
	if final:
		_button(card, "返回主菜单", Rect2(38, 261, 243, 51), func() -> void: menu_requested.emit(), true)
		_button(card, "重试任务", Rect2(294, 261, 243, 51), func() -> void: retry_requested.emit())
	else:
		_button(card, "下一项任务", Rect2(38, 261, 243, 51), func() -> void: next_requested.emit(), true)
		_button(card, "返回主菜单", Rect2(294, 261, 243, 51), func() -> void: menu_requested.emit())

func show_defeat(index: int) -> void:
	_mission = clampi(index, 0, 2)
	_mode("defeat", "overlay")
	var card := _panel(_screen, Rect2(352, 163, 576, 374), EMBER)
	_modal_heading(card, "行动中断", MISSIONS[_mission], EMBER)
	_text(card, "扫帚已失去控制。可从任务起点再次出发。", Rect2(35, 170, 506, 48), 19, DIM, {"align": HORIZONTAL_ALIGNMENT_CENTER})
	_button(card, "重试任务", Rect2(38, 261, 243, 51), func() -> void: retry_requested.emit(), true)
	_button(card, "返回主菜单", Rect2(294, 261, 243, 51), func() -> void: menu_requested.emit())

func _build_hud() -> void:
	var center := {"align": HORIZONTAL_ALIGNMENT_CENTER}
	var telemetry := {"font": _mono}
	var objective := _panel(_hud, Rect2(27, 24, 453, 139), BRASS, 0.88)
	_controls.mission = _text(objective, "", Rect2(16, 7, 419, 27), 15, BRASS)
	_controls.objective = _text(objective, "", Rect2(15, 32, 422, 35), 24, PAPER, {"font": _display_font})
	_controls.detail = _text(objective, "", Rect2(16, 70, 420, 43), 14, DIM, {"wrap": true})
	_controls.progress_caption = _text(objective, "", Rect2(17, 111, 190, 20), 13, SEA)
	_controls.progress = _meter(objective, Rect2(200, 121, 176, 4), SEA)
	_controls.progress_value = _text(objective, "", Rect2(380, 108, 57, 25), 13, PAPER, {"font": _mono, "align": HORIZONTAL_ALIGNMENT_RIGHT})

	var instruments := _panel(_hud, Rect2(1026, 24, 227, 104), SEA, 0.88)
	_text(instruments, "乘风速度", Rect2(14, 8, 103, 22), 13, DIM)
	_text(instruments, "飞行高度", Rect2(129, 8, 93, 22), 13, DIM)
	_controls.speed = _text(instruments, "00", Rect2(15, 27, 105, 36), 26, PAPER, telemetry)
	_controls.altitude = _text(instruments, "00", Rect2(129, 27, 93, 36), 26, PAPER, telemetry)
	_rule(instruments, Rect2(15, 68, 196, 1), Color(SEA, 0.24))
	_text(instruments, "任务耗时", Rect2(15, 74, 100, 22), 13, DIM)
	_controls.elapsed = _text(instruments, "00:00", Rect2(120, 74, 89, 22), 15, SEA, {"font": _mono, "align": HORIZONTAL_ALIGNMENT_RIGHT})

	var protection := _panel(_hud, Rect2(27, 575, 305, 91), SEA, 0.89)
	_text(protection, "生命值", Rect2(14, 7, 70, 21), 14, DIM)
	_controls.health_value = _text(protection, "", Rect2(170, 7, 119, 22), 14, PAPER, {"font": _mono, "align": HORIZONTAL_ALIGNMENT_RIGHT})
	_controls.health = _meter(protection, Rect2(15, 35, 275, 7), SEA)
	_controls.shield = _text(protection, "", Rect2(15, 52, 274, 27), 15, SEA)

	var energy := _panel(_hud, Rect2(1061, 597, 192, 69), BRASS, 0.86)
	_text(energy, "加速能量", Rect2(14, 9, 161, 25), 14, BRASS)
	_controls.boost = _meter(energy, Rect2(15, 44, 161, 6), BRASS)

	var boss := _panel(_hud, Rect2(443, 510, 394, 58), EMBER, 0.92)
	_controls.boss_panel = boss
	_controls.boss_caption = _text(boss, "", Rect2(15, 4, 364, 28), 16, EMBER, center)
	_controls.boss = _meter(boss, Rect2(17, 38, 360, 5), EMBER)

	var warning := _panel(_hud, Rect2(487, 25, 530, 42), EMBER, 0.92)
	_controls.warning_panel = warning
	_controls.warning = _text(warning, "", Rect2(10, 5, 510, 30), 17, EMBER, center)

	var prompt := _panel(_hud, Rect2(348, 604, 696, 44), BRASS, 0.90)
	_controls.prompt_panel = prompt
	_controls.prompt = _text(prompt, "", Rect2(10, 6, 676, 31), 17, PAPER, center)

	var hint := _panel(_hud, Rect2(250, 679, 780, 29), BRASS, 0.81)
	_text(hint, CONTROL_HINT, Rect2(9, 1, 762, 25), 13, DIM, center)
	update_hud({})

func update_hud(data: Dictionary) -> void:
	if _controls.is_empty():
		return
	_mission = clampi(int(data.get("index", _mission)), 0, 2)
	var chapter_accent: Color = CHAPTER_ACCENTS[_mission]
	_controls.mission.text = "任务 %02d  /  %s" % [_mission + 1, MISSIONS[_mission]]
	_controls.mission.add_theme_color_override("font_color", chapter_accent)
	_controls.objective.text = str(data.get("objective", "沿撤离航线飞行"))
	_controls.detail.text = str(data.get("detail", ""))
	var current := maxi(0, int(data.get("current", 0)))
	var total := maxi(0, int(data.get("total", 0)))
	_controls.progress_caption.text = str(data.get("progress_label", "当前进度"))
	_controls.progress_value.text = "%d/%d" % [current, total] if total > 0 else ""
	_controls.progress.visible = total > 0
	_controls.progress.value = clampf(float(current) / float(maxi(1, total)), 0.0, 1.0)
	_controls.speed.text = "%02d" % [roundi(maxf(0.0, float(data.get("speed", 0.0))))]
	_controls.altitude.text = "%02d" % [roundi(float(data.get("altitude", 0.0)))]
	var seconds := maxi(0, int(data.get("elapsed", 0.0)))
	_controls.elapsed.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	var max_health := maxi(1, int(data.get("max_health", 100)))
	var health := clampi(int(data.get("health", max_health)), 0, max_health)
	_controls.health_value.text = "%d / %d" % [health, max_health]
	_controls.health_value.modulate = EMBER if health * 3 <= max_health else Color.WHITE
	_controls.health.value = float(health) / float(max_health)
	if float(data.get("shield", 0.0)) > 0.0:
		_controls.shield.text = "魔法护盾 · 持续 %.1f 秒" % [float(data.shield)]
	elif float(data.get("shield_cooldown", 0.0)) > 0.0:
		_controls.shield.text = "魔法护盾 · 冷却 %.1f 秒" % [float(data.shield_cooldown)]
	else:
		_controls.shield.text = "魔法护盾 · 就绪"
	_controls.boost.value = clampf(float(data.get("boost", 1.0)), 0.0, 1.0)
	_controls.boss_panel.visible = data.has("boss_health") and float(data.get("boss_health", 0.0)) >= 0.0
	_controls.boss.value = clampf(float(data.get("boss_health", 0.0)), 0.0, 1.0)
	var phase := int(data.get("boss_phase", 0))
	var boss_name := str(data.get("boss_name", "敌方指挥官"))
	_controls.boss_caption.text = "%s  /  阶段 %d" % [boss_name, phase] if phase > 0 else boss_name
	_controls.warning.text = str(data.get("warning", ""))
	_controls.warning_panel.visible = not _controls.warning.text.is_empty()
	_controls.prompt.text = str(data.get("prompt", ""))
	_controls.prompt_panel.visible = not _controls.prompt.text.is_empty()
	_art.flight = data.duplicate()
	if data.get("marker") is Vector2:
		# Projected points already fall in the 1280 x 720 design space. Convert
		# viewport-pixel positions only when the actual viewport needs letterboxing.
		var point: Vector2 = data.marker
		if not get_viewport().get_visible_rect().size.is_equal_approx(DESIGN_SIZE):
			point = (point - _design.position) / _fit
		_art.flight.marker = point
	_art.queue_redraw()
