extends "res://tests/support/town_case.gd"
## Checks the inside of the base. Doors stand open, which is the easiest case
## for someone who wants to watch everything.

const JOBS := [
	"JobCook", "JobRefuel", "JobTreat", "JobTools", "JobSleep", "JobCrate", "JobBell",
	"JobRadio", "JobStock0", "JobStock1", "JobStock2",
]


func _open_doors() -> void:
	for door in server.level.doors:
		door.swing_to(1.6, true)
	await wait_ticks(3)


func _is_free(spot: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = spot
	query.collision_mask = 1
	return world.find_world_3d().direct_space_state.intersect_point(query, 1).is_empty()


func _standing_spots() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for x in range(-29, 30):
		for z in range(-23, 24):
			var eye := Vector3(x * 0.5, 1.65, z * 0.5)
			if _is_free(eye) and _is_free(eye + Vector3.DOWN * 1.2):
				result.append(eye)
	return result


func test_nobody_can_watch_every_entrance() -> void:
	await _open()
	await _open_doors()
	var gates := _marks("Gate")
	check_equal(gates.size(), 6, "entrances")
	var most := 0
	var where := Vector3.ZERO
	for eye in _standing_spots():
		var seen := 0
		for gate in gates:
			if _clear(eye, gate + Vector3.UP * 1.2):
				seen += 1
		if seen > most:
			most = seen
			where = eye
	print("     best view of the entrances: %d of 6, from %v" % [most, where])
	check(most <= 3, "one spot sees %d entrances" % most)
	await _close()


func test_nobody_can_watch_the_whole_stockroom() -> void:
	await _open()
	await _open_doors()
	var inside: Array[Vector3] = []
	for x in range(-4, 4):
		for z in range(-11, -4):
			var spot := Vector3(x, 1.2, z)
			if _is_free(spot):
				inside.append(spot)
	var best := 0.0
	for eye in _standing_spots():
		var seen := 0
		for spot in inside:
			if _clear(eye, spot):
				seen += 1
		best = maxf(best, float(seen) / inside.size())
	print("     best view of the stockroom: %d%%" % roundi(best * 100.0))
	check(best < 0.75, "one spot sees %f of the stockroom" % best)
	await _close()


func test_every_job_has_a_spot_that_can_be_reached() -> void:
	await _open()
	var spots: Array[Vector3] = []
	for job: String in JOBS:
		spots.append(_mark(job))
	check_equal(_marks("JobLocker").size(), Wire.MAX_PLAYERS, "a locker for everyone")
	check_equal(_marks("JobBarricade").size(), 6, "a barricade spot at each entrance")
	spots.append_array(_marks("JobLocker"))
	spots.append_array(_marks("JobBarricade"))
	for spot in spots:
		check(_is_free(spot + Vector3.UP), "%v is not inside something" % spot)
		for gate in _marks("Gate"):
			check(_route(gate, spot) < 60.0, "from gate %v to %v" % [gate, spot])
	for spawn in server.level.spawns:
		check(_is_free(spawn + Vector3.UP), "spawn %v is free" % spawn)
	await _close()
