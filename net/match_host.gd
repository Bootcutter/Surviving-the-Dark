class_name MatchHost
extends RefCounted
## Runs the rules of a match in the host's world: starts it, tells the rules
## what happens, and carries out what they decide. Works for GameServer.

var server: GameServer
var rules: MatchRules = null
var speed := 1.0  ## For trying out a match quickly
var is_running: bool:
	get:
		return rules != null and not rules.is_over
var secrets: SecretKeeper
var people := NpcKeeper.new(self)  ## Who lives in the base
var mission := ""  ## The group goal, chosen by the host or drawn
var state: Dictionary = {"running": false, "over": false}  ## What everyone may know

var _night: Dictionary = MatchRules.load_data("night")
var _warmth: Dictionary = MatchRules.load_data("warmth")
var _effects: Dictionary = MatchRules.load_data("effects")
var _incoming: Array = []  # [opening, kind] of each attacker on its way
var _waves: Array = []  # [seconds from now, attackers as above]
var _spawn_wait := 0.0
var _next_raider := 0
var _crated := 0
var _gathered := false
var _extra_meals := 0  # Made by the cook today
var _random := RandomNumberGenerator.new()


func _init(owner: GameServer) -> void:
	server = owner
	secrets = SecretKeeper.new(owner)


## Before the bell, everyone can read what it will be about. "" draws one.
func set_mission(id: String) -> void:
	var ready := MatchRules.ready_goals()
	mission = id if id in ready else ready[_random.randi_range(0, ready.size() - 1)]
	describe_mission()


## The numbers depend on how many are here.
func describe_mission() -> void:
	if rules == null and not mission.is_empty():
		state = {"running": false, "over": false, "characters": server.character_mode, "betrayers": secrets.betrayer_mode, "mission": MatchRules.describe_goal(mission, maxi(server.members.size(), 1))}
		server.send_match_state()


func start(random_seed: int) -> void:
	_random.seed = random_seed
	rules = MatchRules.new(server.members.size(), mission, random_seed)
	server.place_supplies(rules.scaling, rules.start_stock(), rules.people_alive)
	rules.phase_started.connect(_on_phase_started)
	rules.crisis_resolved.connect(_on_crisis_resolved)
	rules.fell_sick.connect(_on_fell_sick)
	rules.morale_changed.connect(func(_value: int, _cause: String) -> void: tell_all())
	rules.ended.connect(func(_won: bool, _reason: String) -> void: tell_all())
	rules.stock.set_amounts(server.level.supplies_in_stockroom())
	for member: GameServer.Member in server.members.values():
		member.warmth = _warmth["full"]
		member.body.health = member.body.combat["player"]["health"]
	secrets.deal(random_seed)
	people.start(rules.people_alive, random_seed)
	rules.start()
	tell_all()


func tick(delta: float) -> void:
	if not is_running:
		return
	delta *= speed
	rules.stock.set_amounts(server.level.supplies_in_stockroom())
	rules.mouths = server.members.size() + rules.strangers_alive + rules.people_alive
	for member: GameServer.Member in server.members.values():
		rules.mouths += int(member.body.traits.get("extra_mouths", 0))
	rules.set_players(server.members.size())
	rules.advance(delta)
	if not is_running:
		return
	for member: GameServer.Member in server.members.values():
		_update_warmth(member, delta)
	if not server.members.is_empty() and server.members.values().all(
		func(member: GameServer.Member) -> bool: return member.body.mode == Player.Mode.DEAD
	):
		rules.wipe_out()
		return
	people.tick(delta / speed)
	if not is_running:
		return
	secrets.tick(delta)
	_send_attackers(delta)
	if server.tick % 300 == 0:
		tell_all()


func seconds_to_dawn() -> float:
	return rules.seconds_to_dawn() / speed


func someone_died() -> void:
	if is_running:
		rules.change_morale("death")


func npc_died(npc: Npc) -> void:
	server.tell_everyone("%s is dead" % npc.title())
	rules.lose_person()


## A shot brings more of them tonight.
func heard_shot(noise: int) -> void:
	if is_running:
		rules.make_noise(noise)


