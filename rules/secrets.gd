class_name Secrets
extends RefCounted
## The secret goals: dealing them out, their texts and who wins. It knows
## nothing about the 3D world. The host measures the facts, such as how much
## medicine someone has on them, and only the host may keep the results.
##
## A goal is reached when every fact it wants is at least the wanted number, so
## a new goal needs no code here if its facts are already measured.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = MatchRules.load_data("secret_goals")
	return _data


static func spec(id: String) -> Dictionary:
	return data()["goals"].get(id, {})


static func ids(side: String) -> Array:
	return data()["goals"].keys().filter(func(id: String) -> bool: return spec(id)["side"] == side and spec(id).get("ready", true))


static func is_betrayer(id: String) -> bool:
	return spec(id).get("side", "") == "betrayer"


## The mode is "none", "possible" or "always".
static func count_betrayers(players: int, mode: String, random: RandomNumberGenerator) -> int:
	var rules: Dictionary = data()["betrayers"]
	var count := 2 if players >= int(rules["two_from_players"]) else 1
	if mode == "always":
		return count
	if mode != "possible" or players < int(rules["fewest_players"]) or random.randf() >= float(rules["chance"]):
		return 0
	return count


## One goal for each player. Nobody gets the same as another while there are
## others left.
static func deal(players: int, mode: String, random: RandomNumberGenerator) -> Array:
	var betrayers := count_betrayers(players, mode, random)
	var result := _draw(ids("betrayer"), betrayers, random) + _draw(ids("loyal"), players - betrayers, random)
	return Characters.deal(result, players, random)  # In any order


static func _draw(from: Array, count: int, random: RandomNumberGenerator) -> Array:
	var result: Array = []
	while result.size() < count:
		result.append_array(Characters.deal(from, mini(from.size(), count - result.size()), random))
	return result


## What its owner may read. The hideout is a key from the data, or "".
static func describe(id: String, hideout := "") -> Dictionary:
	var goal := spec(id)
	var words := {"earliest_day": int(goal.get("earliest_day", 0)), "hideout": data()["hideouts"].get(hideout, "")}
	for fact: String in goal["wants"]:
		words[fact] = int(goal["wants"][fact])
	return {"title": goal["title"], "story": goal["story"], "task": str(goal["task"]).format(words)}


## How far someone has come: [what, how much, of how much] for each fact.
static func progress(id: String, facts: Dictionary) -> Array:
	var wants: Dictionary = spec(id)["wants"]
	return wants.keys().map(func(fact: String) -> Array:
		return [data()["facts"][fact], mini(int(facts.get(fact, 0)), int(wants[fact])), int(wants[fact])])


static func is_done(id: String, facts: Dictionary) -> bool:
	return progress(id, facts).all(func(line: Array) -> bool: return line[1] >= line[2])


## "win", "partial" or "loss", once the match is over.
static func result(id: String, facts: Dictionary, group_won: bool, day: int) -> String:
	var done := is_done(id, facts)
	if is_betrayer(id):
		return "win" if done and not group_won and day >= int(spec(id).get("earliest_day", 1)) else "loss"
	if not group_won:
		return "loss"
	return "win" if done else "partial"
