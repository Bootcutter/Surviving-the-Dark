class_name NpcKeeper
extends RefCounted
## Everyone who lives in the base from the start: who they are, how they spend
## the day, and the small jobs some of them do. Works for MatchHost.

var npcs: Array[Npc] = []

var _host: MatchHost
var _random := RandomNumberGenerator.new()
var _havens: Array = []


func _init(host: MatchHost) -> void:
	_host = host


func start(count: int, random_seed: int) -> void:
	_random.seed = random_seed + 5
	var level := _host.server.level
	if level.marks.is_empty():
		return
	for phase: String in Npc.data()["spots"]:
		for spot: String in Npc.data()["spots"][phase]:
			if level.marks.has(spot) and level.marks[spot] not in _havens:
				_havens.append(level.marks[spot])
	var people := range(Npc.data()["people"].size())
	for i in mini(count, people.size()):
		var npc := Npc.create(i, people.pop_at(_random.randi_range(0, people.size() - 1)))
		npc.is_helper = i < ceili(count * float(Npc.data()["helper_share"]))
		npc.doors = level.doors
		npc.position = _near(_spot_now())
		npc.yaw = _random.randf_range(-PI, PI)
		npc.rest_left = _random.randf_range(2.0, 20.0)
		npcs.append(npc)
		_host.server.add_child(npc)
	_host.server.send_npcs()


func living() -> Array[Npc]:
	return npcs.filter(func(npc: Npc) -> bool: return npc.pose != Npc.Pose.DEAD)


func tick(delta: float) -> void:
	var others: Array = npcs.duplicate()
	for npc in npcs:
		if npc.pose == Npc.Pose.DEAD:
			continue
		npc.tick(_host.server.tick, delta, _host.server.attackers, others, _havens)
		if not npc.is_afraid():
			_live(npc, delta)
	for npc in npcs:
		if npc.pose == Npc.Pose.DEAD and not npc.errand.has("dead"):
			npc.errand = {"dead": true}
			_let_go(npc)
			_host.npc_died(npc)


## The dead are gone by morning.
func bury() -> void:
	for npc in npcs.duplicate():
		if npc.pose == Npc.Pose.DEAD:
			npcs.erase(npc)
			npc.queue_free()


## What someone does when nothing chases them.
func _live(npc: Npc, delta: float) -> void:
	if not npc.errand.is_empty():
		_do_errand(npc, delta)
		return
	if not npc.has_arrived():
		return
	var is_night := _host.rules.phase == MatchRules.Phase.NIGHT
	npc.pose = Npc.Pose.CROUCH if is_night else Npc.Pose.STAND
	npc.rest_left -= delta
	if npc.rest_left > 0.0 and not (is_night and npc.rest_left > 8.0):
		return
	npc.rest_left = _random.randf_range(Npc.data()["rest_seconds"][0], Npc.data()["rest_seconds"][1])
	if npc.health < float(Npc.data()["health"]) * float(Npc.data()["seeks_help_below"]):
		npc.go_to(_near(_host.server.level.marks["JobTreat"]))
		return
	if npc.is_helper and npc.worked_on_day < _host.rules.day:
		npc.errand = _find_errand()
	if npc.errand.is_empty():
		npc.go_to(_near(_spot_now()))
	else:
		npc.worked_on_day = _host.rules.day
		_walk(npc, _host.server.level.marks["JobStock0"])


# Jobs. An errand is {job, needs, left (times), step, at, opening}. Step 0 is
# fetching something from the shelves, step 1 is the work.

## What is worth doing now, or {}. They only take from the shelves for things
## that everybody wants: tonight's meal, a dead generator, a torn opening.
func _find_errand() -> Dictionary:
	var rules := _host.rules
	var marks := _host.server.level.marks
	var taken := _taken_jobs()
	if not rules.is_powered() and "refuel" not in taken and _on_shelf("fuel") != null:
		return {"job": "refuel", "needs": "fuel", "left": 1, "step": 0, "at": marks["JobRefuel"]}
	var is_dusk := rules.phase == MatchRules.Phase.DUSK
	if is_dusk and rules.meals + rules.spoiled_meals < rules.mouths and _on_shelf("food") != null:
		return {"job": "cook", "needs": "food", "left": int(Npc.data()["meals_a_helper_cooks"]), "step": 0, "at": marks["JobCook"]}
	if rules.phase != MatchRules.Phase.DAY or _on_shelf("parts") == null:
		return {}
	var boards := _host.server.level.boards
	for i in boards.size():
		if boards[i].health < boards[i].full_health * float(Npc.data()["mends_boards_below"]) and "mend%d" % i not in taken:
			return {"job": "mend%d" % i, "needs": "parts", "left": 1, "step": 0, "at": _host.server.level.raid_goals[i], "opening": i}
	return {}


