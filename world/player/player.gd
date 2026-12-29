class_name Player
extends CharacterBody3D
## A player's body: movement, crouching, stamina, pockets and carrying.
## It never reads the keyboard. Something else calls simulate() each tick: the
## host for every player, and each client for its own player's prediction.

signal item_changed(item: Item)
signal inventory_changed
signal noticed(text: String)

const LAYER_WORLD := 1
const LAYER_LARGE_ITEM := 4
const LAYER_SMALL_ITEM := 8
const MAX_PITCH := deg_to_rad(88.0)
## A large item put down closer than this would overlap the player.
const LARGE_DROP_MIN_DISTANCE := 0.75

var tuning: Dictionary = {}
var yaw := 0.0
var pitch := 0.0
var stamina := 0.0
var eye_height := 0.0
var is_sprinting := false
var is_crouching := false
var is_carrying := false
var carried: Item = null
var pockets: Array[Item] = []

var _height := 0.0
var _recovery_wait := 0.0
var _grounded := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _collision: CollisionShape3D = $Collision
@onready var _capsule: CapsuleShape3D = $Collision.shape


func _ready() -> void:
	tuning = JSON.parse_string(FileAccess.get_file_as_string("res://data/player.json"))
	stamina = tuning["stamina_max"]
	eye_height = tuning["stand_eye_height"]
	_set_height(tuning["stand_height"])


## Moves the body by one tick. Must run inside a physics frame.
func simulate(commands: PlayerCommands, delta: float) -> void:
	yaw = commands.yaw
	pitch = clampf(commands.pitch, -MAX_PITCH, MAX_PITCH)
	_update_crouch(commands, delta)
	_move(commands, delta)


## Uses or puts down things. Only the host calls this.
func act(commands: PlayerCommands) -> void:
	if commands.interact:
		var target := find_target()
		if target != null:
			target.interact(self)
	if commands.drop:
		drop()


func save_state() -> PlayerState:
	var state := PlayerState.new()
	state.position = global_position
	state.velocity = velocity
	state.stamina = stamina
	state.recovery_wait = _recovery_wait
	state.eye_height = eye_height
	state.sprinting = is_sprinting
	state.crouching = is_crouching
	state.grounded = _grounded
	state.carrying = is_carrying
	return state


func load_state(state: PlayerState) -> void:
	global_position = state.position
	velocity = state.velocity
	stamina = state.stamina
	_recovery_wait = state.recovery_wait
	eye_height = state.eye_height
	is_sprinting = state.sprinting
	is_crouching = state.crouching
	_grounded = state.grounded
	is_carrying = state.carrying
	_set_height(tuning["crouch_height"] if is_crouching else tuning["stand_height"])


func look_basis() -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0))


func eye_position() -> Vector3:
	return global_position + Vector3.UP * eye_height


func pockets_full() -> bool:
	return pockets.size() >= int(tuning["pocket_slots"])


## Returns true if the item was taken.
func take(item: Item) -> bool:
	if item.large:
		if carried != null:
			noticed.emit("Your hands are full")
			return false
		carried = item
		is_carrying = true
	else:
		if pockets_full():
			noticed.emit("Your pockets are full")
			return false
		pockets.append(item)
	item.pick_up(item.large)
	item_changed.emit(item)
	inventory_changed.emit()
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
		noticed.emit("No room to put that down")
		return false
	_release(item, spot)
	return true


## Leaves everything where the player stands, for when they leave the match.
func drop_everything() -> void:
	var items := pockets.duplicate()
	if carried != null:
		items.append(carried)
	for i in items.size():
		_release(items[i], global_position + Vector3.UP * (0.4 + 0.35 * i))


func find_target() -> Node:
	var from := eye_position()
	var to := from + look_basis() * Vector3.FORWARD * float(tuning["reach"])
	var mask := LAYER_WORLD | LAYER_LARGE_ITEM | LAYER_SMALL_ITEM
	var query := PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not hit["collider"].has_method("interact"):
		return null
	return hit["collider"]


func _release(item: Item, spot: Vector3) -> void:
	if item == carried:
		carried = null
		is_carrying = false
	else:
		pockets.erase(item)
	item.put_down(Transform3D(Basis(Vector3.UP, yaw), spot))
	item_changed.emit(item)
	inventory_changed.emit()


func _move(commands: PlayerCommands, delta: float) -> void:
	var wish := commands.move.limit_length(1.0)
	_update_sprint(commands.sprint, wish, delta)
	var speed: float = tuning["walk_speed"]
	if is_crouching:
		speed = tuning["crouch_speed"]
	elif is_carrying:
		speed = tuning["carry_speed"]
	elif is_sprinting:
		speed = tuning["sprint_speed"]
	var direction := Basis(Vector3.UP, yaw) * Vector3(wish.x, 0.0, -wish.y)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(direction * speed, float(tuning["acceleration"]) * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if not _grounded:
		velocity.y -= _gravity * delta
	move_and_slide()
	_grounded = is_on_floor()


func _update_sprint(wanted: bool, wish: Vector2, delta: float) -> void:
	var allowed := wanted and wish.y > 0.1 and not is_crouching and not is_carrying
	var needed := 0.0 if is_sprinting else float(tuning["stamina_needed_to_start_sprint"])
	is_sprinting = allowed and stamina > needed
	if is_sprinting:
		stamina = maxf(stamina - float(tuning["stamina_drain_per_second"]) * delta, 0.0)
		_recovery_wait = tuning["stamina_recovery_delay"]
		return
	_recovery_wait = maxf(_recovery_wait - delta, 0.0)
	if _recovery_wait <= 0.0:
		var gain := float(tuning["stamina_recovery_per_second"]) * delta
		stamina = minf(stamina + gain, tuning["stamina_max"])


func _update_crouch(commands: PlayerCommands, delta: float) -> void:
	if commands.crouch:
		is_crouching = true
	elif is_crouching and _can_stand():
		is_crouching = false
	_set_height(tuning["crouch_height"] if is_crouching else tuning["stand_height"])
	var eye: float = tuning["crouch_eye_height"] if is_crouching else tuning["stand_eye_height"]
	eye_height = move_toward(eye_height, eye, float(tuning["crouch_change_speed"]) * delta)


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


## Slides the item's box forward from the body, so nothing can be put through a
## wall. Returns the place to put it, or null if there is no room.
func _find_drop_spot(item: Item) -> Variant:
	var box := BoxShape3D.new()
	box.size = item.size * 0.95
	var turn := Basis(Vector3.UP, yaw)
	var forward := turn * Vector3.FORWARD
	var start := global_position + Vector3.UP * (eye_height * 0.6)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(turn, start)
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
