extends "res://tests/support/town_case.gd"
## Checks the insides of the first three places against their rows in the plan.

const PLACES := ["Petrol", "School", "Market"]
## Assumed until searching exists (WP-08): holding the key at one spot.
const SECONDS_PER_SEARCH := 8.0


## Average share of a place's search spots that can be seen from one of them.
func _openness(place: String) -> float:
	var spots := _marks("Search" + place)
	var seen := 0
	for from in spots:
		for to in spots:
			if from != to and _clear(from + Vector3.UP * 1.55, to + Vector3.UP * 1.4):
				seen += 1
	return float(seen) / (spots.size() * (spots.size() - 1))


func test_each_place_takes_two_to_three_minutes_to_search() -> void:
	await _open()
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/player.json"))
	for place: String in PLACES:
		var left := _marks("Search" + place)
		var here := _mark("Place" + place)
		var seconds := left.size() * SECONDS_PER_SEARCH
		var count := left.size()
		while not left.is_empty():
			var nearest := 0
			var shortest := INF
			for i in left.size():
				var length := _route(here, left[i])
				if length < shortest:
					shortest = length
					nearest = i
			if shortest == INF:
				check(false, "%s: %v can be reached" % [place, left[0]])
				break
			seconds += shortest / float(tuning["walk_speed"])
			here = left[nearest]
			left.remove_at(nearest)
		print("     %s: %d spots, %.0f s" % [place, count, seconds])
		check(seconds >= 120.0 and seconds <= 180.0, "%s takes %.0f seconds" % [place, seconds])
	await _close()


func test_each_place_has_its_own_risk() -> void:
	await _open()
	var petrol := _openness("Petrol")
	var school := _openness("School")
	var market := _openness("Market")
	print("     in view at once: petrol %.0f%%, school %.0f%%, market %.0f%%" % [petrol * 100, school * 100, market * 100])
	check(petrol > market and petrol > school, "the petrol station is the most open")
	check(school < 0.2, "the school hides most of itself")
	check(_marks("LurkMarket").size() > _marks("LurkPetrol").size(), "the market is the most dangerous")
	check(_marks("LurkPetrol").size() > _marks("LurkSchool").size(), "the school is the least dangerous")
	await _close()


func test_every_spot_is_free_and_can_be_reached() -> void:
	await _open()
	var gate := _mark("Gate2")
	var spots := _marks("Search") + _marks("Lurk") + _marks("Shelter")
	for spot in spots:
		check(_is_free(spot + Vector3.UP * 0.5), "%v is not inside something" % spot)
		var path := NavigationServer3D.map_get_path(world.find_world_3d().navigation_map, gate, spot, true)
		check(not path.is_empty() and path[-1].distance_to(spot) < 0.7, "%v can be reached" % spot)
	await _close()
