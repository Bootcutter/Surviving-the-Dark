class_name Level
extends RefCounted
## Finds the shared things in a map. Host and clients load the same map, so the
## order in the scene gives each thing the same number everywhere.

var root: Node3D
var items: Array[Item] = []
var doors: Array[Door] = []
var boards: Array[Boards] = []
var spawns: Array[Vector3] = []
var attacker_spawns: Array[Vector3] = []
var raid_goals: Array[Vector3] = []  ## Just inside each boarded opening
var cell_size := 0.1  ## Detail of the walkable map; large maps need a coarser one


func _init(map: String) -> void:
	root = (load(map) as PackedScene).instantiate()
	cell_size = root.get_meta("walk_cell_size", 0.1)
	_collect(root)


func _collect(node: Node) -> void:
	if node is Item:
		node.net_id = items.size()
		items.append(node)
	elif node is Door:
		node.net_id = doors.size()
		doors.append(node)
	elif node is Boards:
		node.net_id = boards.size()
		boards.append(node)
	elif node is Marker3D and node.name.begins_with("Spawn"):
		spawns.append(node.position)
	elif node is Marker3D and node.name.begins_with("Attackers"):
		attacker_spawns.append(node.position)
	elif node is Marker3D and node.name.begins_with("JobBarricade"):
		raid_goals.append(node.position)
	for child in node.get_children():
		_collect(child)
