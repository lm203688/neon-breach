extends Control
## NEON BREACH — main UI controller. Screens are built procedurally so the whole
## game remains crisp at every iPhone/iPad resolution without bitmap assets.

const Data = preload("res://scripts/data.gd")
const CombatEngine = preload("res://scripts/engine.gd")
const RunState = preload("res://scripts/run_state.gd")
const GameState = preload("res://scripts/game_state.gd")
const BackdropScript = preload("res://scripts/backdrop.gd")
const CardViewScript = preload("res://scripts/card_view.gd")
const EnemyViewScript = preload("res://scripts/enemy_view.gd")
const RelicViewScript = preload("res://scripts/relic_view.gd")
const TitleArtScript = preload("res://scripts/title_art.gd")
const LinkMeterScript = preload("res://scripts/link_meter.gd")
const SynthAudioScript = preload("res://scripts/synth_audio.gd")

const FONT_B = preload("res://assets/fonts/Lato-Bold.ttf")
const FONT_R = preload("res://assets/fonts/Lato-Regular.ttf")
const FONT_S = preload("res://assets/fonts/Lato-Semibold.ttf")

const C_WHITE := Color("#f7f4ff")
const C_MUTED := Color("#9aa3c7")
const C_DIM := Color("#6b7399")
const C_PINK := Color("#ff3b81")
const C_CYAN := Color("#2ee6ff")
const C_AMBER := Color("#ffd23f")
const C_GREEN := Color("#2ee6a6")
const C_ORANGE := Color("#ff9d3f")
const C_PURPLE := Color("#a47bff")
const C_RED := Color("#ff5a5a")

# Public-ish for screenshot/test drivers.
var save_path_override := ""
var forced_date := ""
var state: GameState
var run: RunState
var eng: CombatEngine
var screen := "title"
var _daily_pending := false

var _backdrop: Control
var _content: Control
var _audio: Node
var _toast: Label
var _toast_tween: Tween
var _overlay: Control

var _buttons: Dictionary = {}
var _card_buttons: Array = []
var _reward_buttons: Array = []
var _operator_buttons: Dictionary = {}
var _selected_operator := "vex"
var _selected_threat := 0
var _deck_return_screen := ""
var _safehouse_upgrade_mode := false
var _howto_return := "title"
var _last_meta: Dictionary = {}

# Combat view refs.
var _enemy_view: Control
var _link_meter: Control
var _hand_box: HBoxContainer
var _hand_scroll: ScrollContainer
var _top_hp_label: Label
var _top_block_label: Label
var _energy_label: Label
var _turn_label: Label
var _log_label: Label
var _draw_label: Label
var _end_turn_btn: Button
var _combat_deck_btn: Button
var _relic_rows: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	state = GameState.new()
	if save_path_override != "":
		state.save_path = save_path_override
	state.load_state()

	_backdrop = BackdropScript.new()
	_backdrop.name = "Backdrop"
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_audio = SynthAudioScript.new()
	_audio.name = "SynthAudio"
	add_child(_audio)
	_audio.enabled = state.sound_on

	_toast = Label.new()
	_toast.name = "Toast"
	_toast.z_index = 100
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_theme_font_override("font", FONT_B)
	_toast.add_theme_font_size_override("font_size", 10)
	_toast.add_theme_color_override("font_color", Color("#0a0714"))
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = C_AMBER
	tsb.corner_radius_top_left = 8
	tsb.corner_radius_top_right = 8
	tsb.corner_radius_bottom_left = 8
	tsb.corner_radius_bottom_right = 8
	tsb.content_margin_left = 14
	tsb.content_margin_right = 14
	tsb.content_margin_top = 7
	tsb.content_margin_bottom = 7
	_toast.add_theme_stylebox_override("normal", tsb)
	_toast.modulate.a = 0.0
	add_child(_toast)
	resized.connect(_on_resized)

	_show_title()


func _on_resized() -> void:
	_layout_toast()


func _layout_toast() -> void:
	if _toast == null:
		return
	_toast.reset_size()
	_toast.position = Vector2((size.x - _toast.size.x) * 0.5, size.y - 138.0)


func set_forced_date(d: String) -> void:
	forced_date = d


func today_string() -> String:
	if forced_date != "":
		return forced_date
	var dd := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(dd["year"]), int(dd["month"]), int(dd["day"])]


# ═════════════════════════════════════════════════════════════════════════════
# Helpers
# ═════════════════════════════════════════════════════════════════════════════

func _fs(base: int) -> int:
	if state != null and state.larger_text:
		return base + 1
	return base


func _sb(bg: Color, border: Color, bw: int = 1, radius: int = 8, mx: int = 0, my: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	if mx > 0 or my > 0:
		sb.content_margin_left = mx
		sb.content_margin_right = mx
		sb.content_margin_top = my
		sb.content_margin_bottom = my
	return sb


func _make_label(text: String, fsize: int, color: Color, bold: bool = true, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT_B if bold else FONT_R)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _make_panel(bg: Color, border: Color, radius: int = 10, bw: int = 1, mx: int = 10, my: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(bg, border, bw, radius, mx, my))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _mk_button(text: String, min_size: Vector2, accent: Color, primary: bool = false, fsize_in: int = 11) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", FONT_B)
	var fsz: int = _fs(fsize_in)
	b.add_theme_font_size_override("font_size", fsz)
	var normal_bg: Color = accent.darkened(0.62) if primary else Color(0.045, 0.04, 0.10, 0.92)
	var hover_bg: Color = accent.darkened(0.45) if primary else Color(accent.r, accent.g, accent.b, 0.18)
	var press_bg: Color = accent.darkened(0.30) if primary else Color(accent.r, accent.g, accent.b, 0.32)
	var txt_col: Color = Color(1.0, 0.97, 1.0) if primary else accent.lightened(0.28)
	if state.high_contrast:
		txt_col = Color(1, 1, 1)
	b.add_theme_color_override("font_color", txt_col)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.68, 0.8))
	var pad_x: int = 10 if min_size.y >= 34 else 4
	var pad_y: int = 6 if min_size.y >= 34 else 2
	b.add_theme_stylebox_override("normal", _sb(normal_bg, Color(accent.r, accent.g, accent.b, 0.8), 2 if primary else 1, 9, pad_x, pad_y))
	b.add_theme_stylebox_override("hover", _sb(hover_bg, accent.lightened(0.2), 2, 9, pad_x, pad_y))
	b.add_theme_stylebox_override("pressed", _sb(press_bg, accent.lightened(0.3), 2, 9, pad_x, pad_y))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.06, 0.06, 0.09, 0.7), Color(0.35, 0.38, 0.48, 0.4), 1, 9, pad_x, pad_y))
	return b


func _spacer() -> Control:
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _new_screen(mx: int = 10, my: int = 10, sep: int = 6) -> VBoxContainer:
	var m := MarginContainer.new()
	_content.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", mx)
	m.add_theme_constant_override("margin_right", mx)
	m.add_theme_constant_override("margin_top", my)
	m.add_theme_constant_override("margin_bottom", my)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	m.add_child(v)
	return v


func _clear_content() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	_buttons.clear()
	_card_buttons.clear()
	_reward_buttons.clear()
	_operator_buttons.clear()
	_enemy_view = null
	_link_meter = null
	_hand_box = null
	_hand_scroll = null
	_top_hp_label = null
	_top_block_label = null
	_energy_label = null
	_turn_label = null
	_log_label = null
	_draw_label = null
	_end_turn_btn = null
	_combat_deck_btn = null
	_overlay = null


func _kicker(text: String, color: Color, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	return _make_label(text, 8, color, true, align, false)


func _show_toast(text: String, color: Color = C_AMBER, duration: float = 1.7) -> void:
	if _toast == null:
		return
	_toast.text = "  " + text.to_upper() + "  "
	_toast.add_theme_stylebox_override("normal", _sb(color, color.lightened(0.25), 1, 8, 12, 6))
	_toast.modulate.a = 1.0
	_layout_toast()
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(duration)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.35)


# ═════════════════════════════════════════════════════════════════════════════
# Title + operator select
# ═════════════════════════════════════════════════════════════════════════════

