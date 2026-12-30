extends "res://tests/support/town_case.gd"
## Supplies: what is hidden where, searching, and carrying things home.

const SPOTS := {"Petrol": 13, "School": 15, "Market": 15}

var rig: MatchRig


func _deal(random_seed: int, players := 4) -> Dictionary:
	return Loot.deal(
		MatchRules.load_data("loot"), MatchRules.load_data("items"), SPOTS,
		Scaling.new(MatchRules.load_data("match"), players), random_seed
	)


func _amounts(piles: Array) -> Dictionary:
	var items := MatchRules.load_data("items")
	var result := {}
	for pile: Array in piles:
		for kind: String in pile:
			result[items[kind]["gives"]] = result.get(items[kind]["gives"], 0) + int(items[kind]["amount"])
	return result


func test_each_place_gives_what_the_plan_says() -> void:
	var piles := _deal(1)
	var petrol := _amounts(piles["Petrol"])
	var school := _amounts(piles["School"])
	var market := _amounts(piles["Market"])
	print("     petrol %s, school %s, market %s" % [petrol, school, market])
	check(petrol["fuel"] > petrol["food"] and petrol["parts"] > petrol["food"], "petrol station: fuel and parts")
	check(school["food"] > school["parts"] and school["medicine"] > school["parts"], "school: food and medicine")
	check(market["food"] > school["food"], "the market has the most food")
	for kind: String in market:
		check(kind == "food" or market[kind] <= 2, "the market gives little %s" % kind)


func test_dealing_is_different_each_match_and_complete() -> void:
	check(_deal(1) != _deal(2), "two matches differ")
	check(_deal(3) == _deal(3), "the same seed gives the same")
	var items := MatchRules.load_data("items")
	for players in [4, 10]:
		for random_seed in 20:
			var piles := _deal(random_seed, players)
			for place: String in piles:
				var wanted := {}
				for kind: String in MatchRules.load_data("loot")["places"][place]:
					var number := Scaling.new(MatchRules.load_data("match"), players).amount(MatchRules.load_data("loot")["places"][place][kind])
					wanted[items[kind]["gives"]] = wanted.get(items[kind]["gives"], 0) + number * int(items[kind]["amount"])
				check_equal(_amounts(piles[place]), wanted, "nothing is lost at %s" % place)
				if players == 4:
					for pile: Array in piles[place]:
						check(pile.size() <= 3, "at most 3 at a spot")
						check(pile.filter(func(k: String) -> bool: return items[k]["large"]).size() <= 1, "one large thing at a spot")


func test_every_find_can_be_reached() -> void:
	for supply_seed in range(1, 7):
		await _open(supply_seed)
		server.place_supplies(Scaling.new(MatchRules.load_data("match"), 4), {})
		var finder := GameServer.Member.new()
		finder.body = (load("res://world/player/player.tscn") as PackedScene).instantiate()
		server.add_child(finder.body)
		for i in 4:
			finder.body.pockets.append(server.level.items[i])  # Full pockets, so everything lands on the floor
		for i in server.level.searches.size():
			server._find_supplies(finder, i)
		await wait_ticks(120)
		var floor_count := 0
		for i in server.level.searches.size():
			var at := server.level.searches[i].at
			for id: int in server._finds[i]:
				var item := server.level.items[id]
				floor_count += 1
				check(item.place == Item.Place.WORLD, "%s is there" % item.label)
				var gap := Vector2(item.global_position.x - at.x, item.global_position.z - at.z).length()
				# Things may have tipped over, and the physics lets them sink 2 cm.
				var lowest := minf(item.size.x, minf(item.size.y, item.size.z)) / 2.0 - 0.03
				check(gap < 2.0 and item.global_position.y > lowest and item.global_position.y < 1.0, "%s lies near its spot, at %v" % [item.label, item.global_position])
				check(_clear(at + Vector3.UP * 1.65, item.global_position + Vector3.UP * item.size.y / 2.0), "%s is in view from its spot" % item.label)
		var issued := server.level.items.filter(func(item: Item) -> bool: return item.is_issued).size()
		check_equal(floor_count + issued, server.level.items.size(), "every supply was at a spot")
		finder.body.pockets.clear()
		await _close()


