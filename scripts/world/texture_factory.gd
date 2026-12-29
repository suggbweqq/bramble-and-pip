class_name TextureFactory
extends Node
## Procedural tileable PBR texture generator (zero external assets, ultra-fast cached ImageTextures).

static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func _hash2(x: int, y: int, seed_v: int) -> float:
	var n := (x * 374761393 + y * 668265263 + seed_v * 1442695041) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0


static func _smooth_noise(u: float, v: float, period: int, seed_v: int) -> float:
	var fx: float = u * float(period)
	var fy: float = v * float(period)
	var x0: int = int(floorf(fx)) % period
	var y0: int = int(floorf(fy)) % period
	if x0 < 0: x0 += period
	if y0 < 0: y0 += period
	var x1: int = (x0 + 1) % period
	var y1: int = (y0 + 1) % period
	var tx: float = fx - floorf(fx)
	var ty: float = fy - floorf(fy)
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var a := _hash2(x0, y0, seed_v)
	var b := _hash2(x1, y0, seed_v)
	var c := _hash2(x0, y1, seed_v)
	var d := _hash2(x1, y1, seed_v)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


static func _fbm(u: float, v: float, base_p: int, seed_v: int) -> float:
	return _smooth_noise(u, v, base_p, seed_v) * 0.58 \
		+ _smooth_noise(u, v, base_p * 2, seed_v + 17) * 0.28 \
		+ _smooth_noise(u, v, base_p * 4, seed_v + 41) * 0.14


static func get_texture(kind: String) -> ImageTexture:
	if _tex_cache.has(kind):
		return _tex_cache[kind]

	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)

	for y in range(size):
		var v := float(y) / float(size)
		for x in range(size):
			var u := float(x) / float(size)
			var col := Color(1, 1, 1, 1)
			match kind:
				"grass":
					var n := _fbm(u, v, 6, 1)
					var tuft := 0.08 if _hash2(x / 2, y / 2, 9) > 0.86 else 0.0
					col = Color(0.22 + n * 0.14, 0.58 + n * 0.22 + tuft, 0.20 + n * 0.10)
					if _hash2(x / 3, y / 3, 21) > 0.985:
						col = Color(0.98, 0.94, 0.55) # tiny meadow daisies
				"stone":
					var n := _fbm(u, v, 6, 5)
					var gx := absf(fmod(u * 4.0 + (0.5 if int(v * 4.0) % 2 == 1 else 0.0), 1.0) - 0.5)
					var gy := absf(fmod(v * 4.0, 1.0) - 0.5)
					var mortar := 0.72 if (gx > 0.45 or gy > 0.45) else 1.0
					var base := (0.44 + n * 0.20) * mortar
					col = Color(base, base * 1.02, base * 1.12)
				"sand":
					var n := _fbm(u, v, 5, 11)
					var wave := sin((u * 3.0 + v * 0.4 + n * 0.6) * TAU) * 0.04
					col = Color(0.90 + n * 0.09 + wave, 0.78 + n * 0.10 + wave, 0.48 + n * 0.10)
				"wood":
					var n := _fbm(u, v, 4, 23)
					var grain := sin((v * 18.0 + n * 2.4) * TAU) * 0.05
					var plank := 0.74 if fmod(u * 4.0, 1.0) < 0.05 else 1.0
					col = Color((0.58 + n * 0.16 + grain) * plank, (0.37 + n * 0.11 + grain * 0.7) * plank, (0.18 + n * 0.06) * plank)
				"bark":
					var n := _fbm(u, v, 6, 31)
					var ridge := sin((u * 14.0 + n * 1.6) * TAU) * 0.07
					col = Color(0.38 + n * 0.14 + ridge, 0.23 + n * 0.09 + ridge * 0.6, 0.12 + n * 0.05)
				"moss":
					var n := _fbm(u, v, 6, 37)
					col = Color(0.20 + n * 0.18, 0.42 + n * 0.24, 0.20 + n * 0.14)
				"snow":
					var n := _fbm(u, v, 5, 43)
					var sparkle := 0.10 if _hash2(x, y, 47) > 0.96 else 0.0
					col = Color(0.86 + n * 0.12 + sparkle, 0.91 + n * 0.08 + sparkle, 0.98 + sparkle)
				"ice":
					var n := _fbm(u, v, 4, 53)
					var streak := 0.12 if absf(fmod(u + v * 0.7 + n * 0.25, 0.5) - 0.25) < 0.03 else 0.0
					col = Color(0.56 + n * 0.18 + streak, 0.80 + n * 0.14 + streak, 0.96 + streak * 0.5)
				"autumn":
					var n := _fbm(u, v, 6, 59)
					col = Color(0.82 + n * 0.16, 0.36 + n * 0.24, 0.12 + n * 0.08)
				"water":
					var n := _fbm(u, v, 5, 67)
					var ripple := 0.14 if sin((u * 6.0 + n * 2.0) * TAU) > 0.72 else 0.0
					col = Color(0.14 + n * 0.12 + ripple, 0.62 + n * 0.18 + ripple, 0.92 + ripple * 0.4, 0.72)
				"toxic":
					var n := _fbm(u, v, 5, 71)
					var bubble := 0.18 if n > 0.72 else 0.0
					col = Color(0.24 + bubble * 0.6, 0.72 + n * 0.20 + bubble, 0.20 + bubble * 0.3, 0.78)
				"cliff":
					var n := _fbm(u, v, 6, 79)
					var band := sin((v * 8.0 + n * 0.8) * TAU) * 0.06
					col = Color(0.46 + n * 0.16 + band, 0.39 + n * 0.14 + band, 0.30 + n * 0.12 + band)
				"spire_floor":
					var n := _fbm(u, v, 6, 83)
					var ring := 0.82 if (absf(fmod(u * 2.0, 1.0) - 0.5) > 0.46 or absf(fmod(v * 2.0, 1.0) - 0.5) > 0.46) else 1.0
					col = Color((0.36 + n * 0.14) * ring, (0.34 + n * 0.14) * ring, (0.48 + n * 0.16) * ring)
				_:
					var n := _fbm(u, v, 4, 91)
					col = Color(0.8 + n * 0.15, 0.8 + n * 0.15, 0.8 + n * 0.15)
			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	_tex_cache[kind] = tex
	return tex


static func get_material(kind: String, tint: Color = Color.WHITE, uv_scale: Vector3 = Vector3(4, 4, 4), rough: float = 0.82, alpha: float = 1.0, emit_e: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%s_%s_%.2f_%.2f_%.2f" % [kind, tint.to_html(false), str(uv_scale), rough, alpha, emit_e]
	if _mat_cache.has(key):
		return _mat_cache[key]

	var m := StandardMaterial3D.new()
	m.albedo_texture = get_texture(kind)
	m.albedo_color = Color(tint.r, tint.g, tint.b, alpha)
	m.uv1_scale = uv_scale
	m.uv1_triplanar = true
	m.roughness = rough
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = emit_e
	_mat_cache[key] = m
	return m