## Someone finished a job. Returns what to tell them.
func finish_job(job: String, member: GameServer.Member) -> String:
	var body := member.body
	if job == "JobBell":
		server.start_match()
		return ""
	if job == "JobGather":
		return _gather(body)
	if job == "JobTreat":
		return _treat(body)
	var item := body.find_supply(Jobs.needs(job, state))
	if item == null:
		return ""
	var told := ""
	match job:
		"JobCook":
			var meals := 0
			while item != null:
				var extra := _extra_meals_of(item, body)
				meals += item.amount + extra
				rules.serve(extra)
				rules.serve(0 if item.spoiled else item.amount, item.amount if item.spoiled else 0)
				body.use_up(item)
				item = body.find_supply(["food"])
			told = "Cooked %d meals" % meals
		"JobRefuel":
			rules.refuel(item.amount)
			body.use_up(item)
			told = "The generator has fuel for %d days" % rules.power_days
		"JobRadio":
			for i in item.amount:
				rules.deliver(item.gives)
			body.use_up(item)
	tell_all()
	return told


## The crate takes anything, also what is no use to it.
func put_in_crate(item: Item, body: Player) -> void:
	for i in item.amount:
		rules.put_in_crate(item.gives, item.spoiled)
	_crated += item.amount
	body.use_up(item)
	tell_all()


## Everything that everyone may know. Never put the true stock in here, or what
## is in the crate: only how much. Nor that some of the meals are spoiled.
func tell_all() -> void:
	if rules == null:
		return
	state = {
		"running": is_running, "over": rules.is_over, "won": rules.is_won, "reason": rules.end_reason,
		"day": rules.day, "days": rules.days(), "phase": MatchRules.PHASE_NAMES[rules.phase],
		"left": rules.phase_left / speed, "length": rules.phase_length() / speed,
		"morale": rules.morale, "power": rules.is_powered(), "power_days": rules.power_days, "heat": rules.is_heated(),
		"meals": rules.meals + rules.spoiled_meals, "mouths": rules.mouths, "counted": rules.stock.counted, "counted_spoiled": rules.stock.counted_spoiled,
		"betrayers": secrets.betrayer_mode, "mission": MatchRules.describe_goal(rules.goal_id, rules.scaling.players), "goal": rules.goal["title"], "earliest_night": rules.goal.get("earliest_night", 1), "people": rules.people_alive, "people_needed": rules.people_needed, "goal_type": rules.goal["type"], "goal_needs": rules.goal_needs, "delivered": rules.delivered,
		"crisis": rules.crisis_title(), "crisis_text": rules.crisis_text(), "crisis_needs": rules.crisis_needs, "crated": _crated, "gathered": _gathered,
	}
	if rules.is_over:
		state["causes"] = rules.main_causes()
		state["secrets"] = secrets.reveal(rules.is_won, rules.day)
		state["ending"] = rules.goal["won" if rules.is_won else "lost"]
	server.send_match_state()


func _on_phase_started(phase: MatchRules.Phase, _day: int) -> void:
	match phase:
		MatchRules.Phase.DAWN:
			_crated = 0
			_gathered = false
			_extra_meals = 0
			_warn_by_radio(false)
			_incoming.clear()
			_waves.clear()
			server.return_the_dead()
			people.bury()
			_fill_town()
		MatchRules.Phase.DUSK:
			_warn_by_radio(true)
		MatchRules.Phase.NIGHT:
			_apply_effects()
			_plan_night()
	# The crisis of the day is announced just after dawn begins.
	tell_all.call_deferred()


func _on_crisis_resolved(_id: String, solved: bool, bad_items: int) -> void:
	var text := "The crisis is solved" if solved else "The crisis was not solved"
	if bad_items > 0:
		text += ". Something harmful was in the crate"
	server.tell_everyone(text)


## Whoever is unlucky. Nobody dies of it, but they start the day weak.
func _on_fell_sick(count: int) -> void:
	var up: Array = server.members.values().filter(func(member: GameServer.Member) -> bool: return member.body.mode == Player.Mode.UP)
	up += Array(people.living(), TYPE_NIL, &"", null)
	var loss := float(_effects["bad_meal"]["health"])
	server.tell_everyone("Spoiled food made %d of us sick" % count)
	for i in mini(count, up.size()):
		var one: Variant = up.pop_at(_random.randi_range(0, up.size() - 1))
		if one is Npc:
			one.health = maxf(one.health - loss, 1.0)
			continue
		var member: GameServer.Member = one
		member.body.health = maxf(member.body.health - loss, 1.0)
		server.tell("You ate spoiled food and feel sick", member)


