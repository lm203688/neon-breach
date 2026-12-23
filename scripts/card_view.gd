extends Button
## A drawn neon protocol card. Used in hand, rewards, deck viewer and safehouse.

const Data = preload("res://scripts/data.gd")
const FONT_BOLD = preload("res://assets/fonts/Lato-Bold.ttf")
const FONT_REG = preload("res://assets/fonts/Lato-Regular.ttf")

var card_data: Dictionary = {}
var playable := true
var interactive := true
var hovered := false
var pressed_down := false
var index := -1
var high_contrast := false
var larger_text := false
var compact := false


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	flat = true
	text = ""
	clip_contents = false
	custom_minimum_size = Vector2(108, 152)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(_on_resized)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	_on_resized()


func _on_resized() -> void:
	pivot_offset = size * 0.5
	queue_redraw()


func set_card(card: Dictionary, p_playable: bool = true, p_index: int = -1, p_interactive: bool = true, p_compact: bool = false) -> void:
	card_data = card
	playable = p_playable
	index = p_index
	interactive = p_interactive
	compact = p_compact
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if interactive:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		modulate = Color(1, 1, 1, 1) if playable else Color(0.56, 0.59, 0.72, 1.0)
	else:
		modulate = Color(1, 1, 1, 1)
		hovered = false
		scale = Vector2.ONE
	queue_redraw()


func _on_mouse_entered() -> void:
	if not interactive:
		return
	hovered = true
	if is_inside_tree():
		scale = Vector2(1.035, 1.035)
	z_index = 5 if hovered else 0
	queue_redraw()


func _on_mouse_exited() -> void:
	hovered = false
	pressed_down = false
	scale = Vector2.ONE
	z_index = 0
	queue_redraw()


func _on_button_down() -> void:
	if interactive:
		pressed_down = true
		queue_redraw()


func _on_button_up() -> void:
	pressed_down = false
	queue_redraw()


func _style(rect: Rect2, bg: Color, border: Color, bw: int, radius: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, rect)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 4.0 or h < 4.0:
		return
	var bg := Color(0.045, 0.040, 0.10, 0.98)
	if card_data.is_empty():
		_style(Rect2(1, 1, w - 2, h - 2), bg, Color(0.3, 0.35, 0.5), 1, 10)
		return
	var color_key: String = str(card_data.get("color", "C"))
	var cdef: Dictionary = Data.COLORS[color_key]
	var accent: Color = cdef["rgb"]
	var dark_accent: Color = cdef["dark"]
	var rarity: String = str(card_data.get("rarity", "common"))
	var rcol: Color = Data.RARITY_COLORS.get(rarity, Color(0.8, 0.85, 0.95))
	var is_up: bool = bool(card_data.get("upgraded", false))
	if high_contrast:
		accent = accent.lightened(0.18)
		rcol = rcol.lightened(0.15)
	var border: Color = accent if playable else Color(accent.r, accent.g, accent.b, 0.42)
	if hovered and interactive:
		border = accent.lightened(0.25)

	# Outer glow.
	var glow_alpha: float = (0.24 if (hovered and interactive) else 0.12) if playable else 0.05
	var glow := StyleBoxFlat.new()
	glow.bg_color = Color(accent.r, accent.g, accent.b, 0.0)
	glow.border_color = Color(accent.r, accent.g, accent.b, glow_alpha)
	glow.set_border_width_all(3)
	glow.set_corner_radius_all(14)
	draw_style_box(glow, Rect2(-2, -2, w + 4, h + 4))

	# Body.
	_style(Rect2(1, 1, w - 2, h - 2), bg, border, 2, 11)
	# Inner side gradient tint strip.
	draw_rect(Rect2(4, h * 0.50, w - 8, h * 0.48), Color(dark_accent.r, dark_accent.g, dark_accent.b, 0.28))
	# Top accent bar.
	draw_rect(Rect2(10, 4, w - 20, 2.5), Color(accent.r, accent.g, accent.b, 0.95))
	# Inner fine border.
	if is_up:
		_style(Rect2(4, 4, w - 8, h - 8), Color(0, 0, 0, 0), Color(1.0, 0.92, 0.62, 0.75), 1, 8)
	else:
		_style(Rect2(4, 4, w - 8, h - 8), Color(0, 0, 0, 0), Color(rcol.r, rcol.g, rcol.b, 0.22), 1, 8)

	# Cost orb.
	var orb := Vector2(18, 19)
	draw_circle(orb, 11.0, Color(0.03, 0.03, 0.08, 0.98))
	draw_circle(orb, 10.0, accent.darkened(0.18))
	draw_arc(orb, 10.0, 0, TAU, 22, accent.lightened(0.25), 1.5, true)
	var cost_txt: String = str(int(card_data.get("cost", 0)))
	draw_string(FONT_BOLD, Vector2(9, 23.5), cost_txt, HORIZONTAL_ALIGNMENT_CENTER, 18, 12, Color(0.03, 0.03, 0.08))

	# Type badge top-right.
	var badge: String = Data.card_short_type(card_data)
	draw_string(FONT_BOLD, Vector2(w - 38, 19), badge, HORIZONTAL_ALIGNMENT_RIGHT, 30, 8, Color(accent.r, accent.g, accent.b, 0.95))

	# Name.
	var name_font_size: int = 11 if not compact else 10
	if larger_text:
		name_font_size += 1
	var disp_name: String = Data.card_name(card_data)
	var ncol: Color = Color(1.0, 0.94, 0.98) if is_up else Color(0.95, 0.96, 1.0)
	draw_string(FONT_BOLD, Vector2(6, 39), disp_name, HORIZONTAL_ALIGNMENT_CENTER, w - 12, name_font_size, ncol)

	# Art window.
	var art_rect := Rect2(8, 46, w - 16, 34)
	_style(art_rect, Color(dark_accent.r, dark_accent.g, dark_accent.b, 0.55), Color(accent.r, accent.g, accent.b, 0.45), 1, 5)
	_draw_art(Vector2(w * 0.5, 63), accent, color_key, str(card_data.get("type", "SKILL")))

	# Rarity pips.
	var pips := 1
	if rarity == "uncommon":
		pips = 2
	elif rarity == "rare":
		pips = 3
	for i in range(pips):
		var px: float = w * 0.5 + (float(i) - float(pips - 1) * 0.5) * 7.0
		draw_circle(Vector2(px, 85.5), 1.7, Color(rcol.r, rcol.g, rcol.b, 0.95))

	# Description.
	var desc: String = Data.card_description(str(card_data["id"]), is_up)
	var fsize: int = 8
	if larger_text:
		fsize = 9
	if compact:
		fsize = 8
	var text_y: float = 97.0
	var avail_h: float = h - text_y - 12.0
	var max_lines: int = max(1, int(avail_h / (float(fsize) + 2.8)))
	draw_multiline_string(FONT_REG, Vector2(7, text_y), desc, HORIZONTAL_ALIGNMENT_CENTER, w - 14, fsize, max_lines, Color(0.86, 0.89, 0.96, 0.96))

	# Footer rarity.
	var rar_label: String = rarity.to_upper()
	if is_up:
		rar_label = "UPGRADED"
	draw_string(FONT_BOLD, Vector2(6, h - 4), rar_label, HORIZONTAL_ALIGNMENT_CENTER, w - 12, 6, Color(rcol.r, rcol.g, rcol.b, 0.85))

	# Selection lift indicator.
	if pressed_down and interactive:
		draw_rect(Rect2(6, h - 3, w - 12, 2), Color(accent.r, accent.g, accent.b, 0.9))


