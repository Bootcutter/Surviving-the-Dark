class_name MatchRules
extends RefCounted
## The course of one match: days, stock, crises, meals, morale and the end.
## It knows nothing about the 3D world. The host calls it when things happen and
## tells players what they may know: phase, morale, the crisis, the last count.

signal phase_started(phase: Phase, day: int)
signal stock_counted(change: Dictionary)
signal crisis_announced(id: String, needs: Dictionary)
signal crisis_resolved(id: String, solved: bool, bad_items: int)
signal morale_changed(value: int, cause: String)
signal ended(won: bool, reason: String)
signal fell_sick(people: int)

enum Phase { DAWN, DAY, DUSK, NIGHT }

const PHASE_NAMES: Array[String] = ["dawn", "day", "dusk", "night"]

var day := 1
var phase := Phase.DAWN
var phase_left := 0.0
var stock: Stock
var scaling: Scaling
var morale := 0
var noise := 0
var mouths := 0  ## Everyone who eats tonight: players and guests
var meals := 0
var spoiled_meals := 0  ## Secret until they are eaten
var power_days := 0  ## Days the generator still runs, today included

var goal: Dictionary = {}
var goal_id := ""
var goal_needs: Dictionary[String, int] = {}
var delivered: Dictionary[String, int] = {}
var people_alive := 0  ## Who lived in the base from the start, players not counted
var people_needed := 0  ## How many of them the mission must keep alive
var strangers_sheltered := 0
var strangers_alive := 0

var crisis_id := ""
var crisis_needs: Dictionary[String, int] = {}
var effects: Array[String] = []  ## What failed crises did to the coming night

var is_over := false
var is_won := false
var end_reason := ""
var history: Array[Dictionary] = []  ## Morale changes with their causes, for the end screen

var _rules: Dictionary
var _crises: Dictionary
var _crises_left: Array[String] = []
var _next_crisis := ""  # Drawn early if someone asked for it
var _crate: Dictionary[String, int] = {}  # Secret until it is opened
var _bad_items := 0
var _nights_to_hold := -1
var _players_now: int
var _random := RandomNumberGenerator.new()


static func load_data(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))


func _init(players: int, new_goal: String, random_seed: int, people := -1) -> void:
	_rules = load_data("match")
	_crises = load_data("crises")
	_random.seed = random_seed
	_players_now = players
	people_alive = people if people >= 0 else people_at_start(new_goal, players)
	mouths = players + people_alive
	power_days = int(_rules["start_power_days"])
	scaling = Scaling.new(_rules, players)
	stock = Stock.new(start_stock())
	morale = int(_rules["morale"]["start"])
	goal_id = new_goal
	goal = load_data("group_goals")[new_goal]
	goal_needs = scaling.amounts(goal.get("needs", {}))
	people_needed = _must_live(goal, people_alive)


## Call once, after connecting to the signals.
func start() -> void:
	_begin(Phase.DAWN)


func advance(seconds: float) -> void:
	while not is_over and seconds >= phase_left:
		seconds -= phase_left
		phase_left = 0.0
		_finish_phase()
	if not is_over:
		phase_left -= seconds


func start_stock() -> Dictionary[String, int]:
	var result := scaling.amounts(_rules["start_stock"])
	result["food"] += people_alive * int(load_data("npcs")["start_food_each"])
	return result


func days() -> int:
	return int(_rules["days"])


func phase_length() -> float:
	return _rules["phase_seconds"][PHASE_NAMES[phase]]


func seconds_to_dawn() -> float:
	var result := phase_left
	for later in range(phase + 1, PHASE_NAMES.size()):
		result += float(_rules["phase_seconds"][PHASE_NAMES[later]])
	return result


func most_attackers() -> int:
	return int(_rules["attackers"]["alive_at_once"])


func crisis_title() -> String:
	return _crises[crisis_id]["title"] if _crises.has(crisis_id) else ""


func crisis_text() -> String:
	return _crises[crisis_id]["text"] if _crises.has(crisis_id) else ""


## The missions that can be played.
static func ready_goals() -> Array:
	var goals := load_data("group_goals")
	return goals.keys().filter(func(id: String) -> bool: return goals[id].get("ready", true))


