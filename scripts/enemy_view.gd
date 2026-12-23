extends Control
## Animated neon enemy hologram with intent, HP, block and status readouts.

const FONT_BOLD = preload("res://assets/fonts/Lato-Bold.ttf")
const FONT_REG = preload("res://assets/fonts/Lato-Regular.ttf")

var enemy: Dictionary = {}
var intent: Dictionary = {}
var high_contrast := false
var t := 0.0
var animate := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func set_enemy(p_enemy: Dictionary, p_intent: Dictionary) -> void:
	enemy = p_enemy
	intent = p_intent
	queue_redraw()


func set_intent(p_intent: Dictionary) -> void:
	intent = p_intent
	queue_redraw()


func _process(delta: float) -> void:
	if animate and not enemy.is_empty():
		t += delta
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
	if w < 10.0 or h < 10.0:
		return
	if enemy.is_empty():
		return
	var tint: Color = enemy.get("tint", Color("#2ee6ff"))
	if high_contrast:
		tint = tint.lightened(0.18)
	var is_boss: bool = str(enemy.get("tier", "")) == "boss"
	var is_elite: bool = str(enemy.get("tier", "")) == "elite"
	var accent_alt := Color("#ffd23f") if is_boss else (Color("#ff9d3f") if is_elite else Color("#ff3b81"))
	var cx: float = w * 0.5
	var cy: float = h * 0.52
	var R: float = min(w * 0.16, h * 0.235)

	# Holographic floor rings.
	var floor_y: float = cy + R * 1.18
	for i in range(3):
		var rx: float = R * (1.25 + 0.28 * float(i)) + sin(t * 1.3 + float(i)) * 2.0
		draw_arc(Vector2(cx, floor_y), rx, PI + 0.15, TAU - 0.15, 26, Color(tint.r, tint.g, tint.b, 0.18 - 0.04 * float(i)), 1.2, true)

	# Rotating targeting rings.
	for i in range(3):
		var rad: float = R * (1.42 + 0.22 * float(i))
		var spd: float = 0.45 if i % 2 == 0 else -0.35
		var a0: float = t * spd + float(i) * 1.3
		var seg := 14 + i * 4
		var arc_col: Color = tint if i == 0 else (accent_alt if i == 1 else Color(0.70, 0.60, 1.0))
		for k in range(3 if i == 0 else 2):
			var start: float = a0 + float(k) * TAU / float(3 if i == 0 else 2)
			draw_arc(Vector2(cx, cy), rad, start, start + 0.6 + 0.12 * float(i), 10, Color(arc_col.r, arc_col.g, arc_col.b, 0.34), 1.4, true)
		# Tick marks.
		if i == 0:
			for k in range(12):
				var ta: float = float(k) * TAU / 12.0 + a0 * 0.4
				var p1: Vector2 = Vector2(cx, cy) + Vector2(cos(ta), sin(ta)) * (rad - 4.0)
				var p2: Vector2 = Vector2(cx, cy) + Vector2(cos(ta), sin(ta)) * (rad + 4.0)
				draw_line(p1, p2, Color(tint.r, tint.g, tint.b, 0.26), 1.0)

	# Back glow.
	for i in range(4, 0, -1):
		draw_circle(Vector2(cx, cy), R * (0.75 + 0.12 * float(i)), Color(tint.r, tint.g, tint.b, 0.022 * float(5 - i)))

	# Hologram scan bands inside silhouette.
	_draw_glyph(Vector2(cx, cy), R, tint, accent_alt, str(enemy.get("glyph", "probe")))
	# Glitch slices drifting across.
	for i in range(3):
		var gy: float = cy + R * (-0.84 + 0.74 * float(i)) + sin(t * 2.1 + float(i) * 2.3) * 3.0
		var gw: float = R * (0.55 + 0.45 * abs(sin(t * 1.7 + float(i))))
		var gx: float = cx - gw * 0.5 + sin(t * 1.1 + float(i) * 1.9) * R * 0.18
		var gcol: Color = tint if i % 2 == 0 else accent_alt
		draw_rect(Rect2(gx, gy, gw, 1.6), Color(gcol.r, gcol.g, gcol.b, 0.34))

	# Enemy name (ticker style).
	var name_txt: String = str(enemy.get("name", "UNKNOWN"))
	var name_fs: int = 13 if not is_boss else 13
	draw_string(FONT_BOLD, Vector2(8, 15), name_txt, HORIZONTAL_ALIGNMENT_CENTER, w - 16, name_fs, Color(1.0, 0.95, 0.98))
	var tier_txt: String = str(enemy.get("tier", "normal")).to_upper()
	var tier_col: Color = accent_alt
	draw_string(FONT_BOLD, Vector2(8, 25), "// " + tier_txt + " //", HORIZONTAL_ALIGNMENT_CENTER, w - 16, 7, Color(tier_col.r, tier_col.g, tier_col.b, 0.9))

	# Intent pill.
	var intent_txt: String = "Calculating..."
	if not intent.is_empty():
		intent_txt = str(intent.get("text", ""))
		var iname: String = str(intent.get("name", ""))
		if iname != "":
			intent_txt = iname + " · " + intent_txt
	var pill_w: float = min(w - 28.0, max(150.0, FONT_BOLD.get_string_size(intent_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 26.0))
	var pill_rect := Rect2(cx - pill_w * 0.5, 32, pill_w, 20)
	_style(pill_rect, Color(0.03, 0.03, 0.08, 0.88), Color(accent_alt.r, accent_alt.g, accent_alt.b, 0.78), 1, 10)
	draw_string(FONT_BOLD, Vector2(pill_rect.position.x, 45.5), intent_txt, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 8, Color(accent_alt.r, accent_alt.g, accent_alt.b, 0.98))

	# Status pills.
	var status_items: Array = []
	if int(enemy.get("weak", 0)) > 0:
		status_items.append(["WEAK %d" % int(enemy["weak"]), Color("#ffd23f")])
	if int(enemy.get("vuln", 0)) > 0:
		status_items.append(["VULN %d" % int(enemy["vuln"]), Color("#ff7a59")])
	if int(enemy.get("burn_turns", 0)) > 0:
		status_items.append(["BURN %d (%d)" % [int(enemy["burn_dmg"]), int(enemy["burn_turns"])], Color("#ff3b81")])
	if int(enemy.get("str", 0)) > 0:
		status_items.append(["AMP +%d" % int(enemy["str"]), Color("#ff9d3f")])
	var sx: float = 12.0
	var sy: float = h - 62.0
	for item in status_items:
		var stxt: String = str(item[0])
		var scol: Color = item[1]
		var sw: float = FONT_BOLD.get_string_size(stxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 14.0
		if sx + sw > w - 10.0:
			break
		_style(Rect2(sx, sy, sw, 15), Color(scol.r, scol.g, scol.b, 0.14), Color(scol.r, scol.g, scol.b, 0.7), 1, 7)
		draw_string(FONT_BOLD, Vector2(sx, sy + 10.5), stxt, HORIZONTAL_ALIGNMENT_CENTER, sw, 7, scol.lightened(0.2))
		sx += sw + 5.0

	# HP bar.
	var bar_x: float = w * 0.10
	var bar_y: float = h - 41.0
	var bar_w: float = w * 0.80
	var bar_h: float = 9.0
	_style(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.03, 0.03, 0.08, 0.94), Color(1, 1, 1, 0.22), 1, 4)
	var hp_pct: float = clamp(float(int(enemy.get("hp", 0))) / max(1.0, float(int(enemy.get("max_hp", 1)))), 0.0, 1.0)
	if hp_pct > 0.0:
		var fill_col: Color = Color("#ff3b81") if hp_pct > 0.3 else Color("#ff6b4a")
		for i in range(3):
			draw_rect(Rect2(bar_x + 1.5, bar_y + 1.5 + float(i) * 2.2, (bar_w - 3.0) * hp_pct, 2.0), fill_col.lightened(0.08 * float(i)))
	# Block bar.
	if int(enemy.get("block", 0)) > 0:
		var blk_pct: float = min(1.0, float(int(enemy["block"])) / float(max(1, int(enemy.get("max_hp", 1)))))
		draw_rect(Rect2(bar_x + 1.5, bar_y - 4.0, (bar_w - 3.0) * blk_pct, 2.5), Color("#2ee6ff"))

	# HP numbers + shield badge.
	draw_string(FONT_BOLD, Vector2(bar_x, h - 8.0), "HP %d/%d" % [int(enemy.get("hp", 0)), int(enemy.get("max_hp", 1))], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.93, 0.95, 1.0))
	if int(enemy.get("block", 0)) > 0:
		draw_string(FONT_BOLD, Vector2(bar_x, h - 8.0), "BLOCK %d" % int(enemy["block"]), HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 8, Color("#2ee6ff"))


