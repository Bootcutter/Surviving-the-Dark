extends "res://tests/support/town_case.gd"
## Boards that attackers break, and sturdy doors that they leave alone.


func _path(from: Vector3, to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(world.find_world_3d().navigation_map, from, to, true, 3)


func _sturdy() -> Array[Door]:
	return server.level.doors.filter(func(door: Door) -> bool: return door.sturdy)


func _middle(door: Door) -> Vector3:
	return door.global_transform * Vector3(0.0, 0.0, door.size.z / 2.0)


## Changes to the walkable map are worked out in the background, in real time.
func _settle() -> void:
	for i in 20:
		await wait_ticks(1)
		OS.delay_msec(5)


## How close a route comes to a door, following its straight parts.
func _nearest(path: PackedVector3Array, spot: Vector3) -> float:
	var best := INF
	for i in range(1, path.size()):
		best = minf(best, Geometry3D.get_closest_point_to_segment(spot, path[i - 1], path[i]).distance_to(spot))
	return best


func test_attackers_break_in_through_every_opening() -> void:
	await _open()
	check_equal(server.level.boards.size(), 6, "boarded openings")
	for i in server.level.boards.size():
		var boards := server.level.boards[i]
		var inside := _mark("JobBarricade%d" % i)
		for j in 3:
			server.add_attacker(_mark("Gate%d" % i) + (_mark("Gate%d" % i) - inside).normalized() * (1 + j)).raid(inside)
		await wait_ticks(120)
		check(not boards.is_broken, "opening %d holds for a while" % i)
		var came_in := false
		for second in 30:
			await wait_ticks(60)
			came_in = came_in or server.attackers.any(
				func(a: Attacker) -> bool: return absf(a.global_position.x) < 14.6 and absf(a.global_position.z) < 11.6
			)
		check(boards.is_broken, "opening %d is broken, %d planks left" % [i, boards.planks])
		check(came_in, "they come in at %d" % i)
		for attacker in server.attackers:
			attacker.queue_free()
		server.attackers.clear()
	await _close()


func test_a_closed_sturdy_door_is_no_way_in() -> void:
	await _open()
	var doors := _sturdy()
	check_equal(doors.size(), 3, "sturdy doors")
	for i in doors.size():
		var door := doors[i]
		var middle := _middle(door)
		var outside := _mark("Exit%d" % i)
		var inside := outside + (middle - outside) * Vector3(2.5, 0, 2.5)
		check(_nearest(_path(outside + (outside - inside) * 2.0, inside), middle) > 1.0, "no route through closed door %d" % i)
		var attacker := server.add_attacker(outside)
		attacker.raid(inside)
		await wait_ticks(60 * 5)
		check(attacker.global_position.distance_to(middle) > 2.0, "it does not wait at door %d" % i)
		check(not door.is_open, "door %d stays shut" % i)
		attacker.queue_free()
		server.attackers.erase(attacker)
		door.swing_to(1.6, true)
		await _settle()
		check(_nearest(_path(outside, inside), middle) < 0.7, "an open door %d is a way in" % i)
		for place: String in ["PlaceSchool", "PlaceMarket", "PlacePetrol"]:
			check(_route(inside, _mark(place)) < INF, "door %d leads to %s" % [i, place])
		door.swing_to(0.0, true)
		await _settle()
	await _close()


func test_everyone_sees_the_same_boards_and_can_mend_them() -> void:
	var rig := MatchRig.new(tree, "res://maps/small_town.tscn")
	rig.add_client(ScriptedInput.new(), 6, 0.02)
	await wait_ticks(120)
	var boards := rig.server.level.boards[0]
	boards.hurt(boards.full_health * 0.4)
	await wait_ticks(30)
	check_equal(rig.clients[0].level.boards[0].planks, 4, "a plank count after damage")
	boards.hurt(boards.full_health)
	rig.add_client(ScriptedInput.new())
	await wait_ticks(120)
	for client in rig.clients:
		check(client.level.boards[0].is_broken, "broken for everyone, also a late joiner")

	var body: Player
	for member: GameServer.Member in rig.server.members.values():
		if member.slot == rig.clients[1].slot:
			body = member.body
	var input: PlayerCommands = rig.clients[1].source.commands
	input.use = true
	body.global_position = boards.global_position + Vector3(0, 0.05, 0)
	await wait_ticks(120)
	check(boards.is_broken, "not while someone stands in it")
	body.global_position = boards.global_position + Vector3(0, 0.05, 1.2)
	await wait_ticks(60 * 5)
	check(boards.planks >= 2 and boards.planks <= 4, "half way after 5 seconds, %d planks" % boards.planks)
	await wait_ticks(60 * 6)
	check_equal(boards.planks, 6, "all planks are back")
	for client in rig.clients:
		check_equal(client.level.boards[0].planks, 6, "for everyone")
	input.use = false
	input.move = Vector2(0, 1)
	await wait_ticks(60)
	check(body.global_position.z > boards.global_position.z + 0.3, "players cannot walk through boards")
	var gap := rig.clients[1].body.global_position.distance_to(body.global_position)
	check(gap < 0.1, "both sides agree, %f m apart" % gap)
	rig.close()
	await wait_ticks(2)


func test_you_can_see_and_strike_through_the_gaps() -> void:
	await _open()
	var boards := server.level.boards[0]
	var inside := boards.global_position + Vector3(0, 1.5, 0.8)
	check(_clear(inside, inside + Vector3(0, 0, -1.6)), "sight passes boards")
	await _close()
