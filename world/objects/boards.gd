@tool
class_name Boards
extends StaticBody3D
## An opening boarded up with planks. Attackers tear it down plank by plank, and
## players nail it up again. You can see and strike through the gaps, so it has
## its own layer that blocks bodies but not sight. The node sits on the ground in
## the middle of the opening, which runs along its x axis.

signal changed

const LAYER_SOLID := 64
const LAYER_TOUCH := 128  ## Lets players aim at an opening that is broken
const DEPTH := 0.3

static var _rules: Dictionary = {}

@export var size := Vector2(2.0, 2.6)

var net_id := 0
var planks := 0  ## What clients are told; the exact health stays with the host
var health := 0.0
var paid := 0.0  ## Health that spare parts already paid for
var full_health: float:
	get:
		return float(_rules["planks"]) * float(_rules["plank_health"])
var is_broken: bool:
	get:
		return planks == 0

var _drawn: Array[MeshInstance3D] = []


func _ready() -> void:
	if _rules.is_empty():
		_rules = JSON.parse_string(FileAccess.get_file_as_string("res://data/base.json"))["boards"]
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, DEPTH)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)
	_draw_planks()
	health = full_health
	show_planks(int(_rules["planks"]))


func prompt(_player: Player) -> String:
	return "" if planks == int(_rules["planks"]) else "[Hold E] Board up the opening"


## Boards are mended by holding the key, so a single press does nothing.
func interact(_player: Player) -> void:
	pass


## Only the host calls this.
func hurt(damage: float) -> void:
	_set_health(health - damage)


## How much health one spare part is good for.
func health_per_part() -> float:
	return full_health * float(_rules["mended_per_part"])


## Only the host calls this, each tick that someone works on it. Returns false
## if someone stands in the opening, so nobody gets nailed into the wall.
func mend(delta: float, most := INF) -> bool:
	if is_broken and _is_occupied():
		return false
	_set_health(health + minf(full_health / float(_rules["mend_seconds"]) * delta, most))
	return true


func show_planks(count: int) -> void:
	planks = clampi(count, 0, int(_rules["planks"]))
	collision_layer = LAYER_TOUCH | (0 if is_broken else LAYER_SOLID)
	for i in _drawn.size():
		_drawn[i].visible = i < planks


## True if walking straight from one place to the other passes the opening.
func is_between(from: Vector3, to: Vector3) -> bool:
	var a := to_local(from)
	var b := to_local(to)
	if a.z * b.z >= 0.0:
		return false
	var x := lerpf(a.x, b.x, a.z / (a.z - b.z))
	return absf(x) < size.x / 2.0 + 0.3


## Metres along the ground to the nearest plank.
func distance_to(place: Vector3) -> float:
	var spot := to_local(place)
	return Vector2(maxf(absf(spot.x) - size.x / 2.0, 0.0), spot.z).length()


func _set_health(value: float) -> void:
	health = clampf(value, 0.0, full_health)
	# Torn down only once the last plank is gone, and up again once a whole one is.
	var per_plank := float(_rules["plank_health"])
	var count := ceili(health / per_plank) if planks > 0 else floori(health / per_plank)
	if count != planks:
		show_planks(count)
		changed.emit()


func _is_occupied() -> bool:
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y - 0.4, DEPTH)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = global_transform * Transform3D(Basis.IDENTITY, Vector3.UP * size.y / 2.0)
	query.collision_mask = Player.LAYER_BODY | Attacker.LAYER | Player.LAYER_LARGE_ITEM
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Planks go up in a mixed order, crooked, on alternating sides of the frame.
func _draw_planks() -> void:
	var count := int(_rules["planks"])
	var dice := RandomNumberGenerator.new()
	dice.seed = roundi(global_position.x * 7.0 + global_position.z * 13.0)
	for i in count:
		var row := (i * 2 + (0 if i * 2 < count else 1 - count % 2)) % count
		var plank := MeshInstance3D.new()
		var shade := dice.randf_range(0.75, 1.1)
		plank.mesh = Look.mesh("wood", Vector3(size.x + 0.3, 0.24, 0.05), Color(0.5, 0.4, 0.31) * shade, 0, true)
		plank.position = Vector3(0.0, (row + 0.5) * (size.y - 0.15) / count, 0.18 if i % 2 else -0.18)
		plank.rotation.z = dice.randf_range(-1.0, 1.0) * 0.16 / maxf(size.x / 2.0, 1.0)
		add_child(plank)
		_drawn.append(plank)