func _apply_effects() -> void:
	for effect in rules.effects:
		var loss := float(_effects[effect].get("health", 0.0))
		for member: GameServer.Member in server.members.values():
			if member.body.mode == Player.Mode.UP:
				member.body.health = maxf(member.body.health - loss, 1.0)
		for npc in people.living():
			npc.health = maxf(npc.health - loss, 1.0)


# Attackers

## Attackers who wait in the town. Nobody sees them appear.
func _fill_town() -> void:
	var kinds := rules.scaling.kinds_of(20, rules.day)
	for place in server.level.lurk_spots:
		var is_near := func(other: Node3D) -> bool: return other.global_position.distance_to(place) < 25.0
		var bodies := server.members.values().map(func(member: GameServer.Member) -> Node3D: return member.body)
		if not bodies.any(is_near) and not server.attackers.any(func(other: Attacker) -> bool: return other.global_position.distance_to(place) < 6.0):
			server.add_attacker(place, kinds[_random.randi_range(0, kinds.size() - 1)])


func _plan_night() -> void:
	var total := rules.attackers_tonight()
	for effect in rules.effects:
		total = ceili(total * float(_effects[effect].get("attackers", 1.0)))
	var openings := range(server.level.boards.size())
	for i in range(openings.size() - 1, 0, -1):
		var other := _random.randi_range(0, i)
		var kept: int = openings[i]
		openings[i] = openings[other]
		openings[other] = kept
	openings = openings.slice(0, rules.scaling.openings_attacked())
	if openings.is_empty():
		return
	var kinds := rules.scaling.kinds_of(total, rules.day)
	for i in range(kinds.size() - 1, 0, -1):
		var other := _random.randi_range(0, i)
		var kept := kinds[i]
		kinds[i] = kinds[other]
		kinds[other] = kept
	var count := int(_night["waves"])
	for wave in count:
		var heads: Array = []
		for i in range(total * wave / count, total * (wave + 1) / count):
			heads.append([openings[i % openings.size()], kinds[i]])
		_waves.append([wave * float(_night["seconds_between_waves"]), heads])


func _send_attackers(delta: float) -> void:
	var is_night := rules.phase == MatchRules.Phase.NIGHT
	for wave: Array in _waves:
		wave[0] -= delta
	while not _waves.is_empty() and _waves[0][0] <= 0.0:
		_incoming.append_array(_waves.pop_front()[1])
	_spawn_wait -= delta
	var living := server.attackers.filter(func(attacker: Attacker) -> bool: return not attacker.is_dead()).size()
	if not _incoming.is_empty() and _spawn_wait <= 0.0 and living < rules.most_attackers():
		_spawn_wait = _night["seconds_between_attackers"]
		var next_one: Array = _incoming.pop_front()
		var opening: int = next_one[0]
		var attacker := server.add_attacker(_arrival(opening), next_one[1])
		attacker.is_raider = true
		attacker.raid(server.level.raid_goals[opening])
	# One at a time, because planning a way takes a moment.
	if server.tick % 10 != 0 or server.attackers.is_empty():
		return
	_next_raider += 1
	var next := server.attackers[_next_raider % server.attackers.size()]
	if not next.is_raider or next.is_dead():
		return
	if is_night:
		if next.is_idle():
			# Inside, or stuck: look for people around the base.
			var spots: Array = server.level.jobs.values()
			next.raid(spots[_random.randi_range(0, spots.size() - 1)])
	elif _is_unseen(next):
		server.remove_attacker(next)
	elif next.is_idle():
		next.raid(server.level.attacker_spawns[_next_raider % server.level.attacker_spawns.size()])


## Somewhere out in the dark, straight ahead of the opening.
func _arrival(opening: int) -> Vector3:
	var boards := server.level.boards[opening]
	var out := boards.global_position - server.level.raid_goals[opening]
	out = Vector3(out.x, 0.0, out.z).normalized().rotated(Vector3.UP, _random.randf_range(-0.5, 0.5))
	var wanted := boards.global_position + out * float(_night["arrive_from_metres"])
	var map := server.level.root.get_world_3d().navigation_map
	return NavigationServer3D.map_get_closest_point(map, wanted) * Vector3(1, 0, 1) + Vector3.UP * 0.05


