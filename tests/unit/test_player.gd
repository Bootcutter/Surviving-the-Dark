extends "res://tests/test_case.gd"
## Plays the test room through PlayerCommands, the way the host does.

var room: Node3D
var player: Player
var stepper: Stepper


func _open_room() -> void:
	room = (load("res://maps/test_room.tscn") as PackedScene).instantiate()
	tree.root.add_child(room)
	player = (load("res://world/player/player.tscn") as PackedScene).instantiate()
	player.position = Vector3(-3, 0.05, 4.5)
	room.add_child(player)
	stepper = Stepper.new(player)
	room.add_child(stepper)
	await wait_ticks(30)


func _close_room() -> void:
	room.queue_free()
	await wait_ticks(2)


func _put_player(spot: Vector3, yaw_degrees := 0.0) -> void:
	stepper.commands = PlayerCommands.new()
	stepper.commands.yaw = deg_to_rad(yaw_degrees)
	player.velocity = Vector3.ZERO
	player.global_position = spot
	await wait_ticks(10)


func _look_at(point: Vector3) -> void:
	var to := point - player.eye_position()
	stepper.commands.yaw = atan2(-to.x, -to.z)
	stepper.commands.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await wait_ticks(2)


func _use() -> void:
	stepper.commands.interact = true
	await wait_ticks(2)


func _take(item_name: String, stand: Vector3) -> Item:
	var item: Item = room.get_node("Items/" + item_name)
	await _put_player(stand)
	await _look_at(item.global_position)
	await _use()
	return item


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func test_walk_sprint_and_stamina() -> void:
	await _open_room()
	await _put_player(Vector3(-3, 0.05, 6))
	stepper.commands.move = Vector2(0, 1)
	await wait_ticks(30)
	check(absf(_speed() - player.tuning["walk_speed"]) < 0.05, "walks at walk speed, got %f" % _speed())
	check(player.global_position.z < 5.0, "forward is where the player looks")
	stepper.commands.sprint = true
	await wait_ticks(20)
	check(absf(_speed() - player.tuning["sprint_speed"]) < 0.05, "sprints at sprint speed, got %f" % _speed())
	check(player.stamina < player.tuning["stamina_max"], "sprinting costs stamina")
	player.stamina = 0.1
	await wait_ticks(5)
	check(not player.is_sprinting, "sprint stops without stamina")
	stepper.commands.move = Vector2.ZERO
	await wait_ticks(120)
	check(player.stamina > 10.0, "stamina recovers")
	await _close_room()


func test_diagonal_is_not_faster() -> void:
	await _open_room()
	await _put_player(Vector3(-3, 0.05, 5))
	stepper.commands.move = Vector2(1, 1)
	await wait_ticks(20)
	check(_speed() <= player.tuning["walk_speed"] + 0.05, "diagonal speed %f" % _speed())
	await _close_room()


func test_walls_stop_the_player() -> void:
	await _open_room()
	await _put_player(Vector3(-8, 0.05, 0), 90.0)
	stepper.commands.move = Vector2(0, 1)
	await wait_ticks(120)
	check(player.global_position.x > -10.0, "stays inside the west wall")
	await _close_room()


func test_ramp_reaches_platform() -> void:
	await _open_room()
	await _put_player(Vector3(0, 0.05, -3.4), 90.0)
	stepper.commands.move = Vector2(0, 1)
	await wait_ticks(110)
	check(absf(player.global_position.y - 1.0) < 0.1, "on the platform, at height %f" % player.global_position.y)
	await _close_room()


func test_crouch_passage() -> void:
	await _open_room()
	await _put_player(Vector3(1.2, 0.05, 3.25), -90.0)
	stepper.commands.move = Vector2(0, 1)
	await wait_ticks(60)
	check(player.global_position.x < 2.2, "too tall to walk through")
	stepper.commands.crouch = true
	await wait_ticks(60)
	check(absf(_speed() - player.tuning["crouch_speed"]) < 0.05, "crouches at crouch speed, got %f" % _speed())
	stepper.commands.move = Vector2.ZERO
	stepper.commands.crouch = false
	await wait_ticks(20)
	check(player.is_crouching, "cannot stand up under the low ceiling")
	stepper.commands.move = Vector2(0, 1)
	await wait_ticks(120)
	check(player.global_position.x > 4.0, "gets through, at x %f" % player.global_position.x)
	check(not player.is_crouching, "stands up again on the far side")
	await _close_room()


func test_pockets_hold_four() -> void:
	await _open_room()
	for item_name: String in ["Medicine", "Food", "Parts", "FoodTwo"]:
		var x: float = room.get_node("Items/" + item_name).position.x
		var item: Item = await _take(item_name, Vector3(x, 0.05, 4.1))
		check(item in player.pockets, "%s is pocketed" % item_name)
		check(not item.visible, "%s is hidden from others" % item_name)
	var fifth: Item = await _take("PartsTwo", Vector3(0.8, 0.05, 4.1))
	check_equal(player.pockets.size(), 4, "pocket limit")
	check(fifth.visible, "the fifth item stays on the table")
	await _put_player(Vector3(-3, 0.05, 0))
	stepper.commands.drop = true
	await wait_ticks(60)
	var dropped: Item = room.get_node("Items/FoodTwo")
	check_equal(player.pockets.size(), 3, "dropping empties a pocket")
	check(dropped.visible and dropped.global_position.y < 0.3, "the item lands on the floor")
	await _close_room()


func test_carrying_a_large_item() -> void:
	await _open_room()
	var can: Item = await _take("FuelCan", Vector3(-7, 0.05, 4.2))
	check(player.carried == can and can.visible, "the can is carried in sight")
	await _put_player(Vector3(-3, 0.05, 6))
	stepper.commands.move = Vector2(0, 1)
	stepper.commands.sprint = true
	await wait_ticks(30)
	check(not player.is_sprinting, "no sprinting with a large item")
	check(absf(_speed() - player.tuning["carry_speed"]) < 0.05, "carry speed, got %f" % _speed())
	var second: Item = await _take("CrateTwo", Vector3(5.8, 0.05, 0))
	check(player.carried == can and second != player.carried, "only one large item at a time")
	await _put_player(Vector3(-9.6, 0.05, 0), 90.0)
	stepper.commands.drop = true
	await wait_ticks(2)
	check(player.carried == can, "no dropping into a wall")
	await _put_player(Vector3(-3, 0.05, 1))
	stepper.commands.drop = true
	await wait_ticks(90)
	check(player.carried == null, "put down in the open")
	check(can.global_position.y > 0.2 and can.global_position.y < 0.5, "rests on the floor, at %f" % can.global_position.y)
	await _close_room()


func test_door() -> void:
	await _open_room()
	var door: Door = room.get_node("Level/Door")
	await _put_player(Vector3(1.8, 0.05, -2), -90.0)
	stepper.commands.move = Vector2(0, 1)
	await wait_ticks(60)
	check(player.global_position.x < 3.0, "a closed door blocks the way")
	stepper.commands.move = Vector2.ZERO
	await _look_at(Vector3(3, 1.2, -2))
	await _use()
	check(door.is_open, "the door opens")
	await wait_ticks(40)
	stepper.commands.yaw = deg_to_rad(-90.0)
	stepper.commands.move = Vector2(0, 1)
	await wait_ticks(60)
	check(player.global_position.x > 4.0, "the player walks through, at x %f" % player.global_position.x)
	stepper.commands.move = Vector2.ZERO
	door.interact(player)
	await wait_ticks(40)
	check(not door.is_open and absf(door.rotation.y) < 0.01, "the door closes")
	await _close_room()