func _start(count: int) -> void:
	rig = MatchRig.new(tree, "res://maps/small_town.tscn")
	for i in count:
		rig.add_client(ScriptedInput.new(), 4, 0.02)
	await wait_ticks(120)
	rig.server.start_match()
	for attacker in rig.server.attackers.duplicate():
		rig.server.remove_attacker(attacker)
	await wait_ticks(30)


func _body(number: int) -> Player:
	for member: GameServer.Member in rig.server.members.values():
		if member.slot == rig.clients[number].slot:
			return member.body
	return null


## A spot with only small things, or one with something large.
func _spot(large: bool) -> int:
	for i in rig.server._finds.size():
		var finds: Array = rig.server._finds[i]
		var big := finds.any(func(id: int) -> bool: return rig.server.level.items[id].large)
		if not finds.is_empty() and big == large:
			return i
	return -1


func _stand(number: int, place: Vector3) -> void:
	_body(number).global_position = place
	_body(number).velocity = Vector3.ZERO
	rig.clients[number].source.commands.pitch = 1.2  # Looking up, at nothing
	await wait_ticks(40)


func _check_synced() -> void:
	await wait_ticks(90)
	for i in rig.clients.size():
		for difference in LevelSummary.differences(rig.server.summary(), rig.clients[i].summary()):
			check(false, "client %d, %s" % [i, difference])


func test_searching_is_shared_but_finds_are_secret() -> void:
	await _start(2)
	var spot := _spot(false)
	var finds: Array = rig.server._finds[spot]
	var commands: PlayerCommands = rig.clients[0].source.commands
	await _stand(0, rig.server.level.searches[spot].at)
	check(rig.clients[0].can_search, "searching is offered")
	commands.use = true
	await wait_ticks(240)
	commands.use = false
	await wait_ticks(30)
	check(not rig.server.level.searches[spot].searched, "letting go stops the search")
	rig.messages.clear()
	commands.use = true
	await wait_ticks(400)
	check(not rig.server.level.searches[spot].searched, "and it starts over")
	check(rig.clients[0].help_progress > 50, "progress shows")
	await wait_ticks(120)
	commands.use = false
	await wait_ticks(20)
	check(rig.clients[1].level.searches[spot].searched, "everyone sees it was searched")
	check_equal(rig.clients[0].body.pockets.size(), finds.size(), "the finder has everything")
	check(not rig.clients[0].can_search, "a spot is searched once")
	for entry: Array in rig.messages:
		var bytes: PackedByteArray = entry[1]
		if entry[0] == 1:
			check(bytes[0] not in [Wire.ITEM, Wire.INVENTORY, Wire.NOTICE], "the other is not told what was found")
	rig.add_client(ScriptedInput.new())
	await wait_ticks(60)
	check(rig.clients[2].level.searches[spot].searched, "a late joiner knows too")
	await _check_synced()
	rig.close()
	await wait_ticks(2)


func test_a_large_find_is_carried_home() -> void:
	await _start(2)
	var spot := _spot(true)
	var commands: PlayerCommands = rig.clients[0].source.commands
	await _stand(0, rig.server.level.searches[spot].at)
	commands.use = true
	await wait_ticks(510)
	commands.use = false
	var large: Item = null
	for id: int in rig.server._finds[spot]:
		if rig.server.level.items[id].large:
			large = rig.server.level.items[id]
	check_equal(large.place, Item.Place.WORLD, "it stands on the floor")
	var to := large.global_position - _body(0).eye_position()
	commands.yaw = atan2(-to.x, -to.z)
	commands.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await wait_ticks(20)
	commands.interact = true
	await wait_ticks(20)
	check_equal(large.place, Item.Place.HELD, "it can be picked up")
	var before: int = rig.server.level.supplies_in_stockroom().get(large.gives, 0)
	_body(0).global_position = Vector3(0, 0.05, -5.2)
	commands.pitch = 0.0
	commands.yaw = 0.0
	await wait_ticks(40)
	commands.drop = true
	await wait_ticks(90)
	check_equal(rig.server.level.supplies_in_stockroom().get(large.gives, 0) - before, large.amount, "it counts in the stockroom")
	await _check_synced()
	rig.close()
	await wait_ticks(2)