## What a mission is about, with the numbers for this many players filled in.
static func describe_goal(id: String, players: int) -> Dictionary:
	var spec: Dictionary = load_data("group_goals")[id]
	var rules := load_data("match")
	var numbers := {"days": int(rules["days"])}
	for key: String in spec:
		if spec[key] is float:
			numbers[key] = int(spec[key])
	var people := people_at_start(id, players)
	numbers["people"] = people
	numbers["must_live"] = _must_live(spec, people)
	numbers.merge(Scaling.new(rules, players).amounts(spec.get("needs", {})))
	return {"title": spec["title"], "story": spec["story"], "to_win": spec["to_win"].format(numbers)}


## How many live in the base when a mission begins. Small groups get fewer.
static func people_at_start(id: String, players: int) -> int:
	var spec: Dictionary = load_data("group_goals")[id]
	var most := int(spec.get("people", 0))
	if not spec.has("fewest_people"):
		return most
	return clampi(Scaling.new(load_data("match"), players).amount(most), int(spec["fewest_people"]), most)


static func _must_live(spec: Dictionary, people: int) -> int:
	return ceili(people * float(spec.get("must_live_share", 0.0)))


func lose_person() -> void:
	people_alive -= 1
	mouths -= 1
	change_morale("npc_death")
	if not is_over and people_alive < people_needed:
		_end(false, "flock")


## Nobody is left alive, so nobody can come back at dawn.
func wipe_out() -> void:
	_end(false, "nobody_left")


## What changed morale most over the match: [cause, total change], largest first.
func main_causes() -> Array:
	var totals: Dictionary[String, int] = {}
	for entry in history:
		totals[entry["cause"]] = totals.get(entry["cause"], 0) + int(entry["change"])
	var result: Array = totals.keys().map(func(cause: String) -> Array: return [cause, totals[cause]])
	result.sort_custom(func(a: Array, b: Array) -> bool: return absi(a[1]) > absi(b[1]))
	return result


## Demands follow from the next dawn on, and only ever shrink.
func set_players(count: int) -> void:
	_players_now = count


## Changes morale for a reason listed in the data.
func change_morale(cause: String, times := 1) -> void:
	if is_over or times <= 0:
		return
	var change := int(_rules["morale"]["changes"][cause]) * times
	morale = clampi(morale + change, 0, 100)
	history.append({"day": day, "phase": PHASE_NAMES[phase], "cause": cause, "times": times, "change": change})
	morale_changed.emit(morale, cause)
	if morale == 0:
		_end(false, "collapse")


## Noise made today brings more attackers tonight.
func make_noise(amount := 1) -> void:
	noise += amount


func attackers_tonight() -> int:
	return scaling.attackers(day, noise)


# Food

## Turns food from the shelves into meals for tonight.
func cook(food: int) -> bool:
	if food <= 0 or not stock.take("food", food):
		return false
	meals += food
	return true


## Meals made from food that someone carried to the kitchen.
func serve(number: int, spoiled := 0) -> void:
	meals += number
	spoiled_meals += spoiled


# Heat

func refuel(days_of_fuel: int) -> void:
	power_days += days_of_fuel


func is_powered() -> bool:
	return power_days > 0


func is_heated() -> bool:
	return is_powered() and "cold_night" not in effects


# Crises

## The crate is open from dawn until dusk ends. A bad item looks like any other
## until the crate is opened, and then nobody can tell who put it in.
func put_in_crate(kind: String, is_bad := false) -> bool:
	if is_over or phase == Phase.NIGHT or crisis_id.is_empty():
		return false
	if is_bad:
		_bad_items += 1
	else:
		_crate[kind] = _crate.get(kind, 0) + 1
	return true


# Group goal

func deliver(kind: String) -> bool:
	if is_over or goal["type"] != "deliver" or _is_delivered() or not goal_needs.has(kind):
		return false
	if delivered.get(kind, 0) >= goal_needs[kind]:
		return false
	delivered[kind] = delivered.get(kind, 0) + 1
	_check_delivery()
	return true


func shelter_stranger() -> void:
	strangers_sheltered += 1
	strangers_alive += 1
	mouths += 1


func lose_stranger() -> void:
	strangers_alive -= 1
	mouths -= 1


func _begin(new_phase: Phase) -> void:
	phase = new_phase
	phase_left = _rules["phase_seconds"][PHASE_NAMES[phase]]
	phase_started.emit(phase, day)
	if phase == Phase.DAWN:
		stock_counted.emit(stock.count())
		_announce_crisis()


