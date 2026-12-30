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
## An outer door. Attackers take no route through it while it is closed.
@export var sturdy := false

var net_id := 0
var target := 0.0  ## Angle the door is moving to; 0 is closed
var is_open: bool:
	get:
		return target != 0.0

var _closed_yaw := 0.0
var _angle := 0.0


func _ready() -> void:
	_closed_yaw = rotation.y
	BoxParts.build(self, size, color, Vector3(0.0, size.y / 2.0, size.z / 2.0 + 0.02), "steel_door" if sturdy else "panel_door", 0, true)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _angle == target:
		return
	_angle = move_toward(_angle, target, deg_to_rad(open_degrees) / swing_seconds * delta)
	rotation.y = _closed_yaw + _angle


func prompt(_player: Player) -> String:
	return "Close door" if is_open else "Open door"


func interact(player: Player) -> void:
	if is_open:
		swing_to(0.0)
	else:
		open_from(player.global_position)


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
