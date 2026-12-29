class_name AttackerPuppet
extends Node3D
## How an attacker looks on a player's screen. A placeholder: a
## stooped body with arms that are too long and a single pale seam for a face.

var path := MotionPath.new()
var last_seen := 0

var _torso: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _skin := StandardMaterial3D.new()
var _reach := 0.0
var _fall := 0.0
var _stride := 0.0
var _flash := 0.0
var _hurt_seen := 0
var _was := Vector3.ZERO


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_skin = Look.material("cloth", Color(0.36, 0.4, 0.45), true).duplicate()
	_skin.emission_enabled = true
	_skin.emission = Color.BLACK
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.75, 0.9, 0.85)
	glow.emission_enabled = true
	glow.emission = Color(0.55, 0.8, 0.72)
	var claw := Look.material("cloth", Color(0.2, 0.22, 0.26), true)
	_torso = _part(self, Vector3(0, 0.85, 0), Vector3(0.46, 0.7, 0.28), Vector3(0, 0.35, 0), _skin)
	_torso.rotation.x = -0.35
	var head := _part(_torso, Vector3(0, 0.72, -0.06), Vector3(0.24, 0.3, 0.24), Vector3(0, 0.12, 0), _skin)
	_part(head, Vector3(0, 0.12, -0.125), Vector3(0.03, 0.24, 0.01), Vector3.ZERO, glow)
	for side: float in [-1.0, 1.0]:
		_arms.append(_part(_torso, Vector3(0.3 * side, 0.64, 0), Vector3(0.11, 0.95, 0.12), Vector3(0, -0.45, 0), _skin))
		_part(_arms[-1], Vector3(0, -0.92, 0), Vector3(0.05, 0.26, 0.14), Vector3(0, -0.08, 0), claw)
		_legs.append(_part(self, Vector3(0.13 * side, 0.85, 0), Vector3(0.15, 0.85, 0.16), Vector3(0, -0.42, 0), _skin))


func show_at(tick: float, delta: float) -> void:
	if path.is_empty():
		return
	var spot := path.sample(tick)
	global_transform = spot
	var bits := path.flag_at(tick)
	var state := bits & 7
	if bits >> 3 != _hurt_seen:
		_hurt_seen = bits >> 3
		_flash = 1.0
	_flash = move_toward(_flash, 0.0, 5.0 * delta)
	_skin.emission = Color(0.9, 0.35, 0.25) * _flash
	var step := spot.origin.distance_to(_was)
	_was = spot.origin
	if step < 0.5:
		_stride += step * 3.6
	_reach = move_toward(_reach, 1.0 if state == Attacker.State.WINDUP else 0.0, 4.0 * delta)
	_fall = move_toward(_fall, 1.0 if state == Attacker.State.DEAD else 0.0, 2.5 * delta)
	for i in 2:
		var swing := sin(_stride + PI * i) * 0.45
		_legs[i].rotation.x = swing
		_arms[i].rotation.x = 0.35 - swing * 0.5 + _reach * 2.1
	_torso.rotation.x = -0.35 - (0.5 if state == Attacker.State.STAGGERED else 0.0) * -1.0
	rotate_object_local(Vector3.RIGHT, _fall * PI / 2.0)


static func _part(parent: Node3D, joint: Vector3, size: Vector3, offset: Vector3, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = joint
	var mesh := CapsuleMesh.new()
	mesh.radius = minf(size.x, size.y) / 2.0
	mesh.height = size.y
	mesh.radial_segments = 10
	mesh.rings = 3
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = offset
	visual.scale = Vector3(size.x / (mesh.radius * 2.0), 1.0, size.z / (mesh.radius * 2.0))
	pivot.add_child(visual)
	parent.add_child(pivot)
	return pivot
