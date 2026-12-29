@tool
class_name Door
extends AnimatableBody3D
## A hinged door. The node sits on the hinge and the panel runs along +Z.
## It swings away from whoever opens it.

@export var size := Vector3(0.06, 2.05, 0.96)
@export var color := Color(0.45, 0.32, 0.22)
@export var open_degrees := 95.0
@export var swing_seconds := 0.45

var is_open := false

var _closed_yaw := 0.0
var _angle := 0.0
var _target := 0.0


func _ready() -> void:
	_closed_yaw = rotation.y
	BoxParts.build(self, size, color, Vector3(0.0, size.y / 2.0, size.z / 2.0 + 0.02))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _angle == _target:
		return
	_angle = move_toward(_angle, _target, deg_to_rad(open_degrees) / swing_seconds * delta)
	rotation.y = _closed_yaw + _angle


func prompt(_player: Player) -> String:
	return "Close door" if is_open else "Open door"


func interact(player: Player) -> void:
	is_open = not is_open
	if not is_open:
		_target = 0.0
		return
	var normal := Basis(Vector3.UP, _closed_yaw) * Vector3.RIGHT
	var side := signf(normal.dot(player.global_position - global_position))
	_target = -side * deg_to_rad(open_degrees)
