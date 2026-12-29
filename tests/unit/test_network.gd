extends "res://tests/test_case.gd"

const DELAY := 9  # 150 ms each way, twice as hard as a 150 ms round trip
const LOSS := 0.02


func _aim(client: GameClient, point: Vector3) -> void:
	var to := point - client.body.eye_position()
	client.source.commands.yaw = atan2(-to.x, -to.z)
	client.source.commands.pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _place(rig: MatchRig, client: GameClient, spot: Vector3) -> void:
	for member: GameServer.Member in rig.server.members.values():
		if member.slot == client.slot:
			member.body.global_position = spot
			member.body.velocity = Vector3.ZERO
	await wait_ticks(60)


func _check_synced(rig: MatchRig) -> void:
	for i in rig.clients.size():
		for difference in LevelSummary.differences(rig.server.summary(), rig.clients[i].summary()):
			check(false, "client %d, %s" % [i, difference])


func test_ten_players_stay_in_sync() -> void:
	var rig := MatchRig.new(tree)
	for i in 10:
		var bot := BotInput.new(i + 1)
		bot.active_ticks = 900
		rig.add_client(bot, DELAY, LOSS)
	await wait_ticks(1500)
	check_equal(rig.server.members.size(), 10, "everyone joined")
	_check_synced(rig)
	var travelled := 0.0
	for client in rig.clients:
		travelled += client.body.global_position.distance_to(client.level.spawns[client.slot])
	check(travelled > 10.0, "the bots really moved, %f m in all" % travelled)
	rig.close()
	await wait_ticks(2)


func test_walking_needs_no_corrections() -> void:
	var rig := MatchRig.new(tree)
	var client := rig.add_client(ScriptedInput.new(), DELAY, LOSS)
	await wait_ticks(90)
	client.source.commands.move = Vector2(0, 1)
	var before := client.body.global_position
	await wait_ticks(3)
	check(client.body.global_position.distance_to(before) > 0.02, "own movement starts at once")
	await wait_ticks(60)
	client.source.commands.sprint = true
	client.source.commands.yaw = 1.0
	await wait_ticks(120)
	check(client.largest_correction < 0.05, "%d corrections, largest %f m" % [
		client.corrections, client.largest_correction])
	rig.close()
	await wait_ticks(2)


func test_eleventh_player_is_refused() -> void:
	var rig := MatchRig.new(tree)
	var reasons: Array[String] = []
	for i in 11:
		var client := rig.add_client(ScriptedInput.new())
		client.ended.connect(func(reason: String) -> void: reasons.append(reason))
		await wait_ticks(3)
	await wait_ticks(10)
	check_equal(rig.server.members.size(), 10, "player limit")
	check_equal(reasons, ["The game is full"] as Array[String], "the eleventh is told why")
	rig.close()
	await wait_ticks(2)


func test_pockets_stay_secret() -> void:
	var rig := MatchRig.new(tree)
	var thief := rig.add_client(ScriptedInput.new())
	var other := rig.add_client(ScriptedInput.new())
	await wait_ticks(60)
	var item := rig.server.level.items[0]
	await _place(rig, thief, Vector3(item.global_position.x, 0.05, 4.1))
	_aim(thief, item.global_position)
	await wait_ticks(10)
	rig.messages.clear()
	thief.source.commands.interact = true
	await wait_ticks(20)
	check_equal(thief.body.pockets.size(), 1, "the owner sees their pocket")
	check_equal(other.level.items[0].place, Item.Place.HIDDEN, "others only see it gone")
	var told := 0
	for entry: Array in rig.messages:
		if entry[0] != 1:
			continue
		var bytes: PackedByteArray = entry[1]
		check(bytes[0] != Wire.INVENTORY, "others get no inventory message")
		if bytes[0] == Wire.ITEM:
			told += 1
			check_equal(bytes[8], Wire.NOBODY, "the holder is not named")
	check_equal(told, 1, "others hear about the item once")
	rig.close()
	await wait_ticks(2)


