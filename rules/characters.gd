class_name Characters
extends RefCounted
## The people players can be, from data/characters.json. A trait multiplies the
## number it is named after, unless Player.set_traits says otherwise.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = MatchRules.load_data("characters")
	return _data


static func ids() -> Array:
	return data()["characters"].keys()


static func spec(id: String) -> Dictionary:
	return data()["characters"].get(id, {})


static func traits(id: String) -> Dictionary:
	return spec(id).get("traits", {})


## Those that nobody else plays now and that nobody has been in this match. In a
## long match with many deaths they run out, and then the dead may come back.
static func available(taken: Array, used: Array) -> Array:
	var fresh := ids().filter(func(id: String) -> bool: return id not in taken and id not in used)
	return fresh if not fresh.is_empty() else ids().filter(func(id: String) -> bool: return id not in taken)


static func deal(from: Array, count: int, random: RandomNumberGenerator) -> Array:
	var left := from.duplicate()
	var hand: Array = []
	while hand.size() < count and not left.is_empty():
		hand.append(left.pop_at(random.randi_range(0, left.size() - 1)))
	return hand
