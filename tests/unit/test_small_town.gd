extends "res://tests/test_case.gd"
## Checks the town layout against the plan, using the routes attackers walk.

const PLACES := ["Petrol", "School", "Market", "Pharmacy", "Police", "Workshop"]

var server: GameServer
var world: SubViewport


func _open() -> void:
	server = GameServer.new(LoopTransport.new())
	server.map = "res://maps/small_town.tscn"
	world = SubViewport.new()
	world.own_world_3d = true
	world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world.add_child(server)
	tree.root.add_child(world)
	# The walkable map is prepared in the background, in real time.
	for i in 500:
		await wait_ticks(1)
		if i > 5 and NavigationServer3D.map_get_iteration_id(world.find_world_3d().navigation_map) > 1:
			break
		OS.delay_msec(5)


func _close() -> void:
	world.queue_free()
	await wait_ticks(2)


func _mark(mark_name: String) -> Vector3:
	return server.level.root.get_node("Marks/" + mark_name).global_position


func _marks(prefix: String) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for node in server.level.root.get_node("Marks").get_children():
		if node.name.begins_with(prefix):
			result.append(node.global_position)
	return result


func _route(from: Vector3, to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(world.find_world_3d().navigation_map, from, to, true)
	if path.is_empty() or path[-1].distance_to(to) > 1.5:
		return INF
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i].distance_to(path[i - 1])
	return length


func _clear(from: Vector3, to: Vector3) -> bool:
	return Combat.is_clear(world.find_world_3d(), from, to)


## True if the first solid thing on the way to this point is a landmark.
func _sees_landmark(eye: Vector3, top: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(eye, top, 1)
	var hit := world.find_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit["collider"].get_parent().name == "Landmarks"


func test_every_place_is_a_30_to_60_second_walk() -> void:
	await _open()
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/player.json"))
	for place: String in PLACES:
		var best := INF
		for gate in _marks("Gate"):
			best = minf(best, _route(gate, _mark("Place" + place)))
		var seconds := best / float(tuning["walk_speed"])
		print("     %s: %.0f m, %.0f s" % [place, best, seconds])
		check(seconds >= 30.0 and seconds <= 60.0, "%s is %.0f seconds away" % [place, seconds])
	await _close()


func test_some_spots_are_hidden_from_the_base() -> void:
	await _open()
	var hides := _marks("Hide")
	check(hides.size() >= 8, "%d hiding places" % hides.size())
	for hide in hides:
		check(_route(_mark("Gate2"), hide) < INF, "%v can be reached" % hide)
		for gate in _marks("Gate"):
			check(not _clear(gate + Vector3.UP * 1.65, hide + Vector3.UP * 1.2), "%v is hidden from the base" % hide)
	await _close()


func test_a_landmark_is_in_view_from_the_streets() -> void:
	await _open()
	var tops: Array[Vector3] = [
		Vector3(0, 22, -128), Vector3(160, 42, -40), Vector3(-160, 26, 27),
		Vector3(-160, 26, 38), Vector3(8, 33, 137),
	]
	var seen := 0
	var total := 0
	for street: GreyBox in server.level.root.get_node("Streets").get_children():
		var along := Vector3.RIGHT if street.size.x > street.size.z else Vector3.BACK
		var half := maxf(street.size.x, street.size.z) / 2.0 - 4.5
		for step in range(int(-half), int(half) + 1, 10):
			var eye := street.global_position + along * step + Vector3.UP * 1.65
			total += 1
			if tops.any(func(top: Vector3) -> bool: return _sees_landmark(eye, top)):
				seen += 1
	print("     a landmark shows from %d of %d street spots" % [seen, total])
	check(seen >= total * 0.9, "a landmark shows from 9 in 10 street spots")
	await _close()


func test_attackers_can_reach_every_gate() -> void:
	await _open()
	for start in server.level.attacker_spawns:
		for gate in _marks("Gate"):
			check(_route(start, gate) < INF, "from %v to gate %v" % [start, gate])
	await _close()
