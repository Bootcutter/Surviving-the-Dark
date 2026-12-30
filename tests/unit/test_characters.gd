extends "res://tests/test_case.gd"
## The character cards: the data, dealing them, and what the traits do.

var rig: MatchRig
var game: MatchHost


func _start(count: int) -> void:
	rig = MatchRig.new(tree, "res://maps/small_town.tscn")
	for i in count:
		rig.add_client(ScriptedInput.new())
	await wait_ticks(120)
	game = rig.server.game


func _begin() -> void:
	rig.server.start_match()
	for attacker in rig.server.attackers.duplicate():
		rig.server.remove_attacker(attacker)
	await wait_ticks(20)


func _stop() -> void:
	rig.close()
	await wait_ticks(2)


func _member(number: int) -> GameServer.Member:
	for member: GameServer.Member in rig.server.members.values():
		if member.slot == rig.clients[number].slot:
			return member
	return null


func _be(number: int, id: String) -> void:
	rig.server._set_character(_member(number), id)


func test_every_card_is_complete() -> void:
	check(Characters.ids().size() >= Wire.MAX_PLAYERS, "enough for a full game")
	for id: String in Characters.ids():
		var spec := Characters.spec(id)
		check(id in ["firefighter", "vagabond"] or ResourceLoader.exists("res://art/midjourney/characters/%s.jpg" % id), "%s has a portrait" % id)  # Those two are not painted yet
		check(not (spec["strength"] + spec["later"]).is_empty(), "%s can do something" % id)
		check(spec["body"] in Person.KINDS, "%s has a body" % id)
		check_equal(spec["strength"].is_empty() and spec["weakness"].is_empty(), spec["traits"].is_empty(), "the card of %s says what it does" % id)


func test_dealing() -> void:
	var random := RandomNumberGenerator.new()
	var hand := Characters.deal(["a", "b", "c", "d"], 3, random)
	check_equal(hand.size(), 3, "three cards")
	check(hand[0] != hand[1] and hand[1] != hand[2] and hand[0] != hand[2], "all different")
	check_equal(Characters.deal(["a"], 3, random), ["a"], "or as many as there are")
	var all := Characters.ids()
	check_equal(Characters.available(all.slice(0, 2), all.slice(2, 4)), all.slice(4), "nobody twice in a match")
	check_equal(Characters.available(all.slice(0, 9), all), all.slice(9), "unless they run out")


func test_choosing() -> void:
	await _start(3)
	var hand: Array = rig.clients[0].hand.duplicate()
	check_equal(hand.size(), 3, "you get three cards")
	for entry: Array in rig.messages:
		if entry[1][0] == Wire.CARDS:
			check_equal(Characters.ids()[entry[1][2]], _member(entry[0]).hand[0], "and nobody else's")
	var others: Array = Characters.ids().filter(func(id: String) -> bool: return id not in hand)
	rig.clients[0].choose(others[0])
	await wait_ticks(10)
	check_equal(_member(0).character, "", "you cannot take one you were not dealt")
	_member(1).hand = [hand[0], others[0], others[1]]
	rig.clients[0].choose(hand[0])
	await wait_ticks(10)
	check_equal(_member(0).character, hand[0], "you become who you chose")
	check_equal(rig.clients[2].characters[rig.clients[0].slot], hand[0], "and everyone sees that")
	check_equal(rig.clients[0].hand, [], "your cards are gone")
	check(hand[0] not in rig.clients[1].hand and rig.clients[1].hand.size() == 3, "others get a new card for the one you took")
	rig.clients[1].choose_random()
	await wait_ticks(10)
	check(_member(1).character != "" and _member(1).character != hand[0], "a random one is someone else")
	rig.clients[0].ask_for_new_cards()
	await wait_ticks(10)
	check_equal(rig.clients[0].hand.size(), 3, "before the match you may change your mind")
	await _begin()
	check_equal(rig.clients[0].hand, [], "but not after the bell")
	rig.clients[0].ask_for_new_cards()
	await wait_ticks(10)
	check_equal(rig.clients[0].hand, [], "even if you ask")
	rig.server.picks_for_the_slow = true
	_member(2).pick_left = 0.2
	await wait_ticks(30)
	check(_member(2).character != "", "whoever is slow gets a random one")
	rig.add_client(ScriptedInput.new())
	await wait_ticks(60)
	check_equal(rig.clients[3].characters[rig.clients[0].slot], hand[0], "a late joiner sees who is who")
	_member(0).body.mode = Player.Mode.DEAD
	rig.server.return_the_dead()
	await wait_ticks(10)
	check_equal(rig.clients[0].hand.size(), 3, "after death you choose someone new")
	check(hand[0] not in _member(0).hand, "not who you were")
	await _stop()


