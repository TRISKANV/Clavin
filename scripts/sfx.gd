extends RefCounted
# Sonidos generados por código (sin archivos de audio).

const RATE: int = 22050

static func _to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w

static func hit() -> AudioStreamWAV:
	var n: int = int(RATE * 0.28)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in n:
		var t: float = float(i) / float(RATE)
		var thump: float = sin(TAU * 95.0 * t) * exp(-t * 20.0)
		var click: float = rng.randf_range(-1.0, 1.0) * exp(-t * 110.0)
		var ring: float = sin(TAU * 2600.0 * t) * exp(-t * 45.0) * 0.22
		s[i] = (thump * 0.85 + click * 0.55 + ring) * 0.9
	return _to_stream(s)

static func perfect() -> AudioStreamWAV:
	var n: int = int(RATE * 0.55)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in n:
		var t: float = float(i) / float(RATE)
		var thump: float = sin(TAU * 110.0 * t) * exp(-t * 18.0)
		var click: float = rng.randf_range(-1.0, 1.0) * exp(-t * 100.0)
		var ding: float = sin(TAU * 1760.0 * t) * exp(-t * 9.0) * 0.35
		var ding2: float = sin(TAU * 2640.0 * t) * exp(-t * 12.0) * 0.2
		s[i] = (thump * 0.8 + click * 0.5 + ding + ding2) * 0.85
	return _to_stream(s)

static func weak() -> AudioStreamWAV:
	var n: int = int(RATE * 0.2)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in n:
		var t: float = float(i) / float(RATE)
		var thump: float = sin(TAU * 70.0 * t) * exp(-t * 26.0)
		var click: float = rng.randf_range(-1.0, 1.0) * exp(-t * 130.0)
		s[i] = (thump * 0.7 + click * 0.25) * 0.8
	return _to_stream(s)

static func swoosh() -> AudioStreamWAV:
	var n: int = int(RATE * 0.16)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lp: float = 0.0
	for i in n:
		var t: float = float(i) / float(n)
		lp = lp * 0.8 + rng.randf_range(-1.0, 1.0) * 0.2
		s[i] = lp * sin(PI * t) * 0.6
	return _to_stream(s)

static func chime(freqs: PackedFloat32Array, step: float = 0.09) -> AudioStreamWAV:
	var total: float = step * float(freqs.size()) + 0.45
	var n: int = int(RATE * total)
	var s := PackedFloat32Array()
	s.resize(n)
	for k in freqs.size():
		var start: int = int(RATE * step * float(k))
		for i in range(start, n):
			var t: float = float(i - start) / float(RATE)
			s[i] += sin(TAU * freqs[k] * t) * exp(-t * 7.0) * 0.3
	return _to_stream(s)
