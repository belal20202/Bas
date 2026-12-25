extends RefCounted

const SAVE := "user://save.cfg"

var index := 0
var money := 0
var hour := 9.0
var outfit := Color.WHITE
var owned := []
var best := {}

func load_game() -> void:
	var c = ConfigFile.new()
	if c.load(SAVE) == OK:
		for k in ["index", "money", "hour", "outfit", "owned", "best"]:
			set(k, c.get_value("p", k, get(k)))

func save() -> void:
	var c = ConfigFile.new()
	for k in ["index", "money", "hour", "outfit", "owned", "best"]:
		c.set_value("p", k, get(k))
	c.save(SAVE)
