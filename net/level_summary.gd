class_name LevelSummary
extends RefCounted
## Test helper: compares what a client shows with what is true on the host.


static func make(level: Level, players: Dictionary) -> Dictionary:
	var result := {}
	for slot: int in players:
		result["player %d" % slot] = _list(players[slot])
	for item in level.items:
		var where: Variant = item.place
		if item.place == Item.Place.WORLD:
			where = _list(item.global_position)
		result["item %d" % item.net_id] = where
	for door in level.doors:
		result["door %d" % door.net_id] = [door.rotation.y, 1.0 if door.is_locked else 0.0]
	for boards in level.boards:
		result["boards %d" % boards.net_id] = boards.planks
	for i in level.searches.size():
		result["search %d" % i] = int(level.searches[i].searched)
	return result


static func differences(truth: Dictionary, shown: Dictionary, tolerance := 0.05) -> Array[String]:
	var result: Array[String] = []
	for key: String in truth:
		if not shown.has(key):
			result.append("%s is missing" % key)
		elif not _same(truth[key], shown[key], tolerance):
			result.append("%s: host %s, client %s" % [key, truth[key], shown[key]])
	for key: String in shown:
		if not truth.has(key):
			result.append("%s should not exist" % key)
	return result


static func _list(value: Vector3) -> Array:
	return [value.x, value.y, value.z]


static func _same(a: Variant, b: Variant, tolerance: float) -> bool:
	if a is Array and b is Array and a.size() == b.size():
		for i: int in a.size():
			if absf(a[i] - b[i]) > tolerance:
				return false
		return true
	return not (a is Array or b is Array) and int(a) == int(b)
