class_name Puppet
extends Node3D
## How another player looks on this computer. It has no rules of its own and is
## moved along the path the host reported.

const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.1

var slot := 0
var path := MotionPath.new()
var look := Basis.IDENTITY
var crouching := false

var _body: MeshInstance3D
var _visor: MeshInstance3D
var _name: Label3D
var _height := STAND_HEIGHT


static func create(player_slot: int, player_name: String) -> Puppet:
	var puppet := Puppet.new()
	puppet.slot = player_slot
	puppet.name = "Puppet%d" % player_slot
	puppet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.from_hsv(fmod(player_slot * 0.382, 1.0), 0.45, 0.8)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.3
	capsule.height = STAND_HEIGHT
	capsule.material = material
	puppet._body = MeshInstance3D.new()
	puppet._body.mesh = capsule
	puppet.add_child(puppet._body)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.14, 0.18)
	var visor := BoxMesh.new()
	visor.size = Vector3(0.36, 0.12, 0.2)
	visor.material = dark
	puppet._visor = MeshInstance3D.new()
	puppet._visor.mesh = visor
	puppet.add_child(puppet._visor)
	puppet._name = Label3D.new()
	puppet._name.text = player_name
	puppet._name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	puppet._name.pixel_size = 0.004
	puppet._name.outline_size = 10
	puppet.add_child(puppet._name)
	return puppet


func show_at(tick: float, delta: float) -> void:
	if path.is_empty():
		return
	var spot := path.sample(tick)
	global_position = spot.origin
	look = spot.basis
	crouching = path.flag_at(tick)
	_height = move_toward(_height, CROUCH_HEIGHT if crouching else STAND_HEIGHT, 5.0 * delta)
	_body.scale.y = _height / STAND_HEIGHT
	_body.position.y = _height / 2.0
	_visor.basis = look
	_visor.position = Vector3.UP * (_height - 0.15) + look * Vector3(0.0, 0.0, -0.22)
	_name.position.y = _height + 0.25


func eye_position() -> Vector3:
	return global_position + Vector3.UP * (_height - 0.15)


func look_yaw() -> float:
	return look.get_euler().y