func test_carrying_and_doors_are_shared() -> void:
	var rig := MatchRig.new(tree)
	var carrier := rig.add_client(ScriptedInput.new(), DELAY, LOSS)
	var watcher := rig.add_client(ScriptedInput.new(), DELAY, LOSS)
	await wait_ticks(90)
	var can: Item = null
	for item in rig.server.level.items:
		if item.label == "fuel can":
			can = item
	await _place(rig, carrier, Vector3(-7, 0.05, 4.2))
	_aim(carrier, can.global_position)
	await wait_ticks(5)
	carrier.source.commands.interact = true
	await wait_ticks(60)
	var seen := watcher.level.items[can.net_id]
	check_equal(seen.place, Item.Place.HELD, "the watcher sees it carried")
	var gap := seen.global_position.distance_to(watcher.puppets[carrier.slot].global_position)
	check(gap < 2.0, "in the carrier's hands, %f m away" % gap)
	await _place(rig, carrier, Vector3(1.8, 0.05, -2))
	_aim(carrier, Vector3(3, 1.2, -2))
	await wait_ticks(5)
	carrier.source.commands.interact = true
	await wait_ticks(90)
	check(rig.server.level.doors[0].is_open, "the door opened")
	var late := rig.add_client(ScriptedInput.new(), DELAY, LOSS)
	await wait_ticks(90)
	check_equal(late.level.items[can.net_id].place, Item.Place.HELD, "a late joiner sees the carried can")
	_check_synced(rig)
	var left_slot := carrier.slot
	rig.clients.erase(carrier)
	carrier.queue_free()
	await wait_ticks(120)
	check_equal(can.place, Item.Place.WORLD, "leaving puts the can down")
	check(not watcher.puppets.has(left_slot), "the player who left is gone")
	_check_synced(rig)
	rig.close()
	await wait_ticks(2)


func test_sped_up_client_gains_nothing() -> void:
	var rig := MatchRig.new(tree)
	var line := rig.hub.add_client()
	line.send(0, PackedByteArray([Wire.HELLO, Wire.VERSION]), true)
	await wait_ticks(5)
	var member: GameServer.Member = rig.server.members.values()[0]
	var start := member.body.global_position
	var seq := 1
	for i in 60:
		for burst in 2:
			var buffer := Wire.start(Wire.COMMANDS)
			buffer.put_u32(seq)
			buffer.put_u32(0)
			buffer.put_u8(1)
			var commands := PlayerCommands.new()
			commands.move = Vector2(1, 0)
			commands.write(buffer)
			line.send(0, buffer.data_array, false)
			seq += 1
		await wait_ticks(1)
	var limit: float = member.body.tuning["walk_speed"] * (60 + GameServer.CREDIT_LIMIT + 5) / 60.0
	var gone := member.body.global_position.distance_to(start)
	check(gone < limit, "moved %f m, the limit is %f" % [gone, limit])
	rig.close()
	await wait_ticks(2)


func test_bad_messages_are_ignored() -> void:
	var rig := MatchRig.new(tree)
	var line := rig.hub.add_client()
	for bytes: PackedByteArray in [
		PackedByteArray(), PackedByteArray([Wire.HELLO]), PackedByteArray([Wire.COMMANDS, 1]),
		PackedByteArray([250, 1, 2, 3]),
	]:
		line.send(0, bytes, true)
	line.send(0, PackedByteArray([Wire.HELLO, Wire.VERSION]), true)
	line.send(0, PackedByteArray([Wire.COMMANDS, 1, 0, 0, 0, 0, 0, 0, 0, 200, 5]), true)
	await wait_ticks(5)
	check_equal(rig.server.members.size(), 1, "a proper hello still works")
	var member: GameServer.Member = rig.server.members.values()[0]
	check_equal(member.queue.size(), 0, "broken commands are dropped")
	rig.close()
	await wait_ticks(2)
