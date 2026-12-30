extends "res://tests/test_case.gd"
## A whole match in the host's world: jobs, warmth, nights and both endings.

var rig: MatchRig
var game: MatchHost


func _start(count: int, delay := 0) -> void:
	rig = MatchRig.new(tree, "res://maps/small_town.tscn")
	for i in count:
		rig.add_client(ScriptedInput.new(), delay, 0.02 if delay > 0 else 0.0)
	await wait_ticks(120)
	game = rig.server.game


func _stop() -> void:
	rig.close()
	await wait_ticks(2)


func _member(number: int) -> GameServer.Member:
	for member: GameServer.Member in rig.server.members.values():
		if member.slot == rig.clients[number].slot:
			return member
	return null


func _clear_attackers() -> void:
	for attacker in rig.server.attackers.duplicate():
		rig.server.remove_attacker(attacker)


## Stands a player at a job spot, looking at nothing, and works for a while.
func _work(number: int, job: String, seconds: float) -> void:
	var member := _member(number)
	var commands: PlayerCommands = rig.clients[number].source.commands
	member.body.global_position = rig.server.level.jobs[job]
	member.body.velocity = Vector3.ZERO
	commands.pitch = 1.3
	commands.use = false
	await wait_ticks(30)
	commands.use = true
	await wait_ticks(roundi(seconds * 60.0) + 12)
	commands.use = false
	await wait_ticks(15)


## Hands a player something that gives this supply.
func _give(number: int, kind: String, large := false) -> Item:
	for item in rig.server.level.items:
		if item.gives == kind and item.large == large and item.place == Item.Place.WORLD:
			_member(number).body.take(item)
			return item
	return null


func test_the_bell_starts_the_match() -> void:
	await _start(2)
	game.set_mission("radio_mast")
	check(not rig.clients[1].match_state["running"], "nothing runs before the bell")
	check(rig.server.level.supplies_in_stockroom().is_empty(), "nor is there any stock")
	await _work(0, "JobBell", 2.0)
	check(game.is_running, "the bell starts it")
	for client in rig.clients:
		check(client.match_state["running"], "everyone knows")
		check_equal(client.match_state["phase"], "dawn", "it is dawn")
		check_equal(client.level.items.size(), rig.server.level.items.size(), "the same supplies exist")
	check_equal(rig.server.level.supplies_in_stockroom(), {"food": 7, "fuel": 2, "medicine": 1, "parts": 2} as Dictionary[String, int], "stock for two, and food for the two who live here")
	check_equal(int(rig.clients[0].match_state["counted"]["food"]), 7, "and counted")
	rig.add_client(ScriptedInput.new())
	await wait_ticks(60)
	check(rig.clients[2].match_state["running"], "a late joiner knows")
	for difference in LevelSummary.differences(rig.server.summary(), rig.clients[2].summary()):
		check(false, difference)
	await _stop()


func test_jobs_use_what_you_carry() -> void:
	await _start(1)
	rig.server.start_match()
	_clear_attackers()
	await wait_ticks(20)
	var body := _member(0).body
	await _work(0, "JobRefuel", 3.0)
	check_equal(game.rules.power_days, 1, "no fuel, no work")
	_give(0, "fuel")
	await _work(0, "JobRefuel", 3.0)
	check_equal([game.rules.power_days, body.pockets.size()], [2, 0], "one fuel is one more day")
	_give(0, "food")
	_give(0, "food")
	await _work(0, "JobCook", 20.0)
	check_equal([game.rules.meals, body.pockets.size()], [2, 0], "two meals")
	check_equal(int(rig.clients[0].match_state["meals"]), 2, "the player sees them")
	body.health = 40.0
	_give(0, "medicine")
	await _work(0, "JobTreat", 8.0)
	check_equal([body.health, body.pockets.size()], [100.0, 0], "healed")
	await _stop()


