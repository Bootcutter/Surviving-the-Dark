extends "res://tests/test_case.gd"
## The rules of a match, run without a 3D scene.

const DAY := 720.0  ## Seconds from one dawn to the next
const TO_NIGHT := 570.0


func _match(players := 4, goal := "stockpile", random_seed := 1) -> MatchRules:
	var rules := MatchRules.new(players, goal, random_seed, 0)
	rules.start()
	return rules


func _solve(rules: MatchRules) -> void:
	for kind: String in rules.crisis_needs:
		for i in rules.crisis_needs[kind]:
			rules.put_in_crate(kind)


func _feed(rules: MatchRules) -> void:
	rules.stock.add("food", rules.mouths)
	rules.cook(rules.mouths)


## Plays whole days in which everyone eats and every crisis is solved.
func _good_days(rules: MatchRules, count: int) -> void:
	for i in count:
		_solve(rules)
		_feed(rules)
		rules.advance(DAY)


func test_a_day_has_four_phases() -> void:
	var rules := MatchRules.new(4, "stockpile", 1, 0)
	var seen: Array = []
	rules.phase_started.connect(func(phase: int, day: int) -> void: seen.append([phase, day]))
	rules.start()
	check_equal(rules.phase_left, 60.0, "dawn")
	rules.advance(60.0)
	check_equal(rules.phase_left, 420.0, "day")
	rules.advance(420.0)
	check_equal(rules.phase_left, 90.0, "dusk")
	rules.advance(89.0)
	check_equal(rules.phase, MatchRules.Phase.DUSK, "not night yet")
	rules.advance(1.0)
	check_equal(rules.phase_left, 150.0, "night")
	rules.advance(150.0)
	check_equal(seen, [[0, 1], [1, 1], [2, 1], [3, 1], [0, 2]], "phases in order")


func test_small_and_large_steps_agree() -> void:
	var one := _match()
	var many := _match()
	one.advance(1000.0)
	for i in 4000:
		many.advance(0.25)
	check_equal([one.day, one.phase, one.morale], [many.day, many.phase, many.morale], "same place in the match")
	check(absf(one.phase_left - many.phase_left) < 0.01, "same time left")


func test_stock_is_counted_at_dawn_only() -> void:
	var rules := _match()
	var changes: Array = []
	rules.stock_counted.connect(func(change: Dictionary) -> void: changes.append(change))
	check_equal(rules.stock.counted["food"], 6, "the first count")
	check(rules.stock.take("food", 4), "food is taken")
	rules.stock.add("fuel", 2)
	check_equal(rules.stock.amount("food"), 2, "the shelves know at once")
	check_equal(rules.stock.counted["food"], 6, "people do not")
	check(not rules.stock.take("food", 3), "you cannot take more than there is")
	check_equal(rules.stock.amount("food"), 2, "and nothing is lost by trying")
	rules.advance(DAY)
	check_equal(rules.stock.counted["food"], 2, "the next dawn tells")
	check_equal(changes[0]["food"], -4, "food is short")
	check_equal(changes[0]["fuel"], 2, "fuel is up")


func test_a_crisis_can_be_solved() -> void:
	var rules := _match()
	check(not rules.crisis_needs.is_empty(), "a crisis is announced at dawn")
	_solve(rules)
	rules.advance(TO_NIGHT)
	check_equal(rules.morale, 70, "morale rises")
	check(rules.effects.is_empty(), "no harm done")


func test_a_failed_crisis_hurts() -> void:
	var rules := _match()
	var results: Array = []
	rules.crisis_resolved.connect(func(_id: String, solved: bool, bad: int) -> void: results.append([solved, bad]))
	_solve(rules)
	rules._crate[rules.crisis_needs.keys()[0]] -= 1
	rules.advance(TO_NIGHT)
	check_equal(results, [[false, 0]], "one short is a failure")
	check_equal(rules.morale, 55, "morale falls")
	check_equal(rules.effects.size(), 1, "the night gets harder")
	check(not rules.put_in_crate("food"), "too late to add more")
	rules.advance(DAY - TO_NIGHT)
	check(rules.effects.is_empty(), "the effect lasts one night")