func test_traits_that_change_the_body() -> void:
	await _start(2)
	_be(0, "runner")
	_be(1, "driver")
	await wait_ticks(20)
	var usual: Dictionary = MatchRules.load_data("player")
	for body: Player in [_member(0).body, rig.clients[0].body]:
		check(float(body.tuning["sprint_speed"]) > float(usual["sprint_speed"]), "a runner is faster, for host and player alike")
		check_equal(int(body.tuning["pocket_slots"]), int(usual["pocket_slots"]) - 1, "with a pocket less")
	check_equal(int(_member(1).body.tuning["pocket_slots"]), int(usual["pocket_slots"]) + 1, "a driver has one more")
	_member(0).body.global_position = Vector3(0, 0.05, 1)
	await wait_ticks(30)
	rig.clients[0].corrections = 0
	rig.clients[0].source.commands.move = Vector2(0, 1)
	rig.clients[0].source.commands.sprint = true
	await wait_ticks(40)
	check_equal(rig.clients[0].corrections, 0, "the player's own computer predicts it right")
	_be(0, "nurse")
	_member(0).body.has_rifle = true
	rig.clients[0].source.commands.gun = Player.Gun.RIFLE
	await wait_ticks(20)
	check(not _member(0).body.is_armed, "a nurse uses no guns")
	await _stop()


func test_the_priest_and_the_electrician() -> void:
	await _start(3)
	_be(0, "priest")
	_be(1, "electrician")
	await _begin()
	var morale := game.rules.morale
	var bell: Vector3 = rig.server.level.jobs["JobBell"]
	_member(0).body.global_position = bell
	_member(1).body.global_position = bell + Vector3(1.5, 0, 0)
	_member(2).body.global_position = bell + Vector3(-60, 0, 0)
	rig.clients[0].source.commands.pitch = 1.3
	await wait_ticks(30)
	check_equal(rig.clients[0].job, "JobGather", "the priest can gather people")
	check_equal(rig.clients[1].job, "", "others cannot")
	rig.clients[0].source.commands.use = true
	await wait_ticks(400)
	rig.clients[0].source.commands.use = false
	await wait_ticks(20)
	check_equal(game.rules.morale, morale + 2, "each one who is there counts")
	check_equal(rig.clients[0].job, "", "once a day")
	while game.rules.phase != MatchRules.Phase.DUSK:
		game.rules.advance(game.rules.phase_left)
	await wait_ticks(20)
	var tomorrow := game.rules.crisis_tomorrow()
	check(tomorrow in rig.clients[1].hint, "the electrician hears of tomorrow")
	check_equal([rig.clients[0].hint, rig.clients[2].hint], ["", ""], "and nobody else")
	while game.rules.phase != MatchRules.Phase.DAWN:
		game.rules.advance(game.rules.phase_left)
	check_equal(game.rules.crisis_title(), tomorrow, "and it was true")
	await _stop()