func test_the_crate_and_the_radio() -> void:
	await _start(2)
	rig.server.start_match()
	_clear_attackers()
	game.rules.crisis_needs = {"parts": 1} as Dictionary[String, int]
	game.tell_all()
	await wait_ticks(20)
	var food := _give(0, "food")
	var part := _give(0, "parts")
	await wait_ticks(10)
	rig.clients[0].move_item(part, Wire.Move.CRATE)
	await wait_ticks(10)
	check_equal(_member(0).body.pockets.size(), 2, "not from across the room")
	_member(0).body.global_position = rig.server.level.jobs["JobCrate"]
	await wait_ticks(20)
	check_equal(rig.clients[0].job, "JobCrate", "the player stands at the crate")
	rig.clients[1].move_item(part, Wire.Move.CRATE)
	await wait_ticks(10)
	check_equal(_member(0).body.pockets.size(), 2, "nobody can move what is in your pockets")
	rig.clients[0].move_item(part, Wire.Move.CRATE)
	rig.clients[0].move_item(food, Wire.Move.CRATE)
	await wait_ticks(10)
	check_equal(_member(0).body.pockets.size(), 0, "the crate takes anything")
	check_equal(int(rig.clients[1].match_state["crated"]), 2, "everyone sees that something went in")
	check_equal(NoticeBoard.lines_for("crisis", rig.clients[1].match_state).slice(2), ["Needs before dark: 1 part", "Things in the crate: 2"] as Array[String], "the board says so")
	check(not JSON.stringify(rig.clients[1].match_state).contains("_crate"), "but not what")
	game.rules.goal = MatchRules.load_data("group_goals")["radio_mast"]
	game.rules.goal_needs = {"parts": 6} as Dictionary[String, int]
	game.tell_all()
	await wait_ticks(20)
	_give(0, "parts")
	await _work(0, "JobRadio", 2.0)
	check_equal(int(rig.clients[1].match_state["delivered"]["parts"]), 1, "the radio is being repaired")
	await _stop()


func test_boards_cost_parts() -> void:
	await _start(2)
	rig.server.start_match()
	_clear_attackers()
	await wait_ticks(20)
	var boards := rig.server.level.boards[0]
	boards.hurt(boards.full_health)
	var body := _member(0).body
	var commands: PlayerCommands = rig.clients[0].source.commands
	body.global_position = boards.global_position + Vector3(0, 0.05, 1.2)
	commands.use = true
	await wait_ticks(120)
	check(boards.is_broken, "nothing without parts")
	_give(0, "parts")
	await wait_ticks(60 * 7)
	check_equal([boards.planks, body.pockets.size()], [3, 0], "one part is half of the boards")
	_give(0, "parts")
	await wait_ticks(60 * 6)
	check_equal(boards.planks, 6, "two parts are all of them")
	await _stop()


func test_warmth() -> void:
	await _start(1)
	rig.server.start_match()
	_clear_attackers()
	var member := _member(0)
	member.warmth = 50.0
	await wait_ticks(120)
	check(member.warmth > 55.0, "the heated base warms you")
	game.rules.power_days = 0
	member.warmth = 50.0
	await wait_ticks(60 * 10)
	var inside := 50.0 - member.warmth
	member.body.global_position = Vector3(20, 0.05, 0)
	await wait_ticks(30)
	member.warmth = 50.0
	await wait_ticks(60 * 10)
	var outside := 50.0 - member.warmth
	check(inside > 0.0 and outside > inside * 2.0, "colder outside: %f against %f" % [outside, inside])
	member.warmth = 0.0
	await wait_ticks(60 * 4)
	check(member.body.health < 96.0, "freezing hurts, %f" % member.body.health)
	check(rig.clients[0].warmth <= 1, "the player knows")
	await _stop()


## Skips ahead to a moment in the day.
func _skip_to(phase: MatchRules.Phase) -> void:
	while game.is_running and game.rules.phase != phase:
		game.rules.advance(game.rules.phase_left)
	await wait_ticks(5)