func _is_unseen(attacker: Attacker) -> bool:
	return server.members.values().all(func(member: GameServer.Member) -> bool:
		return member.body.global_position.distance_to(attacker.global_position) > float(_night["vanish_beyond_metres"]))


# People

func _update_warmth(member: GameServer.Member, delta: float) -> void:
	var body := member.body
	if body.mode == Player.Mode.DEAD:
		return
	var spot := Vector2(body.global_position.x, body.global_position.z)
	if server.level.base_area.has_point(spot) and rules.is_heated():
		member.warmth = minf(member.warmth + float(_warmth["heated_base_per_second"]) * delta, _warmth["full"])
		return
	var loss := float(_warmth["outdoors_per_second"][MatchRules.PHASE_NAMES[rules.phase]])
	if (server.tick + member.slot) % 20 == 0:
		var up := body.global_position + Vector3.UP * 1.9
		member.has_roof = not Combat.is_clear(body.get_world_3d(), up, up + Vector3.UP * 9.0)
	loss *= body.warmth_factor() * body.factor("cold")
	if member.has_roof:
		loss *= float(_warmth["under_a_roof_factor"])
	member.warmth = maxf(member.warmth - loss * delta, 0.0)
	if member.warmth <= 0.0 and body.mode == Player.Mode.UP:
		body.hurt(float(_warmth["freezing_damage_per_second"]) * delta, Vector3.ZERO, 0.0, null)


## Heals whoever is hurt most beside the sick bay's spot.
func _treat(by: Player) -> String:
	var worst: CharacterBody3D = null
	var full: float = by.combat["player"]["health"]
	var npc_full := float(Npc.data()["health"])
	for npc in people.living():
		var is_close := npc.global_position.distance_to(by.global_position) < float(Jobs.data()["treat_reach"])
		if is_close and npc.health < npc_full and (worst == null or npc.health < worst.health):
			worst = npc
	for member: GameServer.Member in server.members.values():
		var body := member.body
		var is_close := body.global_position.distance_to(by.global_position) < float(Jobs.data()["treat_reach"])
		if is_close and body.mode == Player.Mode.UP and body.health < full and (worst == null or body.health < worst.health):
			worst = body
	if worst == null:
		return "Nobody here is hurt"
	var item := by.find_supply(["medicine"])
	if item == null:
		return ""
	worst.health = npc_full if worst is Npc else full
	if _random.randf() < float(by.traits.get("saves_medicine_chance", 0.0)):
		return "The wounds are treated, and there is medicine left"
	by.use_up(item)
	return "The wounds are treated"


## Everyone who stands close enough counts, the one who speaks included.
func _gather(by: Player) -> String:
	var spec := Jobs.spec("JobGather")
	var here := server.members.values().filter(func(member: GameServer.Member) -> bool:
		return member.body.mode == Player.Mode.UP and member.body.global_position.distance_to(by.global_position) < float(spec["reach"])).size()
	_gathered = true
	rules.change_morale("gathering", mini(here, int(spec["most_people"])) * int(by.traits["gathering"]))
	tell_all()
	return "%d people listened" % here if here > 1 else "Only you were here"


func _extra_meals_of(item: Item, by: Player) -> int:
	var made := 0
	for i in 0 if item.spoiled else item.amount:
		var may := _extra_meals < int(by.traits.get("extra_meals_a_day", 0))
		if may and _random.randf() < float(by.traits.get("extra_meal_chance", 0.0)):
			_extra_meals += 1
			made += 1
	return made


## An electrician hears in the evening what tomorrow brings, and nobody else does.
func _warn_by_radio(is_evening: bool) -> void:
	for member: GameServer.Member in server.members.values():
		if member.body.traits.has("radio_warning"):
			var crisis := rules.crisis_tomorrow() if is_evening else ""
			server.send_hint(member, "RADIO  Tomorrow's crisis: %s. Only you heard it" % crisis if not crisis.is_empty() else "")