func _finish_phase() -> void:
	match phase:
		Phase.DAWN:
			_begin(Phase.DAY)
		Phase.DAY:
			_begin(Phase.DUSK)
		Phase.DUSK:
			_resolve_crisis()
			if not is_over:
				_begin(Phase.NIGHT)
		Phase.NIGHT:
			_finish_night()


func _finish_night() -> void:
	_eat()
	if is_over:
		return
	if _nights_to_hold > 0:
		_nights_to_hold -= 1
	if _is_goal_met():
		_end(true, "goal")
		return
	if day >= int(_rules["days"]):
		_end(false, "time")
		return
	day += 1
	power_days = maxi(power_days - 1, 0)
	noise = 0
	effects.clear()
	if _players_now < scaling.players:
		scaling = Scaling.new(_rules, _players_now)
		goal_needs = scaling.amounts(goal.get("needs", {}))
		_check_delivery()
	_begin(Phase.DAWN)


func _eat() -> void:
	var wanted := mouths * int(_rules["food_per_mouth"])
	var missing := maxi(wanted - meals, 0)
	meals = maxi(meals - wanted, 0)
	# Spoiled meals feed nobody, and whoever gets one falls sick.
	var sick := mini(spoiled_meals, mouths)
	spoiled_meals = 0
	if sick > 0:
		fell_sick.emit(sick)
		change_morale("spoiled_food", sick)
	change_morale("unfed", ceili(missing / float(_rules["food_per_mouth"])))


## What tomorrow brings: its title and needs, or "" on the last day.
func crisis_tomorrow() -> String:
	if is_over or day >= days():
		return ""
	if _next_crisis.is_empty():
		_next_crisis = _draw_crisis()
	return _crises[_next_crisis]["title"]


## Each crisis comes once before any comes back.
func _draw_crisis() -> String:
	if _crises_left.is_empty():
		_crises_left.assign(_crises.keys())
		if _crises_left.size() > 1:
			_crises_left.erase(crisis_id)
	return _crises_left.pop_at(_random.randi_range(0, _crises_left.size() - 1))


func _announce_crisis() -> void:
	crisis_id = _next_crisis if not _next_crisis.is_empty() else _draw_crisis()
	_next_crisis = ""
	crisis_needs = scaling.amounts(_crises[crisis_id]["needs"])
	_crate.clear()
	_bad_items = 0
	crisis_announced.emit(crisis_id, crisis_needs)


## Whatever is in the crate is used up. Each bad item ruins one good one.
func _resolve_crisis() -> void:
	var spare := 0
	var missing := 0
	for kind in crisis_needs:
		var gap := int(_crate.get(kind, 0)) - crisis_needs[kind]
		spare += maxi(gap, 0)
		missing += maxi(-gap, 0)
	var solved := missing == 0 and spare >= _bad_items
	if not solved:
		effects.append(_crises[crisis_id]["if_failed"])
	crisis_resolved.emit(crisis_id, solved, _bad_items)
	if _bad_items > 0:
		if crisis_needs.has("food"):
			fell_sick.emit(mini(_bad_items, mouths))
		change_morale("spoiled_food")
	change_morale("crisis_solved" if solved else "crisis_failed")


func _is_delivered() -> bool:
	return goal_needs.keys().all(func(kind: String) -> bool: return delivered.get(kind, 0) >= goal_needs[kind])


## Once everything is delivered, one whole night has to be held. A night that
## has already begun does not count.
func _check_delivery() -> void:
	if goal["type"] == "deliver" and _nights_to_hold < 0 and _is_delivered():
		_nights_to_hold = 2 if phase == Phase.NIGHT and not is_over and phase_left > 0.0 else 1


func _is_goal_met() -> bool:
	match goal["type"]:
		"deliver":
			return _nights_to_hold == 0
		"stockpile":
			return day >= int(goal.get("earliest_night", 1)) and stock.has_all(goal_needs)
		"flock":
			return day >= int(_rules["days"]) and people_alive >= people_needed
		"shelter":
			return (
				day >= int(_rules["days"])
				and strangers_sheltered >= int(goal["strangers"])
				and strangers_alive >= int(goal["alive"])
			)
	return false


func _end(won: bool, reason: String) -> void:
	is_over = true
	is_won = won
	end_reason = reason
	ended.emit(won, reason)