func test_a_night_brings_every_attacker_in_waves() -> void:
	for players: int in {4: 15, 7: 27, 10: 38}:
		await _start(players)
		game.set_mission("radio_mast")  # The flock could be lost before the night is over
		rig.server.start_match()
		await _skip_to(MatchRules.Phase.DUSK)
		game.rules._crate.assign(game.rules.crisis_needs)
		var wanted: int = {4: 15, 7: 27, 10: 38}[players]
		_clear_attackers()
		for member: GameServer.Member in rig.server.members.values():
			member.body.health = 100000.0
		var seen := {}
		var most := 0
		game.rules.advance(game.rules.phase_left)
		var early := 0
		for i in 60 * 14:
			await wait_ticks(10)
			for attacker in rig.server.attackers:
				seen[attacker.id] = true
			most = maxi(most, rig.server.attackers.size())
			if i == 60:
				early = seen.size()
			if game.rules.phase != MatchRules.Phase.NIGHT:
				break
		check_equal(seen.size() - 14 if game.rules.phase == MatchRules.Phase.DAWN else seen.size(), wanted, "attackers for %d players" % players)
		check(early > 0 and early <= ceili(wanted / 3.0), "they come in waves, %d first" % early)
		check(most <= 54, "never too many at once")
		var broken := rig.server.level.boards.filter(func(boards: Boards) -> bool: return boards.planks < 6).size()
		print("     %d players: %d attackers, %d openings damaged, morale %d" % [players, wanted, broken, game.rules.morale])
		check(broken > 0, "they got to the boards")
		await _stop()


func test_attackers_leave_by_day() -> void:
	await _start(1)
	rig.server.start_match()
	_clear_attackers()
	var one := rig.server.add_attacker(Vector3(0, 0.05, 18))
	one.is_raider = true
	one.spec = one.spec.duplicate()
	one.spec["sight"] = 0.0
	await wait_ticks(60 * 25)
	check(not is_instance_valid(one) or one.is_queued_for_deletion(), "it went away")
	await _stop()


func test_the_dead_return_at_dawn_and_a_wipe_ends_it() -> void:
	await _start(2)
	rig.server.start_match()
	_clear_attackers()
	_member(0).body.mode = Player.Mode.DEAD
	await wait_ticks(120)
	check_equal(_member(0).body.mode, Player.Mode.DEAD, "no quick return")
	check(rig.clients[0].seconds_left > 700, "a long wait, %d s" % rig.clients[0].seconds_left)
	game.rules.crisis_needs.clear()
	for i in 4:
		game.rules.advance(game.rules.phase_left)
	await wait_ticks(20)
	check_equal(_member(0).body.mode, Player.Mode.UP, "back at dawn")
	for i in 2:
		_member(i).body.mode = Player.Mode.DEAD
	await wait_ticks(20)
	check(game.rules.is_over, "nobody left, nothing goes on")
	for client in rig.clients:
		check_equal([client.match_state["over"], client.match_state["won"], client.match_state["reason"]], [true, false, "nobody_left"], "everyone sees the end")
	await _stop()


func test_a_match_can_be_won() -> void:
	await _start(4, 4)
	game.start(2)
	for random_seed in range(3, 40):
		if game.rules.goal["type"] == "stockpile":
			break
		game.rules.goal = MatchRules.load_data("group_goals")["stockpile"]
	game.rules.goal = game.rules.goal.duplicate()
	game.rules.goal["earliest_night"] = 1
	game.rules.goal_needs = {"food": 4} as Dictionary[String, int]
	_clear_attackers()
	await _skip_to(MatchRules.Phase.NIGHT)
	game.rules.serve(4)
	game.rules.advance(150.0)
	await wait_ticks(60)
	for client in rig.clients:
		check_equal([client.match_state["won"], client.match_state["reason"]], [true, "goal"], "won for everyone")
	await _stop()