func test_a_bad_item_ruins_a_good_one() -> void:
	for extra in 2:
		var rules := _match()
		var results: Array = []
		rules.crisis_resolved.connect(func(_id: String, solved: bool, bad: int) -> void: results.append([solved, bad]))
		_solve(rules)
		check(rules.put_in_crate("fuel", true), "it goes in like any other")
		for i in extra:
			rules.put_in_crate(rules.crisis_needs.keys()[0])
		rules.advance(TO_NIGHT)
		check_equal(results, [[extra == 1, 1]], "with %d to spare" % extra)


func test_crises_do_not_repeat() -> void:
	for random_seed in 10:
		var rules := MatchRules.new(4, "stockpile", random_seed, 0)
		var seen := {}
		rules.crisis_announced.connect(func(id: String, _needs: Dictionary) -> void: seen[id] = true)
		rules.start()
		_good_days(rules, 4)
		check_equal(seen.size(), 5, "five days, five crises")


func test_unfed_people_lower_morale() -> void:
	var rules := _match()
	_solve(rules)
	rules.stock.add("food", 1)
	check(not rules.cook(100), "cannot cook what is not there")
	check(rules.cook(3), "three meals for four")
	rules.advance(DAY)
	check_equal(rules.morale, 65, "+5 for the crisis, -5 for one unfed")
	check_equal(rules.history[-1]["cause"], "unfed", "the cause is kept")
	check_equal(rules.history[-1]["day"], 1, "and the day")


func test_ends_in_collapse() -> void:
	var rules := _match()
	var ends: Array = []
	rules.ended.connect(func(won: bool, reason: String) -> void: ends.append([won, reason]))
	rules.advance(DAY * 5)
	check_equal(ends, [[false, "collapse"]], "nobody eats and no crisis is solved")
	check_equal(rules.day, 3, "on day 3")
	check_equal(rules.morale, 0, "morale is gone")
	rules.advance(DAY)
	check_equal([rules.day, ends.size()], [3, 1], "a match ends once")


func test_ends_when_time_is_up() -> void:
	var rules := _match()
	_good_days(rules, 4)
	check(not rules.is_over, "day 5 is played")
	_good_days(rules, 1)
	check_equal([rules.is_over, rules.is_won, rules.end_reason], [true, false, "time"], "the goal was not met")


func test_stockpile_goal() -> void:
	var rules := _match()
	rules.stock.add("food", 14)
	rules.stock.add("fuel", 6)
	_good_days(rules, 1)
	check(not rules.is_over, "too early")
	rules.stock.take("fuel", rules.stock.amount("fuel") - 7)
	_good_days(rules, 2)
	check(not rules.is_over, "one fuel short")
	rules.stock.add("fuel", 1)
	_good_days(rules, 1)
	check_equal([rules.is_won, rules.end_reason], [true, "goal"], "won")


func test_deliver_goal_needs_a_night_held() -> void:
	var rules := _match(4, "radio_mast")
	check(not rules.deliver("food"), "only what is asked for")
	for i in 12:
		check(rules.deliver("parts"), "part %d" % i)
	check(not rules.deliver("parts"), "no more than needed")
	rules.advance(TO_NIGHT)
	check(not rules.is_over, "the night is still to come")
	rules.advance(DAY - TO_NIGHT)
	check(rules.is_won, "won after the night")


func test_a_night_already_begun_does_not_count() -> void:
	var rules := _match(4, "radio_mast")
	_solve(rules)
	_feed(rules)
	rules.advance(TO_NIGHT + 10.0)
	for i in 12:
		rules.deliver("parts")
	rules.advance(140.0)
	check(not rules.is_over, "one more night")
	_good_days(rules, 1)
	check(rules.is_won, "won after a whole night")


func test_shelter_goal() -> void:
	for lost in [1, 2]:
		var rules := _match(4, "shelter")
		for i in 5:
			rules.shelter_stranger()
		check_equal(rules.mouths, 9, "guests eat too")
		for i: int in lost:
			rules.lose_stranger()
		_good_days(rules, 4)
		check(not rules.is_over, "decided at the end")
		_good_days(rules, 1)
		check_equal(rules.is_won, lost == 1, "%d lost" % lost)


