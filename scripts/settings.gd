class_name Settings
extends RefCounted
## Saved choices: difficulty, block height and the three modes.

const PATH := "user://settings.cfg"
var diff := "normal"
var height := 0.0
var loop := false
var nofail := false
var noarrows := false


func load_from_disk() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	var d: String = str(c.get_value("game", "diff", diff))
	diff = d if Chart.DIFFS.has(d) else "normal"
	height = clampf(float(c.get_value("game", "height", 0.0)), -0.4, 0.4)
	loop = bool(c.get_value("modes", "loop", false))
	nofail = bool(c.get_value("modes", "nofail", false))
	noarrows = bool(c.get_value("modes", "noarrows", false))


func save_to_disk() -> void:
	var c := ConfigFile.new()
	c.set_value("game", "diff", diff)
	c.set_value("game", "height", height)
	c.set_value("modes", "loop", loop)
	c.set_value("modes", "nofail", nofail)
	c.set_value("modes", "noarrows", noarrows)
	c.save(PATH)
