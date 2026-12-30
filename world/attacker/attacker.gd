class_name Attacker
extends CharacterBody3D
## One attacker, run by the host: wanders, notices players, walks to them and
## swings. Tears down boards on its way. Walkers are slow alone but dangerous in
## groups; runners are fast and frail, brutes slow and hard to stop.

enum State { WANDER, CHASE, WINDUP, RECOVER, STAGGERED, DEAD }

const LAYER := 32
const KINDS: Array[String] = ["walker", "runner", "brute"]  ## In the order clients know them
const THINK_EVERY := 15  ## Ticks between decisions; spread over the group
const DEAD_TICKS := 90
const HISTORY := 40

static var _specs: Dictionary = {}

var id := 0
var kind := 0  ## Index in KINDS
var state := State.WANDER
var health := 0.0
var yaw := 0.0
var hurt_count := 0  ## Lets clients flash each hit
var spec: Dictionary = {}
var is_raider := false  ## Came for the base tonight; the others wait in the town
var boards: Array[Boards] = []  ## Everything in the map it may have to break

var _target: CharacterBody3D = null  # A player, or someone who lives in the base
var _prey: Boards = null  # What it is tearing down
var _drawn := false  # Walking somewhere on purpose, not just about
var _raiding := false
var _unseen := 0.0
var _left := 0.0  # Seconds left in a timed state
var _dead_ticks := 0
var _push := Vector3.ZERO
var _path := PackedVector3Array()
var _path_at := 0
var _goal := Vector3.ZERO
var _apart := Vector3.ZERO
var _ticks: Array[int] = []
var _places: Array[Vector3] = []
var _random := RandomNumberGenerator.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


static func create(new_id: int, kind_name := "walker") -> Attacker:
	if _specs.is_empty():
		_specs = JSON.parse_string(FileAccess.get_file_as_string("res://data/attackers.json"))
	var attacker := Attacker.new()
	attacker.id = new_id
	attacker.kind = KINDS.find(kind_name)
	attacker.spec = _specs[kind_name]
	attacker.health = attacker.spec["health"]
	attacker.collision_layer = LAYER
	attacker.collision_mask = 1 | Boards.LAYER_SOLID
	attacker._random.seed = new_id * 7919 + 1
	attacker.yaw = attacker._random.randf_range(-PI, PI)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.7
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.85
	attacker.add_child(collision)
	return attacker


func is_dead() -> bool:
	return state == State.DEAD


func is_gone() -> bool:
	return _dead_ticks > DEAD_TICKS


## Where this attacker was at an earlier host tick.
func place_at(tick: int) -> Vector3:
	for i in range(_ticks.size() - 1, -1, -1):
		if _ticks[i] <= tick:
			return _places[i]
	return _places[0] if not _places.is_empty() else global_position


func tick(now: int, delta: float, players: Array, others: Array) -> void:
	if state == State.DEAD:
		_dead_ticks += 1
		return
	if (now + id) % THINK_EVERY == 0:
		_think(players, others)
	var wish := Vector3.ZERO
	match state:
		State.WANDER:
			wish = _steer(delta) * float(spec["chase_speed" if _raiding else "wander_speed"])
			_tear_down(delta)
		State.CHASE:
			wish = _steer(delta) * float(spec["chase_speed"])
			if _can_reach_target(0.0):
				_turn_to(_target.global_position, delta)
				_prey = null
				_enter(State.WINDUP, spec["windup"])
			else:
				_tear_down(delta)
		State.WINDUP:
			_left -= delta
			if _left <= 0.0:
				if _prey != null:
					_prey.hurt(spec["board_damage"])
					_prey = null
				elif _can_reach_target(0.35) and Combat.in_front(global_position, yaw, _target.global_position, 60.0):
					_target.hurt(spec["damage"], Vector3.ZERO, 0.0, self)
				_enter(State.RECOVER, spec["recover"])
		State.RECOVER, State.STAGGERED:
			_left -= delta
			if _left <= 0.0:
				_enter(State.CHASE if _target != null else State.WANDER, 0.0)
	wish += _apart
	velocity.x = wish.x + _push.x
	velocity.z = wish.z + _push.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	_push = _push.move_toward(Vector3.ZERO, 14.0 * delta)
	move_and_slide()
	_ticks.append(now)
	_places.append(global_position)
	if _ticks.size() > HISTORY:
		_ticks.pop_front()
		_places.pop_front()


