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
	check(not rig.clients[1].match_state["running"], "nothing runs before the bell")
	check(rig.server.level.supplies_in_stockroom().is_empty(), "nor is there any stock")
	await _work(0, "JobBell", 2.0)
	check(game.is_running, "the bell starts it")
	for client in rig.clients:
		check(client.match_state["running"], "everyone knows")
		check_equal(client.match_state["phase"], "dawn", "it is dawn")
		check_equal(client.level.items.size(), rig.server.level.items.size(), "the same supplies exist")
	check_equal(rig.server.level.supplies_in_stockroom(), {"food": 3, "fuel": 2, "medicine": 1, "parts": 2} as Dictionary[String, int], "stock for two, on the floor")
	check_equal(int(rig.clients[0].match_state["counted"]["food"]), 3, "and counted")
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
	_give(0, "food")
	await _work(0, "JobCrate", 1.5)
	check_equal(_member(0).body.pockets.size(), 1, "the crate takes only what is needed")
	_give(0, "parts")
	await _work(0, "JobCrate", 1.5)
	check_equal(int(rig.clients[1].match_state["crated"]), 1, "everyone sees that something went in")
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
	game.rules.goal_needs = {"food": 4} as Dictionary[String, int]
	_clear_attackers()
	await _skip_to(MatchRules.Phase.NIGHT)
	game.rules.serve(4)
	game.rules.advance(150.0)
	await wait_ticks(60)
	for client in rig.clients:
		check_equal([client.match_state["won"], client.match_state["reason"]], [true, "goal"], "won for everyone")
	await _stop()
