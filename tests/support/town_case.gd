extends "res://tests/test_case.gd"
## Opens the small town on a host without players, for layout checks.

var server: GameServer
var world: SubViewport


func _open(supply_seed := 5) -> void:
	server = GameServer.new(LoopTransport.new())
	server.map = "res://maps/small_town.tscn"
	server.supply_seed = supply_seed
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
	var path := NavigationServer3D.map_get_path(world.find_world_3d().navigation_map, from, to, true, 3)
	if path.is_empty() or path[-1].distance_to(to) > 1.5:
		return INF
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i].distance_to(path[i - 1])
	return length


func _clear(from: Vector3, to: Vector3) -> bool:
	return Combat.is_clear(world.find_world_3d(), from, to)


## True if nothing solid is at this point.
func _is_free(spot: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = spot
	query.collision_mask = 1
	return world.find_world_3d().direct_space_state.intersect_point(query, 1).is_empty()
