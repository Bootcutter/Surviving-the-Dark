class_name Player
extends CharacterBody3D
## First-person body: movement, crouching, stamina, pockets and carrying.

const LAYER_WORLD := 1
const LAYER_LARGE_ITEM := 4
const LAYER_SMALL_ITEM := 8
const MAX_PITCH := deg_to_rad(88.0)
## A large item put down closer than this would overlap the player.
const LARGE_DROP_MIN_DISTANCE := 0.75

@export var local_control := true

var commands := PlayerCommands.new()
var tuning: Dictionary = {}
var stamina := 0.0
var is_sprinting := false
var is_crouching := false
var carried: Item = null
var pockets: Array[Item] = []
var look_target: Node = null
var notice := ""

var _height := 0.0
var _eye_height := 0.0
var _recovery_wait := 0.0
var _notice_left := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _collision: CollisionShape3D = $Collision
@onready var _capsule: CapsuleShape3D = $Collision.shape
@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	tuning = JSON.parse_string(FileAccess.get_file_as_string("res://data/player.json"))
	stamina = tuning["stamina_max"]
	_eye_height = tuning["stand_eye_height"]
	_set_height(tuning["stand_height"])
	commands.yaw = rotation.y
	rotation = Vector3.ZERO
	_camera.current = local_control
	if local_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not local_control:
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		var turn: Vector2 = event.screen_relative * float(tuning["mouse_sensitivity"])
		commands.yaw = wrapf(commands.yaw - turn.x, -PI, PI)
		commands.pitch = clampf(commands.pitch - turn.y, -MAX_PITCH, MAX_PITCH)
	elif event is InputEventMouseButton and event.pressed and not captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	# The camera follows the smoothed body but turns at once, so looking
	# around never waits for a physics tick.
	_camera.global_transform = Transform3D(
		look_basis(),
		get_global_transform_interpolated().origin + Vector3.UP * _eye_height
	)
	if carried != null:
		var hold := Basis(Vector3.UP, commands.yaw)
		carried.global_transform = Transform3D(
			hold, _camera.global_position + hold * Vector3(0.0, -0.6, -0.85)
		)


func _physics_process(delta: float) -> void:
	if local_control:
		_read_local_input()
	_update_crouch(delta)
	_move(delta)
	look_target = _find_target()
	if commands.interact and look_target != null:
		look_target.interact(self)
	if commands.drop:
		drop()
	commands.interact = false
	commands.drop = false
	_notice_left -= delta
	if _notice_left <= 0.0:
		notice = ""


func look_basis() -> Basis:
	return Basis.from_euler(Vector3(commands.pitch, commands.yaw, 0.0))


func eye_position() -> Vector3:
	return global_position + Vector3.UP * _eye_height


func pockets_full() -> bool:
	return pockets.size() >= int(tuning["pocket_slots"])


## Returns true if the item was taken.
func take(item: Item) -> bool:
	if item.large:
		if carried != null:
			show_notice("Your hands are full")
			return false
		carried = item
		item.pick_up(true)
		return true
	if pockets_full():
		show_notice("Your pockets are full")
		return false
	pockets.append(item)
	item.pick_up(false)
	return true


## Puts down the carried item, or else the last one pocketed.
func drop() -> bool:
	var item: Item = carried
	if item == null and not pockets.is_empty():
		item = pockets.back()
	if item == null:
		return false
	var spot: Variant = _find_drop_spot(item)
	if spot == null:
		show_notice("No room to put that down")
		return false
	if item == carried:
		carried = null
	else:
		pockets.erase(item)
	item.put_down(Transform3D(Basis(Vector3.UP, commands.yaw), spot))
	return true


func show_notice(text: String) -> void:
	notice = text
	_notice_left = 1.5


func _read_local_input() -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		commands.move = Vector2.ZERO
		commands.sprint = false
		return
	commands.move = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	commands.sprint = Input.is_action_pressed("sprint")
	commands.crouch = Input.is_action_pressed("crouch")
	commands.interact = Input.is_action_just_pressed("interact")
	commands.drop = Input.is_action_just_pressed("drop")


func _move(delta: float) -> void:
	var wish := commands.move.limit_length(1.0)
	_update_sprint(wish, delta)
	var speed: float = tuning["walk_speed"]
	if is_crouching:
		speed = tuning["crouch_speed"]
	elif carried != null:
		speed = tuning["carry_speed"]
	elif is_sprinting:
		speed = tuning["sprint_speed"]
	var direction := Basis(Vector3.UP, commands.yaw) * Vector3(wish.x, 0.0, -wish.y)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(direction * speed, float(tuning["acceleration"]) * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()


func _update_sprint(wish: Vector2, delta: float) -> void:
	var allowed := commands.sprint and wish.y > 0.1 and not is_crouching and carried == null
	var needed := 0.0 if is_sprinting else float(tuning["stamina_needed_to_start_sprint"])
	is_sprinting = allowed and stamina > needed
	if is_sprinting:
		stamina = maxf(stamina - float(tuning["stamina_drain_per_second"]) * delta, 0.0)
		_recovery_wait = tuning["stamina_recovery_delay"]
		return
	_recovery_wait -= delta
	if _recovery_wait <= 0.0:
		var gain := float(tuning["stamina_recovery_per_second"]) * delta
		stamina = minf(stamina + gain, tuning["stamina_max"])


func _update_crouch(delta: float) -> void:
	if commands.crouch:
		is_crouching = true
	elif is_crouching and _can_stand():
		is_crouching = false
	_set_height(tuning["crouch_height"] if is_crouching else tuning["stand_height"])
	var eye: float = tuning["crouch_eye_height"] if is_crouching else tuning["stand_eye_height"]
	_eye_height = move_toward(_eye_height, eye, float(tuning["crouch_change_speed"]) * delta)


func _set_height(height: float) -> void:
	if is_equal_approx(height, _height):
		return
	_height = height
	_capsule.height = height
	_collision.position.y = height / 2.0


func _can_stand() -> bool:
	var stand: float = tuning["stand_height"]
	var shape := CapsuleShape3D.new()
	shape.radius = _capsule.radius - 0.02
	shape.height = stand - 0.1
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (stand / 2.0 + 0.04))
	query.collision_mask = LAYER_WORLD | LAYER_LARGE_ITEM
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _find_target() -> Node:
	var from := eye_position()
	var to := from + look_basis() * Vector3.FORWARD * float(tuning["reach"])
	var mask := LAYER_WORLD | LAYER_LARGE_ITEM | LAYER_SMALL_ITEM
	var query := PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not hit["collider"].has_method("interact"):
		return null
	return hit["collider"]


## Slides the item's box forward from the body, so nothing can be put through a
## wall. Returns the place to put it, or null if there is no room.
func _find_drop_spot(item: Item) -> Variant:
	var box := BoxShape3D.new()
	box.size = item.size * 0.95
	var forward := Basis(Vector3.UP, commands.yaw) * Vector3.FORWARD
	var start := global_position + Vector3.UP * (_eye_height * 0.6)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis(Vector3.UP, commands.yaw), start)
	query.motion = forward * float(tuning["drop_distance"])
	query.collision_mask = LAYER_WORLD | LAYER_LARGE_ITEM
	query.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return null
	var distance: float = space.cast_motion(query)[0] * float(tuning["drop_distance"])
	if item.large and distance < LARGE_DROP_MIN_DISTANCE:
		return null
	return start + forward * distance
