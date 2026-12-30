extends "res://tests/test_case.gd"
## Locked rooms in town: cutting, breaking, and what lies behind.

var rig: MatchRig


func _start() -> void:
	rig = MatchRig.new(tree, "res://maps/small_town.tscn")
	rig.server.supply_seed = 4
	rig.server.picks_for_the_slow = false
	for i in 2:
		rig.add_client(ScriptedInput.new())
	await wait_ticks(120)
	rig.server.game.set_mission("radio_mast")
	rig.server.start_match()
	_clear()
	await wait_ticks(20)


func _clear() -> void:
	for attacker in rig.server.attackers.duplicate():
		rig.server.remove_attacker(attacker)


func _locked() -> Array[Door]:
	return rig.server.level.doors.filter(func(door: Door) -> bool: return door.is_locked)


## Puts the first player in front of a door, on the side away from the room.
func _face(door: Door) -> Player:
	var member: GameServer.Member = rig.server.members.values()[0]
	var middle := door.middle()
	var out := middle - Vector3(door.room_area.get_center().x, middle.y, door.room_area.get_center().y)
	var normal := Basis(Vector3.UP, door.rotation.y) * Vector3.RIGHT
	normal *= signf(normal.dot(out))
	member.body.global_position = middle + normal * 1.0 + Vector3.UP * 0.05
	var commands: PlayerCommands = rig.clients[0].source.commands
	commands.yaw = atan2(normal.x, normal.z)
	commands.pitch = 0.0
	await wait_ticks(30)
	return member.body


func test_two_rooms_are_locked_and_everyone_sees_it() -> void:
	await _start()
	var rooms := {}
	for door in rig.server.level.doors:
		if not door.room.is_empty():
			rooms[door.room] = door.is_locked
	check_equal(rooms.size(), 3, "three rooms can be locked")
	check_equal(rooms.values().count(true), 2, "two are")
	for spot in rig.server.level.searches:
		if rooms.has(spot.room):
			rooms[spot.room] = true
	check(rooms.values().all(func(has: bool) -> bool: return has), "there is something to search in each")
	for difference in LevelSummary.differences(rig.server.summary(), rig.clients[1].summary()):
		check(false, difference)
	rig.close()
	await wait_ticks(2)


func test_a_lock_is_cut_quietly() -> void:
	await _start()
	var door := _locked()[0]
	var body := await _face(door)
	check_equal(body.find_target(), door, "the door is in front")
	var commands: PlayerCommands = rig.clients[0].source.commands
	commands.interact = true
	commands.use = true
	await wait_ticks(240)
	check(door.is_locked and not door.is_open, "bare hands do nothing")
	commands.interact = false
	commands.use = false
	await wait_ticks(20)
	for item in rig.server.level.items:
		if item.tool == "cutters":
			body.take(item)
	commands.use = true
	await wait_ticks(120)
	check(door.is_locked, "it takes a moment")
	await wait_ticks(90)
	commands.use = false
	check(not door.is_locked, "then it is cut")
	for other in rig.server.level.doors:
		check(other.room != door.room or not other.is_locked, "and the room is open from all sides")
	await wait_ticks(20)
	check(not rig.clients[1].level.doors[door.net_id].is_locked, "others see it")
	rig.close()
	await wait_ticks(2)


func test_a_door_is_broken_slowly_and_loudly() -> void:
	await _start()
	var door := _locked()[0]
	var body := await _face(door)
	var zombie := rig.server.add_attacker(body.global_position + (body.look_basis() * Vector3.BACK) * 12.0)
	zombie.yaw = body.yaw + PI
	var commands: PlayerCommands = rig.clients[0].source.commands
	commands.light = true
	await wait_ticks(60)
	check(not zombie.is_idle(), "a zombie 12 m away hears it")
	_clear()
	var ticks := 60
	while door.is_locked and ticks < 60 * 90:
		await wait_ticks(10)
		ticks += 10
	commands.light = false
	print("     broken after %.0f s" % (ticks / 60.0))
	check(not door.is_locked, "it gives way")
	check(ticks > 60 * 15 and ticks < 60 * 60, "after a while, %.0f s" % (ticks / 60.0))
	rig.close()
	await wait_ticks(2)


func test_better_things_lie_behind_locks() -> void:
	var loot := MatchRules.load_data("loot")
	var items := MatchRules.load_data("items")
	var scaling := Scaling.new(MatchRules.load_data("match"), 4)
	var behind := 0
	var total := 0
	for random_seed in 40:
		var piles: Array = Loot.deal(loot, items, {"Petrol": 13}, scaling, random_seed, {}, {"Petrol": [5, 6, 7, 8]}, MatchRules.load_data("locks"))["Petrol"]
		for i in piles.size():
			total += piles[i].count("rifle") + piles[i].count("parts_crate")
			behind += piles[i].count("rifle") + piles[i].count("parts_crate") if i in [5, 6, 7, 8] else 0
			check(not (i in [5, 6, 7, 8] and "bolt_cutters" in piles[i]), "the cutters are never locked in")
	check(behind > total * 0.6, "%d of %d of the best finds are behind the lock" % [behind, total])
