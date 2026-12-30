class_name SecretKeeper
extends RefCounted
## Keeps everyone's secret goal at the host: measures how far each player has
## come, tells only them, and tells everyone when the match is over.

const TICKS_BETWEEN := 30

var server: GameServer
var betrayer_mode := "possible"  ## Or "none" or "always"
var wanted := ""  ## For trying out: everyone gets this goal

var _random := RandomNumberGenerator.new()
var _free_hideouts: Array = []
var _results: Array = []  # Worked out once, before anything is moved


func _init(owner: GameServer) -> void:
	server = owner


func deal(random_seed: int) -> void:
	_random.seed = random_seed * 17 + 3
	_free_hideouts = server.level.hideouts.keys()
	_results = []
	var members := server.members.values()
	var goals := Secrets.deal(members.size(), betrayer_mode, _random)
	for i in members.size():
		_give(members[i], goals[i])


## Someone who joins later is always loyal.
func deal_late(member: GameServer.Member) -> void:
	_give(member, Secrets.ids("loyal")[_random.randi_range(0, Secrets.ids("loyal").size() - 1)])


func tick(delta: float) -> void:
	for member: GameServer.Member in server.members.values():
		if member.secret.is_empty():
			continue
		_time_alone(member, delta)
		if (server.tick + member.slot) % TICKS_BETWEEN == 0:
			_tell(member)


## Everyone's secrets and results. Only for when the match is over.
func reveal(group_won: bool, day: int) -> Array:
	if _results.is_empty():
		for member: GameServer.Member in server.members.values():
			if member.secret.is_empty():
				continue
			var id: String = member.secret["id"]
			var facts := _facts(member)
			_results.append({
				"slot": member.slot, "title": Secrets.spec(id)["title"], "side": Secrets.spec(id)["side"],
				"task": Secrets.describe(id, member.secret["hideout"])["task"],
				"done": Secrets.is_done(id, facts), "result": Secrets.result(id, facts, group_won, day),
			})
	return _results


func _give(member: GameServer.Member, id: String) -> void:
	if Secrets.data()["goals"].has(wanted):
		id = wanted
	var hideout := ""
	if Secrets.spec(id).get("needs_hideout", false):
		if _free_hideouts.is_empty():
			_free_hideouts = server.level.hideouts.keys()
		hideout = _free_hideouts.pop_at(_random.randi_range(0, _free_hideouts.size() - 1))
	member.secret = {"id": id, "hideout": hideout, "alone": {}, "told": ""}
	_tell(member)


func _tell(member: GameServer.Member) -> void:
	var id: String = member.secret["id"]
	var note := Secrets.describe(id, member.secret["hideout"])
	note["progress"] = Secrets.progress(id, _facts(member))
	if not str(member.secret["hideout"]).is_empty():
		var at := server.level.hideouts[member.secret["hideout"]]
		note["at"] = [at.x, at.y, at.z]
	var text := JSON.stringify(note)
	if text != member.secret["told"]:
		member.secret["told"] = text
		server.send_secret(member, text)


func _facts(member: GameServer.Member) -> Dictionary:
	var body := member.body
	var facts := {"medicine": 0, "good_food": 0, "found_weapon": 0, "coat": 0, "left_supplies": 0}
	for item in body.belongings() + body.gear():
		if item.gives == "medicine":
			facts["medicine"] += item.amount
		elif item.gives == "food" and not item.spoiled:
			facts["good_food"] += item.amount
		elif item.gives == "weapons" and not item.is_issued:
			facts["found_weapon"] += item.amount
	if body.worn.has("body"):
		facts["coat"] = 1
	for place: String in member.secret["alone"]:
		facts["alone_" + place] = member.secret["alone"][place]
	if not str(member.secret["hideout"]).is_empty():
		var at := server.level.hideouts[member.secret["hideout"]]
		for item in server.level.items:
			var counts := item.place == Item.Place.WORLD and item.gives in Stock.KINDS and not item.spoiled
			if counts and item.global_position.distance_to(at) <= float(Secrets.data()["hideout_metres"]):
				facts["left_supplies"] += item.amount
	return facts


## Only other players break it. The dead are not there.
func _time_alone(member: GameServer.Member, delta: float) -> void:
	var at := member.body.global_position
	if member.body.mode != Player.Mode.UP:
		return
	for place in server.level.places:
		if not Secrets.spec(member.secret["id"])["wants"].has("alone_" + place) or not server.level.places[place].has_point(Vector2(at.x, at.z)):
			continue
		var is_alone := server.members.values().all(func(other: GameServer.Member) -> bool:
			return other == member or other.body.mode == Player.Mode.DEAD or other.body.global_position.distance_to(at) > float(Secrets.data()["metres_to_others"]))
		if is_alone:
			member.secret["alone"][place] = member.secret["alone"].get(place, 0.0) + delta