func _glow_line(a: Vector2, b: Vector2, col: Color, width: float, glow: float = 1.0) -> void:
	for i in range(3, 0, -1):
		draw_line(a, b, Color(col.r, col.g, col.b, 0.10 * glow), width + float(i) * width * 1.9)
	draw_line(a, b, Color(col.r, col.g, col.b, 0.96), width)


func _poly(pts: Array, c: Vector2, R: float, col: Color, width: float, closed: bool = true, fill_alpha: float = 0.0) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(c + Vector2(float(p[0]), float(p[1])) * R)
	if fill_alpha > 0.0 and arr.size() >= 3:
		draw_colored_polygon(arr, Color(col.r, col.g, col.b, fill_alpha))
	var path := PackedVector2Array()
	for p in arr:
		path.append(p)
	if closed and arr.size() > 0:
		path.append(arr[0])
	for i in range(3, 0, -1):
		draw_polyline(path, Color(col.r, col.g, col.b, 0.08), width + float(i) * width * 1.8, true)
	draw_polyline(path, Color(col.r, col.g, col.b, 0.92), width, true)


func _draw_glyph(c: Vector2, R: float, tint: Color, alt: Color, glyph: String) -> void:
	var w: float = max(2.0, R * 0.065)
	match glyph:
		"probe":
			_poly([Vector2(0, -0.95), Vector2(0.85, 0), Vector2(0, 0.95), Vector2(-0.85, 0)], c, R, tint, w, true, 0.09)
			draw_circle(c, R * 0.26, Color(0.04, 0.04, 0.10, 0.95))
			draw_arc(c, R * 0.26, 0, TAU, 22, alt, w, true)
			draw_circle(c, R * 0.10, alt)
			_glow_line(c + Vector2(-R, 0), c + Vector2(-R * 1.25, 0), tint, w * 0.7)
			_glow_line(c + Vector2(R, 0), c + Vector2(R * 1.25, 0), tint, w * 0.7)
		"drone":
			_poly([Vector2(-0.55, -0.75), Vector2(0.55, -0.75), Vector2(0.9, -0.1), Vector2(0.6, 0.7), Vector2(-0.6, 0.7), Vector2(-0.9, -0.1)], c, R, tint, w, true, 0.08)
			_poly([Vector2(-1.35, -0.35), Vector2(-0.7, -0.2), Vector2(-0.7, 0.2), Vector2(-1.35, 0.35)], c, R, alt, w * 0.8, true, 0.1)
			_poly([Vector2(1.35, -0.35), Vector2(0.7, -0.2), Vector2(0.7, 0.2), Vector2(1.35, 0.35)], c, R, alt, w * 0.8, true, 0.1)
			draw_circle(c, R * 0.22, Color(0.04, 0.04, 0.10, 0.95))
			draw_arc(c, R * 0.22, 0, TAU, 18, alt, w, true)
			draw_circle(c, R * 0.08, alt)
		"runner":
			_poly([Vector2(0, -1.0), Vector2(0.85, 0.75), Vector2(0, 0.42), Vector2(-0.85, 0.75)], c, R, tint, w, true, 0.09)
			_poly([Vector2(-0.35, -0.2), Vector2(0.55, -0.55), Vector2(0.15, 0.15), Vector2(-0.45, 0.55)], c, R, alt, w * 0.75, true, 0.15)
			_glow_line(c + Vector2(-R * 1.3, R * 0.55), c + Vector2(R * 1.3, R * 0.55), tint, w * 0.7)
		"turret":
			_poly([Vector2(-0.75, -0.45), Vector2(0.75, -0.45), Vector2(0.75, 0.7), Vector2(-0.75, 0.7)], c, R, tint, w, true, 0.08)
			draw_rect(Rect2(c.x - R * 0.18, c.y - R * 0.95, R * 0.36, R * 0.65), Color(0.04, 0.04, 0.1, 0.9))
			_glow_line(c + Vector2(0, -R * 0.95), c + Vector2(0, -R * 1.32), alt, w * 1.2)
			draw_circle(c + Vector2(0, -R * 0.05), R * 0.24, Color(0.04, 0.04, 0.10, 0.95))
			draw_arc(c + Vector2(0, -R * 0.05), R * 0.24, 0, TAU, 20, alt, w, true)
			draw_circle(c + Vector2(0, -R * 0.05), R * 0.09, alt)
		"frame":
			_poly([Vector2(-0.95, -0.80), Vector2(0.95, -0.80), Vector2(0.95, 0.85), Vector2(-0.95, 0.85)], c, R, tint, w, true, 0.08)
			_poly([Vector2(-0.62, -0.50), Vector2(0.62, -0.50), Vector2(0.62, 0.55), Vector2(-0.62, 0.55)], c, R, alt, w * 0.75, true, 0.0)
			_glow_line(c + Vector2(-R * 0.5, -R * 0.15), c + Vector2(-R * 0.2, -R * 0.15), alt, w)
			_glow_line(c + Vector2(R * 0.2, -R * 0.15), c + Vector2(R * 0.5, -R * 0.15), alt, w)
			_glow_line(c + Vector2(-R * 0.25, R * 0.25), c + Vector2(R * 0.25, R * 0.25), tint, w * 0.8)
			_glow_line(c + Vector2(-R * 1.0, -R * 0.85), c + Vector2(-R * 1.35, -R * 0.35), tint, w * 0.8)
			_glow_line(c + Vector2(R * 1.0, -R * 0.85), c + Vector2(R * 1.35, -R * 0.35), tint, w * 0.8)
		"warden":
			_poly([Vector2(-0.95, 0.85), Vector2(-0.95, -0.45), Vector2(-0.55, -0.95), Vector2(0.55, -0.95), Vector2(0.95, -0.45), Vector2(0.95, 0.85)], c, R, tint, w, true, 0.09)
			for i in range(-1, 2):
				_glow_line(c + Vector2(float(i) * R * 0.42, -R * 0.70), c + Vector2(float(i) * R * 0.42, R * 0.82), alt if i == 0 else tint, w * (1.0 if i == 0 else 0.7))
			draw_circle(c + Vector2(0, -R * 0.10), R * 0.30, Color(0.04, 0.04, 0.10, 0.95))
			draw_arc(c + Vector2(0, -R * 0.10), R * 0.30, 0, TAU, 24, alt, w, true)
			_glow_line(c + Vector2(-R * 0.16, -R * 0.10), c + Vector2(R * 0.16, -R * 0.10), alt, w)
		"hunter":
			_poly([Vector2(0, -1.0), Vector2(0.85, 0.55), Vector2(0, 0.25), Vector2(-0.85, 0.55)], c, R, tint, w, true, 0.09)
			draw_arc(c, R * 0.55, 0, TAU, 26, alt, w * 0.8, true)
			_glow_line(c + Vector2(-R * 1.15, 0), c + Vector2(R * 1.15, 0), alt, w * 0.7)
			_glow_line(c + Vector2(0, -R * 1.2), c + Vector2(0, R * 1.05), alt, w * 0.7)
			draw_circle(c, R * 0.12, alt)
		"mimic":
			_poly([Vector2(-0.85, -0.75), Vector2(0.85, -0.75), Vector2(0, 0.55)], c, R, tint, w, true, 0.08)
			_poly([Vector2(-0.85, 0.75), Vector2(0.85, 0.75), Vector2(0, -0.55)], c, R, alt, w * 0.8, true, 0.06)
			draw_circle(c, R * 0.18, Color(0.04, 0.04, 0.10, 0.95))
			draw_circle(c, R * 0.08, alt)
		"weaver":
			draw_arc(c, R * 0.92, 0, TAU, 26, tint, w, true)
			draw_arc(c, R * 0.58, 0, TAU, 22, alt, w * 0.8, true)
			draw_circle(c, R * 0.22, Color(0.04, 0.04, 0.10, 0.95))
			for i in range(6):
				var a: float = float(i) * TAU / 6.0 + 0.3
				_glow_line(c + Vector2(cos(a), sin(a)) * R * 0.22, c + Vector2(cos(a), sin(a)) * R * 0.92, tint if i % 2 == 0 else alt, w * 0.7)
			draw_circle(c, R * 0.10, alt)
		"censor":
			_poly([Vector2(-0.95, -0.55), Vector2(0.95, -0.55), Vector2(0.72, 0.62), Vector2(0, 0.92), Vector2(-0.72, 0.62)], c, R, tint, w, true, 0.08)
			for i in range(-1, 2):
				_glow_line(c + Vector2(float(i) * R * 0.42, -R * 0.32), c + Vector2(float(i) * R * 0.42, R * 0.55), alt, w * 0.85)
			draw_circle(c + Vector2(0, 0.05), R * 0.29, Color(0.04, 0.04, 0.10, 0.95))
			draw_arc(c + Vector2(0, 0.05), R * 0.29, 0, TAU, 22, alt, w, true)
			draw_circle(c + Vector2(0, 0.05), R * 0.10, alt)
		"oracle":
			_poly([Vector2(0, -0.98), Vector2(0.9, 0), Vector2(0, 0.98), Vector2(-0.9, 0)], c, R, tint, w, true, 0.07)
			_poly([Vector2(0, -0.60), Vector2(0.52, 0), Vector2(0, 0.60), Vector2(-0.52, 0)], c, R, alt, w * 0.8, true, 0.0)
			draw_circle(c, R * 0.20, Color(0.04, 0.04, 0.10, 0.96))
			draw_circle(c, R * 0.10, alt)
			for i in range(3):
				var a2: float = float(i) * TAU / 3.0 - PI * 0.5 + sin(t * 0.8) * 0.4
				draw_circle(c + Vector2(cos(a2), sin(a2)) * R * 1.18, R * 0.07, alt)
		"shade":
			_poly([Vector2(0, -0.95), Vector2(0.80, 0), Vector2(0, 0.95), Vector2(-0.80, 0)], c, R, tint, w, true, 0.09)
			draw_circle(c + Vector2(R * 0.10, 0), R * 0.46, Color(0.04, 0.04, 0.10, 0.94))
			draw_arc(c + Vector2(R * 0.10, 0), R * 0.46, -1.5, 1.5, 18, alt, w, true)
			_glow_line(c + Vector2(-R * 0.9, -R * 0.75), c + Vector2(-R * 0.35, -R * 0.35), tint, w * 0.7)
		"seraph":
			_poly([Vector2(-0.55, -0.3), Vector2(-1.4, -0.85), Vector2(-1.1, -0.2), Vector2(-1.5, 0.25), Vector2(-0.55, 0.25)], c, R, tint, w * 0.8, true, 0.10)
			_poly([Vector2(0.55, -0.3), Vector2(1.4, -0.85), Vector2(1.1, -0.2), Vector2(1.5, 0.25), Vector2(0.55, 0.25)], c, R, tint, w * 0.8, true, 0.10)
			draw_circle(c + Vector2(0, -0.08), R * 0.42, Color(0.04, 0.04, 0.10, 0.95))
			draw_arc(c + Vector2(0, -0.08), R * 0.42, 0, TAU, 22, alt, w, true)
			draw_arc(c + Vector2(0, -0.08), R * 0.62, PI, TAU, 16, alt, w * 0.7, true)
			draw_circle(c + Vector2(0, -0.08), R * 0.13, alt)
		"executor":
			_poly([Vector2(0, -0.95), Vector2(0.82, 0), Vector2(0, 0.95), Vector2(-0.82, 0)], c, R, tint, w, true, 0.08)
			_glow_line(c + Vector2(-R * 0.48, -R * 0.48), c + Vector2(R * 0.48, R * 0.48), alt, w * 1.1)
			_glow_line(c + Vector2(R * 0.48, -R * 0.48), c + Vector2(-R * 0.48, R * 0.48), tint, w * 0.8)
			draw_circle(c, R * 0.16, Color(0.04, 0.04, 0.10, 0.95))
			draw_circle(c, R * 0.07, alt)
		"herald":
			_poly([Vector2(0, -0.95), Vector2(0.95, 0.7), Vector2(0, 0.38), Vector2(-0.95, 0.7)], c, R, tint, w, true, 0.09)
			for i in range(5):
				var a3: float = -PI * 0.5 + (float(i) - 2.0) * 0.42
				_glow_line(c + Vector2(0, -R * 0.65), c + Vector2(cos(a3), sin(a3)) * R * 1.32, alt if i % 2 == 0 else tint, w * 0.7)
			draw_circle(c, R * 0.20, Color(0.04, 0.04, 0.10, 0.95))
			draw_circle(c, R * 0.09, alt)
		_:  # archon
			_poly([Vector2(0, -1.0), Vector2(0.95, -0.25), Vector2(0.80, 0.82), Vector2(0, 1.0), Vector2(-0.80, 0.82), Vector2(-0.95, -0.25)], c, R, tint, w, true, 0.09)
			for i in range(-1, 2):
				draw_circle(c + Vector2(float(i) * R * 0.42, -R * 0.10), R * 0.14, Color(0.04, 0.04, 0.10, 0.96))
				draw_arc(c + Vector2(float(i) * R * 0.42, -R * 0.10), R * 0.14, 0, TAU, 14, alt, w * 0.8, true)
				draw_circle(c + Vector2(float(i) * R * 0.42, -R * 0.10), R * 0.055, alt)
			_glow_line(c + Vector2(-R * 0.65, R * 0.48), c + Vector2(R * 0.65, R * 0.48), tint, w)
			for i in range(3):
				var sa: float = -PI * 0.5 + (float(i) - 1.0) * 0.8
				_glow_line(c + Vector2(cos(sa), sin(sa)) * R * 0.95, c + Vector2(cos(sa), sin(sa)) * R * 1.28, alt, w * 0.9)