extends Node
## Tiny procedural synth for UI blips and combat feedback. No audio assets needed.

var enabled := true
var _cache: Dictionary = {}
var _players: Array = []
var _cursor := 0


func _ready() -> void:
	for i in range(5):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)


func _make_chord(freqs: Array, dur: float, wave: String = "sine", decay: float = 8.0, vol: float = 0.22, sweep: float = 0.0, noise: float = 0.0) -> AudioStreamWAV:
	var rate := 22050
	var n: int = int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var phase := 0.0
	for i in range(n):
		var tt: float = float(i) / float(rate)
		var env: float = min(1.0, tt * 120.0) * exp(-tt * decay)
		var s := 0.0
		for f in freqs:
			var freq: float = float(f)
			if sweep > 0.0:
				freq = freq * (1.0 + (sweep - 1.0) * (tt / dur))
			phase += TAU * freq / float(rate)
			match wave:
				"square":
					s += 0.32 * (1.0 if sin(phase) >= 0.0 else -1.0)
				"saw":
					var x: float = fmod(phase / TAU, 1.0)
					s += 0.32 * (2.0 * x - 1.0)
				_:
					s += 0.42 * sin(phase)
		s /= max(1.0, sqrt(float(freqs.size())))
		if noise > 0.0:
			s += (rng.randf_range(-1.0, 1.0)) * noise * 0.5
		var v: int = int(clamp(s * env * vol, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream


func _stream(name: String) -> AudioStreamWAV:
	if _cache.has(name):
		return _cache[name]
	var s: AudioStreamWAV
	match name:
		"tap":
			s = _make_chord([880.0], 0.055, "sine", 26.0, 0.22)
		"select":
			s = _make_chord([660.0, 990.0], 0.09, "sine", 16.0, 0.22)
		"card":
			s = _make_chord([420.0, 630.0], 0.15, "saw", 12.0, 0.20, 1.35)
		"hit":
			s = _make_chord([130.0], 0.18, "sine", 16.0, 0.34, 0.5, 0.7)
		"block":
			s = _make_chord([480.0, 720.0], 0.14, "square", 14.0, 0.18)
		"coin":
			s = _make_chord([1320.0, 1760.0], 0.14, "sine", 10.0, 0.22)
		"heal":
			s = _make_chord([523.25, 659.25, 783.99], 0.34, "sine", 5.5, 0.22)
		"link":
			s = _make_chord([660.0, 880.0, 1320.0], 0.18, "sine", 9.0, 0.24)
		"win":
			s = _make_chord([523.25, 659.25, 783.99, 1046.5], 0.62, "sine", 3.2, 0.26)
		"lose":
			s = _make_chord([220.0, 174.6, 130.8], 0.72, "saw", 2.6, 0.22, 0.55)
		"warning":
			s = _make_chord([329.6, 349.2], 0.22, "square", 6.0, 0.16)
		_:
			s = _make_chord([550.0], 0.08, "sine", 18.0, 0.2)
	_cache[name] = s
	return s


func play(name: String) -> void:
	if not enabled or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_cursor % _players.size()]
	_cursor += 1
	p.stream = _stream(name)
	p.play()