func _show_title() -> void:
	_clear_content()
	screen = "title"
	_backdrop.set_act(-1)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(16, 12, 5)

	var top_k := _kicker("AURORA-9 // UNAUTHORIZED ACCESS", C_CYAN)
	v.add_child(top_k)

	var art_center := CenterContainer.new()
	art_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(art_center)
	var art := TitleArtScript.new()
	art.name = "TitleArt"
	art.custom_minimum_size = Vector2(176, 176)
	art.high_contrast = state.high_contrast
	art.set_animate(not state.reduce_motion)
	art_center.add_child(art)

	var title := _make_label("NEON BREACH", 36, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.55))
	v.add_child(title)
	v.add_child(_make_label("A  C Y B E R - D E C K  R O G U E L I K E", 9, C_AMBER, true, HORIZONTAL_ALIGNMENT_CENTER))
	var tag := _make_label("Rewire the arcology. Chain the colours. Break the Core.", _fs(10), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(tag)

	# Meta stat chips.
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 6)
	v.add_child(chips)
	chips.add_child(_stat_chip("BEST", str(state.best_score), C_AMBER))
	chips.add_child(_stat_chip("WINS", str(state.wins), C_GREEN))
	chips.add_child(_stat_chip("DAILY STREAK", str(state.daily_streak), C_CYAN))

	v.add_child(_spacer())

	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 8)
	var bcenter := CenterContainer.new()
	bcenter.add_child(bcol)
	v.add_child(bcenter)

	var start_b := _mk_button("BREACH IN", Vector2(238, 46), C_PINK, true, 14)
	start_b.name = "BreachInButton"
	start_b.pressed.connect(_on_breach_in)
	bcol.add_child(start_b)
	_buttons["breach_in"] = start_b

	var daily_b := _mk_button("DAILY BREACH  ·  " + today_string(), Vector2(238, 38), C_CYAN, false, 11)
	daily_b.name = "DailyButton"
	daily_b.pressed.connect(_on_daily_pressed)
	bcol.add_child(daily_b)
	_buttons["daily"] = daily_b

	var how_b := _mk_button("HOW TO PLAY", Vector2(238, 36), C_AMBER, false, 11)
	how_b.name = "HowToButton"
	how_b.pressed.connect(_show_howto.bind("title"))
	bcol.add_child(how_b)
	_buttons["howto"] = how_b

	var set_b := _mk_button("SETTINGS", Vector2(238, 34), C_PURPLE, false, 10)
	set_b.name = "SettingsButton"
	set_b.pressed.connect(_show_settings)
	bcol.add_child(set_b)
	_buttons["settings"] = set_b

	v.add_child(_spacer())

	if state.daily_best_score > 0:
		v.add_child(_make_label("DAILY BEST %d  ·  %s" % [state.daily_best_score, state.daily_best_date], 8, C_CYAN, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_make_label("v1.0  ·  OFFLINE  ·  NO ADS  ·  NO IAP  ·  NO ACCOUNT", 7, C_DIM, true, HORIZONTAL_ALIGNMENT_CENTER))


func _stat_chip(label: String, value: String, color: Color) -> PanelContainer:
	var p := _make_panel(Color(0.035, 0.03, 0.08, 0.85), Color(color.r, color.g, color.b, 0.48), 8, 1, 10, 5)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	p.add_child(hb)
	hb.add_child(_make_label(label, 7, C_MUTED, true))
	hb.add_child(_make_label(value, 10, color, true))
	return p


func _on_breach_in() -> void:
	_audio.play("tap")
	_selected_operator = "vex"
	if not state.is_operator_unlocked(_selected_operator):
		_selected_operator = "vex"
	_selected_threat = 0
	_show_operator_select()


func _on_daily_pressed() -> void:
	_audio.play("select")
	_start_new_run("vex", "DAILY-" + today_string(), true, 0)


func _show_operator_select() -> void:
	_clear_content()
	screen = "operator_select"
	_backdrop.set_act(-1)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(12, 8, 6)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)
	var back := _mk_button("< BACK", Vector2(64, 30), C_MUTED, false, 9)
	back.pressed.connect(_on_back_to_title)
	head.add_child(back)
	var title := _make_label("SELECT OPERATOR", 10, C_CYAN, true, HORIZONTAL_ALIGNMENT_RIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	v.add_child(_make_label("CHOOSE YOUR GHOST", 24, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_make_label("Three runners. Three decks. One arcology to crack.", _fs(9), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))

	for oid in Data.operators_list():
		var defn: Dictionary = Data.OPERATORS[oid]
		var unlocked: bool = state.is_operator_unlocked(oid)
		var accent: Color = Data.COLORS[str(defn["color"])]["rgb"]
		var b := Button.new()
		b.name = "Operator_" + oid
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
		b.custom_minimum_size = Vector2(0, 86)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var selected: bool = oid == _selected_operator and unlocked
		var bg: Color = Color(accent.r, accent.g, accent.b, 0.16) if selected else Color(0.04, 0.035, 0.09, 0.90)
		var border: Color = accent.lightened(0.2) if selected else Color(accent.r, accent.g, accent.b, 0.42 if unlocked else 0.18)
		b.add_theme_stylebox_override("normal", _sb(bg, border, 2 if selected else 1, 11, 0, 0))
		b.add_theme_stylebox_override("hover", _sb(Color(accent.r, accent.g, accent.b, 0.20), accent, 2, 11, 0, 0))
		b.add_theme_stylebox_override("pressed", _sb(Color(accent.r, accent.g, accent.b, 0.28), accent, 2, 11, 0, 0))
		b.pressed.connect(_on_operator_chosen.bind(oid))
		v.add_child(b)
		_operator_buttons[oid] = b

		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_bottom", 6)
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(margin)
		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 10)
		margin.add_child(hb)

		var chip_panel := PanelContainer.new()
		chip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip_panel.custom_minimum_size = Vector2(48, 48)
		chip_panel.add_theme_stylebox_override("panel", _sb(Color(accent.r, accent.g, accent.b, 0.20 if unlocked else 0.08), Color(accent.r, accent.g, accent.b, 0.8 if unlocked else 0.3), 2, 24, 0, 0))
		hb.add_child(chip_panel)
		var initial := _make_label(str(defn["name"]).substr(0, 1), 24, accent if unlocked else C_DIM, true, HORIZONTAL_ALIGNMENT_CENTER)
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip_panel.add_child(initial)

		var info := VBoxContainer.new()
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		hb.add_child(info)
		var name_row := HBoxContainer.new()
		name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(name_row)
		name_row.add_child(_make_label(str(defn["name"]), 16, C_WHITE if unlocked else C_DIM, true))
		var role_lbl := _make_label("  " + str(defn["role"]), 8, accent if unlocked else C_DIM, true)
		role_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_row.add_child(role_lbl)
		var hp_lbl := _make_label("  HP %d" % int(defn["hp"]), 9, C_MUTED, true)
		hp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_row.add_child(hp_lbl)
		info.add_child(_make_label(str(defn["passive"]), _fs(8), C_AMBER if unlocked else C_DIM, true, HORIZONTAL_ALIGNMENT_LEFT, true))
		var deck_txt := _deck_summary(oid)
		info.add_child(_make_label(deck_txt, 7, C_MUTED if unlocked else C_DIM, false, HORIZONTAL_ALIGNMENT_LEFT, true))
		if not unlocked:
			var lock_txt: String = "LOCKED  ·  FINISH ONE RUN" if str(defn["unlock"]) == "run" else "LOCKED  ·  WIN ONE RUN"
			info.add_child(_make_label(lock_txt, 7, C_ORANGE, true))

	# Bio for selected operator.
	var bio_def: Dictionary = Data.OPERATORS[_selected_operator]
	var bio := _make_label(str(bio_def["bio"]), _fs(9), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	bio.name = "OperatorBio"
	v.add_child(bio)

	# Threat selector.
	var tpanel := _make_panel(Color(0.035, 0.03, 0.08, 0.85), Color(C_ORANGE.r, C_ORANGE.g, C_ORANGE.b, 0.38), 9, 1, 10, 6)
	v.add_child(tpanel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 3)
	tpanel.add_child(tv)
	var trow := HBoxContainer.new()
	trow.alignment = BoxContainer.ALIGNMENT_CENTER
	trow.add_theme_constant_override("separation", 10)
	tv.add_child(trow)
	trow.add_child(_make_label("THREAT LEVEL", 9, C_ORANGE, true))
	var minus_b := _mk_button("-", Vector2(34, 28), C_ORANGE, false, 14)
	minus_b.pressed.connect(_on_threat_minus)
	trow.add_child(minus_b)
	var tval := _make_label(str(_selected_threat), 14, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	tval.custom_minimum_size.x = 26
	trow.add_child(tval)
	var plus_b := _mk_button("+", Vector2(34, 28), C_ORANGE, false, 14)
	plus_b.pressed.connect(_on_threat_plus)
	trow.add_child(plus_b)
	_buttons["threat_minus"] = minus_b
	_buttons["threat_plus"] = plus_b
	_buttons["threat_value"] = tval
	var tmax: int = state.threat_max()
	if tmax <= 0:
		tv.add_child(_make_label("Clear one run to unlock Threat 1+. Each level: +16% enemy HP, +1 enemy damage.", 7, C_DIM, false, HORIZONTAL_ALIGNMENT_CENTER, true))
	else:
		tv.add_child(_make_label("Enemies: +16%s HP and +1 damage per level. Max Threat %d unlocked." % ["%", tmax], 7, C_DIM, false, HORIZONTAL_ALIGNMENT_CENTER, true))

	v.add_child(_spacer())

	var jack := _mk_button("JACK IN", Vector2(0, 48), C_PINK, true, 15)
	jack.name = "JackInButton"
	jack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jack.pressed.connect(_on_jack_in)
	v.add_child(jack)
	_buttons["jack_in"] = jack


func _deck_summary(oid: String) -> String:
	var parts: Array = []
	for pair in Data.OPERATORS[oid]["deck"]:
		var cname: String = str(Data.CARDS[str(pair[0])]["name"])
		parts.append("%dx %s" % [int(pair[1]), cname])
	return "STARTER DECK: " + "  ·  ".join(parts)


func _on_operator_chosen(oid: String) -> void:
	if not state.is_operator_unlocked(oid):
		var defn: Dictionary = Data.OPERATORS[oid]
		var req: String = "FINISH ONE RUN TO UNLOCK " if str(defn["unlock"]) == "run" else "WIN ONE RUN TO UNLOCK "
		_audio.play("warning")
		_show_toast(req + str(defn["name"]), C_ORANGE)
		return
	_audio.play("select")
	_selected_operator = oid
	_show_operator_select()


func _on_threat_minus() -> void:
	if _selected_threat > 0:
		_selected_threat -= 1
		_audio.play("tap")
		_show_operator_select()


func _on_threat_plus() -> void:
	if _selected_threat < state.threat_max():
		_selected_threat += 1
		_audio.play("tap")
		_show_operator_select()


func _on_back_to_title() -> void:
	_audio.play("tap")
	_show_title()


func _on_jack_in() -> void:
	_audio.play("select")
	var seed_str: String = "RUN-%d-%d" % [int(Time.get_unix_time_from_system()), int(Time.get_ticks_usec() % 1000000)]
	_start_new_run(_selected_operator, seed_str, false, _selected_threat)


func _start_new_run(op_id: String, seed_str: String, is_daily: bool, p_threat: int) -> void:
	run = RunState.new()
	run.start(op_id, seed_str, is_daily, p_threat)
	eng = null
	_last_meta = {}
	state.seen_intro = true
	state.save_state()
	_show_map()


# ═════════════════════════════════════════════════════════════════════════════
# HUD + map
# ═════════════════════════════════════════════════════════════════════════════

func _make_hud(show_deck: bool = true, show_exit: bool = false) -> PanelContainer:
	var p := _make_panel(Color(0.025, 0.025, 0.065, 0.90), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.34), 9, 1, 8, 4)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	p.add_child(hb)
	var od: Dictionary = Data.OPERATORS[run.operator_id]
	var ocol: Color = Data.COLORS[str(od["color"])]["rgb"]
	hb.add_child(_make_label(str(od["name"]), 10, ocol, true))
	hb.add_child(_make_label("HP %d/%d" % [run.hp, run.max_hp], 10, C_PINK if float(run.hp) / float(run.max_hp) < 0.35 else C_WHITE, true))
	hb.add_child(_make_label("CR %d" % run.credits, 10, C_AMBER, true))
	if run.daily:
		hb.add_child(_make_label("DAILY", 8, C_CYAN, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	if show_deck:
		var db := _mk_button("DECK %d" % run.deck.size(), Vector2(58, 25), C_CYAN, false, 8)
		db.name = "HudDeckButton"
		db.pressed.connect(_show_deck.bind("hud"))
		hb.add_child(db)
		_buttons["hud_deck"] = db
	if show_exit:
		var eb := _mk_button("EXIT", Vector2(42, 25), C_ORANGE, false, 8)
		eb.name = "HudExitButton"
		eb.pressed.connect(_on_abandon_pressed)
		hb.add_child(eb)
		_buttons["hud_exit"] = eb
	return p


func _show_map() -> void:
	if run == null:
		_show_title()
		return
	if run.status == "victory":
		_handle_victory()
		return
	if run.status == "safehouse":
		_show_safehouse()
		return
	if run.status == "defeat":
		_show_defeat()
		return
	_clear_content()
	screen = "map"
	_backdrop.set_act(run.act)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(10, 8, 5)
	v.add_child(_make_hud(true, true))

	var act_def: Dictionary = run.current_act_defn()
	var acolor: Color = Data.COLORS["C"]["rgb"] if run.act == 0 else (Data.COLORS["C"]["rgb"] if run.act == 1 else Data.COLORS["R"]["rgb"])
	if run.act == 1:
		acolor = C_PURPLE
	if run.daily:
		v.add_child(_make_label("DAILY BREACH  ·  " + today_string() + "  ·  SEED LOCKED", 8, C_CYAN, true, HORIZONTAL_ALIGNMENT_CENTER))
	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 8)
	v.add_child(act_row)
	act_row.add_child(_make_label(str(act_def["name"]), 10, acolor, true))
	act_row.add_child(_make_label("/", 10, C_DIM, true))
	act_row.add_child(_make_label(str(act_def["tag"]), 7, C_MUTED, true))
	var title := _make_label(str(act_def["title"]), 26, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color(acolor.r, acolor.g, acolor.b, 0.35))
	v.add_child(title)
	v.add_child(_make_label("NODE %d / 4   ·   ENCOUNTERS %d / 12   ·   THREAT %d" % [mini(run.node + 1, 4), mini(run.act * 4 + run.node + 1, 12), run.threat], 8, C_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))

	# Route list for current act.
	var route := VBoxContainer.new()
	route.add_theme_constant_override("separation", 4)
	v.add_child(route)
	var enc_list: Array = run.encounters[run.act]
	for i in range(4):
		var eid: String = str(enc_list[i])
		var edef: Dictionary = Data.ENEMIES[eid]
		var tint: Color = edef["tint"]
		var done: bool = i < run.node
		var current: bool = i == run.node
		var row_bg: Color = Color(0.035, 0.03, 0.085, 0.88)
		var row_border: Color = Color(0.3, 0.34, 0.5, 0.35)
		var name_txt: String = "ENCRYPTED"
		var sub_txt: String = "ROUTE NODE LOCKED"
		if done:
			name_txt = str(edef["name"])
			sub_txt = str(edef["tier"]).to_upper() + "  ·  CLEARED"
			row_border = Color(C_GREEN.r, C_GREEN.g, C_GREEN.b, 0.35)
		elif current:
			name_txt = str(edef["name"])
			sub_txt = str(edef["tier"]).to_upper() + "  ·  READY TO ENGAGE"
			row_bg = Color(tint.r, tint.g, tint.b, 0.14)
			row_border = Color(tint.r, tint.g, tint.b, 0.9)
		var rp := _make_panel(row_bg, row_border, 8, 2 if current else 1, 8, 5)
		route.add_child(rp)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		rp.add_child(rh)
		var num_col: Color = tint if current else (C_GREEN if done else C_DIM)
		var num_lbl := _make_label("%02d" % (i + 1), 14, num_col, true, HORIZONTAL_ALIGNMENT_CENTER)
		num_lbl.custom_minimum_size.x = 28
		rh.add_child(num_lbl)
		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_theme_constant_override("separation", 0)
		rh.add_child(rv)
		rv.add_child(_make_label(name_txt, 11, C_WHITE if (done or current) else C_DIM, true))
		rv.add_child(_make_label(sub_txt, 7, num_col if (done or current) else C_DIM, true))
		var tag_lbl := _make_label("CLEARED" if done else ("NEXT" if current else "LOCKED"), 8, C_GREEN if done else (C_AMBER if current else C_DIM), true, HORIZONTAL_ALIGNMENT_RIGHT)
		tag_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rh.add_child(tag_lbl)

	# Modules row.
	var mod_h := HBoxContainer.new()
	mod_h.add_theme_constant_override("separation", 5)
	v.add_child(mod_h)
	mod_h.add_child(_make_label("MODULES", 7, C_DIM, true))
	if run.relics.is_empty():
		mod_h.add_child(_make_label("NONE YET  ·  ELITES AND BOSSES DROP THEM", 7, C_DIM, false))
	else:
		for rid in run.relics:
			var rv2 := RelicViewScript.new()
			rv2.custom_minimum_size = Vector2(32, 32)
			mod_h.add_child(rv2)
			rv2.set_relic(str(rid), true, -1, false)

	v.add_child(_spacer())

	# Next target intel.
	var cur_id: String = run.current_enemy_id()
	var cur_def: Dictionary = Data.ENEMIES[cur_id]
	var ctint: Color = cur_def["tint"]
	var scaled_hp: int = int(round(float(cur_def["hp"]) * (1.0 + 0.16 * float(run.threat))))
	var ip := _make_panel(Color(ctint.r, ctint.g, ctint.b, 0.09), Color(ctint.r, ctint.g, ctint.b, 0.5), 10, 1, 10, 7)
	v.add_child(ip)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 2)
	ip.add_child(iv)
	var i_head := HBoxContainer.new()
	iv.add_child(i_head)
	i_head.add_child(_make_label("NEXT TARGET", 7, ctint, true))
	var i_sp := Control.new()
	i_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	i_head.add_child(i_sp)
	i_head.add_child(_make_label(str(cur_def["tier"]).to_upper() + "  ·  CR %d" % int(cur_def["credits"]), 7, C_MUTED, true))
	iv.add_child(_make_label(str(cur_def["name"]), 15, C_WHITE, true))
	var open_move: Dictionary = cur_def["moves"][0]
	iv.add_child(_make_label("HP %d   ·   OPENS WITH: %s  (%s)" % [scaled_hp, str(open_move["name"]), Data.intent_text(open_move, run.threat)], _fs(9), C_MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true))

	var battle_row := HBoxContainer.new()
	battle_row.add_theme_constant_override("separation", 8)
	v.add_child(battle_row)
	var deck_b := _mk_button("VIEW DECK", Vector2(96, 44), C_CYAN, false, 10)
	deck_b.pressed.connect(_show_deck.bind("map"))
	battle_row.add_child(deck_b)
	var engage_b := _mk_button("ENGAGE", Vector2(0, 44), ctint.lightened(0.12), true, 14)
	engage_b.name = "EngageButton"
	engage_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	engage_b.pressed.connect(_on_engage_pressed)
	battle_row.add_child(engage_b)
	_buttons["engage"] = engage_b


func _on_abandon_pressed() -> void:
	_audio.play("warning")
	_show_abandon_confirm()


func _show_abandon_confirm() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		return
	_overlay = Control.new()
	_overlay.z_index = 60
	_content.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.03, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := _make_panel(Color(0.05, 0.045, 0.11, 0.98), Color(C_ORANGE.r, C_ORANGE.g, C_ORANGE.b, 0.8), 12, 2, 16, 14)
	panel.custom_minimum_size.x = 270
	center.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	panel.add_child(pv)
	pv.add_child(_make_label("ABANDON RUN?", 18, C_ORANGE, true, HORIZONTAL_ALIGNMENT_CENTER))
	pv.add_child(_make_label("This run will be logged as a disconnect. Your unlocks and best score are kept.", _fs(9), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pv.add_child(row)
	var stay := _mk_button("STAY", Vector2(0, 38), C_CYAN, false, 11)
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay.pressed.connect(_close_overlay)
	row.add_child(stay)
	var quit := _mk_button("ABANDON", Vector2(0, 38), C_RED, true, 11)
	quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit.pressed.connect(_confirm_abandon_run)
	row.add_child(quit)


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


func _confirm_abandon_run() -> void:
	_close_overlay()
	if run != null and not run.recorded:
		run.status = "defeat"
		run.hp = 0
		run.defeated_by = run.current_enemy_id()
		_last_meta = state.record_run(run, false, today_string())
	_audio.play("lose")
	_show_title()


# ═════════════════════════════════════════════════════════════════════════════
# Combat
# ═════════════════════════════════════════════════════════════════════════════

func _on_engage_pressed() -> void:
	_audio.play("select")
	_begin_combat()


func _begin_combat() -> void:
	run.begin_combat()
	eng = CombatEngine.new()
	var seed_val: int = int(hash(run.seed_text + "|combat|" + str(run.act) + "|" + str(run.node))) & 0x7fffffff
	if seed_val == 0:
		seed_val = 1
	eng.start_combat(run.current_enemy_id(), run.deck, run.hp, run.max_hp, run.operator_id, run.relics, run.threat, seed_val)
	_show_combat()


func _show_combat() -> void:
	_clear_content()
	screen = "combat"
	_backdrop.set_act(run.act)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(8, 6, 4)

	# Top status HUD.
	var hud := _make_panel(Color(0.025, 0.025, 0.065, 0.92), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.34), 9, 1, 8, 4)
	v.add_child(hud)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hud.add_child(hb)
	_top_hp_label = _make_label("HP", 11, C_WHITE, true)
	hb.add_child(_top_hp_label)
	_top_block_label = _make_label("", 10, C_CYAN, true)
	hb.add_child(_top_block_label)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	_energy_label = _make_label("ENERGY 3/3", 11, C_AMBER, true)
	hb.add_child(_energy_label)
	_turn_label = _make_label("T1", 9, C_MUTED, true)
	hb.add_child(_turn_label)
	var menu_b := _mk_button("EXIT", Vector2(40, 24), C_ORANGE, false, 8)
	menu_b.pressed.connect(_on_abandon_pressed)
	hb.add_child(menu_b)

	# Enemy hologram.
	var e_tint: Color = eng.enemy["tint"]
	var ep := _make_panel(Color(0.02, 0.02, 0.055, 0.62), Color(e_tint.r, e_tint.g, e_tint.b, 0.48), 12, 1, 0, 0)
	ep.custom_minimum_size = Vector2(0, 170)
	ep.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(ep)
	_enemy_view = EnemyViewScript.new()
	_enemy_view.high_contrast = state.high_contrast
	_enemy_view.animate = not state.reduce_motion
	ep.add_child(_enemy_view)

	# Link meter.
	_link_meter = LinkMeterScript.new()
	_link_meter.high_contrast = state.high_contrast
	_link_meter.set_process(not state.reduce_motion)
	v.add_child(_link_meter)

	# Event ticker.
	var log_panel := _make_panel(Color(0.025, 0.025, 0.065, 0.80), Color(1, 1, 1, 0.10), 6, 1, 8, 3)
	v.add_child(log_panel)
	_log_label = _make_label("", _fs(8), C_MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, false)
	_log_label.clip_text = true
	log_panel.add_child(_log_label)

	# Hand scroller.
	_hand_scroll = ScrollContainer.new()
	_hand_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hand_scroll.size_flags_vertical = Control.SIZE_FILL
	_hand_scroll.custom_minimum_size = Vector2(0, 170)
	_hand_scroll.add_theme_stylebox_override("panel", _sb(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0))
	v.add_child(_hand_scroll)
	_hand_box = HBoxContainer.new()
	_hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_hand_box.add_theme_constant_override("separation", 6)
	_hand_scroll.add_child(_hand_box)

	# Bottom controls.
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	v.add_child(bottom)
	_combat_deck_btn = _mk_button("DECK", Vector2(56, 38), C_CYAN, false, 9)
	_combat_deck_btn.name = "CombatDeckButton"
	_combat_deck_btn.pressed.connect(_show_deck.bind("combat"))
	bottom.add_child(_combat_deck_btn)
	_draw_label = _make_label("", 8, C_DIM, true)
	_draw_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draw_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(_draw_label)
	_end_turn_btn = _mk_button("END TURN", Vector2(128, 40), C_AMBER, true, 12)
	_end_turn_btn.name = "EndTurnButton"
	_end_turn_btn.pressed.connect(_on_end_turn_pressed)
	bottom.add_child(_end_turn_btn)

	_update_combat_view(true)


func _update_combat_view(rebuild_hand: bool = true) -> void:
	if eng == null or eng.player.is_empty():
		return
	var sx: int = 0
	if _hand_scroll != null and is_instance_valid(_hand_scroll):
		sx = _hand_scroll.scroll_horizontal

	if _top_hp_label != null and is_instance_valid(_top_hp_label):
		_top_hp_label.text = "HP %d/%d" % [int(eng.player["hp"]), int(eng.player["max_hp"])]
		var low: bool = float(int(eng.player["hp"])) / float(max(1, int(eng.player["max_hp"]))) < 0.35
		_top_hp_label.add_theme_color_override("font_color", C_RED if low else C_WHITE)
	if _top_block_label != null and is_instance_valid(_top_block_label):
		if int(eng.player["block"]) > 0:
			_top_block_label.text = "  BLOCK %d" % int(eng.player["block"])
		else:
			_top_block_label.text = ""
	if _energy_label != null and is_instance_valid(_energy_label):
		_energy_label.text = "ENERGY %d/%d" % [int(eng.player["energy"]), int(eng.player["max_energy"]) + int(eng.player["power_energy"])]
	if _turn_label != null and is_instance_valid(_turn_label):
		_turn_label.text = "T%d" % eng.turn
	if _enemy_view != null and is_instance_valid(_enemy_view):
		_enemy_view.set_enemy(eng.enemy, eng.intent_preview())
	if _link_meter != null and is_instance_valid(_link_meter):
		_link_meter.set_state(str(eng.player["link_color"]), int(eng.player["link_count"]), eng.link_multiplier(), eng.link_max_multiplier(), eng.link_next_multiplier())
	if _log_label != null and is_instance_valid(_log_label):
		var evs: Array = eng.events
		var start: int = max(0, evs.size() - 2)
		var parts: Array = []
		for i in range(start, evs.size()):
			parts.append(str(evs[i]))
		_log_label.text = "> " + "   |   ".join(parts)
	if _draw_label != null and is_instance_valid(_draw_label):
		_draw_label.text = "DRAW %d  ·  DISCARD %d" % [eng.draw_pile.size(), eng.discard_pile.size()]
	if _end_turn_btn != null and is_instance_valid(_end_turn_btn):
		_end_turn_btn.disabled = str(eng.phase) != "player"

	if rebuild_hand and _hand_box != null and is_instance_valid(_hand_box):
		for c in _hand_box.get_children():
			_hand_box.remove_child(c)
			c.queue_free()
		_card_buttons.clear()
		for i in range(eng.hand.size()):
			var card: Dictionary = eng.hand[i]
			var cv := CardViewScript.new()
			cv.high_contrast = state.high_contrast
			cv.larger_text = state.larger_text
			_hand_box.add_child(cv)
			var can_play: bool = int(card.get("cost", 0)) <= int(eng.player["energy"])
			cv.set_card(card, can_play, i, true, false)
			cv.pressed.connect(_on_card_pressed.bind(i))
			_card_buttons.append(cv)
		call_deferred("_restore_hand_scroll", sx)


func _restore_hand_scroll(sx: int) -> void:
	if _hand_scroll != null and is_instance_valid(_hand_scroll):
		_hand_scroll.scroll_horizontal = sx


func _on_card_pressed(index: int) -> void:
	if eng == null or screen != "combat":
		return
	if str(eng.phase) != "player":
		return
	var res: Dictionary = eng.play_card(index)
	if not bool(res.get("ok", false)):
		var reason: String = str(res.get("reason", ""))
		if reason == "not_enough_energy":
			_show_toast("NOT ENOUGH ENERGY", C_ORANGE, 1.0)
		_audio.play("warning")
		return
	_audio.play("card")
	var card: Dictionary = res["card"]
	if int(card.get("dmg", 0)) > 0:
		_audio.play("hit")
	elif int(card.get("block", 0)) > 0 or int(card.get("block_per_link", 0)) > 0:
		_audio.play("block")
	elif int(card.get("heal", 0)) > 0:
		_audio.play("heal")
	if float(res.get("mult", 1.0)) >= 1.5:
		_audio.play("link")
	_update_combat_view(true)
	if str(eng.phase) == "won":
		call_deferred("_show_combat_overlay", true)
	elif str(eng.phase) == "lost":
		call_deferred("_show_combat_overlay", false)


func _on_end_turn_pressed() -> void:
	if eng == null or screen != "combat" or str(eng.phase) != "player":
		return
	_audio.play("tap")
	eng.end_turn()
	_update_combat_view(true)
	if str(eng.phase) == "won":
		_show_combat_overlay(true)
	elif str(eng.phase) == "lost":
		_show_combat_overlay(false)


func _show_combat_overlay(won: bool) -> void:
	if _overlay != null and is_instance_valid(_overlay):
		return
	if screen != "combat":
		return
	_audio.play("win" if won else "lose")
	_overlay = Control.new()
	_overlay.name = "CombatOverlay"
	_overlay.z_index = 60
	_content.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.03, 0.78)
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var accent: Color = C_GREEN if won else C_RED
	var panel := _make_panel(Color(0.04, 0.035, 0.095, 0.98), Color(accent.r, accent.g, accent.b, 0.85), 14, 2, 18, 16)
	panel.custom_minimum_size.x = 288
	center.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 7)
	panel.add_child(pv)
	var k := _kicker("COMBAT RESOLVED" if won else "SIGNAL LOST", accent)
	pv.add_child(k)
	var title := _make_label("TARGET PURGED" if won else "CONNECTION SEVERED", 22, accent, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color(accent.r, accent.g, accent.b, 0.28))
	pv.add_child(title)
	pv.add_child(_make_label(str(eng.enemy["name"]), 10, C_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))
	var summary := "TURNS %d   ·   HP %d/%d   ·   CR +%d" % [eng.turn, int(eng.player["hp"]), int(eng.player["max_hp"]), int(Data.ENEMIES[str(eng.enemy["id"])]["credits"])] if won else "TURNS %d   ·   HP 0/%d" % [eng.turn, int(eng.player["max_hp"])]
	pv.add_child(_make_label(summary, 8, C_AMBER if won else C_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))
	var btn := _mk_button("COLLECT SALVAGE" if won else "REBOOT", Vector2(0, 42), accent, true, 12)
	btn.name = "CombatConfirmButton"
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(_on_combat_overlay_confirm.bind(won))
	pv.add_child(btn)
	_buttons["combat_confirm"] = btn


func _on_combat_overlay_confirm(won: bool) -> void:
	_close_overlay()
	if eng == null:
		return
	if won:
		run.finish_combat(eng)
		if run.status == "reward":
			_show_reward()
		elif run.status == "safehouse":
			_show_safehouse()
		elif run.status == "victory":
			_handle_victory()
		else:
			_show_map()
	else:
		run.finish_combat(eng)
		_handle_defeat()


# ═════════════════════════════════════════════════════════════════════════════
# Rewards, relic cache, safehouse
# ═════════════════════════════════════════════════════════════════════════════

func _show_reward() -> void:
	_clear_content()
	screen = "reward"
	_backdrop.set_act(run.act)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(10, 8, 6)
	v.add_child(_make_hud(true, false))

	var edef: Dictionary = Data.ENEMIES[run.last_enemy]
	v.add_child(_kicker("ENCOUNTER CLEARED  ·  " + str(edef["name"]), C_GREEN))
	var title := _make_label("DATA SALVAGED", 25, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color(C_GREEN.r, C_GREEN.g, C_GREEN.b, 0.28))
	v.add_child(title)
	var gain: int = int(run.pending_reward.get("credits", 0))
	v.add_child(_make_label("+%d CREDITS" % gain, 13, C_AMBER, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_make_label("CHOOSE ONE PROTOCOL", _fs(9), C_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))

	var row_center := CenterContainer.new()
	v.add_child(row_center)
	var card_row := HBoxContainer.new()
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card_row.add_theme_constant_override("separation", 6)
	row_center.add_child(card_row)
	var cards: Array = run.pending_reward.get("cards", [])
	_reward_buttons.clear()
	for i in range(cards.size()):
		var cid: String = str(cards[i])
		var cv := CardViewScript.new()
		cv.high_contrast = state.high_contrast
		cv.larger_text = state.larger_text
		card_row.add_child(cv)
		cv.set_card(Data.card(cid, false), true, i, true, false)
		cv.pressed.connect(_on_reward_card_pressed.bind(i))
		_reward_buttons.append(cv)

	v.add_child(_spacer())
	var skip := _mk_button("SKIP PROTOCOL", Vector2(170, 36), C_MUTED, false, 10)
	skip.name = "SkipRewardButton"
	skip.pressed.connect(_on_reward_skip)
	var sc := CenterContainer.new()
	sc.add_child(skip)
	v.add_child(sc)
	_buttons["skip_reward"] = skip


func _on_reward_card_pressed(index: int) -> void:
	if run == null or run.status != "reward":
		return
	var cards: Array = run.pending_reward.get("cards", [])
	if index < 0 or index >= cards.size():
		return
	var cid: String = str(cards[index])
	var cname: String = str(Data.CARDS[cid]["name"])
	var taken: String = run.take_card(index)
	if taken == "":
		return
	_audio.play("coin")
	_show_toast("ADDED: " + cname, C_GREEN)
	_after_node_advance()


func _on_reward_skip() -> void:
	if run == null or run.status != "reward":
		return
	run.skip_card()
	_audio.play("tap")
	_after_node_advance()


func _after_node_advance() -> void:
	if run == null:
		_show_title()
		return
	match run.status:
		"relic":
			_show_relic()
		"safehouse":
			_show_safehouse()
		"victory":
			_handle_victory()
		"defeat":
			_handle_defeat()
		_:
			_show_map()


func _show_relic() -> void:
	_clear_content()
	screen = "relic"
	_backdrop.set_act(run.act)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(10, 8, 6)
	v.add_child(_make_hud(true, false))
	var last_def: Dictionary = Data.ENEMIES[run.last_enemy]
	var boss: bool = str(last_def["tier"]) == "boss"
	var accent: Color = C_PINK if boss else C_ORANGE
	v.add_child(_kicker("CORE DROP" if boss else "ELITE CACHE", accent))
	var title := _make_label("RECOVER A MODULE", 24, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color(accent.r, accent.g, accent.b, 0.30))
	v.add_child(title)
	v.add_child(_make_label("Install one permanent upgrade for this run.", _fs(9), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))

	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(center)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	center.add_child(row)
	_reward_buttons.clear()
	for i in range(run.pending_relics.size()):
		var rid: String = str(run.pending_relics[i])
		var rv := RelicViewScript.new()
		rv.high_contrast = state.high_contrast
		row.add_child(rv)
		rv.set_relic(rid, false, i, true)
		rv.pressed.connect(_on_relic_chosen.bind(i))
		_reward_buttons.append(rv)

	var skip := _mk_button("LEAVE IT", Vector2(170, 36), C_MUTED, false, 10)
	skip.name = "SkipRelicButton"
	skip.pressed.connect(_on_relic_skip)
	var sc := CenterContainer.new()
	sc.add_child(skip)
	v.add_child(sc)
	_buttons["skip_relic"] = skip


func _on_relic_chosen(index: int) -> void:
	if run == null or run.status != "relic":
		return
	var rid: String = run.take_relic(index)
	if rid == "":
		return
	_audio.play("coin")
	_show_toast("MODULE EQUIPPED: " + str(Data.RELICS[rid]["name"]), C_AMBER)
	_after_node_advance()


func _on_relic_skip() -> void:
	if run == null or run.status != "relic":
		return
	run.skip_relic()
	_audio.play("tap")
	_after_node_advance()


func _show_safehouse() -> void:
	if run == null:
		_show_title()
		return
	if _safehouse_upgrade_mode:
		_show_safehouse_upgrade()
		return
	_clear_content()
	screen = "safehouse"
	_backdrop.set_act(run.act)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(12, 10, 8)
	v.add_child(_make_hud(true, false))
	v.add_child(_kicker("ACT %s COMPLETE  ·  SAFEHOUSE" % _roman(run.act + 1), C_GREEN))
	var title := _make_label("BREATHE. REWIRE.", 25, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color(C_GREEN.r, C_GREEN.g, C_GREEN.b, 0.28))
	v.add_child(title)
	var story: String = "The lower grid sleeps. Somewhere above, the Spire keeps listening." if run.act == 0 else "You hold the Spire's keys. The Core is already awake — and it knows your handle."
	v.add_child(_make_label(story, _fs(10), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))
	var stats := _make_label("HP %d/%d   ·   CREDITS %d   ·   DECK %d   ·   MODULES %d" % [run.hp, run.max_hp, run.credits, run.deck.size(), run.relics.size()], 9, C_AMBER, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(stats)
	v.add_child(_spacer())

	var heal_amt: int = int(round(float(run.max_hp) * 0.25))
	var patch_b := _mk_button("PATCH SHELL\nHeal 25%s HP  (+%d)" % ["%", mini(heal_amt, run.max_hp - run.hp)], Vector2(0, 64), C_CYAN, false, 11)
	patch_b.name = "SafehouseRepairButton"
	patch_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	patch_b.pressed.connect(_on_safehouse_repair)
	v.add_child(patch_b)
	_buttons["safehouse_repair"] = patch_b

	var salvage_b := _mk_button("SALVAGE CACHE\n+35 Credits", Vector2(0, 64), C_AMBER, false, 11)
	salvage_b.name = "SafehouseSalvageButton"
	salvage_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	salvage_b.pressed.connect(_on_safehouse_salvage)
	v.add_child(salvage_b)
	_buttons["safehouse_salvage"] = salvage_b

	var upgrade_b := _mk_button("UPGRADE A PROTOCOL\nPermanently improve 1 card", Vector2(0, 64), C_PINK, true, 11)
	upgrade_b.name = "SafehouseUpgradeButton"
	upgrade_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade_b.pressed.connect(_on_safehouse_upgrade_mode)
	v.add_child(upgrade_b)
	_buttons["safehouse_upgrade"] = upgrade_b
	v.add_child(_spacer())
	v.add_child(_make_label("CHOOSE ONE — THEN THE NEXT ACT OPENS", 8, C_DIM, true, HORIZONTAL_ALIGNMENT_CENTER))


func _roman(n: int) -> String:
	var romans := ["0", "I", "II", "III"]
	return romans[clampi(n, 0, 3)]


func _on_safehouse_repair() -> void:
	if run == null or run.status != "safehouse":
		return
	_audio.play("heal")
	run.safehouse_repair()
	_show_toast("SHELL PATCHED", C_CYAN)
	_show_map()


func _on_safehouse_salvage() -> void:
	if run == null or run.status != "safehouse":
		return
	_audio.play("coin")
	run.safehouse_salvage()
	_show_toast("+35 CREDITS", C_AMBER)
	_show_map()


func _on_safehouse_upgrade_mode() -> void:
	if run == null or run.status != "safehouse":
		return
	_audio.play("select")
	_safehouse_upgrade_mode = true
	_show_safehouse_upgrade()


func _show_safehouse_upgrade() -> void:
	_clear_content()
	screen = "safehouse_upgrade"
	_backdrop.set_act(run.act)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)
	var v := _new_screen(8, 8, 6)
	v.add_child(_make_label("SAFEHOUSE  ·  WORKBENCH", 8, C_PINK, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_make_label("SELECT A PROTOCOL TO UPGRADE", 17, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_make_label("Cards already upgraded are dimmed. Preview shows the upgraded version.", _fs(8), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	sc.add_child(grid)
	_card_buttons.clear()
	for i in range(run.deck.size()):
		var entry: Dictionary = run.deck[i]
		var already: bool = bool(entry.get("upgraded", false))
		var preview: Dictionary = Data.card(str(entry["id"]), true) if not already else Data.card(str(entry["id"]), true)
		var cv := CardViewScript.new()
		cv.high_contrast = state.high_contrast
		cv.larger_text = state.larger_text
		grid.add_child(cv)
		cv.custom_minimum_size = Vector2(104, 148)
		cv.set_card(preview, not already, i, not already, true)
		if already:
			cv.modulate = Color(1.0, 1.0, 1.0, 0.38)
		cv.pressed.connect(_on_upgrade_card_pressed.bind(i))
		_card_buttons.append(cv)
	var back := _mk_button("BACK TO SAFEHOUSE", Vector2(0, 38), C_MUTED, false, 10)
	back.name = "SafehouseBackButton"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(_on_safehouse_upgrade_back)
	v.add_child(back)
	_buttons["safehouse_back"] = back


func _on_upgrade_card_pressed(deck_index: int) -> void:
	if run == null or run.status != "safehouse":
		return
	if deck_index < 0 or deck_index >= run.deck.size():
		return
	if bool(run.deck[deck_index].get("upgraded", false)):
		_show_toast("ALREADY UPGRADED", C_ORANGE, 1.0)
		_audio.play("warning")
		return
	var cname: String = str(Data.CARDS[str(run.deck[deck_index]["id"])]["name"])
	var ok: bool = run.safehouse_upgrade(deck_index)
	if not ok:
		return
	_safehouse_upgrade_mode = false
	_audio.play("heal")
	_show_toast("UPGRADED: " + cname, C_AMBER)
	_show_map()


func _on_safehouse_upgrade_back() -> void:
	_safehouse_upgrade_mode = false
	_audio.play("tap")
	_show_safehouse()


# ═════════════════════════════════════════════════════════════════════════════
# Victory / defeat
# ═════════════════════════════════════════════════════════════════════════════

func _handle_victory() -> void:
	if run == null:
		_show_title()
		return
	if not run.recorded:
		_last_meta = state.record_run(run, true, today_string())
	_audio.play("win")
	_show_victory()


func _handle_defeat() -> void:
	if run == null:
		_show_title()
		return
	if not run.recorded:
		_last_meta = state.record_run(run, false, today_string())
	_audio.play("lose")
	_show_defeat()


func _show_victory() -> void:
	_clear_content()
	screen = "victory"
	_backdrop.set_act(2)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(14, 12, 6)
	v.add_child(_kicker("ROOT ACCESS GRANTED  ·  ARCORLOGY ROOTED" if not run.daily else "DAILY BREACH COMPLETE", C_GREEN))
	var title := _make_label("THE CITY\nIS YOURS", 34, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(C_GREEN.r, C_GREEN.g, C_GREEN.b, 0.40))
	v.add_child(title)
	v.add_child(_make_label("By 04:17 the Aurora-9 core opens like a flower.\nEvery camera turns away. The ghosts own the dawn.", _fs(9), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(_spacer())

	var score_panel := _make_panel(Color(0.03, 0.03, 0.08, 0.88), Color(C_GREEN.r, C_GREEN.g, C_GREEN.b, 0.55), 12, 2, 14, 10)
	v.add_child(score_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	score_panel.add_child(sv)
	sv.add_child(_make_label("FINAL SCORE", 8, C_GREEN, true, HORIZONTAL_ALIGNMENT_CENTER))
	var score_lbl := _make_label(str(run.final_score(true)), 34, C_AMBER, true, HORIZONTAL_ALIGNMENT_CENTER)
	score_lbl.add_theme_constant_override("outline_size", 5)
	score_lbl.add_theme_color_override("font_outline_color", Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.28))
	sv.add_child(score_lbl)
	sv.add_child(_make_label("OPERATOR %s   ·   THREAT %d   ·   CREDITS %d" % [str(Data.OPERATORS[run.operator_id]["name"]), run.threat, run.credits], 8, C_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))
	sv.add_child(_make_label("NODES 12/12   ·   DECK %d (%d upgraded)   ·   MODULES %d" % [run.deck.size(), run.upgraded_count(), run.relics.size()], 8, C_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))

	_append_unlock_notes(v)

	if run.daily:
		v.add_child(_make_label("DAILY SCORE %d   ·   BEST %d" % [run.final_score(true), state.daily_best_score], 9, C_CYAN, true, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		v.add_child(_make_label("WINS %d   ·   BEST SCORE %d" % [state.wins, state.best_score], 9, C_AMBER, true, HORIZONTAL_ALIGNMENT_CENTER))

	v.add_child(_spacer())
	var again := _mk_button("RUN AGAIN", Vector2(0, 48), C_GREEN, true, 14)
	again.name = "VictoryAgainButton"
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.pressed.connect(_on_run_again)
	v.add_child(again)
	var title_b := _mk_button("TITLE", Vector2(0, 36), C_MUTED, false, 10)
	title_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_b.pressed.connect(_on_back_to_title)
	v.add_child(title_b)


func _show_defeat() -> void:
	_clear_content()
	screen = "defeat"
	_backdrop.set_act(run.act)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(14, 12, 6)
	v.add_child(_kicker("TRACE TERMINATED  ·  CONNECTION SEVERED", C_RED))
	var title := _make_label("FLATLINED", 38, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(C_RED.r, C_RED.g, C_RED.b, 0.42))
	v.add_child(title)
	var killer: String = str(Data.ENEMIES[run.defeated_by]["name"]) if Data.ENEMIES.has(run.defeated_by) else "THE ARCORLOGY"
	v.add_child(_make_label("Aurora-9 logged you out at %s.\nThe Spire remembers the shape of your breach." % killer, _fs(9), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(_spacer())

	var panel := _make_panel(Color(0.03, 0.03, 0.08, 0.88), Color(C_RED.r, C_RED.g, C_RED.b, 0.45), 12, 2, 14, 10)
	v.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 3)
	panel.add_child(pv)
	pv.add_child(_make_label("RUN REPORT", 8, C_RED, true, HORIZONTAL_ALIGNMENT_CENTER))
	var score: int = run.final_score(false)
	pv.add_child(_make_label("%d" % score, 32, C_AMBER, true, HORIZONTAL_ALIGNMENT_CENTER))
	pv.add_child(_make_label("SCORE", 7, C_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))
	pv.add_child(_make_label("ACT %s  ·  NODE %d/4  ·  NODES CLEARED %d/12" % [_roman(run.act + 1), mini(run.node + 1, 4), run.combats_won], 9, C_WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	pv.add_child(_make_label("OPERATOR %s  ·  THREAT %d  ·  DECK %d  ·  MODULES %d" % [str(Data.OPERATORS[run.operator_id]["name"]), run.threat, run.deck.size(), run.relics.size()], 8, C_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))
	pv.add_child(_make_label("BEST SCORE %d  ·  WINS %d" % [state.best_score, state.wins], 8, C_CYAN, true, HORIZONTAL_ALIGNMENT_CENTER))

	_append_unlock_notes(v)

	v.add_child(_tip_panel())
	v.add_child(_spacer())
	var again := _mk_button("RE-ENTER", Vector2(0, 48), C_PINK, true, 14)
	again.name = "DefeatAgainButton"
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.pressed.connect(_on_run_again)
	v.add_child(again)
	var title_b := _mk_button("TITLE", Vector2(0, 36), C_MUTED, false, 10)
	title_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_b.pressed.connect(_on_back_to_title)
	v.add_child(title_b)


func _append_unlock_notes(v: VBoxContainer) -> void:
	var newly: Array = _last_meta.get("newly_unlocked", [])
	for oid in newly:
		if str(oid) in ["mira", "hex"]:
			var defn: Dictionary = Data.OPERATORS[str(oid)]
			var n := _make_label("NEW OPERATOR UNLOCKED: %s — %s" % [str(defn["name"]), str(defn["role"])], 9, C_AMBER, true, HORIZONTAL_ALIGNMENT_CENTER, true)
			v.add_child(n)
	if state.wins > 0 and state.threat_max() > 0 and int(_last_meta.get("newly_unlocked", []).size()) == 0:
		pass


func _tip_panel() -> PanelContainer:
	var tips := [
		"TIP: Chain same-colour cards. A 4-Link doubles both damage and Block.",
		"TIP: Vulnerable adds 50% damage — open with Breach, then strike.",
		"TIP: Weaken cuts enemy damage by 25%. Veil is not just defense.",
		"TIP: Elites drop Modules. Their passive effects can define an entire run.",
		"TIP: Save Flux cards (amber) to bridge a colour change and refund Energy.",
	]
	var idx: int = (run.act * 3 + run.node + hash(run.seed_text)) % tips.size()
	idx = absi(idx) % tips.size()
	var p := _make_panel(Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.08), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.35), 9, 1, 10, 7)
	p.add_child(_make_label(tips[idx], _fs(8), C_CYAN, false, HORIZONTAL_ALIGNMENT_CENTER, true))
	return p


func _on_run_again() -> void:
	_audio.play("select")
	_selected_operator = "vex"
	if state.is_operator_unlocked(_selected_operator) and run != null:
		_selected_operator = run.operator_id
	_selected_threat = 0
	_show_operator_select()


# ═════════════════════════════════════════════════════════════════════════════
# Deck overlay
# ═════════════════════════════════════════════════════════════════════════════

func _show_deck(return_screen: String = "") -> void:
	if run == null:
		return
	if _overlay != null and is_instance_valid(_overlay):
		return
	_audio.play("tap")
	_overlay = Control.new()
	_overlay.name = "DeckOverlay"
	_overlay.z_index = 70
	_content.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.03, 0.90)
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var m := MarginContainer.new()
	_overlay.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := _make_label("PROTOCOL DECK  ·  %d CARDS  ·  %d UPGRADED" % [run.deck.size(), run.upgraded_count()], 13, C_CYAN, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_b := _mk_button("CLOSE", Vector2(64, 30), C_PINK, false, 9)
	close_b.name = "DeckCloseButton"
	close_b.pressed.connect(_close_overlay)
	head.add_child(close_b)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var cols: int = 3
	if size.x >= 430.0:
		cols = 4
	var grid := GridContainer.new()
	grid.columns = cols
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	sc.add_child(grid)
	for entry in run.deck:
		var card: Dictionary = Data.card(str(entry["id"]), bool(entry.get("upgraded", false)))
		var cv := CardViewScript.new()
		cv.high_contrast = state.high_contrast
		cv.larger_text = state.larger_text
		cv.custom_minimum_size = Vector2(104, 148)
		grid.add_child(cv)
		cv.set_card(card, true, -1, false, true)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ═════════════════════════════════════════════════════════════════════════════
# How to play
# ═════════════════════════════════════════════════════════════════════════════

func _show_howto(return_to: String = "title") -> void:
	_howto_return = return_to
	_clear_content()
	screen = "howto"
	_backdrop.set_act(-1)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(12, 8, 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)
	var back := _mk_button("< BACK", Vector2(64, 30), C_MUTED, false, 9)
	back.name = "HowToBackButton"
	back.pressed.connect(_on_back_to_title)
	head.add_child(back)
	var title := _make_label("HOW TO PLAY", 14, C_AMBER, true, HORIZONTAL_ALIGNMENT_RIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)

	# Colour legend.
	var legend := HBoxContainer.new()
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	legend.add_theme_constant_override("separation", 6)
	body.add_child(legend)
	for ck in ["R", "C", "A"]:
		var cd: Dictionary = Data.COLORS[ck]
		var p := _make_panel(Color(cd["rgb"].r, cd["rgb"].g, cd["rgb"].b, 0.14), Color(cd["rgb"].r, cd["rgb"].g, cd["rgb"].b, 0.7), 7, 1, 8, 5)
		var lv := VBoxContainer.new()
		lv.add_theme_constant_override("separation", 0)
		p.add_child(lv)
		lv.add_child(_make_label(str(cd["name"]), 9, cd["rgb"], true, HORIZONTAL_ALIGNMENT_CENTER))
		lv.add_child(_make_label(str(cd["role"]), 6, C_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))
		legend.add_child(p)

	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.selection_enabled = false
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt.custom_minimum_size.x = 300
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.add_theme_font_override("normal_font", FONT_R)
	rt.add_theme_font_override("bold_font", FONT_B)
	rt.add_theme_font_override("italics_font", FONT_R)
	rt.add_theme_font_size_override("normal_font_size", _fs(9))
	rt.add_theme_font_size_override("bold_font_size", _fs(9))
	rt.add_theme_color_override("default_color", Color(0.86, 0.89, 0.96))
	body.add_child(rt)
	rt.text = _howto_bbcode()

	var back2 := _mk_button("BACK", Vector2(0, 38), C_AMBER, false, 10)
	back2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back2.pressed.connect(_on_back_to_title)
	v.add_child(back2)


func _howto_bbcode() -> String:
	return "\n".join([
		"[color=#ffd23f][b]OBJECTIVE[/b][/color]",
		"You are a ghost breaching the Aurora-9 arcology. Cross [b]three Acts[/b], four encounters each: two normal targets, one elite, and one boss. Survive all twelve and the Core is yours.",
		"",
		"[color=#ff3b81][b]SYNC LINK — THE COLOUR CHAIN[/b][/color]",
		"Cards belong to three colours: [color=#ff3b81]Breach[/color] (damage and Vulnerable), [color=#2ee6ff]Veil[/color] (Block, draw and Weaken) and [color=#ffd23f]Flux[/color] (Energy and tempo).",
		"Playing a card sets the Link colour. Playing a card of the [b]same colour[/b] raises the Link count, up to 4: [b]x1.00 → x1.25 → x1.50 → x2.00[/b]. The multiplier boosts both damage and Block. A different colour resets the Link to x1.00 — so plan your hand as a chain, not a pile.",
		"",
		"[color=#2ee6ff][b]COMBAT TERMS[/b][/color]",
		"[b]Block[/b] absorbs damage until the start of your next turn. [b]Vulnerable[/b] makes a target take 50% more damage. [b]Weaken[/b] reduces damage dealt by 25%. [b]Burn X[/b] deals X damage each turn, ignoring Block. [b]Amplify[/b] adds damage to every attack hit. [b]Exhaust[/b] removes a card for the rest of the fight. [b]Powers[/b] stay active for the whole combat.",
		"The enemy's intent is shown above it. Some moves hit multiple times, buff it, or apply Weaken / Vulnerable / Burn — read it before you spend your last Energy.",
		"",
		"[color=#ffd23f][b]REWARDS, MODULES & SAFEHOUSES[/b][/color]",
		"After every victory choose one of three new protocol cards, or skip. Elites and bosses also drop a [b]Module[/b] — a permanent passive for the rest of the run. Between Acts you get one Safehouse choice: [b]Patch Shell[/b] (heal 25% HP), [b]Salvage Cache[/b] (+35 credits), or [b]Upgrade a Protocol[/b] (permanently improve one card).",
		"",
		"[color=#a47bff][b]OPERATORS[/b][/color]",
		"[b]VEX[/b] — balanced Breach/Veil starter; draws +1 card on turn 1.",
		"[b]MIRA[/b] — unlock by finishing one run; starts every combat with +2 Amplify.",
		"[b]HEX[/b] — unlock by winning one run; enemies start each combat with Burn 4 for 3 turns.",
		"",
		"[color=#2ee6ff][b]DAILY BREACH, THREAT & ACCESSIBILITY[/b][/color]",
		"[b]Daily Breach[/b] uses a date-locked seed: every player gets the same route, enemies and rewards for the day. [b]Threat levels[/b] unlock after your first win — each adds +16% enemy HP and +1 enemy damage.",
		"Settings include [b]Reduce Motion[/b], [b]High Contrast[/b] and [b]Larger Text[/b]. Run progress and best scores are saved on-device. Fully offline: no ads, no IAP, no account, no tracking.",
	])


# ═════════════════════════════════════════════════════════════════════════════
# Settings
# ═════════════════════════════════════════════════════════════════════════════

func _show_settings() -> void:
	_clear_content()
	screen = "settings"
	_backdrop.set_act(-1)
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)

	var v := _new_screen(14, 10, 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)
	var back := _mk_button("< BACK", Vector2(64, 30), C_MUTED, false, 9)
	back.name = "SettingsBackButton"
	back.pressed.connect(_on_back_to_title)
	head.add_child(back)
	var title := _make_label("SETTINGS", 14, C_PURPLE, true, HORIZONTAL_ALIGNMENT_RIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	v.add_child(_kicker("SYSTEM PREFERENCES", C_MUTED))
	v.add_child(_spacer())

	_add_toggle_row(v, "SOUND", "Procedural synth SFX", "sound_on", C_CYAN)
	_add_toggle_row(v, "REDUCE MOTION", "Calm the background and holograms", "reduce_motion", C_GREEN)
	_add_toggle_row(v, "HIGH CONTRAST", "Stronger borders and brighter accents", "high_contrast", C_AMBER)
	_add_toggle_row(v, "LARGER TEXT", "Bigger labels and card text", "larger_text", C_PINK)

	v.add_child(_spacer())
	var reset_b := _mk_button("RESET ALL PROGRESS", Vector2(0, 40), C_RED, false, 10)
	reset_b.name = "ResetProgressButton"
	reset_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_b.pressed.connect(_on_reset_pressed)
	v.add_child(reset_b)
	v.add_child(_make_label("NEON BREACH v1.0  ·  NO ACCOUNT  ·  NO ADS  ·  NO IAP", 7, C_DIM, true, HORIZONTAL_ALIGNMENT_CENTER))


func _add_toggle_row(v: VBoxContainer, label: String, desc: String, key: String, accent: Color) -> void:
	var p := _make_panel(Color(0.035, 0.03, 0.085, 0.88), Color(accent.r, accent.g, accent.b, 0.35), 9, 1, 10, 7)
	v.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	p.add_child(hb)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	hb.add_child(tv)
	tv.add_child(_make_label(label, 11, C_WHITE, true))
	tv.add_child(_make_label(desc, 7, C_MUTED, false))
	var on: bool = bool(state.get(key))
	var btn := _mk_button("ON" if on else "OFF", Vector2(64, 32), accent if on else C_MUTED, on, 9)
	btn.name = "Toggle_" + key
	btn.pressed.connect(_on_toggle_setting.bind(key))
	hb.add_child(btn)
	_buttons["toggle_" + key] = btn


func _on_toggle_setting(key: String) -> void:
	_audio.play("tap")
	match key:
		"sound_on":
			state.sound_on = not state.sound_on
			_audio.enabled = state.sound_on
		"reduce_motion":
			state.reduce_motion = not state.reduce_motion
			_backdrop.set_animate(not state.reduce_motion)
		"high_contrast":
			state.high_contrast = not state.high_contrast
			_backdrop.high_contrast = state.high_contrast
			_backdrop.queue_redraw()
		"larger_text":
			state.larger_text = not state.larger_text
	state.save_state()
	_show_settings()


func _on_reset_pressed() -> void:
	_audio.play("warning")
	if _overlay != null and is_instance_valid(_overlay):
		return
	_overlay = Control.new()
	_overlay.z_index = 80
	_content.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.03, 0.84)
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := _make_panel(Color(0.05, 0.045, 0.11, 0.98), Color(C_RED.r, C_RED.g, C_RED.b, 0.8), 12, 2, 16, 14)
	panel.custom_minimum_size.x = 270
	center.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	panel.add_child(pv)
	pv.add_child(_make_label("ERASE ALL PROGRESS?", 17, C_RED, true, HORIZONTAL_ALIGNMENT_CENTER))
	pv.add_child(_make_label("Wins, unlocks, best scores, daily streak and settings will be reset. This cannot be undone.", _fs(9), C_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pv.add_child(row)
	var keep := _mk_button("KEEP", Vector2(0, 38), C_CYAN, false, 11)
	keep.name = "ResetCancelButton"
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keep.pressed.connect(_close_overlay)
	row.add_child(keep)
	var erase := _mk_button("ERASE", Vector2(0, 38), C_RED, true, 11)
	erase.name = "ResetConfirmButton"
	erase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	erase.pressed.connect(_confirm_reset)
	row.add_child(erase)


func _confirm_reset() -> void:
	_close_overlay()
	state.reset_all()
	state.save_state()
	_audio.enabled = state.sound_on
	_backdrop.high_contrast = state.high_contrast
	_backdrop.set_animate(not state.reduce_motion)
	_show_toast("PROGRESS ERASED", C_RED)
	_show_settings()