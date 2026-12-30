class_name Loot
extends RefCounted
## Decides what lies where in the town, differently each match. Only the host
## knows; players learn it by searching.


## Takes the number of search spots of each place. Returns, for each place, a
## list with the kinds of item at each spot. Amounts in the data are for 4
## players; extra is added to a place as it is.
static func deal(rules: Dictionary, items: Dictionary, spots: Dictionary, scaling: Scaling, random_seed: int, extra := {}) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var most := int(rules["most_per_spot"])
	var result := {}
	for place: String in spots:
		var piles: Array = []
		for i: int in spots[place]:
			piles.append([])
		result[place] = piles
		var kinds: Array[String] = []
		for kind: String in rules["places"].get(place, {}):
			for i in scaling.amount(rules["places"][place][kind]):
				kinds.append(kind)
		for kind: String in extra.get(place, {}):
			for i: int in extra[place][kind]:
				kinds.append(kind)
		# Large things first, because a spot holds only one of them.
		kinds.sort_custom(func(a: String, b: String) -> bool: return items[a]["large"] and not items[b]["large"])
		for kind in kinds:
			var open: Array = piles.filter(func(pile: Array) -> bool:
				return pile.size() < most and not (items[kind]["large"] and pile.any(func(other: String) -> bool: return items[other]["large"])))
			if open.is_empty():
				# A full place: pile it up where the least is.
				open = [piles.reduce(func(a: Array, b: Array) -> Array: return b if b.size() < a.size() else a)]
			open[random.randi_range(0, open.size() - 1)].append(kind)
	return result
