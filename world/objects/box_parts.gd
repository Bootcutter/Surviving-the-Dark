@tool
class_name BoxParts
extends RefCounted
## Gives a physics body a box to collide with and a mesh to look at.


static func build(body: Node3D, size: Vector3, color: Color, offset := Vector3.ZERO, look := "plaster", variant := 0, moves := false, flipped := false) -> void:
	for part_name: String in ["BoxMesh", "BoxCollision"]:
		var old := body.get_node_or_null(part_name)
		if old != null:
			body.remove_child(old)
			old.queue_free()
	var visual := MeshInstance3D.new()
	visual.name = "BoxMesh"
	visual.mesh = Look.mesh(look, size, color, variant, moves, flipped)
	visual.position = offset
	body.add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.name = "BoxCollision"
	collision.shape = shape
	collision.position = offset
	body.add_child(collision)
