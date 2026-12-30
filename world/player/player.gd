class_name Player
extends CharacterBody3D
## A player's body: movement, crouching, stamina, pockets and carrying.
## It never reads the keyboard. Something else calls simulate() each tick: the
## host for every player, and each client for its own player's prediction.

signal item_changed(item: Item)
signal inventory_changed
signal noticed(text: String)

enum Mode { UP, DOWN, DEAD }
enum Strike { NONE, LIGHT, HEAVY, SHOVE, SHOOT, PISTOL }
enum Gun { NONE, RIFLE, PISTOL }

const STRIKE_NAMES := {Strike.LIGHT: "light", Strike.HEAVY: "heavy", Strike.SHOVE: "shove", Strike.SHOOT: "shoot", Strike.PISTOL: "pistol"}
const WEAR_SLOTS: Array[String] = ["body", "head", "shoulder"]
const LYING_EYE_HEIGHT := 0.4
const LAYER_WORLD := 1
const LAYER_BODY := 2
const LAYER_LARGE_ITEM := 4
const LAYER_SMALL_ITEM := 8
const MAX_PITCH := deg_to_rad(88.0)
## A large item put down closer than this would overlap the player.
const LARGE_DROP_MIN_DISTANCE := 0.75

var tuning: Dictionary = {}
var traits: Dictionary = {}  ## What sets this character apart
var combat: Dictionary = {}
var mode := Mode.UP
var health := 0.0
var strike := Strike.NONE
var strike_ticks := 0
var landed := Strike.NONE  ## Set for the one tick in which a strike connects
var yaw := 0.0
var pitch := 0.0
var stamina := 0.0
var eye_height := 0.0
var is_sprinting := false
var is_crouching := false
var is_carrying := false
var carried: Item = null
var pockets: Array[Item] = []
var worn: Dictionary[String, Item] = {}  ## By slot
var has_rifle := false
var has_pistol := false  ## In a pocket, where nobody sees it
var gun := Gun.NONE  ## The gun in their hands
var is_armed: bool:
	get:
		return gun != Gun.NONE

var _usual: Dictionary = {}  # The tuning without any traits
var _height := 0.0
var _recovery_wait := 0.0
var _grounded := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _collision: CollisionShape3D = $Collision
@onready var _capsule: CapsuleShape3D = $Collision.shape


func _ready() -> void:
	tuning = JSON.parse_string(FileAccess.get_file_as_string("res://data/player.json"))
	_usual = tuning.duplicate()
	combat = JSON.parse_string(FileAccess.get_file_as_string("res://data/combat.json"))
	health = combat["player"]["health"]
	stamina = tuning["stamina_max"]
	eye_height = tuning["stand_eye_height"]
	_set_height(tuning["stand_height"])


## A trait named after a number in player.json multiplies it. The others are
## looked up by whoever needs them.
func set_traits(new_traits: Dictionary) -> void:
	traits = new_traits
	tuning = _usual.duplicate()
	for key: String in traits:
		if tuning.has(key):
			tuning[key] = float(tuning[key]) * float(traits[key])
	tuning["pocket_slots"] = int(tuning["pocket_slots"]) + int(traits.get("extra_pockets", 0))


func factor(trait_name: String) -> float:
	return traits.get(trait_name, 1.0)


## Moves the body by one tick. Must run inside a physics frame.
func simulate(commands: PlayerCommands, delta: float) -> void:
	yaw = commands.yaw
	pitch = clampf(commands.pitch, -MAX_PITCH, MAX_PITCH)
	_update_crouch(commands, delta)
	if strike == Strike.NONE:
		var may := not is_carrying and mode == Mode.UP and not traits.has("no_guns")
		gun = Gun.NONE
		if may and (commands.gun == Gun.RIFLE and has_rifle or commands.gun == Gun.PISTOL and has_pistol):
			gun = commands.gun as Gun
	_update_strike(commands)
	_move(commands, delta)


## Uses or puts down things. Only the host calls this.
func act(commands: PlayerCommands) -> void:
	if mode != Mode.UP:
		return
	if commands.interact:
		var target := find_target()
		if target != null:
			target.interact(self)
	if commands.drop:
		drop()


