class_name Scaling
extends RefCounted
## How a match adjusts to the number of players.

var players: int

var _rules: Dictionary


func _init(rules: Dictionary, player_count: int) -> void:
	_rules = rules
	players = clampi(player_count, 1, 10)


## Amounts in the data are for 4 players. Always rounds up.
func amount(number: float) -> int:
	return ceili(number * players / float(_rules["base_players"]) - 0.0001)


func amounts(needs: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for kind: String in needs:
		result[kind] = amount(needs[kind])
	return result


func urgent_jobs() -> int:
	return int(_rules["urgent_jobs"][players - 1])


func openings_attacked() -> int:
	return int(_rules["openings_attacked"][players - 1])


func attackers(day: int, noise := 0) -> int:
	var spec: Dictionary = _rules["attackers"]
	return amount(float(spec["base"]) + float(spec["per_day"]) * day + noise)


## The kind of each of a number of attackers. Every kind in the data comes at
## least once in a crowd of 10 or more; the rest are walkers.
func kinds_of(total: int, day: int) -> Array[String]:
	var result: Array[String] = []
	var shares: Dictionary = _rules["attackers"]["shares"]
	for kind: String in shares:
		var share := float(shares[kind]["first_day"]) + float(shares[kind]["per_day"]) * (day - 1)
		var count := maxi(roundi(total * share), 1 if total >= 10 else 0)
		for i in count:
			result.append(kind)
	while result.size() < total:
		result.append("walker")
	return result


## Splits a night's attackers into waves that are never more than can be alive.
func waves(total: int) -> Array[int]:
	var result: Array[int] = []
	var most := int(_rules["attackers"]["alive_at_once"])
	while total > 0:
		result.append(mini(total, most))
		total -= result[-1]
	return result