func hurt(damage: float, push: Vector3, stagger: float, by: Node3D) -> void:
	if state == State.DEAD:
		return
	health -= damage
	hurt_count = (hurt_count + 1) % 4
	_push = push * float(spec["push_factor"])
	stagger -= float(spec["poise"])
	if by is Player:
		_target = by
		_unseen = 0.0
	if health <= 0.0:
		_enter(State.DEAD, 0.0)
		collision_layer = 0
	elif stagger > 0.0:
		_enter(State.STAGGERED, stagger)


## A noise makes idle attackers come and look.
func hear(place: Vector3, reach := 0.0) -> void:
	if state == State.WANDER and global_position.distance_to(place) < maxf(reach, spec["hearing"]):
		_go_to(place)
		_drawn = true
		_raiding = false


func is_idle() -> bool:
	return state == State.WANDER and not (_drawn and _path_at < _path.size())


## Sends it somewhere at full speed. It still goes for players on the way.
func raid(place: Vector3) -> void:
	_go_to(place)
	_drawn = true
	_raiding = true


## Swings at boards that are close and on its way.
func _tear_down(delta: float) -> void:
	if state == State.WANDER and not _drawn:
		return
	var last := mini(_path_at + 2, _path.size())
	for each in boards:
		if each.is_broken or each.distance_to(global_position) > float(spec["board_reach"]):
			continue
		for i in range(_path_at, last):
			if each.is_between(global_position, _path[i]):
				_turn_to(each.global_position, delta)
				_prey = each
				_enter(State.WINDUP, spec["windup"])
				return


func _enter(new_state: State, seconds: float) -> void:
	state = new_state
	_left = seconds


func _think(players: Array, others: Array) -> void:
	_apart = Vector3.ZERO
	for other: Attacker in others:
		if other == self or other.is_dead():
			continue
		var gap := global_position - other.global_position
		gap.y = 0.0
		var distance := gap.length()
		if distance < 0.75:
			_apart += (gap / distance if distance > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, id)) * (0.75 - distance) * 2.0
	_apart = _apart.limit_length(1.2)

	var best: CharacterBody3D = null
	var best_distance: float = spec["sight"]
	for player: CharacterBody3D in players:
		if player.mode != Player.Mode.UP:
			continue
		var distance := global_position.distance_to(player.global_position)
		if player == _target:
			distance *= 0.7  # Do not switch between two players all the time
		if distance < best_distance and _notices(player):
			best = player
			best_distance = distance
	if _target != null and not is_instance_valid(_target):
		_target = null
	if best != null:
		_target = best
		_unseen = 0.0
	elif _target != null:
		_unseen += THINK_EVERY / 60.0
		if _target.mode != Player.Mode.UP or _unseen > float(spec["forget_seconds"]):
			_target = null
	if state == State.WANDER and _target != null:
		_enter(State.CHASE, 0.0)
		_raiding = false
	elif state == State.CHASE and _target == null:
		_enter(State.WANDER, 0.0)
	if state == State.CHASE:
		_go_to(_target.global_position)
	elif state == State.WANDER and _path_at >= _path.size() and _random.randf() < 0.15:
		_drawn = false
		_raiding = false
		_go_to(global_position + Vector3(_random.randf_range(-5, 5), 0.0, _random.randf_range(-5, 5)))


func _notices(player: CharacterBody3D) -> bool:
	var distance := global_position.distance_to(player.global_position)
	if distance > float(spec["notice_without_sight"]) and state == State.WANDER:
		if not Combat.in_front(global_position, yaw, player.global_position, 100.0):
			return false
	return Combat.is_clear(get_world_3d(), global_position + Vector3.UP * 1.5, player.eye_position())


func _can_reach_target(extra: float) -> bool:
	if not is_instance_valid(_target) or _target.mode != Player.Mode.UP:
		return false
	var gap := _target.global_position - global_position
	if Vector2(gap.x, gap.z).length() > float(spec["reach"]) + extra or absf(gap.y) > 1.2:
		return false
	return Combat.is_clear(get_world_3d(), global_position + Vector3.UP * 1.2, _target.global_position + Vector3.UP * 0.9)


func _go_to(place: Vector3) -> void:
	_goal = place
	_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, place, true, 3)
	_path_at = 1


func _steer(delta: float) -> Vector3:
	while _path_at < _path.size():
		var gap := _path[_path_at] - global_position
		gap.y = 0.0
		if gap.length() < 0.25:
			_path_at += 1
			continue
		_turn_to(_path[_path_at], delta)
		return gap.normalized()
	return Vector3.ZERO


func _turn_to(place: Vector3, delta: float) -> void:
	var gap := place - global_position
	if Vector2(gap.x, gap.z).length() > 0.05:
		yaw = rotate_toward(yaw, atan2(-gap.x, -gap.z), float(spec["turn_speed"]) * delta)
