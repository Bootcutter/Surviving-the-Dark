extends "res://tests/test_case.gd"
## The people who live in the base: what they do, and what happens to them.

var rig: MatchRig
var game: MatchHost


func _start(mission: String, players := 1) -> void:
	rig = MatchRig.new(tree, "res://maps/small_town.tscn")
	rig.server.supply_seed = 3
	rig.server.picks_for_the_slow = false
	for i in players:
		rig.add_client(ScriptedInput.new())
	await wait_ticks(120)
	game = rig.server.game
	game.set_mission(mission)
	rig.server.start_match()
	_clear_attackers()
	await wait_ticks(10)


func _stop() -> void:
	rig.close()
	await wait_ticks(2)


func _clear_attackers() -> void:
	for attacker in rig.server.attackers.duplicate():
		rig.server.remove_attacker(attacker)


## Goes on until this is true, and says if it became so.
func _wait_for(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 6.0):
		if done.call():
			return true
		await wait_ticks(10)
	return done.call()


func test_the_mission_decides_how_many_live_here() -> void:
	check_equal(MatchRules.people_at_start("radio_mast", 1), 2, "a few in most missions")
	check_equal(MatchRules.people_at_start("flock", 1), 4, "more in the flock, but fewer for a small group")
	check_equal(MatchRules.people_at_start("flock", 4), 8, "eight for four players")
	check_equal(MatchRules.people_at_start("flock", 10), 8, "and never more than there are beds")
	check("6 of the 8" in str(MatchRules.describe_goal("flock", 4)["to_win"]), "the board says how many must live")
	var plain := Scaling.new(MatchRules.load_data("match"), 4).amounts(MatchRules.load_data("match")["start_stock"])
	check_equal(MatchRules.new(4, "flock", 1).start_stock()["food"], plain["food"] + 16, "they bring some food")
	check(Npc.data()["people"].size() >= 8, "there are enough people")


func test_the_flock_is_won_and_lost() -> void:
	var rules := MatchRules.new(4, "flock", 1)
	rules.start()
	check_equal([rules.mouths, rules.people_needed], [12, 6], "everyone eats")
	rules.lose_person()
	rules.lose_person()
	check(not rules.is_over, "two may die")
	check_equal(rules.mouths, 10, "the dead do not eat")
	rules.lose_person()
	check_equal([rules.is_over, rules.is_won, rules.end_reason], [true, false, "flock"], "not three")
	rules = MatchRules.new(4, "flock", 1)
	rules.start()
	while not rules.is_over:
		rules.serve(rules.mouths)
		rules.change_morale("crisis_solved")
		rules.advance(rules.phase_length())
	check_equal([rules.is_won, rules.day], [true, 5], "it is won after the last night")


func test_they_walk_about_and_everyone_sees_it() -> void:
	await _start("flock", 2)
	var npcs := game.people.npcs
	check_equal(npcs.size(), 4, "all here")
	check_equal(rig.clients[0].npcs.size(), 4, "and shown")
	var walked: Dictionary[int, float] = {}
	var last: Dictionary[int, Vector3] = {}
	for step in 240:
		await wait_ticks(15)
		for npc in npcs:
			if last.has(npc.number):
				walked[npc.number] = walked.get(npc.number, 0.0) + last[npc.number].distance_to(npc.global_position)
			last[npc.number] = npc.global_position
			check(rig.server.level.base_area.has_point(Vector2(npc.global_position.x, npc.global_position.z)), "%s stays inside, at %v" % [npc.title(), npc.global_position])
	for npc in npcs:
		check(walked[npc.number] > 5.0, "%s went somewhere, %.1f m" % [npc.title(), walked[npc.number]])
		var shown: Vector3 = rig.clients[1].npcs[npc.number].path.sample(1e9).origin
		check(shown.distance_to(npc.global_position) < 0.5, "a client sees them where they are")
	check(rig.server.level.doors.filter(func(door: Door) -> bool: return door.is_open).size() <= 2, "they close doors behind them")
	rig.add_client(ScriptedInput.new())
	await wait_ticks(60)
	check_equal(rig.clients[2].npcs.size(), 4, "a late joiner sees them")
	await _stop()


