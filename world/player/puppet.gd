class_name Puppet
extends Node3D
## How another player looks on this computer. It has no rules of its own and is
## moved along the path the host reported.

const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.1

var slot := 0
var path := MotionPath.new()
var look := Basis.IDENTITY
var mode := Player.Mode.UP
var crouching := false

var _model := Node3D.new()  # Falls over, while the puppet itself stays put
var _figure := Node3D.new()  # Squashed a little when crouching
var _head := Node3D.new()
var _limbs: Array[Node3D] = []  # Left arm, right arm, left leg, right leg
var _stride := 0.0
var _was := Vector3.ZERO
var _name: Label3D
var _height := STAND_HEIGHT
var _weapon := HeldWeapon.new()
var _strike := 0
var _strike_time := 0.0
var _fall := 0.0


## Packs what others can see of a player into one byte.
static func pack(player: Player) -> int:
	return (1 if player.is_crouching else 0) | player.mode << 1 | player.strike << 3 | (32 if player.is_carrying else 0)


static func create(player_slot: int, player_name: String) -> Puppet:
	var puppet := Puppet.new()
	puppet.slot = player_slot
	puppet.name = "Puppet%d" % player_slot
	puppet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	puppet.add_child(puppet._model)
	puppet._dress(Color.from_hsv(fmod(player_slot * 0.382, 1.0), 0.42, 0.66))
	puppet._name = Label3D.new()
	puppet._name.text = player_name
	puppet._name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	puppet._name.pixel_size = 0.004
	puppet._name.outline_size = 10
	puppet.add_child(puppet._name)
	puppet._model.add_child(puppet._weapon)
	return puppet


## A person in winter clothes, built from rounded parts. Everyone has the same
## shape for now, so only the coat colour tells players apart.
func _dress(coat: Color) -> void:
	_model.add_child(_figure)
	var trousers := Color(0.24, 0.26, 0.32)
	var skin := Color(0.85, 0.66, 0.54)
	_round(_figure, "cloth", coat, Vector3(0, 1.16, 0), Vector3(0.46, 0.72, 0.32))
	_round(_figure, "cloth", coat, Vector3(0, 0.88, 0), Vector3(0.44, 0.4, 0.34))
	_round(_figure, "cloth", Color(0.4, 0.36, 0.28), Vector3(0, 1.2, 0.2), Vector3(0.34, 0.5, 0.24))
	_figure.add_child(_head)
	_head.position.y = 1.62
	_round(_head, "plaster", skin, Vector3.ZERO, Vector3(0.23, 0.29, 0.25))
	_round(_head, "cloth", coat * 0.6, Vector3(0, 0.08, 0.015), Vector3(0.27, 0.22, 0.29))
	_round(_head, "cloth", coat * 1.2, Vector3(0, -0.14, 0), Vector3(0.27, 0.14, 0.28))
	for side: float in [-1.0, 1.0]:
		_round(_head, "glass", Color(0.08, 0.08, 0.1), Vector3(side * 0.05, -0.005, -0.117), Vector3(0.03, 0.03, 0.02))
	for side: float in [-1.0, 1.0]:
		var arm := _joint(Vector3(side * 0.27, 1.42, 0))
		_round(arm, "cloth", coat, Vector3(0, -0.28, 0), Vector3(0.15, 0.62, 0.16))
		_round(arm, "cloth", trousers, Vector3(0, -0.6, 0), Vector3(0.12, 0.17, 0.13))
	for side: float in [-1.0, 1.0]:
		var leg := _joint(Vector3(side * 0.11, 0.82, 0))
		_round(leg, "cloth", trousers, Vector3(0, -0.36, 0), Vector3(0.19, 0.84, 0.21))
		_round(leg, "cloth", Color(0.2, 0.15, 0.12), Vector3(0, -0.74, -0.05), Vector3(0.17, 0.16, 0.32))


func _joint(at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	_figure.add_child(joint)
	_limbs.append(joint)
	return joint


## A part with rounded ends that fills the given size.
static func _round(parent: Node3D, surface: String, color: Color, at: Vector3, size: Vector3) -> void:
	var shape := CapsuleMesh.new()
	shape.radius = minf(size.x, size.y) / 2.0
	shape.height = size.y
	shape.radial_segments = 14
	shape.rings = 4
	shape.material = Look.material(surface, color, true)
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.position = at
	part.scale = Vector3(size.x / (shape.radius * 2.0), 1.0, size.z / (shape.radius * 2.0))
	parent.add_child(part)


func show_at(tick: float, delta: float) -> void:
	if path.is_empty():
		return
	var spot := path.sample(tick)
	global_position = spot.origin
	look = spot.basis
	var bits := path.flag_at(tick)
	crouching = bits & 1 != 0
	mode = (bits >> 1 & 3) as Player.Mode
	_show_strike(bits >> 3 & 3, delta)
	_weapon.visible = mode == Player.Mode.UP and bits & 32 == 0
	_height = move_toward(_height, CROUCH_HEIGHT if crouching else STAND_HEIGHT, 5.0 * delta)
	_figure.basis = Basis(Vector3.UP, look_yaw()).scaled(Vector3(1.0, _height / STAND_HEIGHT, 1.0))
	_head.rotation.x = look.get_euler().x
	_walk(bits & 32 != 0)
	_name.position.y = _height + 0.25
	_fall = move_toward(_fall, 0.0 if mode == Player.Mode.UP else 1.0, 4.0 * delta)
	_model.basis = Basis(Vector3.UP, look_yaw()) * Basis(Vector3.RIGHT, _fall * PI / 2.0) * Basis(Vector3.UP, -look_yaw())
	_model.position.y = _fall * 0.3
	visible = mode != Player.Mode.DEAD


func _walk(carrying: bool) -> void:
	var step := Vector2(global_position.x - _was.x, global_position.z - _was.z).length()
	_was = global_position
	if step < 0.5:
		_stride += step * 3.2
	var swing := sin(_stride) * (0.55 if step > 0.002 else 0.0)
	var turns: Array[float] = [-swing * 0.8, 1.0 + swing * 0.15, swing, -swing]
	if carrying:
		turns[0] = 1.25
		turns[1] = 1.25
	for i in 4:
		_limbs[i].rotation.x = lerpf(_limbs[i].rotation.x, turns[i], 0.3)


func _show_strike(kind: int, delta: float) -> void:
	if kind != _strike:
		_strike = kind
		_strike_time = 0.0
	_strike_time += delta
	var turn := Basis(Vector3.UP, look_yaw())
	_weapon.position = Vector3.UP * (_height * 0.62) + turn * Vector3(0.36, 0.0, -0.25)
	var length := 1.0 if kind == Player.Strike.HEAVY else 0.55
	_weapon.pose(kind, _strike_time / length)
	_weapon.basis = turn * _weapon.basis


func eye_position() -> Vector3:
	return global_position + Vector3.UP * (_height - 0.15)


func look_yaw() -> float:
	return look.get_euler().y
