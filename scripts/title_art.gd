extends Control
## Neon emblem used on the title screen and to render the 1024px app icon.

var animate := true
var t := 0.0
var high_contrast := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(animate)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _process(delta: float) -> void:
	if animate:
		t += delta
		queue_redraw()


func set_animate(on: bool) -> void:
	animate = on
	set_process(on)
	queue_redraw()


func _hex_points(center: Vector2, radius: float, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(6):
		var a: float = rot + float(i) * TAU / 6.0
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts


func _closed_poly(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p)
	out.append(pts[0])
	return out


func _glow_poly(pts: PackedVector2Array, col: Color, width: float, glow: float = 1.0) -> void:
	var closed := _closed_poly(pts)
	for i in range(4, 0, -1):
		draw_polyline(closed, Color(col.r, col.g, col.b, 0.08 * glow), width + float(i) * width * 1.6, true)
	draw_polyline(closed, Color(col.r, col.g, col.b, 0.95), width, true)


func _glow_line(a: Vector2, b: Vector2, col: Color, width: float, glow: float = 1.0) -> void:
	for i in range(3, 0, -1):
		draw_line(a, b, Color(col.r, col.g, col.b, 0.10 * glow), width + float(i) * width * 1.8)
	draw_line(a, b, Color(col.r, col.g, col.b, 0.96), width)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 4.0 or h < 4.0:
		return
	var c := Vector2(w * 0.5, h * 0.5)
	var s: float = min(w, h) * 0.5
	var boost: float = 1.25 if high_contrast else 1.0
	var cyan := Color("#2ee6ff")
	var pink := Color("#ff3b81")
	var amber := Color("#ffd23f")

	# Halo.
	for i in range(6, 0, -1):
		draw_circle(c, s * (0.52 + 0.075 * float(i)), Color(pink.r, pink.g, pink.b, 0.012 * float(7 - i) * boost))
	# Rotating decorative rings.
	var ring_rot := t * 0.18 if animate else 0.0
	for layer in range(3):
		var pts: PackedVector2Array = []
		var radius: float = s * (0.90 - 0.11 * float(layer))
		var segments := 6
		for i in range(segments + 1):
			var a: float = ring_rot * (1.0 if layer % 2 == 0 else -1.0) + float(i) * TAU / float(segments) + float(layer) * 0.52
			pts.append(c + Vector2(cos(a), sin(a)) * radius)
		var col: Color = cyan if layer == 0 else (pink if layer == 1 else Color(0.65, 0.45, 1.0))
		var wid: float = max(2.0, s * 0.022 * (1.0 - 0.2 * float(layer)))
		for i in range(3, 0, -1):
			draw_polyline(pts, Color(col.r, col.g, col.b, 0.10 * boost), wid + float(i) * wid * 1.6, true)
		draw_polyline(pts, Color(col.r, col.g, col.b, 0.92), wid, true)

	# Main split hexagon: left magenta, right cyan with a breach gap at top and bottom.
	var radius := s * 0.63
	var hex_pts := _hex_points(c, radius, -PI / 2.0)
	# Draw each edge separately so we can colour by side.
	for i in range(6):
		var p1: Vector2 = hex_pts[i]
		var p2: Vector2 = hex_pts[(i + 1) % 6]
		# Skip a small gap on the top and bottom vertices to form the breach split.
		var mid: Vector2 = (p1 + p2) * 0.5
		var col2: Color = pink if mid.x < c.x else cyan
		var q1: Vector2 = p1.lerp(p2, 0.06)
		var q2: Vector2 = p1.lerp(p2, 0.94)
		_glow_line(q1, q2, col2, max(3.0, s * 0.035), boost)

	# Inner dark core.
	draw_circle(c, radius * 0.72, Color(0.035, 0.03, 0.09, 0.96))
	# Inner triangle circuit.
	var tri := PackedVector2Array([
		c + Vector2(0, -radius * 0.52),
		c + Vector2(radius * 0.46, radius * 0.34),
		c + Vector2(-radius * 0.46, radius * 0.34),
	])
	_glow_poly(tri, Color(0.70, 0.52, 1.0), max(2.0, s * 0.018), boost)

	# Central breach lightning / keyhole.
	var bolt := PackedVector2Array([
		c + Vector2(-radius * 0.10, -radius * 0.50),
		c + Vector2(radius * 0.20, -radius * 0.12),
		c + Vector2(radius * 0.02, -radius * 0.10),
		c + Vector2(radius * 0.16, radius * 0.38),
		c + Vector2(-radius * 0.22, radius * 0.02),
		c + Vector2(-radius * 0.02, -radius * 0.02),
	])
	for i in range(3, 0, -1):
		draw_colored_polygon(bolt, Color(amber.r, amber.g, amber.b, 0.14 * boost))
	draw_colored_polygon(bolt, Color(amber.r, amber.g, amber.b, 0.96))
	draw_polyline(_closed_poly(bolt), Color(1.0, 0.97, 0.78, 0.95), max(1.0, s * 0.008), true)

	# Circuit traces with nodes.
	var nodes := [
		[c + Vector2(-radius * 0.98, 0), c + Vector2(-radius * 1.18, 0), cyan],
		[c + Vector2(radius * 0.98, 0), c + Vector2(radius * 1.18, 0), pink],
		[c + Vector2(-radius * 0.49, -radius * 0.85), c + Vector2(-radius * 0.65, -radius * 1.06), amber],
		[c + Vector2(radius * 0.49, radius * 0.85), c + Vector2(radius * 0.65, radius * 1.06), amber],
	]
	for n in nodes:
		_glow_line(n[0], n[1], n[2], max(2.0, s * 0.02), boost)
		draw_circle(n[1], max(3.0, s * 0.035), Color(0.04, 0.035, 0.10))
		draw_arc(n[1], max(3.0, s * 0.035), 0, TAU, 18, n[2], max(2.0, s * 0.018), true)

	# Glitch ticks.
	for i in range(4):
		var gy: float = c.y + radius * (-0.55 + 0.36 * float(i)) + sin(t * 1.8 + float(i)) * s * 0.01
		var gw: float = radius * (0.18 + 0.05 * float(i % 2))
		var gx: float = c.x - radius * 0.95 if i % 2 == 0 else c.x + radius * 0.62
		draw_rect(Rect2(gx, gy, gw, max(1.5, s * 0.012)), Color(cyan.r, cyan.g, cyan.b, 0.55 if i % 2 == 0 else 0.0))
		if i % 2 == 1:
			draw_rect(Rect2(gx, gy, gw, max(1.5, s * 0.012)), Color(pink.r, pink.g, pink.b, 0.55))

	# Tiny subtitle notches around the ring.
	for i in range(12):
		var a2: float = float(i) * TAU / 12.0 + ring_rot * 0.4
		var p: Vector2 = c + Vector2(cos(a2), sin(a2)) * s * 0.81
		draw_circle(p, max(1.0, s * 0.010), Color(1, 1, 1, 0.42))