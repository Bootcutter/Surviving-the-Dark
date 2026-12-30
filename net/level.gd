class_name Level
extends RefCounted
## Finds the shared things in a map. Host and clients load the same map, so the
## order in the scene gives each thing the same number everywhere.

class SearchSpot:
	var place := ""  # Such as Market
	var at := Vector3.ZERO
	var searched := false
	var room := ""  # The room that can be locked around it


var root: Node3D
var items: Array[Item] = []
var doors: Array[Door] = []
var boards: Array[Boards] = []
var racks: Array[Rack] = []
var notice_boards: Array[NoticeBoard] = []
var searches: Array[SearchSpot] = []
var marks: Dictionary[String, Vector3] = {}  ## Every named spot in the base
var jobs: Dictionary[String, Vector3] = {}
var lurk_spots: Array[Vector3] = []
var hideouts: Dictionary[String, Vector3] = {}
var places: Dictionary[String, Rect2] = {}  ## The ground each place in town covers
var stockroom := Rect2()  ## On the ground, x and z
var base_area := Rect2()
var spawns: Array[Vector3] = []
var attacker_spawns: Array[Vector3] = []
var raid_goals: Array[Vector3] = []  ## Just inside each boarded opening
var cell_size := 0.1  ## Detail of the walkable map; large maps need a coarser one


func _init(map: String) -> void:
	root = (load(map) as PackedScene).instantiate()
	cell_size = root.get_meta("walk_cell_size", 0.1)
	base_area = root.get_meta("base", Rect2())
	stockroom = root.get_meta("stockroom", Rect2())
	_collect(root)
	for spot in searches:
		var at := Vector2(spot.at.x, spot.at.z)
		places[spot.place] = places[spot.place].expand(at) if places.has(spot.place) else Rect2(at, Vector2.ZERO)
	for place in places:
		places[place] = places[place].grow(3.0)
	for spot in searches:
		for door in doors:
			if not door.room.is_empty() and door.room_area.has_point(Vector2(spot.at.x, spot.at.z)):
				spot.room = door.room


## Adds supplies to the map. Nobody sees them until they are found. Host and
## clients must add the same kinds in the same order.
func add_supplies(kinds: PackedStringArray, simulated: bool) -> void:
	var specs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for kind in kinds:
		var item := Item.create(specs[kind])
		item.simulated = simulated
		item.net_id = items.size()
		items.append(item)
		root.add_child(item)
		item.pick_up(Item.Place.HIDDEN)


## The search spot next to someone, if it was not searched yet.
func find_search(place: Vector3, reach: float) -> int:
	var best := -1
	for i in searches.size():
		var distance := searches[i].at.distance_to(place)
		if distance < reach and not searches[i].searched:
			best = i
			reach = distance
	return best


## The job spot next to someone, or "".
func find_job(place: Vector3) -> String:
	var best := ""
	var reach: float = Jobs.data()["reach"]
	for job in jobs:
		var distance := jobs[job].distance_to(place)
		if distance < reach:
			best = job
			reach = distance
	return best


## What lies in the stockroom right now. Spoiled food counts as "spoiled", not
## as food. Only the host may use this between counts.
func supplies_in_stockroom() -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for item in items:
		var spot := Vector2(item.global_position.x, item.global_position.z)
		if item.place == Item.Place.WORLD and not item.gives.is_empty() and stockroom.has_point(spot):
			var kind := "spoiled" if item.spoiled else item.gives
			result[kind] = result.get(kind, 0) + item.amount
	return result


func _collect(node: Node) -> void:
	if node is Marker3D and node.name.begins_with("Job"):
		marks[str(node.name)] = node.position
	if node is Item:
		node.net_id = items.size()
		items.append(node)
	elif node is Door:
		node.net_id = doors.size()
		doors.append(node)
	elif node is Boards:
		node.net_id = boards.size()
		boards.append(node)
	elif node is Rack:
		racks.append(node)
	elif node is NoticeBoard:
		notice_boards.append(node)
	elif node is Marker3D and node.name.begins_with("Spawn"):
		spawns.append(node.position)
	elif node is Marker3D and node.name.begins_with("Attackers"):
		attacker_spawns.append(node.position)
	elif node is Marker3D and node.name.begins_with("JobBarricade"):
		raid_goals.append(node.position)
	elif node is Marker3D and node.name.begins_with("Search"):
		var spot := SearchSpot.new()
		spot.place = node.name.trim_prefix("Search").rstrip("0123456789")
		spot.at = node.position
		searches.append(spot)
	elif node is Marker3D and node.name.begins_with("Hideout"):
		hideouts[str(node.name)] = node.position
	elif node is Marker3D and node.name.begins_with("Lurk"):
		lurk_spots.append(node.position)
	elif node is Marker3D and Jobs.data()["jobs"].has(str(node.name)):
		jobs[str(node.name)] = node.position
	for child in node.get_children():
		_collect(child)
