extends SceneTree
## Compile-checks every script by loading and instantiating it.
func _init() -> void:
	var bad := 0
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var s := load("res://scripts/" + f) as GDScript
			var good := s != null and s.can_instantiate()
			print(("OK   " if good else "FAIL ") + f)
			if not good:
				bad += 1
	print("LOAD FAILURES: %d" % bad)
	quit(1 if bad > 0 else 0)
