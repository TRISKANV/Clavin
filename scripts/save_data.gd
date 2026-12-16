extends RefCounted

const PATH: String = "user://clavos_save.cfg"

static func defaults() -> Dictionary:
	return {
		"done": 0,
		"coins": 0,
		"power": 1,
		"speed": 0,
		"best_streak": 0,
		"hits": 0,
		"time": 0.0,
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