func _draw_art(c: Vector2, accent: Color, color_key: String, type: String) -> void:
	var hot: Color = accent.lightened(0.35)
	if type == "ATTACK":
		# Reaper blade / slash.
		var blade := PackedVector2Array([
			c + Vector2(-15, 11), c + Vector2(-9, 6), c + Vector2(10, -13),
			c + Vector2(15, -14), c + Vector2(14, -8), c + Vector2(-5, 10), c + Vector2(-10, 12),
		])
		draw_colored_polygon(blade, Color(accent.r, accent.g, accent.b, 0.9))
		draw_polyline(PackedVector2Array([c + Vector2(-11, 3), c + Vector2(1, 9), c + Vector2(-8, 11)]), Color(1, 0.95, 0.98, 0.9), 1.6, true)
		draw_line(c + Vector2(5, 12), c + Vector2(14, 13), Color(hot.r, hot.g, hot.b, 0.95), 2.0)
		draw_line(c + Vector2(-16, 4), c + Vector2(-4, -8), Color(hot.r, hot.g, hot.b, 0.55), 1.2)
		# Color signature tip.
		if color_key == "R":
			draw_line(c + Vector2(-18, -12), c + Vector2(-10, -4), Color(hot.r, hot.g, hot.b, 0.75), 1.5)
			draw_line(c + Vector2(-15, -15), c + Vector2(-7, -7), Color(hot.r, hot.g, hot.b, 0.45), 1.2)
		elif color_key == "A":
			draw_polyline(PackedVector2Array([c + Vector2(10, -15), c + Vector2(14, -8), c + Vector2(10, -8), c + Vector2(16, 0)]), hot, 1.5, true)
		else:
			draw_arc(c + Vector2(0, 0), 15.0, -0.8, 0.55, 10, Color(hot.r, hot.g, hot.b, 0.4), 1.2, true)
	elif type == "POWER":
		# Chip / daemon diamond.
		var chip := PackedVector2Array([c + Vector2(-12, 0), c + Vector2(0, -13), c + Vector2(12, 0), c + Vector2(0, 13)])
		draw_polyline(PackedVector2Array([chip[0], chip[1], chip[2], chip[3], chip[0]]), hot, 1.8, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6)]), Color(accent.r, accent.g, accent.b, 0.8))
		for i in range(-1, 2):
			draw_line(c + Vector2(float(i) * 6, -16), c + Vector2(float(i) * 6, -12), Color(hot.r, hot.g, hot.b, 0.9), 1.2)
			draw_line(c + Vector2(float(i) * 6, 12), c + Vector2(float(i) * 6, 16), Color(hot.r, hot.g, hot.b, 0.9), 1.2)
	else:
		# Shield / skill hex.
		var pts := PackedVector2Array()
		for i in range(6):
			var a: float = PI / 6.0 + float(i) * TAU / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * 13.0)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[5], pts[0]]), hot, 1.8, true)
		draw_circle(c, 5.5, Color(accent.r, accent.g, accent.b, 0.85))
		draw_circle(c, 2.2, Color(0.05, 0.04, 0.12, 0.95))
		if color_key == "A":
			draw_polyline(PackedVector2Array([c + Vector2(-16, -7), c + Vector2(-11, 0), c + Vector2(-16, 7)]), Color(hot.r, hot.g, hot.b, 0.75), 1.4, true)
			draw_polyline(PackedVector2Array([c + Vector2(16, -7), c + Vector2(11, 0), c + Vector2(16, 7)]), Color(hot.r, hot.g, hot.b, 0.75), 1.4, true)
		elif color_key == "C":
			draw_arc(c, 16.0, -2.4, -0.8, 8, Color(hot.r, hot.g, hot.b, 0.55), 1.2, true)
			draw_arc(c, 16.0, 0.8, 2.4, 8, Color(hot.r, hot.g, hot.b, 0.55), 1.2, true)