func test_helpers_cook_what_is_missing() -> void:
	await _start("radio_mast")
	for npc in game.people.npcs:
		npc.is_helper = npc.number == 0
	var food: int = rig.server.level.supplies_in_stockroom()["food"]
	game.rules.advance(game.rules.phase_left + 421.0)  # To dusk
	check_equal(game.rules.phase, MatchRules.Phase.DUSK, "it is dusk")
	game.rules.phase_left = 500.0
	check(await _wait_for(func() -> bool: return game.rules.meals + game.rules.spoiled_meals >= 2, 200.0), "two meals are cooked")
	check(rig.server.level.supplies_in_stockroom().get("food", 0) + rig.server.level.supplies_in_stockroom().get("spoiled", 0) < food + 10, "from the shelves")
	await _stop()


func test_helpers_mend_torn_openings() -> void:
	await _start("radio_mast")
	var boards := rig.server.level.boards[2]
	boards.hurt(200.0)
	var before := boards.health
	game.people.npcs[0].is_helper = true
	game.people.npcs[0].rest_left = 0.0
	game.rules.advance(game.rules.phase_left + 1.0)
	check(await _wait_for(func() -> bool: return boards.health > before + 50.0, 200.0), "boards go up again")
	await _stop()


func test_zombies_hunt_them_and_they_run() -> void:
	await _start("flock")
	var member: GameServer.Member = rig.server.members.values()[0]
	member.body.global_position = rig.server.level.spawns[0]
	var npc := game.people.npcs[0]
	npc.global_position = Vector3(0, 0.05, 4)
	npc.go_to(npc.global_position)
	var zombie := rig.server.add_attacker(Vector3(0, 0.05, 8.5))
	zombie.yaw = 0.0
	await wait_ticks(60)
	check(npc.is_afraid(), "they are frightened")
	await wait_ticks(120)
	check(npc.global_position.distance_to(Vector3(0, 0.05, 4)) > 2.0, "and run")
	_clear_attackers()
	var alive := game.rules.people_alive
	var morale := game.rules.morale
	npc.hurt(1000.0, Vector3.ZERO, 0.0, null)
	await wait_ticks(10)
	check_equal(game.rules.people_alive, alive - 1, "one less")
	check(game.rules.morale < morale, "and everyone feels it")
	check_equal(int(rig.clients[0].match_state["people"]), alive - 1, "everyone knows")
	await _stop()


func test_a_zombie_kills_someone_who_cannot_get_away() -> void:
	await _start("flock")
	rig.server.members.values()[0].body.global_position = rig.server.level.spawns[0] + Vector3(0, 0, 40)
	var npc := game.people.npcs[0]
	npc.global_position = Vector3(0, 0.05, 4)
	npc.health = 15.0
	var zombie := rig.server.add_attacker(Vector3(0, 0.05, 5.2))
	zombie.yaw = 0.0
	zombie._target = npc
	zombie._enter(Attacker.State.WINDUP, 0.0)
	await wait_ticks(5)
	check_equal(npc.pose, Npc.Pose.DEAD, "one blow is enough when weak")
	await _stop()


func test_the_hurt_go_to_the_sick_bay() -> void:
	await _start("radio_mast")
	var npc := game.people.npcs[0]
	npc.health = 20.0
	npc.rest_left = 0.0
	npc.is_helper = false
	var bay := rig.server.level.marks["JobTreat"]
	check(await _wait_for(func() -> bool: return npc.has_arrived() and npc.global_position.distance_to(bay) < 2.0, 90.0), "they go there")
	var member: GameServer.Member = rig.server.members.values()[0]
	for item in rig.server.level.items:
		if item.gives == "medicine" and item.place == Item.Place.WORLD:
			member.body.take(item)
			break
	member.body.global_position = bay
	check_equal(game._treat(member.body), "The wounds are treated", "and a player can treat them")
	check_equal(npc.health, 60.0, "completely")
	await _stop()


func test_nobody_is_told_who_helps() -> void:
	await _start("flock")
	check("helper" not in JSON.stringify(rig.clients[0].match_state), "not in the state of the match")
	await _stop()


func test_every_spot_can_be_walked_to() -> void:
	await _start("radio_mast")
	_clear_attackers()
	game.rules.phase_left = 9999.0
	var npc := game.people.npcs[0]
	var marks := rig.server.level.marks
	for from: String in ["JobStock0", "JobTreat", "JobSleep"]:
		for to: String in ["JobCook", "JobRefuel", "JobTools", "JobBell", "JobBarricade0", "JobBarricade3", "JobStock0"]:
			if from == to:
				continue
			npc.errand = {}
			npc.rest_left = 9999.0
			npc.global_position = marks[from]
			npc.go_to(marks[to])
			await _wait_for(npc.has_arrived, 60.0)
			check(npc.global_position.distance_to(marks[to]) < 1.0, "from %s to %s, ended at %v" % [from, to, npc.global_position])
	await _stop()
