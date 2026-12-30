extends "res://tests/test_case.gd"
## Secret goals: the rules, and that nobody hears about someone else's.

var rig: MatchRig
var game: MatchHost


func _random(random_seed: int) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	return random


func _begin(count: int, mode := "always") -> void:
	rig = MatchRig.new(tree, "res://maps/small_town.tscn")
	for i in count:
		rig.add_client(ScriptedInput.new())
	await wait_ticks(120)
	game = rig.server.game
	game.secrets.betrayer_mode = mode
	rig.server.start_match()
	for attacker in rig.server.attackers.duplicate():
		rig.server.remove_attacker(attacker)
	await wait_ticks(40)


func _stop() -> void:
	rig.close()
	await wait_ticks(2)


func _member(number: int) -> GameServer.Member:
	for member: GameServer.Member in rig.server.members.values():
		if member.slot == rig.clients[number].slot:
			return member
	return null


func _set_goal(member: GameServer.Member, id: String) -> void:
	game.secrets._give(member, id)


func _things(kind: String, count: int) -> Array:
	var all := rig.server.level.items.filter(func(item: Item) -> bool: return item.gives == kind and not item.large)
	for item: Item in all:
		item.spoiled = false
	return all.slice(0, count)


func test_every_goal_is_complete() -> void:
	for id: String in Secrets.data()["goals"]:
		var note := Secrets.describe(id, "HideoutMast")
		check("{" not in note["task"], "%s has all its numbers" % id)
		for fact: String in Secrets.spec(id)["wants"]:
			check(Secrets.data()["facts"].has(fact), "%s: %s has a name" % [id, fact])
	check(Secrets.ids("loyal").size() >= 3 and Secrets.ids("betrayer").size() >= 1, "the first goals")


func test_betrayers_are_as_many_as_planned() -> void:
	for players in range(1, 11):
		var seen := {}
		for i in 60:
			var goals := Secrets.deal(players, "possible", _random(i))
			check_equal(goals.size(), players, "one each")
			seen[goals.filter(Secrets.is_betrayer).size()] = true
		var most := 0 if players < 3 else 1 if players < 7 else 2
		check_equal(seen.size(), 1 if most == 0 else 2, "none, or %d of %d" % [most, players])
		check(seen.has(0) and seen.has(most), "%d players" % players)
		check_equal(Secrets.deal(players, "always", _random(1)).filter(Secrets.is_betrayer).size(), maxi(most, 1), "always")
		check_equal(Secrets.deal(players, "none", _random(1)).filter(Secrets.is_betrayer).size(), 0, "none")


func test_who_wins() -> void:
	var dose := {"medicine": 2}
	check_equal(Secrets.result("promised_dose", dose, true, 4), "win", "both")
	check_equal(Secrets.result("promised_dose", {}, true, 4), "partial", "only the group")
	check_equal(Secrets.result("promised_dose", dose, false, 4), "loss", "the group fell")
	var paid := {"left_supplies": 7}
	check_equal(Secrets.result("the_buyers", paid, false, 3), "win", "the betrayer")
	check_equal(Secrets.result("the_buyers", paid, false, 2), "loss", "too early")
	check_equal(Secrets.result("the_buyers", paid, true, 5), "loss", "the group made it")
	check_equal(Secrets.result("the_buyers", {"left_supplies": 5}, false, 5), "loss", "not paid")


func test_nobody_hears_the_secret_of_another() -> void:
	await _begin(4)
	for number in 4:
		var member := _member(number)
		var own := Secrets.describe(member.secret["id"], member.secret["hideout"])
		check_equal(rig.clients[number].secret.get("task", ""), own["task"], "their own")
	for entry: Array in rig.messages:
		var bytes: PackedByteArray = entry[1]
		if bytes[0] == Wire.SECRET:
			var told: Dictionary = JSON.parse_string(Wire.open(bytes).get_utf8_string())
			check_equal(told["title"], Secrets.spec(_member(entry[0]).secret["id"])["title"], "sent to its owner")
		elif bytes[0] == Wire.MATCH:
			var state: Dictionary = JSON.parse_string(Wire.open(bytes).get_utf8_string())
			check(not state.has("secrets"), "not told to everyone before the end")
	await _stop()


func test_facts_are_measured() -> void:
	await _begin(2, "none")
	var body := _member(0).body
	_set_goal(_member(0), "promised_dose")
	for item: Item in _things("medicine", 2):
		body.take(item)
	await wait_ticks(60)
	check_equal(int(rig.clients[0].secret["progress"][0][1]), 2, "medicine in the pockets")
	_set_goal(_member(0), "the_buyers")
	var at: Vector3 = rig.server.level.hideouts[_member(0).secret["hideout"]]
	for item: Item in _things("fuel", 3):
		item.rest(Transform3D(Basis.IDENTITY, at + Vector3(0.5, 0.2, 0.0)))
	await wait_ticks(60)
	check_equal(int(rig.clients[0].secret["progress"][0][1]), 3, "supplies at the hiding place")
	await _stop()


func test_being_alone_counts_only_without_others() -> void:
	await _begin(2, "none")
	_set_goal(_member(0), "alone_in_town")
	var market := rig.server.level.places["Market"].get_center()
	_member(0).body.global_position = Vector3(market.x, 0.05, market.y)
	_member(1).body.global_position = Vector3(market.x + 3.0, 0.05, market.y)
	await wait_ticks(120)
	check(not _member(0).secret["alone"].has("Market"), "not with a friend there")
	_member(1).body.global_position = Vector3(0, 0.05, 7)
	await wait_ticks(120)
	check(absf(float(_member(0).secret["alone"]["Market"]) - 2.0) < 0.2, "two seconds")
	await _stop()


func test_everyone_learns_everything_at_the_end() -> void:
	await _begin(3)
	game.rules.wipe_out()
	await wait_ticks(20)
	var told: Array = rig.clients[1].match_state["secrets"]
	check_equal(told.size(), 3, "all three")
	check_equal(told.filter(func(one: Dictionary) -> bool: return one["side"] == "betrayer").size(), 1, "one betrayer")
	check(told.all(func(one: Dictionary) -> bool: return one["result"] == "loss"), "all lost on day 1")
	await _stop()


func test_people_can_walk_to_every_hiding_place() -> void:
	await _begin(1, "none")
	var map := rig.server.level.root.get_world_3d().navigation_map
	for name in rig.server.level.hideouts:
		var at := rig.server.level.hideouts[name]
		var path := NavigationServer3D.map_get_path(map, Vector3(0, 0.05, 16), at, true, 3)
		check(path.size() > 1 and path[-1].distance_to(at) < 1.0, "%s can be reached" % name)
		check(Secrets.data()["hideouts"].has(name), "%s has a description" % name)
	await _stop()
