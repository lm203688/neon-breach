extends SceneTree
# Renders the 1024x1024 App icon from the in-game neon emblem and synthwave palette.
const TitleArtScript = preload("res://scripts/title_art.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets")
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)

	var bg := ColorRect.new()
	bg.size = Vector2(1024, 1024)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5, 0.5);
	float d = length(p);
	vec3 inner = vec3(0.105, 0.055, 0.235);
	vec3 outer = vec3(0.012, 0.010, 0.045);
	vec3 col = mix(inner, outer, smoothstep(0.06, 0.70, d));
	col += vec3(0.24, 0.10, 0.05) * smoothstep(0.60, 0.0, length(p));
	col += vec3(0.00, 0.16, 0.24) * smoothstep(0.46, 0.0, length(p - vec2(-0.36, 0.20)));
	col += vec3(0.24, 0.02, 0.13) * smoothstep(0.46, 0.0, length(p - vec2(0.36, -0.20)));
	// horizon grid
	float horizon = 0.73;
	if (UV.y > horizon) {
		float z = (UV.y - horizon) / (1.0 - horizon);
		float lx = (UV.x - 0.5) / max(0.05, z * 0.9 + 0.18);
		float vline = smoothstep(0.035, 0.0, abs(fract(lx * 3.0 + 0.5) - 0.5));
		float hline = smoothstep(0.030, 0.0, abs(fract(pow(z, 1.4) * 7.0) - 0.5));
		float g = max(vline, hline) * (1.0 - z * 0.55);
		col += vec3(0.55, 0.12, 0.42) * g * 0.42;
	}
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	col += vec3(grain * 0.016);
	COLOR = vec4(col, 1.0);
}
"""
	mat.shader = sh
	bg.material = mat
	vp.add_child(bg)

	var art := TitleArtScript.new()
	art.position = Vector2(88, 88)
	art.size = Vector2(848, 848)
	art.animate = false
	art.set_animate(false)
	vp.add_child(art)

	for i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img == null:
		print("ICON FAIL: no image")
		quit(1)
		return
	img.convert(Image.FORMAT_RGB8)
	var out_path := "res://assets/icon.png"
	var err := img.save_png(out_path)
	print("ICON %s -> %s (%dx%d)" % ["OK" if err == OK else "FAIL", ProjectSettings.globalize_path(out_path), img.get_width(), img.get_height()])
	quit(0 if err == OK else 1)