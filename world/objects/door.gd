@tool
class_name Door
extends AnimatableBody3D
## A hinged door. The node sits on the hinge and the panel runs along +Z.
## It swings away from whoever opens it. Attackers cannot open or break one.

signal swung

@export var size := Vector3(0.06, 2.05, 0.96)
@export var color := Color(0.45, 0.32, 0.22)
@export var open_degrees := 95.0
@export var swing_seconds := 0.45
## The room behind it, if that can be locked. All doors to a room are locked together.
@export var room := ""
@export var room_area := Rect2()
## An outer door. Attackers take no route through it while it is closed.
@export var sturdy := false

var net_id := 0
var target := 0.0  ## Angle the door is moving to; 0 is closed
var is_locked := false:
	set(value):
		is_locked = value
		if _lock != null:
			_lock.visible = value
var lock_health := 0.0  ## Only the host knows how much is left
var is_open: bool:
	get:
		return target != 0.0

var _closed_yaw := 0.0
var _angle := 0.0
var _lock: Node3D


func _ready() -> void:
	_closed_yaw = rotation.y
	BoxParts.build(self, size, color, Vector3(0.0, size.y / 2.0, size.z / 2.0 + 0.02), "steel_door" if sturdy else "panel_door", 0, true)
	if not room.is_empty():
		_lock = Node3D.new()
		_lock.visible = is_locked
		_lock.position = Vector3(0.0, 1.15, size.z - 0.25)
		add_child(_lock)
		for side: float in [-1.0, 1.0]:
			for part: Array in [[Vector3(0.07, 0.15, 0.15), 0.0, Color(1.0, 0.72, 0.3)], [Vector3(0.03, 0.1, 0.1), 0.12, Color(0.8, 0.82, 0.85)]]:
				var body := MeshInstance3D.new()
				body.mesh = Look.mesh("metal", part[0], part[2])
				body.position = Vector3(side * (size.x / 2.0 + 0.04), part[1], 0.0)
				_lock.add_child(body)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _angle == target:
		return
	_angle = move_toward(_angle, target, deg_to_rad(open_degrees) / swing_seconds * delta)
	rotation.y = _closed_yaw + _angle


func prompt(player: Player) -> String:
	if is_locked:
		return "[Hold E] Cut the lock" if player.find_tool("cutters") != null else "(Locked. Strike the door to break it. It will be heard)"
	return "Close door" if is_open else "Open door"


func interact(player: Player) -> void:
	if is_locked:
		return
	if is_open:
		swing_to(0.0)
	else:
		open_from(player.global_position)


## Only the host calls this. Returns true if the lock gave way.
func hurt_lock(damage: float) -> bool:
	lock_health -= damage
	if lock_health > 0.0:
		return false
	unlock()
	return true


func unlock() -> void:
	is_locked = false
	swung.emit()


## Swings it away from someone standing here.
func open_from(place: Vector3) -> void:
	var normal := Basis(Vector3.UP, _closed_yaw) * Vector3.RIGHT
	var side := signf(normal.dot(place - global_position))
	swing_to((-side if side != 0.0 else 1.0) * deg_to_rad(open_degrees))


## The middle of the doorway, on the ground.
func middle() -> Vector3:
	return global_position + Basis(Vector3.UP, _closed_yaw) * Vector3(0.0, 0.0, size.z / 2.0)


func is_swinging() -> bool:
	return _angle != target


## True if walking straight from one place to the other passes the doorway.
func is_between(from: Vector3, to: Vector3) -> bool:
	var turn := Basis(Vector3.UP, _closed_yaw).inverse()
	var a := turn * (from - global_position)
	var b := turn * (to - global_position)
	if a.x * b.x > 0.0:
		return false
	var z := lerpf(a.z, b.z, a.x / (a.x - b.x)) if a.x != b.x else a.z
	return z > -0.3 and z < size.z + 0.3


func swing_to(angle: float, at_once := false) -> void:
	target = angle
	if at_once:
		_angle = angle
		rotation.y = _closed_yaw + _angle
	swung.emit()