func test_the_cook() -> void:
	await _start(2)
	_be(0, "cook")
	await _begin()
	await wait_ticks(5)
	check_equal(game.rules.mouths, 3 + game.rules.people_alive, "the cook eats for two")
	var made := 0
	for i in 40:
		game._extra_meals = 0
		var crate := Item.create(MatchRules.load_data("items")["food_crate"])
		made += game._extra_meals_of(crate, _member(0).body)
		crate.free()
	check(made > 30 and made <= 80, "but makes more than that from four food, %d in 40 days" % made)
	var tin := Item.create(MatchRules.load_data("items")["tin"])
	check_equal(game._extra_meals_of(tin, _member(1).body), 0, "nobody else does")
	tin.free()
	await _stop()


func test_the_hunter_shoots_straighter() -> void:
	var spec: Dictionary = MatchRules.load_data("combat")["strikes"]["shoot"]
	var strays := func(id: String) -> float:
		return float(spec["spread_degrees"]) * float(Characters.traits(id).get("rifle_spread", 1.0))
	check(tan(deg_to_rad(strays.call("hunter"))) * 40.0 < 0.28, "a hunter hits a walker 40 m away")
	check(tan(deg_to_rad(strays.call("cook"))) * 10.0 < 0.28, "anyone does at 10 m")
	check(tan(deg_to_rad(strays.call("cook"))) * 40.0 > 0.6, "but not always at 40 m")


func test_the_police_officer_starts_with_a_pistol() -> void:
	await _start(2)
	_be(0, "police_officer")
	await _begin()
	var body := _member(0).body
	check(body.pistol() != null and body.has_pistol, "in a pocket")
	check_equal(body.pistol().rounds, 6, "with six shots")
	check_equal(rig.clients[0].body.pistol().rounds, 6, "which they know")
	check(rig.clients[1].body.pistol() == null, "and nobody else has one")
	for client in rig.clients:
		check_equal(client.level.items[body.pistol().net_id].place, Item.Place.HIDDEN, "nor sees it")
	body.global_position = rig.server.level.jobs["JobBell"]
	var commands: PlayerCommands = rig.clients[0].source.commands
	commands.gun = Player.Gun.PISTOL
	commands.pitch = 1.3
	await wait_ticks(60)
	check_equal(rig.clients[1].puppets[rig.clients[0].slot].gun, Player.Gun.PISTOL, "until it is drawn")
	commands.light = true
	await wait_ticks(4)
	commands.light = false
	await wait_ticks(60)
	check_equal([body.pistol().rounds, rig.clients[0].body.pistol().rounds], [5, 5], "one shot fired")
	_be(0, "cook")
	_be(1, "police_officer")
	await wait_ticks(20)
	check(_member(1).body.pistol() == null, "there is only one of it")
	await _stop()


func test_the_firefighter_is_tough() -> void:
	await _start(1)
	_be(0, "firefighter")
	_member(0).body.hurt(20.0, Vector3.ZERO, 0.0, null)
	check_equal(_member(0).body.health, 85.0, "a quarter less")
	await _stop()


func test_the_host_chooses_how_characters_are_given_out() -> void:
	await _start(2)
	rig.server.character_mode = "open"
	for number in 2:
		rig.server._deal_cards(_member(number))
	await wait_ticks(20)
	check_equal(rig.clients[0].hand.size(), Characters.ids().size(), "open pick shows everyone")
	rig.clients[0].choose("vagabond")
	await wait_ticks(20)
	check("vagabond" not in rig.clients[1].hand and rig.clients[1].hand.size() == Characters.ids().size() - 1, "and someone chosen is gone")
	rig.clients[1].choose("vagabond")
	await wait_ticks(20)
	check_equal(_member(1).character, "", "for good")
	rig.server.character_mode = "random"
	rig.server._deal_cards(_member(1))
	await wait_ticks(20)
	var given := _member(1).character
	check(not given.is_empty() and given != "vagabond" and rig.clients[1].hand.is_empty(), "random gives someone at once")
	rig.clients[1].ask_for_new_cards()
	await wait_ticks(20)
	check_equal(_member(1).character, given, "and there is no second try")
	await _stop()
