class_name Settings

const FILE := "user://settings.cfg"

static func get_value(key: String, default):
	var c := ConfigFile.new()
	if c.load(FILE) == OK:
		return c.get_value("s", key, default)
	return default

static func set_value(key: String, value) -> void:
	var c := ConfigFile.new()
	c.load(FILE)
	c.set_value("s", key, value)
	c.save(FILE)

static func shadows() -> bool:
	return get_value("shadows", true)

static func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(float(get_value("volume", 0.8))))