## Only the host calls this, when something hits the player.
func hurt(damage: float, _push: Vector3, _stagger: float, _by: Node3D) -> void:
	if mode != Mode.UP:
		return
	damage *= factor("damage_taken")
	if worn.has("head"):
		damage *= worn["head"].damage_factor
	health = maxf(health - damage, 0.0)
	if health > 0.0:
		return
	mode = Mode.DOWN
	strike = Strike.NONE
	if carried != null:
		_release(carried, global_position + Vector3.UP * 0.5)


func strike_spec(kind: Strike) -> Dictionary:
	return combat["strikes"][STRIKE_NAMES[kind]]


## How far through the current strike the player is, from 0 to 1.
func strike_progress() -> float:
	if strike == Strike.NONE:
		return 0.0
	return strike_ticks / (float(strike_spec(strike)["total"]) * 60.0)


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
	state.has_rifle = has_rifle
	state.has_pistol = has_pistol
	state.gun = gun
	state.mode = mode
	state.strike = strike
	state.strike_ticks = strike_ticks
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
	has_rifle = state.has_rifle
	has_pistol = state.has_pistol
	gun = state.gun as Gun
	mode = state.mode as Mode
	strike = state.strike as Strike
	strike_ticks = state.strike_ticks
	_set_height(tuning["crouch_height"] if is_crouching else tuning["stand_height"])


func look_basis() -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0))


func eye_position() -> Vector3:
	return global_position + Vector3.UP * eye_height


func pockets_full() -> bool:
	return pockets.size() >= int(tuning["pocket_slots"])


## Returns true if the item was taken.
func take(item: Item) -> bool:
	if not item.wear.is_empty() and not worn.has(item.wear):
		_wear(item)
		inventory_changed.emit()
		return true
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
		has_pistol = pistol() != null
	item.pick_up(Item.Place.HELD if item.large else Item.Place.HIDDEN)
	item_changed.emit(item)
	inventory_changed.emit()
	return true


func pistol() -> Item:
	for item in pockets:
		if item.gun == "pistol":
			return item
	return null


## The gun in their hands, or null.
func gun_in_hand() -> Item:
	return worn.get("shoulder") if gun == Gun.RIFLE else pistol() if gun == Gun.PISTOL else null


func _wear(item: Item) -> void:
	worn[item.wear] = item
	has_rifle = worn.has("shoulder")
	item.pick_up(Item.Place.WORN)
	item_changed.emit(item)


func _hold(item: Item) -> void:
	carried = item
	is_carrying = true
	item.pick_up(Item.Place.HELD)
	item_changed.emit(item)


## Puts on what is in the player's hands, and takes off what was there before.
func put_on() -> void:
	var item := carried
	if item == null or item.wear.is_empty():
		return
	var before: Item = worn.get(item.wear)
	_let_go(item)
	_wear(item)
	if before != null:
		_hold(before)
	inventory_changed.emit()


## Takes off something worn, to give it away or put it on a shelf.
func take_off(item: Item) -> void:
	if carried != null:
		noticed.emit("Your hands are full")
		return
	_let_go(item)
	_hold(item)
	inventory_changed.emit()


func gear() -> Array[Item]:
	var result: Array[Item] = []
	for slot in WEAR_SLOTS:
		if worn.has(slot):
			result.append(worn[slot])
	return result


func warmth_factor() -> float:
	return worn["body"].warmth_factor if worn.has("body") else 1.0


## Everything the player has with them except what they wear, what is in their
## hands first.
func belongings() -> Array[Item]:
	var result: Array[Item] = []
	if carried != null:
		result.append(carried)
	result.append_array(pockets)
	return result


## Only the host calls this: puts something exactly there, such as on a shelf.
func put_away(item: Item, place: Transform3D) -> void:
	_let_go(item)
	item.rest(place)
	item_changed.emit(item)
	inventory_changed.emit()


## Puts down the given item, or the carried one, or else the last one pocketed.
func drop(item: Item = null) -> bool:
	if item == null:
		item = carried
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


## Something of one of these kinds that the player has with them.
func find_supply(kinds: Array) -> Item:
	if carried != null and carried.gives in kinds:
		return carried
	for item in pockets:
		if item.gives in kinds:
			return item
	return null


## Only the host calls this. The item is gone for good.
func use_up(item: Item) -> void:
	var was_shown := item.place != Item.Place.HIDDEN
	_let_go(item)
	item.pick_up(Item.Place.HIDDEN)
	if was_shown:
		item_changed.emit(item)
	inventory_changed.emit()


