extends "res://tests/test_case.gd"
## What you see has to match what you bump into.

## These reach past their box on purpose, out of the players' way.
const FREE := ["pine", "roof"]


func test_every_look_fills_its_box() -> void:
	for map: String in ["res://maps/small_town.tscn", "res://maps/test_room.tscn"]:
		var level := (load(map) as PackedScene).instantiate()
		var seen := {}
		for node in level.find_children("*", "StaticBody3D", true, false):
			var block := node as GreyBox
			if block == null or block.look in FREE:
				continue
			seen[block.look] = true
			for variant in 3:
				var box := Look.mesh(block.look, block.size, block.color, variant).get_aabb()
				var low := box.position + block.size / 2.0
				var high := block.size / 2.0 - box.end
				for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
					for gap: float in [low[axis], high[axis]]:
						check(absf(gap) <= 0.3, "%s %s is %.2f m off its box" % [map.get_file(), block.name, gap])
		print("     %s: %d looks" % [map.get_file(), seen.size()])
		level.free()
	await wait_ticks(1)


func test_blocks_keep_their_collision_box() -> void:
	var block := GreyBox.new()
	block.size = Vector3(4.3, 1.5, 1.8)
	block.look = "car"
	tree.root.add_child(block)
	await wait_ticks(1)
	var shape := (block.get_node("BoxCollision") as CollisionShape3D).shape as BoxShape3D
	check_equal(shape.size, block.size, "collision size")
	block.queue_free()
