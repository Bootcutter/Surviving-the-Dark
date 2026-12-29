@tool
class_name Item
extends RigidBody3D
## Something a player can take. Small items go in a hidden pocket; a large one
## is held in both hands where everyone can see it.

enum Place { WORLD, HELD, HIDDEN }

@export var label := "Item"
@export var large := false
@export var size := Vector3(0.2, 0.2, 0.2)
@export var color := Color(0.8, 0.6, 0.3)


## False on clients, where the host decides where items are.
var simulated := true
var place := Place.WORLD
var net_id := 0


func _ready() -> void:
	BoxParts.build(self, size, color, Vector3.ZERO, ("barrel" if size.y > size.x else "crate") if large else "tin", 0, true)
	_set_solid(true)
	if Engine.is_editor_hint() or not simulated:
		freeze = true
	if not simulated:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func prompt(_player: Player) -> String:
	return ("Carry %s" if large else "Take %s") % label


func interact(player: Player) -> void:
	player.take(self)


func pick_up(shown: bool) -> void:
	place = Place.HELD if shown else Place.HIDDEN
	freeze = true
	visible = shown
	_set_solid(false)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func put_down(spot: Transform3D) -> void:
	place = Place.WORLD
	global_transform = spot
	if not simulated:
		visible = true
		_set_solid(true)
		return
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	reset_physics_interpolation()
	visible = true
	_set_solid(true)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = false


func _set_solid(solid: bool) -> void:
	var own_layer := Player.LAYER_LARGE_ITEM if large else Player.LAYER_SMALL_ITEM
	collision_layer = own_layer if solid else 0
	collision_mask = 13 | Boards.LAYER_SOLID if solid else 0  # World, large and small items
