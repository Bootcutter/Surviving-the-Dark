class_name Puppet
extends Node3D
## How another player looks on this computer. It has no rules of its own and is
## moved along the path the host reported.

const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.1
const HEAD_SIZE := 0.7  ## The pack has cartoon heads
const PEOPLE := "res://art/kenney/people/"

static var _shared_moves: AnimationLibrary
static var _shared_body: ArrayMesh

var slot := 0
var path := MotionPath.new()
var look := Basis.IDENTITY
var mode := Player.Mode.UP
var crouching := false

var _model := Node3D.new()  # Falls over, while the puppet itself stays put
var _figure := Node3D.new()
var _bones: Skeleton3D
var _moves := AnimationPlayer.new()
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
	return (1 if player.is_crouching else 0) | player.mode << 1 | player.strike << 3 | (32 if player.is_carrying else 0)


static func create(player_slot: int, player_name: String) -> Puppet:
	var puppet := Puppet.new()
	puppet.slot = player_slot
	puppet.name = "Puppet%d" % player_slot
	puppet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	puppet.add_child(puppet._model)
	puppet._dress(Color.from_hsv(fmod(player_slot * 0.382, 1.0), 0.4, 0.4))
	puppet._name = Label3D.new()
	puppet._name.text = player_name
	puppet._name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	puppet._name.pixel_size = 0.004
	puppet._name.outline_size = 10
	puppet.add_child(puppet._name)
	puppet._model.add_child(puppet._weapon)
	return puppet


## A stand-in from Kenney's survivors pack. Everyone has the same body, so the
## shirt colour tells players apart.
func _dress(shirt: Color) -> void:
	_model.add_child(_figure)
	var person := (load(PEOPLE + "characterMedium.fbx") as PackedScene).instantiate() as Node3D
	_figure.add_child(person)
	_bones = person.find_children("*", "Skeleton3D", true, false)[0]
	var place := _bones.transform
	var above := _bones.get_parent() as Node3D
	while above != person:
		place = above.transform * place
		above = above.get_parent() as Node3D
	var chin := _bones.get_bone_global_rest(_bones.find_bone("Head")).origin
	var crown := _bones.get_bone_global_rest(_bones.find_bone("Head_end")).origin
	var top := (person.transform * place * chin.lerp(crown, HEAD_SIZE)).y
	person.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * STAND_HEIGHT / top), Vector3.ZERO) * person.transform
	var clothes := ShaderMaterial.new()
	clothes.shader = load("res://world/player/clothes.gdshader")
	clothes.set_shader_parameter("skin", load(PEOPLE + ("survivorMaleB.png" if slot % 2 else "survivorFemaleA.png")))
	clothes.set_shader_parameter("shirt", shirt)
	for mesh: MeshInstance3D in person.find_children("*", "MeshInstance3D", true, false):
		if _shared_body == null:
			_shared_body = _mark_head(mesh)
		mesh.mesh = _shared_body
		mesh.material_override = clothes
	_moves.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_moves.add_animation_library("", _library())
	person.add_child(_moves)
	_moves.play("idle")


## Stores in the vertex colour how much a point belongs to the head (red) and how
## high on the head it is (green), so the shader can dress everything else.
static func _mark_head(source: MeshInstance3D) -> ArrayMesh:
	var bones := source.get_node(source.skeleton) as Skeleton3D
	var head: Array[int] = []
	for bind in source.skin.get_bind_count():
		var bone_name := String(source.skin.get_bind_name(bind))
		if bone_name.is_empty():
			bone_name = bones.get_bone_name(source.skin.get_bind_bone(bind))
		if bone_name.begins_with("Head"):
			head.append(bind)
	var result := ArrayMesh.new()
	for surface in source.mesh.get_surface_count():
		var arrays := source.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var owners: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := owners.size() / points.size()
		var share := PackedFloat32Array()
		var lowest := INF
		var highest := -INF
		for i in points.size():
			var sum := 0.0
			for k in each:
				if owners[i * each + k] in head:
					sum += weights[i * each + k]
			share.append(sum)
			if sum > 0.9:
				lowest = minf(lowest, points[i].y)
				highest = maxf(highest, points[i].y)
		var colors := PackedColorArray()
		for i in points.size():
			colors.append(Color(share[i], clampf(inverse_lerp(lowest, highest, points[i].y), 0.0, 1.0), 0))
		arrays[Mesh.ARRAY_COLOR] = colors
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if each == 8 else 0
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return result


