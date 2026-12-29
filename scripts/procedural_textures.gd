class_name ProceduralTextures
extends RefCounted

## Generates and caches crisp mipmapped cartoon textures in memory (zero external assets needed)

static var _cache: Dictionary = {}

static func get_ballast_tex() -> ImageTexture:
	if _cache.has("ballast"):
		return _cache["ballast"]
	var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for y in range(128):
		for x in range(128):
			var n := rng.randf_range(-0.07, 0.07)
			var c := Color(0.32 + n, 0.30 + n, 0.29 + n, 1.0)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache["ballast"] = tex
	return tex

static func get_sidewalk_tex() -> ImageTexture:
	if _cache.has("sidewalk"):
		return _cache["sidewalk"]
	var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var seam := (x % 32 < 2) or (y % 32 < 2)
			var c := Color(0.56, 0.58, 0.62) if seam else Color(0.76, 0.78, 0.82)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache["sidewalk"] = tex
	return tex

static func get_hazard_stripe_tex(col_a: Color, col_b: Color, key: String) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var stripe := ((x + y) / 16) % 2 == 0
			img.set_pixel(x, y, col_a if stripe else col_b)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_brick_tex(base_col: Color, key: String) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	var mortar := base_col.darkened(0.32)
	for y in range(128):
		var row := y / 16
		var offset := 16 if (row % 2 == 1) else 0
		for x in range(128):
			var is_mortar := (y % 16 < 2) or (((x + offset) % 32) < 2)
			var shade := 1.0 - float((row * 7 + (x + offset) / 32) % 3) * 0.05
			img.set_pixel(x, y, mortar if is_mortar else base_col * shade)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_train_side_tex(main_col: Color, stripe_col: Color, key: String) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(128, 64, true, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(128):
			var c := main_col
			if y >= 26 and y <= 34:
				c = stripe_col
			elif y >= 36 and y <= 39:
				c = Color.WHITE
			elif y % 4 == 0 and y > 42:
				c = main_col.darkened(0.14) # Corrugated metal ribs
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