func test_scaling() -> void:
	var rules := MatchRules.load_data("match")
	# Players: urgent jobs, a demand of 6, attackers on nights 1 and 5, openings.
	var expected := {4: [3, 6, 15, 35, 2], 7: [5, 11, 27, 62, 3], 10: [6, 15, 38, 88, 4]}
	for players: int in expected:
		var scaling := Scaling.new(rules, players)
		check_equal(
			[scaling.urgent_jobs(), scaling.amount(6), scaling.attackers(1), scaling.attackers(5), scaling.openings_attacked()],
			expected[players], "%d players" % players
		)
	check_equal(Scaling.new(rules, 4).attackers(1, 3), 18, "noise adds attackers")
	check_equal(Scaling.new(rules, 10).waves(53), [40, 13] as Array[int], "never more than 40 at once")
	check_equal(MatchRules.new(7, "stockpile", 1).goal_needs, {"food": 25, "fuel": 14}, "goals scale")


func test_demands_shrink_when_players_leave() -> void:
	var rules := _match(10, "radio_mast")
	check_equal(rules.goal_needs["parts"], 30, "ten players")
	rules.set_players(4)
	check_equal(rules.goal_needs["parts"], 30, "not in the middle of a day")
	_good_days(rules, 1)
	check_equal(rules.goal_needs["parts"], 12, "at the next dawn")
	rules.set_players(10)
	_good_days(rules, 1)
	check_equal(rules.goal_needs["parts"], 12, "they never grow")


func test_noise_lasts_a_day() -> void:
	var rules := _match()
	rules.make_noise(4)
	check_equal(rules.attackers_tonight(), 19, "noise brings more")
	rules.advance(DAY)
	check_equal(rules.attackers_tonight(), 20, "the second night, quiet again")


func test_every_crisis_and_goal_is_usable() -> void:
	for id: String in MatchRules.load_data("crises"):
		for kind: String in MatchRules.load_data("crises")[id]["needs"]:
			check(kind in Stock.KINDS, "%s needs %s" % [id, kind])
	for id: String in MatchRules.load_data("group_goals"):
		check("{" not in MatchRules.describe_goal(id, 7)["to_win"], "every number of %s is filled in" % id)
		check(MatchRules.new(4, id, 1).goal["type"] in ["deliver", "stockpile", "shelter", "flock"], id)


func test_nights_bring_more_of_the_dangerous_kinds() -> void:
	var scaling := Scaling.new(MatchRules.load_data("match"), 4)
	var before := [0, 0]
	for day in range(1, 6):
		var total := scaling.attackers(day)
		var kinds := scaling.kinds_of(total, day)
		var now := [kinds.count("runner"), kinds.count("brute")]
		print("     night %d: %d attackers, %d runners, %d brutes" % [day, total, now[0], now[1]])
		check_equal(kinds.size(), total, "everyone is some kind")
		check(now[0] > before[0] and now[1] >= before[1] and now[1] > 0, "more each night")
		check(kinds.count("walker") > total / 2, "most are walkers")
		before = now


func test_spoiled_meals() -> void:
	var rules := _match()
	var sick: Array[int] = []
	rules.fell_sick.connect(func(people: int) -> void: sick.append(people))
	rules.serve(2, 2)
	var before := rules.history.size()
	rules._eat()
	check_equal(sick, [2] as Array[int], "two fall sick")
	var causes := {}
	for entry in rules.history.slice(before):
		causes[entry["cause"]] = entry["times"]
	check_equal(causes, {"spoiled_food": 2, "unfed": 2}, "and a spoiled meal feeds nobody")
	rules.serve(4)
	before = rules.history.size()
	rules._eat()
	check_equal(rules.history.size(), before, "the next night is fine")


func test_spoiled_food_in_the_crate() -> void:
	for kind: String in ["food", "fuel"]:
		var rules := _match()
		var sick: Array[int] = []
		rules.fell_sick.connect(func(people: int) -> void: sick.append(people))
		rules.crisis_needs = {kind: 2} as Dictionary[String, int]
		rules.put_in_crate(kind)
		rules.put_in_crate(kind)
		rules.put_in_crate("food", true)
		var morale := rules.morale
		rules._resolve_crisis()
		check_equal(rules.morale, morale - 12, "it ruins the crate and lowers morale")
		check_equal(sick.size(), 1 if kind == "food" else 0, "people only eat what was meant as food")


func test_the_count_keeps_spoiled_food_apart() -> void:
	var stock := Stock.new()
	stock.set_amounts({"food": 3, "spoiled": 2})
	stock.count()
	check_equal([stock.counted["food"], stock.counted_spoiled], [3, 2], "five things, three of them food")
	check(not stock.has_all({"food": 4}), "spoiled food does not reach a goal")