static func _library() -> AnimationLibrary:
	if _shared_moves == null:
		_shared_moves = AnimationLibrary.new()
		for move: Array in [["idle", "Root|Idle"], ["run", "Root|Run"]]:
			var scene := (load(PEOPLE + move[0] + ".fbx") as PackedScene).instantiate()
			var source: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
			var animation := source.get_animation(move[1]).duplicate() as Animation
			animation.loop_mode = Animation.LOOP_LINEAR
			_shared_moves.add_animation(move[0], animation)
			scene.free()
	return _shared_moves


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
	_figure.basis = Basis(Vector3.UP, look_yaw())
	_pose(delta, bits & 32 != 0)
	_hold_weapon()
	_name.position.y = _height + 0.25
	_fall = move_toward(_fall, 0.0 if mode == Player.Mode.UP else 1.0, 4.0 * delta)
	_model.basis = Basis(Vector3.UP, look_yaw()) * Basis(Vector3.RIGHT, _fall * PI / 2.0) * Basis(Vector3.UP, -look_yaw())
	_model.position.y = _fall * 0.3
	visible = mode != Player.Mode.DEAD


## Plays the walk, then moves the arms and legs that have something else to do.
func _pose(delta: float, carrying: bool) -> void:
	var step := Vector2(global_position.x - _was.x, global_position.z - _was.z).length()
	_was = global_position
	if delta > 0.0 and step < 0.5:
		_pace = lerpf(_pace, step / delta, minf(delta * 10.0, 1.0))
	if _pace > 0.4:
		_moves.play("run", 0.2, clampf(_pace / 5.0, 0.4, 1.3))
	else:
		_moves.play("idle", 0.2)
	_moves.advance(delta)
	_bones.set_bone_pose_scale(_bones.find_bone("Head"), Vector3.ONE * HEAD_SIZE)
	var low := inverse_lerp(STAND_HEIGHT, CROUCH_HEIGHT, _height)
	_figure.position.y = -0.42 * low
	if low > 0.0:
		_aim("Spine", "Chest", Vector3(0, 0.8, -0.6), low * 0.7)
		for side: String in ["Left", "Right"]:
			_aim(side + "UpLeg", side + "Leg", Vector3(0, -0.35, -0.95), low * 0.85)
			_aim(side + "Leg", side + "Foot", Vector3(0, -0.6, 0.8), low * 0.85)
			_aim(side + "Foot", side + "Toes", Vector3(0, -0.35, -0.95), low)
	_aim("Neck", "Head", Vector3(0, 1, 0) + Vector3(0, 0, 0.7) * sin(look.get_euler().x), 0.8)
	if carrying:
		for side: float in [-1.0, 1.0]:
			var name_of := "Left" if side < 0.0 else "Right"
			_aim(name_of + "Arm", name_of + "ForeArm", Vector3(side * 0.2, -0.45, -0.85), 1.0)
			_aim(name_of + "ForeArm", name_of + "Hand", Vector3(-side * 0.15, 0.1, -1.0), 1.0)
	elif mode == Player.Mode.UP:
		var lift := sin(clampf(_swing, 0.0, 1.0) * PI) if _strike != Player.Strike.NONE else 0.0
		_aim("RightArm", "RightForeArm", Vector3(0.3, -0.85, -0.3).lerp(Vector3(0.2, 0.35, -0.9), lift), 0.9)
		_aim("RightForeArm", "RightHand", Vector3(0.05, -0.15, -1.0).lerp(Vector3(-0.2, 0.5, -0.8), lift), 0.9)
		if _strike == Player.Strike.SHOVE:
			_aim("LeftArm", "LeftForeArm", Vector3(-0.2, 0.0, -1.0), lift)


## Turns a bone so that the next one lies in this direction, seen from the
## figure: -z is forward and +x is right.
func _aim(bone_name: String, next_name: String, direction: Vector3, weight: float) -> void:
	var bone := _bones.find_bone(bone_name)
	var to_bones := (_figure.global_transform.affine_inverse() * _bones.global_transform).basis.orthonormalized().inverse()
	var now := _bones.get_bone_global_pose(bone)
	var points := (_bones.get_bone_global_pose(_bones.find_bone(next_name)).origin - now.origin).normalized()
	var wanted := points.slerp((to_bones * direction).normalized(), weight).normalized()
	var turned := Basis(Quaternion(points, wanted)) * now.basis.orthonormalized()
	var parent := _bones.get_bone_global_pose(_bones.get_bone_parent(bone)).basis.orthonormalized()
	_bones.set_bone_pose_rotation(bone, (parent.inverse() * turned).get_rotation_quaternion())


func _show_strike(kind: int, delta: float) -> void:
	if kind != _strike:
		_strike = kind
		_strike_time = 0.0
	_strike_time += delta
	_swing = _strike_time / (1.0 if kind == Player.Strike.HEAVY else 0.55)


## Puts the pipe in the right hand, once the arm is where it should be.
func _hold_weapon() -> void:
	var hand := _bones.global_transform * _bones.get_bone_global_pose(_bones.find_bone("RightHandIndex1")).origin
	_weapon.pose(_strike, _swing)
	_weapon.basis = Basis(Vector3.UP, look_yaw()) * _weapon.basis
	_weapon.position = _model.global_transform.affine_inverse() * hand - _weapon.basis.y * 0.04


func eye_position() -> Vector3:
	return global_position + Vector3.UP * (_height - 0.15)


func look_yaw() -> float:
	return look.get_euler().y