## Leaves everything where the player stands, for when they leave the match.
func drop_everything() -> void:
	var items := belongings()
	items.append_array(gear())
	for i in items.size():
		_release(items[i], global_position + Vector3.UP * (0.4 + 0.35 * i))


## True if someone lying at this place is close enough, and looked at.
func can_help(place: Vector3) -> bool:
	return (
		global_position.distance_to(place) < float(combat["player"]["revive_reach"])
		and Combat.in_front(global_position, yaw, place, 60.0)
	)


func find_target() -> Node:
	var from := eye_position()
	var to := from + look_basis() * Vector3.FORWARD * float(tuning["reach"])
	var mask := LAYER_WORLD | LAYER_LARGE_ITEM | LAYER_SMALL_ITEM | Boards.LAYER_TOUCH
	var query := PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not hit["collider"].has_method("interact"):
		return null
	return hit["collider"]


func find_tool(use: String) -> Item:
	for item in belongings():
		if item.tool == use:
			return item
	return null


func _let_go(item: Item) -> void:
	if item == carried:
		carried = null
		is_carrying = false
	elif worn.get(item.wear) == item:
		worn.erase(item.wear)
		has_rifle = worn.has("shoulder")
	else:
		pockets.erase(item)
		has_pistol = pistol() != null


func _release(item: Item, spot: Vector3) -> void:
	_let_go(item)
	item.put_down(Transform3D(Basis(Vector3.UP, yaw), spot))
	item_changed.emit(item)
	inventory_changed.emit()


func _move(commands: PlayerCommands, delta: float) -> void:
	var wish := commands.move.limit_length(1.0) if mode == Mode.UP else Vector2.ZERO
	_update_sprint(commands.sprint, wish, delta)
	var speed: float = tuning["walk_speed"]
	if is_crouching:
		speed = tuning["crouch_speed"]
	elif is_carrying:
		speed = tuning["carry_speed"]
	elif is_sprinting:
		speed = tuning["sprint_speed"]
	if strike != Strike.NONE:
		speed *= float(combat["player"]["strike_move_factor"])
	var direction := Basis(Vector3.UP, yaw) * Vector3(wish.x, 0.0, -wish.y)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(direction * speed, float(tuning["acceleration"]) * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if not _grounded:
		velocity.y -= _gravity * delta
	move_and_slide()
	_grounded = is_on_floor()


## Runs the timing of a strike. What it hits is worked out by the host.
func _update_strike(commands: PlayerCommands) -> void:
	landed = Strike.NONE
	if mode != Mode.UP or is_carrying:
		strike = Strike.NONE
		return
	if strike != Strike.NONE:
		strike_ticks += 1
		var spec := strike_spec(strike)
		if strike_ticks == roundi(float(spec["windup"]) * 60.0):
			landed = strike
		if strike_ticks >= roundi(float(spec["total"]) * 60.0):
			strike = Strike.NONE
		return
	var wanted := Strike.NONE
	if commands.shove:
		wanted = Strike.SHOVE
	elif is_armed:
		wanted = (Strike.PISTOL if gun == Gun.PISTOL else Strike.SHOOT) if commands.light else Strike.NONE
	elif commands.heavy:
		wanted = Strike.HEAVY
	elif commands.light:
		wanted = Strike.LIGHT
	if wanted == Strike.NONE:
		return
	var cost: float = strike_spec(wanted)["stamina"]
	if stamina < cost:
		return
	stamina -= cost
	_recovery_wait = tuning["stamina_recovery_delay"]
	strike = wanted
	strike_ticks = 0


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
	if commands.crouch or mode != Mode.UP:
		is_crouching = true
	elif is_crouching and _can_stand():
		is_crouching = false
	_set_height(tuning["crouch_height"] if is_crouching else tuning["stand_height"])
	var eye: float = tuning["crouch_eye_height"] if is_crouching else tuning["stand_eye_height"]
	if mode != Mode.UP:
		eye = LYING_EYE_HEIGHT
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
	query.collision_mask = LAYER_WORLD | LAYER_LARGE_ITEM | Boards.LAYER_SOLID
	query.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return null
	var distance: float = space.cast_motion(query)[0] * float(tuning["drop_distance"])
	if item.large and distance < LARGE_DROP_MIN_DISTANCE:
		return null
	return start + forward * distance
