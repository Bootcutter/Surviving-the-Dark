extends "res://tests/test_case.gd"

const DELAY := 9
const LOSS := 0.02
const OPEN_SPOT := Vector3(-3, 0.05, 1)

var rig: MatchRig


func _start(count: int, delay := 0) -> void:
	rig = MatchRig.new(tree)
	for i in count:
		rig.add_client(ScriptedInput.new(), delay, LOSS if delay > 0 else 0.0)
		await wait_ticks(4)
	await wait_ticks(60 + delay * 4)


func _stop() -> void:
	rig.close()
	await wait_ticks(2)


func _body(number: int) -> Player:
	for member: GameServer.Member in rig.server.members.values():
		if member.slot == rig.clients[number].slot:
			return member.body
	return null


func _put(number: int, spot: Vector3, yaw := 0.0) -> void:
	_body(number).global_position = spot
	_body(number).velocity = Vector3.ZERO
	rig.clients[number].source.commands.yaw = yaw
	await wait_ticks(20)


## An attacker that stands still in front of the player.
func _dummy(spot: Vector3) -> Attacker:
	var attacker := rig.server.add_attacker(spot)
	attacker.spec = attacker.spec.duplicate()
	for key: String in ["sight", "chase_speed", "wander_speed", "damage", "reach"]:
		attacker.spec[key] = 0.0
	return attacker


func _strike(number: int, kind: String, ticks := 65) -> void:
	rig.clients[number].source.commands.set(kind, true)
	await wait_ticks(3)
	rig.clients[number].source.commands.set(kind, false)
	await wait_ticks(ticks)


func test_strikes_hurt_and_kill() -> void:
	await _start(1)
	await _put(0, OPEN_SPOT)
	var attacker := _dummy(OPEN_SPOT + Vector3(0, 0, -1.3))
	await wait_ticks(5)
	await _strike(0, "light")
	check_equal(attacker.health, 40.0, "a light hit")
	attacker.global_position = OPEN_SPOT + Vector3(0, 0, -1.3)
	await wait_ticks(20)
	await _strike(0, "heavy")
	check(attacker.is_dead(), "a heavy hit finishes it, health %f" % attacker.health)
	check_equal(rig.clients[0].hits, 2, "the player is told about both hits")
	await wait_ticks(150)
	check(rig.server.attackers.is_empty() and rig.clients[0].attackers.is_empty(), "the body goes away everywhere")
	await _stop()


func test_strikes_miss_behind_and_through_walls() -> void:
	await _start(1)
	await _put(0, OPEN_SPOT)
	var behind := _dummy(OPEN_SPOT + Vector3(0, 0, 1.2))
	await wait_ticks(5)
	await _strike(0, "light")
	check_equal(behind.health, 60.0, "nothing behind is hit")
	await _put(0, Vector3(2.5, 0.05, 0.5), -PI / 2.0)
	var hidden := _dummy(Vector3(3.6, 0.05, 0.5))
	await wait_ticks(5)
	await _strike(0, "heavy")
	check_equal(hidden.health, 60.0, "nothing behind a wall is hit")
	await _stop()


func test_shove_pushes_without_damage() -> void:
	await _start(1)
	await _put(0, OPEN_SPOT)
	var attacker := _dummy(OPEN_SPOT + Vector3(0, 0, -1.2))
	await wait_ticks(5)
	await _strike(0, "shove", 20)
	check_equal(attacker.health, 60.0, "a shove does no damage")
	check_equal(attacker.state, Attacker.State.STAGGERED, "it staggers")
	check(attacker.global_position.z < OPEN_SPOT.z - 1.7, "it is pushed away, to %f" % attacker.global_position.z)
	await _stop()


func test_no_fighting_while_carrying() -> void:
	await _start(1)
	await _put(0, OPEN_SPOT)
	var body := _body(0)
	for item in rig.server.level.items:
		if item.large and body.carried == null:
			body.take(item)
	await wait_ticks(20)
	var attacker := _dummy(OPEN_SPOT + Vector3(0, 0, -1.3))
	await wait_ticks(5)
	await _strike(0, "light")
	check_equal(attacker.health, 60.0, "full hands cannot strike")
	await _stop()


