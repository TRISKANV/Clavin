extends RefCounted

const PATH: String = "user://campo_save.cfg"

static func defaults() -> Dictionary:
	return {
		"credits": 0,
		"tool": 0,
		"arm": 0,
		"machines": 0,
		"motor": 0,
		"found_mask": 1,
		"total_cleared": 0,
		"field_level": 0,
		"field_seed": 0,
		"alive": PackedByteArray(),
		"px": 0.0,
		"pz": 7.0,
		"yaw": 3.14159,
		"sound": true,
		"vibrate": true,
	}

static func load_data() -> Dictionary:
	var d: Dictionary = defaults()
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for k in d.keys():
			d[k] = cf.get_value("save", k, d[k])
	return d

static func save_data(d: Dictionary) -> void:
	var cf := ConfigFile.new()
	for k in d.keys():
		cf.set_value("save", k, d[k])
	cf.save(PATH)