func test_shelves_hold_the_supplies() -> void:
	await _start(2)
	rig.server.start_match()
	_clear_attackers()
	await wait_ticks(20)
	var level := rig.server.level
	check_equal(level.racks.map(func(rack: Rack) -> String: return rack.kind), Stock.KINDS as Array, "one shelf for each kind")
	for item in level.items:
		if item.place == Item.Place.WORLD and not item.gives.is_empty():
			check(item.freeze and item.global_position.y > 0.1, "%s stands on a shelf" % item.label)
	var rack := level.racks[0]
	var body := _member(0).body
	var commands: PlayerCommands = rig.clients[0].source.commands
	var before: int = level.supplies_in_stockroom()["food"]
	var part := _give(0, "parts")
	for i in 2:
		_give(0, "food")
	for item in level.items:  # A large one from town
		if item.gives == "food" and item.large:
			item.spoiled = false
			body.take(item)
			break
	body.global_position = rack.global_position + Vector3(0.4, 0.05, 1.0)
	commands.yaw = 0.0
	commands.pitch = -0.05
	await wait_ticks(20)
	check_equal(rig.clients[0].look_target, rig.clients[0].level.racks[0], "the player looks at the shelf")
	check(rig.clients[0].look_target.prompt(rig.clients[0].body).begins_with("Put 3 things"), "and is told what goes there")
	commands.interact = true
	await wait_ticks(1)
	commands.interact = false
	await wait_ticks(30)
	check_equal(body.belongings(), [part] as Array[Item], "all the food goes on the shelf, the part does not")
	check_equal(level.supplies_in_stockroom()["food"], before + 4, "and counts")
	for difference in LevelSummary.differences(rig.server.summary(), rig.clients[1].summary()):
		check(false, difference)
	# Everything can be seen from the front, and taken off again.
	var on_shelf := level.items.filter(func(item: Item) -> bool: return item.place == Item.Place.WORLD and rack.accepts(item))
	for item: Item in on_shelf:
		var to := item.global_position - body.eye_position()
		body.global_position.x = item.global_position.x
		to.x = 0.0
		commands.pitch = atan2(to.y, absf(to.z))
		await wait_ticks(15)
		check_equal(body.find_target(), item, "%s can be taken" % item.label)
	rig.clients[0].move_item(part, Wire.Move.GROUND)
	await wait_ticks(30)
	check_equal(part.place, Item.Place.WORLD, "dragging to the ground puts it down")
	await _stop()


func test_a_shelf_can_hold_enough_for_ten() -> void:
	var rack := Rack.new()
	rack.size.x = 5.0
	tree.root.add_child(rack)
	var specs := MatchRules.load_data("items")
	var items: Array[Item] = []
	var amount := 0
	for i in 60:
		var item := Item.create(specs["food_crate" if i < 10 else "tin"])
		tree.root.add_child(item)
		var place: Variant = rack.reserve(item)
		if place == null:
			item.free()
			break
		item.rest(place)
		items.append(item)
		amount += item.amount
	check(amount >= 50, "the stockpile goal for ten players fits, %d" % amount)
	for i in items.size():
		for j in i:
			var gap := (items[i].global_position - items[j].global_position).abs()
			var least := (items[i].size + items[j].size) / 2.0
			check(gap.x > least.x - 0.001 or gap.y > least.y - 0.001, "nothing overlaps")
	for item in items:
		item.free()
	rack.free()
	await wait_ticks(1)


func test_only_the_holder_can_tell_that_food_is_spoiled() -> void:
	await _start(2)
	rig.server.start_match()
	_clear_attackers()
	await wait_ticks(20)
	var foods := rig.server.level.items.filter(func(item: Item) -> bool: return item.gives == "food")
	var share := foods.filter(func(item: Item) -> bool: return item.spoiled).size() / float(foods.size())
	check(share > 0.02 and share < 0.45, "some of the food is spoiled, %f" % share)
	var tin := _give(0, "food")
	tin.spoiled = true
	_member(0).body.inventory_changed.emit()
	await wait_ticks(20)
	check(rig.clients[0].level.items[tin.net_id].spoiled, "the holder can tell")
	rig.messages.clear()
	_member(0).body.drop(tin)
	await wait_ticks(20)
	for client in rig.clients:
		check(client.level.items.all(func(item: Item) -> bool: return not item.spoiled), "nobody can tell from outside")
	_member(0).body.take(tin)
	await _work(0, "JobCook", 20.0)
	check_equal(int(rig.clients[1].match_state["meals"]), 1, "it looks like any meal")
	for entry: Array in rig.messages:
		if entry[1][0] == Wire.MATCH:
			check_equal(int(JSON.parse_string(Wire.open(entry[1]).get_utf8_string())["counted_spoiled"]), 0, "no hint in what everyone is told")
	game.rules.crisis_needs.clear()
	_member(0).body.health = 100.0
	_member(1).body.health = 100.0
	for i in 4:
		game.rules.advance(game.rules.phase_left)
	var total := _member(0).body.health + _member(1).body.health
	for npc in game.people.npcs:
		total += npc.health
	check_equal(total, 170.0 + 60.0 * game.people.npcs.size(), "one of those who eat is sick at dawn")
	await _stop()


