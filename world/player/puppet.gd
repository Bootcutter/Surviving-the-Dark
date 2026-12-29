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
var _body: MeshInstance3D
var _visor: MeshInstance3D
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
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.from_hsv(fmod(player_slot * 0.382, 1.0), 0.45, 0.8)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.3
	capsule.height = STAND_HEIGHT
	capsule.material = material
	puppet._body = MeshInstance3D.new()
	puppet._body.mesh = capsule
	puppet.add_child(puppet._model)
	puppet._model.add_child(puppet._body)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.14, 0.18)
	var visor := BoxMesh.new()
	visor.size = Vector3(0.36, 0.12, 0.2)
	visor.material = dark
	puppet._visor = MeshInstance3D.new()
	puppet._visor.mesh = visor
	puppet._model.add_child(puppet._visor)
	puppet._name = Label3D.new()
	puppet._name.text = player_name
	puppet._name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	puppet._name.pixel_size = 0.004
	puppet._name.outline_size = 10
	puppet.add_child(puppet._name)
	puppet._model.add_child(puppet._weapon)
	return puppet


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
	_body.scale.y = _height / STAND_HEIGHT
	_body.position.y = _height / 2.0
	_visor.basis = look
	_visor.position = Vector3.UP * (_height - 0.15) + look * Vector3(0.0, 0.0, -0.22)
	_name.position.y = _height + 0.25
	_fall = move_toward(_fall, 0.0 if mode == Player.Mode.UP else 1.0, 4.0 * delta)
	_model.basis = Basis(Vector3.UP, look_yaw()) * Basis(Vector3.RIGHT, _fall * PI / 2.0) * Basis(Vector3.UP, -look_yaw())
	_model.position.y = _fall * 0.3
	visible = mode != Player.Mode.DEAD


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
