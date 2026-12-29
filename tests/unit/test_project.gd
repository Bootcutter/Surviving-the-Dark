extends "res://tests/test_case.gd"


func test_main_scene_opens() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene := load(path) as PackedScene
	check(scene != null, "main scene %s loads" % path)
	if scene == null:
		return
	var root := scene.instantiate()
	check(root != null, "main scene can be created")
	if root != null:
		root.free()


func test_planned_folders_exist() -> void:
	for folder: String in ["rules", "world", "net", "maps", "ui", "data", "tests", "docs"]:
		check(DirAccess.dir_exists_absolute("res://" + folder), "%s/ exists" % folder)
