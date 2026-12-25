extends RefCounted

const PATH: String = "user://campo_save.cfg"

static func defaults() -> Dictionary:
	return {
		"credits": 0,
		"tool": 0,
		"arm": 0,
		"machines": 0,
		"motor": 0,
		"magnet": 0,
		"found_mask": 1,
		"total_cleared": 0,
		"field_level": 0,
		"fields_cleared": 0,
		"field_seed": 0,
		"alive": PackedByteArray(),
		"alive_z": "",
		"gfx_mode": 3,
		"seeds": 0,
		"sown": false,
		"mask_z": "",
		"drones": 0,
		"assistant": 0,
		"obj": 0,
		"auto_hit": false,
		"battery": false,
		"diag": false,
		"ui": 0,
		"px": 0.0,
		"pz": 8.0,
		"yaw": 3.14159,
		"stars": 0,
		"mrate": 0.0,
		"last_time": 0,
		"ach_mask": 0,
		"colossus_hp": -2,
		"colossus_kills": 0,
		"time_of_day": 0.35,
		"play_time": 0.0,
		"best_combo": 0,
		"hints": 0,
		"sound": true,
		"vibrate": true,
		"music": true,
		"sens": 1,
		"quality": 1,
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