func test_friendly_fire_is_on() -> void:
	await _start(2)
	await _put(0, OPEN_SPOT)
	await _put(1, OPEN_SPOT + Vector3(0, 0, -1.3))
	await _strike(0, "light")
	check_equal(_body(1).health, 80.0, "a friend is hurt")
	check_equal(rig.clients[1].health, 80, "and sees it")
	await _stop()


func test_strikes_are_fair_on_a_slow_line() -> void:
	await _start(1, DELAY)
	await _put(0, OPEN_SPOT)
	await wait_ticks(60)
	var attacker := _dummy(OPEN_SPOT + Vector3(-3.4, 0, -1.3))
	attacker.collision_mask = 0
	var client := rig.clients[0]
	var struck := false
	for i in 240:
		if is_instance_valid(attacker) and not attacker.is_dead():
			attacker._push = Vector3(2.4, 0, 0)  # Walks across the player's view
			attacker.velocity.y = 0.0
			attacker.global_position.y = 0.05
		await wait_ticks(1)
		if struck or client.attackers.is_empty():
			continue
		# Strike when it looks straight ahead on this player's screen.
		var shown: Vector3 = client.attackers.values()[0].global_position
		if shown.x > OPEN_SPOT.x - 0.35 and shown.x < OPEN_SPOT.x + 0.6:
			struck = true
			client.source.commands.light = true
			await wait_ticks(3)
			client.source.commands.light = false
	check(struck, "it came into view")
	check(attacker.health < 60.0, "what looked like a hit is a hit")
	await _stop()


func test_attacker_finds_and_downs_a_player() -> void:
	await _start(1)
	await _put(0, Vector3(-6, 0.05, 0))
	var attacker := rig.server.add_attacker(Vector3(0, 0.05, 0))
	attacker.yaw = PI / 2.0
	await wait_ticks(240)
	check(_body(0).health < 100.0, "it walks over and hits, health %f" % _body(0).health)
	var closest := attacker.global_position.distance_to(_body(0).global_position)
	check(closest < 2.0, "it stays close, %f m" % closest)
	_body(0).health = 5.0
	await wait_ticks(150)
	check(_body(0).mode != Player.Mode.UP, "the player goes down")
	check(rig.clients[0].body.mode != Player.Mode.UP, "and knows it")
	var before := rig.clients[0].body.global_position
	rig.clients[0].source.commands.move = Vector2(0, 1)
	await wait_ticks(30)
	check(rig.clients[0].body.global_position.distance_to(before) < 0.1, "a downed player cannot walk")
	rig.clients[0].source.commands.move = Vector2.ZERO
	await wait_ticks(60 * 16)
	check(_body(0).mode == Player.Mode.UP or _body(0).health < 100.0, "a lone player returns")
	await _stop()


func test_attackers_use_doorways() -> void:
	await _start(1)
	rig.server.level.doors[0].swing_to(1.6, true)
	await _put(0, Vector3(1.5, 0.05, -2))
	var attacker := rig.server.add_attacker(Vector3(7, 0.05, 3))
	attacker._target = _body(0)
	attacker.spec = attacker.spec.duplicate()
	attacker.spec["forget_seconds"] = 60.0
	await wait_ticks(420)
	check(attacker.global_position.x < 3.0, "it came through the door, at %v" % attacker.global_position)
	await _stop()


func test_helping_a_friend_up() -> void:
	await _start(2)
	await _put(0, OPEN_SPOT)
	await _put(1, OPEN_SPOT + Vector3(0, 0, -1.2))
	_body(1).hurt(200.0, Vector3.ZERO, 0.0, null)
	await wait_ticks(20)
	check_equal(rig.clients[0].helpable, "Player 1", "the friend is offered help")
	rig.clients[0].source.commands.use = true
	await wait_ticks(120)
	check(rig.clients[1].help_progress > 20, "progress shows, %d" % rig.clients[1].help_progress)
	check_equal(_body(1).mode, Player.Mode.DOWN, "it takes time")
	await wait_ticks(150)
	check_equal(_body(1).mode, Player.Mode.UP, "back on their feet")
	check_equal(_body(1).health, 35.0, "but weak")
	await _stop()


