extends Button
## Drawn relic ("module") tile for rewards and the HUD.

const Data = preload("res://scripts/data.gd")
const FONT_BOLD = preload("res://assets/fonts/Lato-Bold.ttf")
const FONT_REG = preload("res://assets/fonts/Lato-Regular.ttf")

var relic_id := ""
var interactive := true
var compact := false
var high_contrast := false
var hovered := false
var index := -1


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	flat = true
	text = ""
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))


func set_relic(id: String, p_compact: bool = false, p_index: int = -1, p_interactive: bool = true) -> void:
	relic_id = id
	compact = p_compact
	index = p_index
	interactive = p_interactive
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if not interactive:
		modulate = Color(1, 1, 1, 1)
	custom_minimum_size = Vector2(40, 40) if compact else Vector2(150, 108)
	queue_redraw()


func _on_hover(on: bool) -> void:
	if not interactive:
		return
	hovered = on
	scale = Vector2(1.03, 1.03) if on else Vector2.ONE
	pivot_offset = size * 0.5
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
	var defn: Dictionary = Data.RELICS.get(relic_id, {})
	if defn.is_empty():
		return
	var accent := Color("#ffd23f")
	var rarity: String = str(defn.get("rarity", "common"))
	if rarity == "uncommon":
		accent = Color("#2ee6ff")
	elif rarity == "rare":
		accent = Color("#ff3b81")
	if high_contrast:
		accent = accent.lightened(0.18)
	if compact:
		draw_circle(Vector2(w * 0.5, h * 0.5), w * 0.48, Color(0.035, 0.035, 0.085, 0.96))
		draw_arc(Vector2(w * 0.5, h * 0.5), w * 0.46, 0, TAU, 26, Color(accent.r, accent.g, accent.b, 0.85), 1.6, true)
		_draw_glyph(Vector2(w * 0.5, h * 0.5), w * 0.28, accent, str(defn.get("glyph", "chip")))
		return
	var border: Color = accent.lightened(0.2) if hovered else Color(accent.r, accent.g, accent.b, 0.72)
	var glow := StyleBoxFlat.new()
	glow.bg_color = Color(0, 0, 0, 0)
	glow.border_color = Color(accent.r, accent.g, accent.b, 0.20 if hovered else 0.10)
	glow.set_border_width_all(3)
	glow.set_corner_radius_all(14)
	draw_style_box(glow, Rect2(-2, -2, w + 4, h + 4))
	_style(Rect2(1, 1, w - 2, h - 2), Color(0.045, 0.04, 0.10, 0.97), border, 2, 11)
	draw_rect(Rect2(10, 4, w - 20, 2), Color(accent.r, accent.g, accent.b, 0.9))
	# Icon bay on the left.
	_style(Rect2(10, 18, 38, 38), Color(accent.r, accent.g, accent.b, 0.10), Color(accent.r, accent.g, accent.b, 0.55), 1, 8)
	_draw_glyph(Vector2(29, 37), 12.5, accent, str(defn.get("glyph", "chip")))
	# Name and rarity.
	draw_string(FONT_BOLD, Vector2(54, 27), str(defn["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w - 62, 9, Color(1.0, 0.95, 0.99))
	draw_string(FONT_BOLD, Vector2(54, 40), rarity.to_upper() + " MODULE", HORIZONTAL_ALIGNMENT_LEFT, w - 62, 6, Color(accent.r, accent.g, accent.b, 0.9))
	# Description.
	draw_multiline_string(FONT_REG, Vector2(10, 70), str(defn.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, w - 20, 8, 4, Color(0.85, 0.88, 0.96, 0.96))
	draw_string(FONT_BOLD, Vector2(10, h - 7), "TAP TO EQUIP", HORIZONTAL_ALIGNMENT_CENTER, w - 20, 7, Color(accent.r, accent.g, accent.b, 0.82))


func _draw_glyph(c: Vector2, r: float, col: Color, glyph: String) -> void:
	var hot: Color = col.lightened(0.3)
	match glyph:
		"shield":
			var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, -r * 0.55), c + Vector2(r * 0.72, r * 0.35), c + Vector2(0, r), c + Vector2(-r * 0.72, r * 0.35), c + Vector2(-r * 0.85, -r * 0.55)])
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[5], pts[0]]), hot, max(1.5, r * 0.14), true)
			draw_line(c + Vector2(0, -r * 0.45), c + Vector2(0, r * 0.45), Color(col.r, col.g, col.b, 0.8), max(1.0, r * 0.10))
		"bolt":
			draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.15, -r), c + Vector2(-r * 0.55, r * 0.10), c + Vector2(-r * 0.02, r * 0.10), c + Vector2(-r * 0.18, r), c + Vector2(r * 0.55, -r * 0.15), c + Vector2(r * 0.05, -r * 0.15)]), hot)
		"blade":
			draw_line(c + Vector2(-r * 0.8, r * 0.8), c + Vector2(r * 0.8, -r * 0.8), hot, max(1.8, r * 0.18))
			draw_line(c + Vector2(-r * 0.7, r * 0.15), c + Vector2(-r * 0.15, r * 0.7), Color(col.r, col.g, col.b, 0.85), max(1.2, r * 0.12))
		"card":
			draw_rect(Rect2(c.x - r * 0.65, c.y - r * 0.85, r * 1.3, r * 1.7), Color(0, 0, 0, 0), false, 1.5)
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.65, -r * 0.85), c + Vector2(r * 0.65, -r * 0.85), c + Vector2(r * 0.65, r * 0.85), c + Vector2(-r * 0.65, r * 0.85), c + Vector2(-r * 0.65, -r * 0.85)]), hot, max(1.4, r * 0.12), true)
			draw_line(c + Vector2(-r * 0.35, 0), c + Vector2(r * 0.35, 0), Color(col.r, col.g, col.b, 0.85), max(1.0, r * 0.10))
		"link":
			draw_arc(c + Vector2(-r * 0.32, 0), r * 0.48, 0, TAU, 16, hot, max(1.5, r * 0.14), true)
			draw_arc(c + Vector2(r * 0.32, 0), r * 0.48, 0, TAU, 16, hot, max(1.5, r * 0.14), true)
		"thorn":
			for i in range(3):
				var a: float = -PI * 0.5 + float(i) * TAU / 3.0
				draw_line(c, c + Vector2(cos(a), sin(a)) * r, hot, max(1.4, r * 0.13))
				draw_circle(c + Vector2(cos(a), sin(a)) * r, r * 0.16, Color(col.r, col.g, col.b, 0.9))
			draw_circle(c, r * 0.22, hot)
		"heart":
			draw_circle(c + Vector2(-r * 0.32, -r * 0.18), r * 0.44, hot)
			draw_circle(c + Vector2(r * 0.32, -r * 0.18), r * 0.44, hot)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.72, r * 0.04), c + Vector2(r * 0.72, r * 0.04), c + Vector2(0, r * 0.86)]), hot)
		"battery":
			draw_rect(Rect2(c.x - r * 0.55, c.y - r * 0.8, r * 1.1, r * 1.6), Color(0, 0, 0, 0), false, 1.5)
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.8), c + Vector2(r * 0.55, -r * 0.8), c + Vector2(r * 0.55, r * 0.8), c + Vector2(-r * 0.55, r * 0.8), c + Vector2(-r * 0.55, -r * 0.8)]), hot, max(1.4, r * 0.12), true)
			draw_rect(Rect2(c.x - r * 0.25, c.y - r * 0.92, r * 0.5, r * 0.16), hot)
			draw_rect(Rect2(c.x - r * 0.36, c.y - r * 0.42, r * 0.72, r * 0.4), Color(col.r, col.g, col.b, 0.9))
		"echo":
			for i in range(3):
				draw_arc(c, r * (0.35 + 0.25 * float(i)), -1.2, 1.2, 14, Color(col.r, col.g, col.b, 0.9 - 0.22 * float(i)), max(1.4, r * 0.13), true)
			draw_circle(c + Vector2(-r * 0.3, 0), r * 0.16, hot)
		_:  # chip
			draw_polyline(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0), c + Vector2(0, -r)]), hot, max(1.5, r * 0.13), true)
			draw_circle(c, r * 0.32, Color(col.r, col.g, col.b, 0.9))