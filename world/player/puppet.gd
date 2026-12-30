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

var gun := Player.Gun.NONE
var is_armed: bool:
	get:
		return gun != Player.Gun.NONE
var _own_coat := Color.WHITE
var _coat := Color.WHITE
var _model := Node3D.new()  # Falls over, while the puppet itself stays put
var _figure: Person
var _pace := 0.0
var _swing := 0.0  # 0 to 1 over a strike
var _was := Vector3.ZERO
var _name: Label3D
var _height := STAND_HEIGHT
var _weapon := HeldWeapon.new()
var _strike := 0
var _strike_time := 0.0
var _fall := 0.0


## Packs what others can see of a player into one byte.
static func pack(player: Player) -> int:
	return (1 if player.is_crouching else 0) | player.mode << 1 | (Player.Strike.LIGHT if player.strike >= Player.Strike.SHOOT else player.strike) << 3 | (32 if player.is_carrying else 0) | player.gun << 6


static func create(player_slot: int, player_name: String) -> Puppet:
	var puppet := Puppet.new()
	puppet.slot = player_slot
	puppet.name = "Puppet%d" % player_slot
	puppet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	puppet.add_child(puppet._model)
	puppet._own_coat = Color.from_hsv(fmod(player_slot * 0.382, 1.0), 0.5, 0.42)
	puppet._coat = puppet._own_coat
	puppet._figure = Person.new(player_slot, puppet._own_coat)
	puppet._model.add_child(puppet._figure)
	puppet._name = Label3D.new()
	puppet._name.text = player_name
	puppet._name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	puppet._name.pixel_size = 0.004
	puppet._name.outline_size = 10
	puppet.add_child(puppet._name)
	puppet._model.add_child(puppet._weapon)
	return puppet


## Gives them the body and clothes of a character, or those of nobody special.
func dress(id: String) -> void:
	var spec := Characters.spec(id)
	_own_coat = Color.from_hsv(fmod(slot * 0.382, 1.0), 0.5, 0.42) if spec.is_empty() else Color(spec["coat"][0], spec["coat"][1], spec["coat"][2])
	_coat = _own_coat
	_figure.queue_free()
	_figure = Person.new(slot if spec.is_empty() else Person.KINDS.find(spec["body"]), _own_coat)
	if not spec.is_empty():
		_figure.bones.scale = Vector3(spec["build"][0], spec["build"][1], spec["build"][0])
	_model.add_child(_figure)


func show_at(tick: float, delta: float) -> void:
	if path.is_empty():
		return
	var spot := path.sample(tick)
	global_position = spot.origin
	look = spot.basis
	var bits := path.flag_at(tick)
	crouching = bits & 1 != 0
	mode = (bits >> 1 & 3) as Player.Mode
	gun = (bits >> 6 & 3) as Player.Gun
	var struck := bits >> 3 & 3
	_show_strike(Player.Strike.SHOOT if is_armed and struck == Player.Strike.LIGHT else struck, delta)
	_weapon.gun = gun
	_weapon.visible = mode == Player.Mode.UP and bits & 32 == 0
	_height = move_toward(_height, CROUCH_HEIGHT if crouching else STAND_HEIGHT, 5.0 * delta)
	_figure.basis = Basis(Vector3.UP, look_yaw())
	_pose(delta, bits & 32 != 0)
	_hold_weapon()
	_name.position.y = _height + 0.25
	_fall = move_toward(_fall, 0.0 if mode == Player.Mode.UP else 1.0, 4.0 * delta)
	_model.basis = Basis(Vector3.UP, look_yaw()) * Basis(Vector3.RIGHT, _fall * PI / 2.0) * Basis(Vector3.UP, -look_yaw())
	_model.position.y = _fall * 0.16
	visible = mode != Player.Mode.DEAD