func test_bleeding_out_and_returning() -> void:
	await _start(2)
	await _put(0, Vector3(-9, 0.05, 6))
	await _put(1, OPEN_SPOT)
	_body(1).take(rig.server.level.items[0])
	_body(1).hurt(200.0, Vector3.ZERO, 0.0, null)
	await wait_ticks(44 * 60)
	check_equal(_body(1).mode, Player.Mode.DOWN, "still waiting after 44 seconds")
	await wait_ticks(120)
	check_equal(_body(1).mode, Player.Mode.DEAD, "dead after 45")
	check_equal(rig.server.level.items[0].place, Item.Place.WORLD, "their things are left behind")
	await wait_ticks(9 * 60)
	check_equal(_body(1).mode, Player.Mode.UP, "back after a while")
	check_equal(_body(1).health, 100.0, "in full health")
	var gap := rig.clients[1].body.global_position.distance_to(_body(1).global_position)
	check(gap < 0.05, "both sides agree where, %f m apart" % gap)
	await _stop()


func test_everyone_sees_forty_attackers() -> void:
	await _start(2, DELAY)
	rig.server.attackers_wanted = 40
	await wait_ticks(240)
	check_equal(rig.server.attackers.size(), 40, "forty on the host")
	for client in rig.clients:
		check_equal(client.attackers.size(), 40, "forty on the client")
		for attacker in rig.server.attackers:
			if client.attackers.has(attacker.id):
				var gap := client.attackers[attacker.id].global_position.distance_to(attacker.global_position)
				if gap > 1.5:
					check(false, "attacker %d is shown %f m off" % [attacker.id, gap])
	await _stop()


func test_the_three_kinds_differ() -> void:
	await _start(1)
	var tuning := _body(0).tuning
	var kinds: Dictionary[String, Attacker] = {}
	for i in Attacker.KINDS.size():
		kinds[Attacker.KINDS[i]] = rig.server.add_attacker(Vector3(-3 + i * 3, 0.05, -6), Attacker.KINDS[i])
	var runner := kinds["runner"]
	var brute := kinds["brute"]
	check(runner.spec["chase_speed"] > tuning["walk_speed"], "a runner catches someone who walks")
	check(runner.spec["chase_speed"] < tuning["sprint_speed"], "but not someone who sprints")
	check(runner.health < kinds["walker"].health and brute.health > kinds["walker"].health * 3.0, "frail and sturdy")
	check(brute.spec["board_damage"] >= kinds["walker"].spec["board_damage"] * 2.0, "a brute tears boards down fast")
	for kind: String in ["light", "heavy"]:
		for attacker: Attacker in kinds.values():
			var strike: Dictionary = _body(0).combat["strikes"][kind]
			attacker.state = Attacker.State.WINDUP
			attacker._left = 1.0
			attacker.hurt(1.0, Vector3.ZERO, strike["stagger"], null)
			var is_stopped := attacker.state == Attacker.State.STAGGERED
			check_equal(is_stopped, attacker != brute or kind == "heavy", "%s against %s" % [kind, Attacker.KINDS[attacker.kind]])
	await wait_ticks(30)
	for attacker: Attacker in kinds.values():
		check_equal(rig.clients[0].attackers[attacker.id]._kind, attacker.kind, "clients see which kind it is")
	await _stop()


func test_bullets() -> void:
	await _start(1)
	await _put(0, OPEN_SPOT)
	var body := _body(0)
	var spec: Dictionary = body.strike_spec(Player.Strike.SHOOT)
	var near := _dummy(OPEN_SPOT + Vector3(0, 0, -2.0))
	var far := _dummy(OPEN_SPOT + Vector3(0, 0, -3.0))
	await wait_ticks(5)
	var hit := Combat.shoot(body, spec, [far, near], [body] as Array[Player], rig.server.tick)
	check_equal(hit, near, "a bullet stops in the first one")
	check(near.is_dead() and not far.is_dead(), "and kills a walker")
	await _put(0, OPEN_SPOT, PI)
	check_equal(Combat.shoot(body, spec, [far], [body] as Array[Player], rig.server.tick), null, "not behind you")
	await _stop()