func _taken_jobs() -> Array:
	return npcs.map(func(npc: Npc) -> String: return npc.errand.get("job", ""))


func _do_errand(npc: Npc, delta: float) -> void:
	if not npc.has_arrived():
		return
	var errand := npc.errand
	var level := _host.server.level
	var place: Vector3 = level.marks["JobStock0"] if errand["step"] == 0 else errand["at"]
	if npc.global_position.distance_to(place) > 1.2:
		errand["tries"] = errand.get("tries", 0) + 1
		if errand["tries"] > 5:
			_stop(npc)
		else:
			_walk(npc, place)  # They ran off, or were in each other's way
		return
	if errand["step"] == 0:
		npc.holding = _on_shelf(errand["needs"])
		if npc.holding == null:
			_stop(npc)
			return
		npc.holding.pick_up(Item.Place.HIDDEN)
		_host.server.item_changed(npc.holding)
		errand["step"] = 1
		errand["work"] = 0.0
		_walk(npc, errand["at"])
		return
	npc.pose = Npc.Pose.WORK
	errand["work"] += delta
	if errand.has("opening"):
		var boards := level.boards[errand["opening"]]
		npc.turn_to(boards.global_position, delta)
		if not errand.has("paid"):
			errand["paid"] = npc.holding.amount * boards.health_per_part()
		var before := boards.health
		boards.mend(delta, errand["paid"])
		errand["paid"] -= boards.health - before
		if errand["paid"] <= 0.01 or boards.health >= boards.full_health or errand["work"] > 30.0:
			npc.holding = null
			_stop(npc)
		return
	if errand["work"] < float(Npc.data()["work_seconds"]):
		return
	if errand["job"] == "cook":
		_host.rules.serve(0 if npc.holding.spoiled else npc.holding.amount, npc.holding.amount if npc.holding.spoiled else 0)
	else:
		_host.rules.refuel(npc.holding.amount)
	npc.holding = null
	_host.tell_all()
	errand["left"] -= 1
	if errand["left"] <= 0 or _host.rules.meals + _host.rules.spoiled_meals >= _host.rules.mouths:
		_stop(npc)
	else:
		errand["step"] = 0
		_walk(npc, level.marks["JobStock0"])


func _walk(npc: Npc, place: Vector3) -> void:
	npc.go_to(place)


func _stop(npc: Npc) -> void:
	_let_go(npc)
	npc.errand = {}
	npc.pose = Npc.Pose.STAND
	npc.rest_left = 3.0


## Puts what they hold on the ground.
func _let_go(npc: Npc) -> void:
	if npc.holding != null:
		npc.holding.put_down(Transform3D(Basis.IDENTITY, npc.global_position + Vector3.UP * 0.4))
		_host.server.item_changed(npc.holding)
		npc.holding = null


## The smallest thing of a kind in the stockroom. They cannot tell if food is spoiled.
func _on_shelf(kind: String) -> Item:
	var best: Item = null
	for item in _host.server.level.items:
		if item.place == Item.Place.WORLD and item.gives == kind and (best == null or item.amount < best.amount):
			if _host.server.level.stockroom.has_point(Vector2(item.global_position.x, item.global_position.z)):
				best = item
	return best


func _spot_now() -> Vector3:
	var spots: Array = Npc.data()["spots"][MatchRules.PHASE_NAMES[_host.rules.phase]]
	return _host.server.level.marks[spots[_random.randi_range(0, spots.size() - 1)]]


func _near(place: Vector3) -> Vector3:
	var wanted := place + Vector3.RIGHT.rotated(Vector3.UP, _random.randf() * TAU) * _random.randf_range(0.2, 1.4)
	return NavigationServer3D.map_get_closest_point(_host.server.level.root.get_world_3d().navigation_map, wanted)
