extends RefCounted
# Sonidos generados por código (sin archivos de audio).

const RATE: int = 22050

static func _to_stream(samples: PackedFloat32Array, rate: int = 22050) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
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

static func footstep() -> AudioStreamWAV:
	var n: int = int(RATE * 0.1)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var lp: float = 0.0
	for i in n:
		var t: float = float(i) / float(RATE)
		lp = lp * 0.6 + rng.randf_range(-1.0, 1.0) * 0.4
		s[i] = lp * exp(-t * 38.0) * 0.9
	return _to_stream(s)

static func chirp(variant: int) -> AudioStreamWAV:
	var n: int = int(RATE * 0.22)
	var s := PackedFloat32Array()
	s.resize(n)
	var f0: float = 2400.0 + 450.0 * float(variant)
	var k: float = 9000.0
	if variant == 1:
		k = -7000.0
	for i in n:
		var t: float = float(i) / float(RATE)
		var env: float = sin(PI * t / 0.22)
		var phase: float = TAU * (f0 * t + 0.5 * k * t * t)
		var trem: float = 0.6 + 0.4 * sin(TAU * 28.0 * t)
		s[i] = sin(phase) * env * trem * 0.45
	return _to_stream(s)

static func loop_noise(coef: float, secs: float, seed_v: int, gain: float) -> AudioStreamWAV:
	var n: int = int(RATE * secs)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var lp: float = 0.0
	for i in n:
		lp = lp * coef + rng.randf_range(-1.0, 1.0) * (1.0 - coef)
		s[i] = lp * gain
	var f: int = 1500
	for i in f:
		var a: float = float(i) / float(f)
		s[n - f + i] = lerpf(s[n - f + i], s[i], a)
	var w := _to_stream(s)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = f
	w.loop_end = n
	return w

static func crickets() -> AudioStreamWAV:
	var n: int = RATE * 2
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t: float = float(i) / float(RATE)
		var gate: float = pow(maxf(0.0, sin(TAU * 9.0 * t)), 2.0)
		var wob: float = 0.6 + 0.4 * sin(TAU * 0.5 * t)
		s[i] = sin(TAU * 4500.0 * t) * gate * wob * 0.25
	var w := _to_stream(s)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w

static func music() -> AudioStreamWAV:
	var rate: int = 11025
	var step_t: float = 0.4
	var notes: Array = [261.63, 329.63, 392.0, 523.25, 392.0, 329.63, 293.66, 392.0, 261.63, 329.63, 440.0, 523.25, 440.0, 392.0, 0.0, 0.0]
	var n: int = int(float(rate) * step_t * 16.0)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t: float = float(i) / float(rate)
		s[i] = sin(TAU * 131.25 * t) * 0.07 + sin(TAU * 196.875 * t) * 0.05
	for k in 16:
		var f: float = float(notes[k])
		if f <= 0.0:
			continue
		var start: int = int(float(rate) * step_t * float(k))
		var stop: int = mini(n, start + int(float(rate) * 1.2))
		for i in range(start, stop):
			var t2: float = float(i - start) / float(rate)
			s[i] += (sin(TAU * f * t2) * 0.5 + sin(TAU * f * 2.0 * t2) * 0.12) * exp(-t2 * 2.8) * 0.22
	var fade: int = int(float(rate) * 0.08)
	for i in fade:
		var a: float = float(i) / float(fade)
		s[i] *= a
		s[n - 1 - i] *= a
	var w := _to_stream(s, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w
