extends RefCounted
## Base for unit tests. Extend by path and name each test method test_*.

var failures: Array[String] = []
var tree: SceneTree


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


func wait_ticks(count: int) -> void:
	for i in count:
		await tree.physics_frame
