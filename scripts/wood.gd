extends RefCounted
# Texturas de madera generadas por código.

static func plank_texture(base: Color, seed_v: int) -> ImageTexture:
	var w: int = 128
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = 1.0
	for y in h:
		for x in w:
			var grain: float = noise.get_noise_2d(float(x) * 0.08, float(y) * 1.4)
			var rings: float = sin((float(y) + grain * 14.0) * 0.55) * 0.5 + 0.5
			var knot: float = noise.get_noise_2d(float(x) * 0.02 + 50.0, float(y) * 0.2 + 50.0)
			var k: float = 0.74 + 0.2 * rings + grain * 0.14 - maxf(0.0, knot - 0.45) * 0.6
			k = clampf(k, 0.25, 1.15)
			var c := Color(clampf(base.r * k, 0.0, 1.0), clampf(base.g * k, 0.0, 1.0), clampf(base.b * k, 0.0, 1.0))
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
