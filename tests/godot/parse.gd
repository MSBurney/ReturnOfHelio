extends Node

## Loads every script and shader once and reports the ones that do not compile.

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/name")).ends_with("TEST"):
		print("Start the tests with  python tests/run.py  - it works on a copy, so your save stays safe."); get_tree().quit(1); return
	var bad := 0
	for d in ["core","enemies","fx","level","objects","player","flight","tactics","ui","editor"]:
		for f in DirAccess.get_files_at("res://scripts/"+d):
			if f.ends_with(".gd"):
				var s: Variant = load("res://scripts/%s/%s" % [d, f])
				if s == null or not (s as GDScript).can_instantiate():
					bad += 1
					print("BAD ", d, "/", f)
	for f in DirAccess.get_files_at("res://shaders"):
		if f.ends_with(".gdshader"): load("res://shaders/"+f)
	print("ok " if bad == 0 else "FAIL ", bad, " scripts do not compile")
	get_tree().quit()
