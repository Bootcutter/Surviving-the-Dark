extends SceneTree
## Runs every test_* method in tests/unit/test_*.gd.
## Godot exits with 0 even after script errors, so check.ps1 also requires the
## "ALL TESTS PASSED" line and scans the log for errors.

const UNIT_DIR := "res://tests/unit"


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	quit(await _run())


func _run() -> int:
	var total := 0
	var failed := 0
	var only := OS.get_cmdline_user_args()  # Such as: -- test_combat.gd
	for file in DirAccess.get_files_at(UNIT_DIR):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if not only.is_empty() and file not in only:
			continue
		var script := load(UNIT_DIR.path_join(file)) as GDScript
		if script == null or not script.can_instantiate():
			print("FAIL %s: could not be loaded" % file)
			failed += 1
			continue
		for method in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			total += 1
			var test: RefCounted = script.new()
			test.set("tree", self)
			await test.call(test_name)
			var failures: Array[String] = test.get("failures")
			if failures.is_empty():
				print("ok   %s %s" % [file, test_name])
			else:
				failed += 1
				for failure in failures:
					print("FAIL %s %s: %s" % [file, test_name, failure])
	if total == 0:
		print("FAIL no tests found")
		return 1
	print("%d tests, %d failed" % [total, failed])
	if failed > 0:
		return 1
	print("ALL TESTS PASSED")
	return 0
