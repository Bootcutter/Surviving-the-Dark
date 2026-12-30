class_name Jobs
extends RefCounted
## What can be done at the job spots of the base, and what it takes. Host and
## clients use the same answers, worked out from the public state of the match.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = MatchRules.load_data("jobs")
	return _data


static func spec(job: String) -> Dictionary:
	return data()["jobs"][job]


## What this player can do at a spot. A priest gathers people at the bell.
static func at(spot: String, state: Dictionary, traits: Dictionary) -> String:
	var job := "JobGather" if spot == "JobBell" and state.get("running", false) and traits.has("gathering") else spot
	return job if not job.is_empty() and is_open(job, state) else ""


## True if there is something to do at this spot now.
static func is_open(job: String, state: Dictionary) -> bool:
	if not data()["jobs"].has(job) or state.get("over", false):
		return false
	if job == "JobBell":
		return not state.get("running", false)
	if not state.get("running", false) or job == "JobGather" and state.get("gathered", false):
		return false
	return not spec(job).has("needs") or not needs(job, state).is_empty()


## The kinds of supply that are any use here now.
static func needs(job: String, state: Dictionary) -> Array:
	var wanted: Variant = spec(job).get("needs", [])
	if wanted is Array:
		return wanted
	if wanted == "crisis":
		return state["crisis_needs"].keys() if state["phase"] != "night" else []
	if state["goal_type"] != "deliver":
		return []
	return state["goal_needs"].keys().filter(
		func(kind: String) -> bool: return state["delivered"].get(kind, 0) < state["goal_needs"][kind]
	)


static func prompt(job: String, state: Dictionary, has_supply: bool) -> String:
	var wanted := needs(job, state)
	if spec(job).get("opens", false):
		return "[E] " + str(spec(job)["prompt"])
	if has_supply or wanted.is_empty():
		return "[Hold E] " + str(spec(job)["prompt"])
	var text: String = spec(job)["without"]
	return text if spec(job)["needs"] is Array else "%s %s" % [text, " and ".join(wanted)]
