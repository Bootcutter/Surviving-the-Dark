@tool
class_name GreyBox
extends StaticBody3D
## A solid block for maps. Set the size, colour and look in the editor. The look
## is a surface or a model from look.gd; it never changes what you bump into.

@export var size := Vector3.ONE:
	set(value):
		size = value
		_rebuild()
@export var color := Color(0.55, 0.57, 0.6):
	set(value):
		color = value
		_rebuild()
@export var look := "plaster":
	set(value):
		look = value
		_rebuild()

## Furniture against a wall shows its front to the other side.
@export var flipped := false

## Off for things that are only drawn, such as street markings.
@export var solid := true


func _ready() -> void:
	collision_layer = 1 | 16 if solid else 0  # Solid, and part of the walkable map
	_rebuild()


func _rebuild() -> void:
	if is_inside_tree():
		BoxParts.build(self, size, color, Vector3.ZERO, look, absi(roundi(position.x * 7.0 + position.z * 13.0)) % 12, false, flipped)
