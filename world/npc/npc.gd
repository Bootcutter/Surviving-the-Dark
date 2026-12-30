class_name Npc
extends CharacterBody3D
## Someone who lives in the base, run by the host: walks about, opens and
## closes inner doors, and runs from zombies. What they do all day is decided by
## NpcKeeper. They never leave the base on their own.

const THINK_EVERY := 15
const WALKABLE := 1  ## Not the links through boards and sturdy doors
const DOOR_REACH := 1.1

enum Pose { STAND, CROUCH, WORK, DEAD }

static var _data: Dictionary = {}

var number := 0  ## What clients know them by
var who := 0  ## Their place in the list of people
var health := 0.0
var yaw := 0.0
var pose := Pose.STAND
var hurt_count := 0  ## Lets clients flash each hit
var is_helper := false  ## Hidden: does a job now and then. Never sent to clients
var worked_on_day := 0
var errand: Dictionary = {}  ## The job they are doing; see NpcKeeper
var rest_left := 0.0
var holding: Item = null
var doors: Array[Door] = []:
	set(value):
		doors = value
		for door in doors:
			if not door.sturdy:
				add_collision_exception_with(door)  # An open one is easy to get caught on
var mode: Player.Mode:  ## So that zombies can treat them like players
	get:
		return Player.Mode.DEAD if health <= 0.0 else Player.Mode.UP

var _fear := 0.0  # Seconds until they calm down
var _opened: Door = null
var _path := PackedVector3Array()
var _path_at := 0
var _slow := 0.0  # Seconds without getting anywhere
var _apart := Vector3.ZERO
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


static func data() -> Dictionary:
	if _data.is_empty():
		_data = MatchRules.load_data("npcs")
	return _data


static func create(new_number: int, person: int) -> Npc:
	var npc := Npc.new()
	npc.number = new_number
	npc.who = person
	npc.health = data()["health"]
	npc.collision_layer = 0
	npc.collision_mask = Player.LAYER_WORLD  # Their way never leads through boards or shelves
	var shape := CapsuleShape3D.new()
	shape.radius = 0.18  # Slim, so that they do not catch on corners
	shape.height = 1.65
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.83
	npc.add_child(collision)
	return npc


func title() -> String:
	return data()["people"][who]["name"]


func is_afraid() -> bool:
	return _fear > 0.0


func has_arrived() -> bool:
	return _path_at >= _path.size()


func eye_position() -> Vector3:
	return global_position + Vector3.UP * (0.95 if pose == Pose.CROUCH else 1.55)


func hurt(damage: float, _push: Vector3, _stagger: float, _by: Node3D) -> void:
	if health <= 0.0:
		return
	health = maxf(health - damage, 0.0)
	hurt_count = (hurt_count + 1) % 4
	_fear = data()["calm_after_seconds"]
	if health <= 0.0:
		pose = Pose.DEAD
		_path.clear()


func go_to(place: Vector3) -> void:
	_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, place, true, WALKABLE)
	_path_at = 1
	_slow = 0.0


func turn_to(place: Vector3, delta: float) -> void:
	var gap := place - global_position
	if Vector2(gap.x, gap.z).length() > 0.05:
		yaw = rotate_toward(yaw, atan2(-gap.x, -gap.z), float(data()["turn_speed"]) * delta)


## Walks on, or runs if there is a zombie to run from. havens are places in the
## base they may run to.
func tick(now: int, delta: float, attackers: Array, others: Array, havens: Array) -> void:
	if pose == Pose.DEAD:
		return
	if (now + number * 4) % THINK_EVERY == 0:
		_look_around(attackers, others, havens)
	_fear = maxf(_fear - delta, 0.0)
	var wish := _steer(delta) * float(data()["flee_speed" if is_afraid() else "walk_speed"])
	if not wish.is_zero_approx():
		pose = Pose.STAND
		_slow = _slow + delta if get_real_velocity().length() < 0.2 else 0.0
		if _slow > 0.6 and _path_at < _path.size() - 1:
			_path_at += 1  # Caught on a corner, so aim past it
			_slow = 0.0
		elif _slow > 2.0:
			_path_at = _path.size()  # Something is in the way, so think again
	wish += _apart
	velocity.x = wish.x
	velocity.z = wish.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	_close_behind(others)


func _look_around(attackers: Array, others: Array, havens: Array) -> void:
	_apart = Vector3.ZERO
	for other: Npc in others:
		var gap := global_position - other.global_position
		gap.y = 0.0
		if other != self and other.pose != Pose.DEAD and gap.length() < 0.6:
			_apart += (gap.normalized() if gap.length() > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, number)) * 0.5
	_apart = _apart.limit_length(0.6)
	var threats: Array[Vector3] = []
	for attacker: Attacker in attackers:
		if attacker.is_dead() or attacker.global_position.distance_to(global_position) > float(data()["fear_metres"]):
			continue
		if Combat.is_clear(get_world_3d(), eye_position(), attacker.global_position + Vector3.UP * 1.5):
			threats.append(attacker.global_position)
	if threats.is_empty():
		return
	var was_afraid := is_afraid()
	_fear = data()["calm_after_seconds"]
	if was_afraid and not has_arrived():
		return
	var best := global_position
	var best_score := -INF
	for haven: Vector3 in havens:
		var score := -0.3 * haven.distance_to(global_position)
		for threat in threats:
			score += minf(haven.distance_to(threat), 20.0) / threats.size()
			if (haven - global_position).normalized().dot((threat - global_position).normalized()) > 0.6:
				score -= 12.0  # Not past the zombie
		if score > best_score:
			best_score = score
			best = haven
	go_to(best)


func _steer(delta: float) -> Vector3:
	while _path_at < _path.size():
		var gap := _path[_path_at] - global_position
		gap.y = 0.0
		if gap.length() < 0.2:
			_path_at += 1
			continue
		turn_to(_path[_path_at], delta)
		return Vector3.ZERO if _waits_for_door() else gap.normalized()
	return Vector3.ZERO


## Opens a door in the way, and waits until it has swung.
func _waits_for_door() -> bool:
	for door in doors:
		if door.sturdy or door.middle().distance_to(global_position) > DOOR_REACH or not door.is_between(global_position, _path[_path_at]):
			continue
		if not door.is_open:
			door.open_from(global_position)
			_opened = door
		return door.is_swinging()
	return false


## Closes the door they opened, unless someone else is still in it.
func _close_behind(others: Array) -> void:
	if _opened == null or _opened.middle().distance_to(global_position) < 1.3:
		return
	for other: Node3D in others:
		if other != self and other.mode == Player.Mode.UP and other.global_position.distance_to(_opened.middle()) < 1.3:
			return
	if _opened.is_open:
		_opened.swing_to(0.0)
	_opened = null
