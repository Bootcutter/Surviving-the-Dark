@tool
class_name BoxParts
extends RefCounted
## Gives a physics body a box mesh and a matching collision shape.

static var _materials: Dictionary[Color, StandardMaterial3D] = {}


static func build(body: Node3D, size: Vector3, color: Color, offset := Vector3.ZERO) -> void:
	for part_name: String in ["BoxMesh", "BoxCollision"]:
		var old := body.get_node_or_null(part_name)
		if old != null:
			body.remove_child(old)
			old.queue_free()
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.9
		_materials[color] = material
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _materials[color]
	var visual := MeshInstance3D.new()
	visual.name = "BoxMesh"
	visual.mesh = mesh
	visual.position = offset
	body.add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.name = "BoxCollision"
	collision.shape = shape
	collision.position = offset
	body.add_child(collision)
