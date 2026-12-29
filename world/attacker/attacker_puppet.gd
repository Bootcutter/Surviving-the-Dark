class_name AttackerPuppet
extends Node3D
## How a zombie looks on a player's screen: one of the townspeople, long dead,
## that shuffles along and reaches out when it is about to strike.

const BUILDS: Array[Vector3] = [Vector3.ONE, Vector3(0.88, 0.98, 0.88), Vector3(1.38, 1.15, 1.38)]  ## For each of Attacker.KINDS

static var _made := 0

var path := MotionPath.new()
var last_seen := 0

var _kind := 0
var _body: Person
var _reach := 0.0
var _fall := 0.0
var _lean := 0.0
var _pace := 0.0
var _flash := 0.0
var _hurt_seen := 0
var _was := Vector3.ZERO
var _tilt := 0.0
var _waited := 0.0  # Time not shown in the pose yet


func _init(kind := 0) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_made += 1
	var shade := fmod(_made * 0.618, 1.0)
	_kind = clampi(kind, 0, BUILDS.size() - 1)
	_body = Person.new(_made, Color.from_hsv(0.05 + 0.55 * shade, 0.2, 0.16 + 0.14 * shade), true)
	_body.scale = BUILDS[_kind]
	_tilt = shade - 0.5
	add_child(_body)


func show_at(tick: float, delta: float) -> void:
	if path.is_empty():
		return
	var spot := path.sample(tick)
	global_transform = spot
	var bits := path.flag_at(tick)
	var state := bits & 7
	if bits >> 3 & 3 != _hurt_seen:
		_hurt_seen = bits >> 3 & 3
		_flash = 1.0
	if _flash > 0.0:
		_flash = move_toward(_flash, 0.0, 5.0 * delta)
		_body.flash(_flash)
	var step := spot.origin.distance_to(_was)
	_was = spot.origin
	if delta > 0.0 and step < 0.5:
		_pace = lerpf(_pace, step / delta, minf(delta * 8.0, 1.0))
	_reach = move_toward(_reach, 1.0 if state == Attacker.State.WINDUP else 0.0, 4.0 * delta)
	_lean = move_toward(_lean, 1.0 if state == Attacker.State.STAGGERED else 0.0, 6.0 * delta)
	_fall = move_toward(_fall, 1.0 if state == Attacker.State.DEAD else 0.0, 2.5 * delta)
	_waited += delta
	if _fall < 1.0 and _waited >= _pause(spot.origin):
		_move(_waited)
		_waited = 0.0
	rotate_object_local(Vector3.RIGHT, _fall * PI / 2.0)
	position.y += _fall * 0.16


## Seconds between poses. Posing a crowd is slow, so zombies far away or out of
## view are posed less often; they still move and turn every frame.
func _pause(spot: Vector3) -> float:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 0.0
	var away := camera.global_position.distance_to(spot)
	if away > 4.0 and not camera.is_position_in_frustum(spot + Vector3.UP):
		return 0.25
	return 0.0 if away < 8.0 else clampf(away / 600.0, 0.016, 0.1)


func _move(delta: float) -> void:
	if _pace < 0.15:
		_body.play("idle", 0.6, delta)
	elif Attacker.KINDS[_kind] == "runner" and _pace > 2.6:
		_body.play("run", clampf(_pace / 2.88, 0.8, 1.7), delta)
	else:
		_body.play("stagger", clampf(_pace / 0.82, 0.5, 2.6), delta)
	_body.aim("Spine1", "Spine2", Vector3(_tilt * 0.3, 1.0, -0.35 + 0.8 * _lean), 0.8)
	_body.aim("Neck", "Head", Vector3(_tilt, 1.0, -0.5), 0.8)
	var chase := clampf(_pace / 2.4, 0.0, 1.0) * 0.55
	var up := maxf(_reach, chase)
	_body.reach("R", Vector3(0.15, -0.95 + _reach * 0.9, -0.4 - up), Vector3(-0.1, -0.6 + _reach * 0.7, -0.6 - up), up)
	_body.reach("L", Vector3(-0.15, -0.95 + _reach * 1.05, -0.3 - up), Vector3(0.1, -0.7 + _reach * 0.8, -0.6 - up), up * 0.9)
