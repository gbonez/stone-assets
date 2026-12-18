class_name RockFactory
extends RefCounted
## Rolls random rocks. Stats are rolled first, then the look is derived from them
## (about 60% stat-driven, 40% random) so appearance hints at performance without revealing it.

const ROCK_TYPES := [
	{"name": "Granite", "weight": 3.0, "base": Color(0.60, 0.54, 0.52), "accent": Color(0.40, 0.36, 0.37), "shine": 0.30, "flat": 0.0, "bias": {"handiness": 6}},
	{"name": "Slate", "weight": 2.5, "base": Color(0.27, 0.31, 0.36), "accent": Color(0.20, 0.23, 0.27), "shine": 0.45, "flat": -0.25, "bias": {"smoothness": 12, "balance": 4}},
	{"name": "Sandstone", "weight": 2.0, "base": Color(0.72, 0.58, 0.40), "accent": Color(0.62, 0.45, 0.30), "shine": 0.10, "flat": 0.0, "bias": {"smoothness": -8, "lightness": 4}},
	{"name": "Quartzite", "weight": 1.5, "base": Color(0.88, 0.85, 0.78), "accent": Color(0.75, 0.72, 0.66), "shine": 0.60, "flat": 0.0, "bias": {"coolness": 10}},
	{"name": "Basalt", "weight": 1.5, "base": Color(0.13, 0.13, 0.14), "accent": Color(0.09, 0.09, 0.10), "shine": 0.35, "flat": 0.0, "bias": {"lightness": -10, "smoothness": 4}},
	{"name": "Limestone", "weight": 2.0, "base": Color(0.74, 0.73, 0.68), "accent": Color(0.62, 0.61, 0.56), "shine": 0.15, "flat": 0.05, "bias": {"lightness": 3}},
	{"name": "River", "weight": 2.5, "base": Color(0.50, 0.42, 0.34), "accent": Color(0.38, 0.38, 0.40), "shine": 0.50, "flat": 0.0, "bias": {"smoothness": 8, "handiness": 3, "curl": 8}},
	{"name": "Greenstone", "weight": 1.0, "base": Color(0.34, 0.42, 0.33), "accent": Color(0.25, 0.33, 0.28), "shine": 0.40, "flat": 0.0, "bias": {"coolness": 6, "luck": 4}},
]

static var _next_id := 1


static func generate_batch(count: int) -> Array[RockData]:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var batch: Array[RockData] = []
	for i in range(count):
		batch.append(generate(rng))
	return batch


static func generate(rng: RandomNumberGenerator = null) -> RockData:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var type_def: Dictionary = _pick_type(rng)
	var rock := RockData.new()
	rock.id = _next_id
	_next_id += 1
	rock.rock_type = type_def["name"]
	rock.noise_seed = rng.randi()

	var bias: Dictionary = type_def["bias"]
	for stat_name: String in RockData.STAT_NAMES:
		var value := rng.randfn(50.0, 18.0) + float(bias.get(stat_name, 0))
		rock.set_stat(stat_name, roundi(value))

	var smooth := rock.smoothness / 100.0
	rock.lumpiness = clampf(lerpf(0.16, 0.04, smooth) + rng.randf_range(-0.02, 0.02), 0.02, 0.2)
	rock.shininess = clampf(float(type_def["shine"]) + (smooth - 0.5) * 0.5 + rng.randf_range(-0.1, 0.1), 0.0, 1.0)

	var light_mix := 0.6 * (rock.lightness / 100.0) + 0.4 * rng.randf()
	var length := lerpf(0.09, 0.045, light_mix)
	var thickness_ratio := clampf(rng.randf_range(0.22, 0.6) + float(type_def["flat"]), 0.12, 0.75)
	rock.dimensions = Vector3(length, length * thickness_ratio, length * rng.randf_range(0.6, 0.95))

	rock.base_color = _vary_color(type_def["base"], rng)
	rock.accent_color = _vary_color(type_def["accent"], rng)
	rock.speckle_amount = rng.randf_range(0.1, 0.5)
	var cool := rock.coolness / 100.0
	rock.band_strength = cool * rng.randf() * 0.8
	rock.vein_strength = maxf(0.0, (rock.coolness - 55) / 45.0) * rng.randf_range(0.3, 1.0)
	return rock


static func _pick_type(rng: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	for type_def: Dictionary in ROCK_TYPES:
		total += float(type_def["weight"])
	var roll := rng.randf() * total
	for type_def: Dictionary in ROCK_TYPES:
		roll -= float(type_def["weight"])
		if roll <= 0.0:
			return type_def
	return ROCK_TYPES[0]


static func _vary_color(color: Color, rng: RandomNumberGenerator) -> Color:
	var shade := rng.randf_range(0.88, 1.12)
	return Color(
		clampf(color.r * shade + rng.randf_range(-0.03, 0.03), 0.0, 1.0),
		clampf(color.g * shade + rng.randf_range(-0.03, 0.03), 0.0, 1.0),
		clampf(color.b * shade + rng.randf_range(-0.03, 0.03), 0.0, 1.0),
	)
