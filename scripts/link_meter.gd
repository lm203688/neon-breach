extends Control
## Draws the SYNC LINK chain meter: colour, 4 link pips and current multiplier.

const Data = preload("res://scripts/data.gd")
const FONT_BOLD = preload("res://assets/fonts/Lato-Bold.ttf")
const FONT_REG = preload("res://assets/fonts/Lato-Regular.ttf")

var color_key := ""
var link_count := 0
var multiplier := 1.0
var max_multiplier := 2.0
var next_multiplier := 1.25
var high_contrast := false
var pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 44)
	resized.connect(queue_redraw)


func set_state(p_color: String, p_count: int, p_mult: float, p_max_mult: float = 2.0, p_next_mult: float = 1.25) -> void:
	if p_color != color_key or p_count != link_count:
		pulse = 1.0
	color_key = p_color
	link_count = p_count
	multiplier = p_mult
	max_multiplier = p_max_mult
	next_multiplier = p_next_mult
	queue_redraw()


func _process(delta: float) -> void:
	if pulse > 0.0:
		pulse = max(0.0, pulse - delta * 2.5)
		queue_redraw()


func _hex(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(6):
		var a: float = PI / 6.0 + float(i) * TAU / 6.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	pts.append(pts[0])
	return pts


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 10.0 or h < 10.0:
		return
	var active: bool = color_key != "" and link_count > 0
	var accent: Color = Data.COLORS[color_key]["rgb"] if active else Color(0.55, 0.60, 0.75)
	if high_contrast and active:
		accent = accent.lightened(0.18)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.03, 0.085, 0.90)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.55 if active else 0.25)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	draw_style_box(sb, Rect2(0, 0, w, h))

	# Left labels.
	draw_string(FONT_BOLD, Vector2(10, 15), "SYNC LINK", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(accent.r, accent.g, accent.b, 0.95))
	var chain_txt: String = "BUILD A COLOUR CHAIN"
	if active:
		chain_txt = str(Data.COLORS[color_key]["name"]) + " CHAIN"
	draw_string(FONT_BOLD, Vector2(10, 31), chain_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.95, 0.99))

	# Four hex pips.
	var pips_w: float = 4.0 * 20.0
	var start_x: float = w * 0.50 - pips_w * 0.5 + 10.0
	var cy: float = h * 0.5
	for i in range(4):
		var c := Vector2(start_x + 10.0 + float(i) * 20.0, cy)
		var filled: bool = i < link_count
		if filled:
			var size_r: float = 7.5 + pulse * 1.6
			for g in range(3, 0, -1):
				var pts_glow := _hex(c, size_r + float(g) * 1.5)
				draw_polyline(pts_glow, Color(accent.r, accent.g, accent.b, 0.10), 3.0, true)
			draw_colored_polygon(_hex(c, size_r), accent)
			draw_polyline(_hex(c, size_r), Color(1, 1, 1, 0.72), 1.0, true)
		else:
			draw_polyline(_hex(c, 7.0), Color(0.55, 0.60, 0.75, 0.45), 1.2, true)

	# Right multiplier.
	var mult_txt: String = "x%.2f" % multiplier if active else "x1.00"
	var mcol: Color = accent if active else Color(0.60, 0.64, 0.78)
	draw_string(FONT_BOLD, Vector2(w - 78, 28), mult_txt, HORIZONTAL_ALIGNMENT_RIGHT, 68, 18, mcol)
	var sub_txt: String = "MAX x%.2f" % max_multiplier if link_count >= 4 else ("NEXT x%.2f" % next_multiplier if active else "SAME COLOUR")
	draw_string(FONT_REG, Vector2(w - 78, 40), sub_txt, HORIZONTAL_ALIGNMENT_RIGHT, 68, 6, Color(0.72, 0.76, 0.90, 0.82))