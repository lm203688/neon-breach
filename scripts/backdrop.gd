extends Control
## Procedural synthwave skyline + perspective grid background.

const FONT_BOLD = preload("res://assets/fonts/Lato-Bold.ttf")

var act_index := -1
var animate := true
var high_contrast := false
var t := 0.0
var _buildings: Array = []
var _far_buildings: Array = []
var _specks: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_layout()
	set_process(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_build_layout()
		queue_redraw()


func _build_layout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99731
	_buildings = []
	_far_buildings = []
	_specks = []
	for layer in range(2):
		var arr: Array = []
		var x := -0.04
		while x < 1.06:
			var bw := rng.randf_range(0.045, 0.10) if layer == 0 else rng.randf_range(0.035, 0.085)
			var bh := rng.randf_range(0.10, 0.25) if layer == 0 else rng.randf_range(0.06, 0.16)
			var cols: Array = []
			for i in range(5):
				for j in range(4):
					if rng.randf() < (0.28 if layer == 0 else 0.16):
						cols.append([i, j, rng.randi_range(0, 2)])
			arr.append({"x": x, "w": bw, "h": bh, "ant": rng.randf() < 0.28, "cols": cols, "seed": rng.randf()})
			x += bw + rng.randf_range(0.008, 0.03)
		if layer == 0:
			_far_buildings = arr
		else:
			_buildings = arr
	for i in range(54):
		_specks.append({"x": rng.randf(), "y": rng.randf_range(0.02, 0.62), "r": rng.randf_range(0.5, 1.6), "p": rng.randf_range(0.0, 6.28), "c": rng.randi_range(0, 2)})


func set_act(index: int) -> void:
	act_index = index
	queue_redraw()


func set_animate(on: bool) -> void:
	animate = on
	set_process(on)
	queue_redraw()


func _process(delta: float) -> void:
	if animate and not reduce_motion_flag():
		t += delta
		queue_redraw()


func reduce_motion_flag() -> bool:
	return not animate


func _palette() -> Dictionary:
	if act_index >= 0 and act_index < 3:
		var p: Array = [
			{"top": Color("#070714"), "mid": Color("#140d2e"), "horizon": Color("#3a0b3e"), "a": Color("#ff3b81"), "b": Color("#2ee6ff"), "c": Color("#ffd23f")},
			{"top": Color("#04101a"), "mid": Color("#082534"), "horizon": Color("#20205c"), "a": Color("#2ee6ff"), "b": Color("#7a5cff"), "c": Color("#ffd23f")},
			{"top": Color("#090312"), "mid": Color("#1c0626"), "horizon": Color("#4a0a2a"), "a": Color("#ff3b81"), "b": Color("#ff9d3f"), "c": Color("#2ee6ff")},
		]
		return p[act_index]
	return {"top": Color("#05050f"), "mid": Color("#110d2b"), "horizon": Color("#2a1147"), "a": Color("#ff3b81"), "b": Color("#2ee6ff"), "c": Color("#ffd23f")}


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 2.0 or h < 2.0:
		return
	var pal := _palette()
	var horizon: float = h * 0.655
	var boost: float = 1.25 if high_contrast else 1.0

	# Layered sky gradient.
	draw_rect(Rect2(0, 0, w, h), pal["top"])
	var bands := 26
	for i in range(bands):
		var f: float = float(i) / float(bands - 1)
		var col: Color
		if f < 0.62:
			col = pal["top"].lerp(pal["mid"], f / 0.62)
		else:
			col = pal["mid"].lerp(pal["horizon"], (f - 0.62) / 0.38)
		draw_rect(Rect2(0, f * horizon, w, horizon / float(bands) + 1.0), col)

	# Retro sun / core glow behind the horizon.
	var sun_x: float = w * 0.5
	var sun_y: float = horizon - h * 0.085
	var sun_r: float = min(w, h) * 0.17
	for i in range(7, 0, -1):
		var rr: float = sun_r * (1.0 + float(i) * 0.42)
		var a: float = 0.016 * float(8 - i) * boost
		draw_circle(Vector2(sun_x, sun_y), rr, Color(pal["a"].r, pal["a"].g, pal["a"].b, a))
	draw_circle(Vector2(sun_x, sun_y), sun_r, Color(pal["a"].r, pal["a"].g, pal["a"].b, 0.18 * boost))
	draw_circle(Vector2(sun_x, sun_y), sun_r * 0.72, Color(pal["c"].r, pal["c"].g, pal["c"].b, 0.16 * boost))
	# Horizontal slices through the sun.
	for i in range(5):
		var sy: float = sun_y + sun_r * (0.15 + 0.17 * float(i))
		var sh: float = max(1.0, h * 0.003 + float(i) * max(1.0, h * 0.0012))
		draw_rect(Rect2(sun_x - sun_r * 1.2, sy, sun_r * 2.4, sh), Color(pal["mid"].r, pal["mid"].g, pal["mid"].b, 0.9))

	# Stars / drifting dust.
	for sp in _specks:
		var tw: float = 0.55 + 0.45 * sin(t * 1.4 + float(sp["p"]))
		var col: Color = pal["b"] if int(sp["c"]) == 0 else (pal["c"] if int(sp["c"]) == 1 else Color(1, 0.9, 0.98))
		draw_circle(Vector2(float(sp["x"]) * w, float(sp["y"]) * h), float(sp["r"]), Color(col.r, col.g, col.b, 0.45 * tw))

	# Far skyline.
	for b in _far_buildings:
		var bx: float = float(b["x"]) * w
		var bw: float = float(b["w"]) * w
		var bh: float = float(b["h"]) * h
		var by: float = horizon - bh
		draw_rect(Rect2(bx, by, bw, bh + 2.0), Color(0.045, 0.045, 0.10, 0.88))
		draw_line(Vector2(bx, by), Vector2(bx + bw, by), Color(pal["b"].r, pal["b"].g, pal["b"].b, 0.22), 1.0)
		for c in b["cols"]:
			if c[2] == 0:
				draw_rect(Rect2(bx + bw * (0.12 + 0.21 * int(c[0])), by + bh * (0.15 + 0.22 * int(c[1])), max(1.0, bw * 0.10), max(1.0, bh * 0.06)), Color(pal["b"].r, pal["b"].g, pal["b"].b, 0.20))

	# Near skyline.
	for b in _buildings:
		var bx2: float = float(b["x"]) * w
		var bw2: float = float(b["w"]) * w
		var bh2: float = float(b["h"]) * h
		var by2: float = horizon - bh2
		draw_rect(Rect2(bx2, by2, bw2, bh2 + 2.0), Color(0.022, 0.022, 0.055, 0.97))
		# Neon roof trim and edge light.
		draw_line(Vector2(bx2, by2), Vector2(bx2 + bw2, by2), Color(pal["a"].r, pal["a"].g, pal["a"].b, 0.62), 1.4)
		draw_line(Vector2(bx2 + bw2, by2), Vector2(bx2 + bw2, horizon), Color(pal["b"].r, pal["b"].g, pal["b"].b, 0.15), 1.0)
		if bool(b["ant"]):
			var ax: float = bx2 + bw2 * 0.68
			draw_line(Vector2(ax, by2), Vector2(ax, by2 - h * 0.035), Color(pal["a"].r, pal["a"].g, pal["a"].b, 0.7), 1.2)
			draw_circle(Vector2(ax, by2 - h * 0.037), 1.6, Color(pal["a"].r, pal["a"].g, pal["a"].b, 0.9))
		for c in b["cols"]:
			var win_col: Color = pal["b"] if int(c[2]) == 0 else (pal["a"] if int(c[2]) == 1 else pal["c"])
			var wx: float = bx2 + bw2 * (0.13 + 0.20 * int(c[0]))
			var wy: float = by2 + bh2 * (0.14 + 0.19 * int(c[1]))
			var wa: float = 0.28 + 0.15 * sin(t * 0.9 + float(b["seed"]) * 9.0 + float(c[0]))
			draw_rect(Rect2(wx, wy, max(1.2, bw2 * 0.09), max(1.5, bh2 * 0.055)), Color(win_col.r, win_col.g, win_col.b, clamp(wa, 0.08, 0.7)))

	# Perspective floor.
	var floor_col: Color = pal["top"].lerp(Color(0.02, 0.01, 0.06), 0.5)
	draw_rect(Rect2(0, horizon, w, h - horizon), floor_col)
	for i in range(11):
		var f2: float = float(i) / 10.0
		var y: float = horizon + (h - horizon) * (f2 * f2)
		var a2: float = (0.30 + 0.55 * f2) * boost
		draw_line(Vector2(0, y), Vector2(w, y), Color(pal["a"].r, pal["a"].g, pal["a"].b, clamp(a2 * 0.45, 0.0, 0.75)), 1.0 + f2 * 0.9)
	# Animated horizontal grid lines moving toward the viewer.
	if animate:
		for k in range(4):
			var p: float = fmod(t * 0.22 + float(k) * 0.25, 1.0)
			var yy: float = horizon + (h - horizon) * (p * p)
			draw_line(Vector2(0, yy), Vector2(w, yy), Color(pal["b"].r, pal["b"].g, pal["b"].b, 0.10 + 0.16 * p), 1.0)
	# Converging vertical lines.
	var vanishing := Vector2(w * 0.5, horizon)
	for i in range(-7, 8):
		var bx3: float = w * 0.5 + float(i) * w * 0.14
		draw_line(vanishing, Vector2(bx3, h), Color(pal["b"].r, pal["b"].g, pal["b"].b, 0.16 * boost), 1.0)
	draw_line(Vector2(0, horizon), Vector2(w, horizon), Color(pal["c"].r, pal["c"].g, pal["c"].b, 0.50 * boost), 1.2)

	# Scanlines.
	var sl: Color = Color(0, 0, 0, 0.14 if high_contrast else 0.085)
	var y2 := 0.0
	while y2 < h:
		draw_line(Vector2(0, y2), Vector2(w, y2), sl, 1.0)
		y2 += 3.0
	# Moving scan bar.
	if animate:
		var scan_y: float = fmod(t * 26.0, h + 80.0) - 40.0
		draw_rect(Rect2(0, scan_y, w, 26.0), Color(pal["b"].r, pal["b"].g, pal["b"].b, 0.025))
	# Bottom fade for legibility.
	for i in range(6):
		var fa: float = float(i) / 5.0
		draw_rect(Rect2(0, h * (0.80 + 0.04 * float(i)), w, h * 0.04 + 1.0), Color(0.01, 0.01, 0.03, 0.12 * fa))