## Plays the walk, then moves the arms and legs that have something else to do.
func _pose(delta: float, carrying: bool) -> void:
	var step := Vector2(global_position.x - _was.x, global_position.z - _was.z).length()
	_was = global_position
	if delta > 0.0 and step < 0.5:
		_pace = lerpf(_pace, step / delta, minf(delta * 10.0, 1.0))
	var low := inverse_lerp(STAND_HEIGHT, CROUCH_HEIGHT, _height)
	if low > 0.5 and _pace < 0.4:
		_figure.play("crouch", 1.0, delta)
	else:
		_figure.travel(_pace, delta)
		if low > 0.0:
			_stoop(low)
	_figure.aim("Neck", "Head", Vector3(0, 1, -0.15) + Vector3(0, 0, 0.7) * sin(look.get_euler().x), 0.7)
	if carrying:
		_figure.reach("R", Vector3(0.2, -0.6, -0.75), Vector3(-0.15, 0.1, -1.0), 1.0)
		_figure.reach("L", Vector3(-0.2, -0.6, -0.75), Vector3(0.15, 0.1, -1.0), 1.0)
	elif mode == Player.Mode.UP and is_armed:
		var up := sin(look.get_euler().x)
		_figure.reach("R", Vector3(0.35, -0.75, -0.3), Vector3(-0.25, 0.35 + up, -0.9), 1.0)
		_figure.reach("L", Vector3(0.1, -0.45, -0.9), Vector3(0.35, 0.3 + up, -1.0), 1.0)
	elif mode == Player.Mode.UP:
		var lift := sin(clampf(_swing, 0.0, 1.0) * PI) if _strike != Player.Strike.NONE else 0.0
		_figure.reach("R", Vector3(0.3, -0.9, -0.15).lerp(Vector3(0.2, 0.35, -0.9), lift), Vector3(0.0, -0.3, -1.0).lerp(Vector3(-0.2, 0.5, -0.8), lift), 0.9)
		if _strike == Player.Strike.SHOVE:
			_figure.reach("L", Vector3(-0.2, 0.0, -1.0), Vector3(0.0, 0.0, -1.0), lift)


## Walking while crouched: bent knees under a leaning back. low runs to 1.
func _stoop(low: float) -> void:
	_figure.bones.set_bone_pose_position(0, _figure.bones.get_bone_pose_position(0) - Vector3(0, 0.36 * low, 0))
	_figure.aim("Spine", "Spine1", Vector3(0, 0.75, -0.65), low * 0.8)
	for side: String in ["L", "R"]:
		_figure.aim(side + " Thigh", side + " Calf", Vector3(0, -0.45, -0.9), low * 0.6)
		_figure.aim(side + " Calf", side + " Foot", Vector3(0, -0.75, 0.65), low * 0.6)


func _show_strike(kind: int, delta: float) -> void:
	if kind != _strike:
		_strike = kind
		_strike_time = 0.0
	_strike_time += delta
	_swing = _strike_time / ((0.5 if gun == Player.Gun.PISTOL else 1.3) if kind == Player.Strike.SHOOT else 1.0 if kind == Player.Strike.HEAVY else 0.55)


## Puts the crowbar in the right hand, once the arm is where it should be.
func _hold_weapon() -> void:
	_weapon.pose(_strike, _swing)
	_weapon.basis = (look if is_armed else Basis(Vector3.UP, look_yaw())) * _weapon.basis
	_weapon.position = _model.global_transform.affine_inverse() * _figure.palm() - _weapon.basis.y * 0.04


## Everyone can see who wears a warm coat. Null is their own thin one.
func show_coat(worn: Item) -> void:
	var wanted := worn.color if worn != null else _own_coat
	if wanted != _coat:
		_coat = wanted
		_figure.set_coat(wanted)


## Where something worn on the head or back is right now.
func worn_place(slot_name: String) -> Transform3D:
	var turn := _model.global_basis * Basis(Vector3.UP, look_yaw())
	if slot_name == "head":
		return Transform3D(turn, _figure.bone_place("Head") + turn * Vector3(0, 0.1, -0.03))
	return Transform3D(turn * Basis(Vector3.BACK, 1.0), _figure.bone_place("Spine2") + turn * Vector3(0, 0.02, 0.2))


func eye_position() -> Vector3:
	return global_position + Vector3.UP * (_height - 0.15)


func look_yaw() -> float:
	return look.get_euler().y