## Something that nobody has yet, also if it has not been found in town.
func _find(label: String) -> Item:
	for item in rig.server.level.items:
		var is_free := item.place == Item.Place.WORLD or item.place == Item.Place.HIDDEN and not rig.server.members.values().any(
			func(member: GameServer.Member) -> bool: return item in member.body.pockets
		)
		if item.label.begins_with(label) and is_free:
			return item
	return null


func test_gear_is_worn_and_seen() -> void:
	await _start(4)
	rig.server.start_match()
	_clear_attackers()
	await wait_ticks(20)
	var body := _member(0).body
	var coat := _find("winter coat")
	body.take(coat)
	var helmet := _find("hockey helmet")
	body.take(helmet)
	var second := _find("hockey helmet")
	body.take(second)
	await wait_ticks(20)
	check_equal(body.gear(), [coat, helmet] as Array[Item], "gear goes on by itself")
	check_equal(body.carried, second, "a second helmet is carried")
	check_equal(rig.clients[1].level.items[coat.net_id].place, Item.Place.WORN, "others see it worn")
	rig.add_client(ScriptedInput.new())
	await wait_ticks(60)
	check_equal(rig.clients[4].level.items[helmet.net_id].place, Item.Place.WORN, "so does a late joiner")
	rig.clients[1].move_item(coat, Wire.Move.HANDS)
	rig.clients[0].move_item(second, Wire.Move.WEAR)
	await wait_ticks(20)
	check_equal([body.worn["head"], body.carried], [second, helmet], "helmets swap")
	check_equal(body.worn.get("body"), coat, "nobody takes the coat off someone else")
	body.health = 100.0
	body.hurt(20.0, Vector3.ZERO, 0.0, null)
	check(absf(body.health - 87.0) < 0.1, "a helmet softens hits, %f" % body.health)
	rig.clients[0].move_item(helmet, Wire.Move.GROUND)
	await wait_ticks(20)
	rig.clients[0].move_item(coat, Wire.Move.HANDS)
	await wait_ticks(20)
	check_equal(body.carried, coat, "the coat comes off")
	check_equal(body.warmth_factor(), 1.0, "and no longer warms")
	check_equal(rig.clients[0].body.worn.has("body"), false, "the owner knows")
	await _stop()


func test_the_rifle() -> void:
	await _start(2, 9)
	rig.server.start_match()
	_clear_attackers()
	await wait_ticks(40)
	var body := _member(0).body
	var commands: PlayerCommands = rig.clients[0].source.commands
	var rifle := _find("hunting rifle")
	body.take(rifle)
	body.take(_find("cartridges"))
	body.global_position = rig.server.level.jobs["JobBell"]
	commands.gun = Player.Gun.RIFLE
	commands.pitch = 1.3
	await wait_ticks(60)
	check(body.is_armed and rig.clients[0].body.is_armed, "it is in their hands")
	check(rig.clients[1].puppets[rig.clients[0].slot].is_armed, "and others see it")
	var noise := game.rules.noise
	for i in 3:
		await _fire(commands)
	check_equal(rifle.rounds, 0, "three shots")
	check(game.rules.noise > noise, "are heard")
	await _fire(commands)
	check_equal([rifle.rounds, body.pockets.size()], [3, 0], "then it is loaded")
	check_equal(rig.clients[0].body.worn["shoulder"].rounds, 3, "and the owner can see that")
	for difference in LevelSummary.differences(rig.server.summary(), rig.clients[1].summary()):
		check(false, difference)
	await _stop()


func _fire(commands: PlayerCommands) -> void:
	commands.light = true
	await wait_ticks(4)
	commands.light = false
	await wait_ticks(110)


func test_everyone_can_read_the_mission_before_the_bell() -> void:
	await _start(3)
	game.set_mission("radio_mast")
	await wait_ticks(60)
	for client in rig.clients:
		var mission: Dictionary = client.match_state.get("mission", {})
		check_equal(mission.get("title", ""), "A Voice in the Static", "the title")
		check("Bring 9 spare parts" in mission.get("to_win", ""), "for three players")
	game.start(2)
	check_equal(game.rules.goal_id, "radio_mast", "the match is about the same mission")
	await _stop()
