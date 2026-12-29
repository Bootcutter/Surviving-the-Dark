@tool
class_name GreyBox
extends StaticBody3D
## A solid block for placeholder maps. Set the size and colour in the editor.

@export var size := Vector3.ONE:
	set(value):
		size = value
		_rebuild()
@export var color := Color(0.55, 0.57, 0.6):
	set(value):
		color = value
		_rebuild()

## Off for things that are only drawn, such as street markings.
@export var solid := true


func _ready() -> void:
	collision_layer = 1 | 16 if solid else 0  # Solid, and part of the walkable map
	_rebuild()


func _rebuild() -> void:
	if is_inside_tree():
		BoxParts.build(self, size, color)
