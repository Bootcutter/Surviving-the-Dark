class_name Person
extends Node3D
## A realistic body that walks, runs and points its limbs. Survivors and zombies
## share it. It faces -z, like everything else in the game.

const FOLDER := "res://art/rocketbox/"
const KINDS: Array[String] = ["vest", "helmet", "cap", "jacket"]
const BELTS: Array[float] = [0.83, 0.83, 0.98, 0.92]  ## Where each one's coat ends
const ARM: Array[String] = ["UpperArm", "Forearm", "Hand"]

static var _numbers: Dictionary[String, int] = {}  # Every kind has the same bones
static var _hair: Dictionary[String, StandardMaterial3D] = {}

var bones: Skeleton3D

var _moves := AnimationPlayer.new()
var _paints: Array[ShaderMaterial] = []


func _init(kind: int, coat: Color, dead := false) -> void:
	var file := KINDS[kind % KINDS.size()]
	bones = (load(FOLDER + file + ".scn") as PackedScene).instantiate() as Skeleton3D
	bones.rotation.y = PI
	if _numbers.is_empty():
		for bone in bones.get_bone_count():
			_numbers[bones.get_bone_name(bone).trim_prefix("Bip01 ")] = bone
	add_child(bones)
	var body := bones.get_node("Body") as MeshInstance3D
	for i in body.mesh.get_surface_count():
		var part := (body.mesh as ArrayMesh).surface_get_name(i)
		if part == "opacity":
			body.set_surface_override_material(i, _hair_of(file))
			continue
		var paint := ShaderMaterial.new()
		paint.shader = load("res://world/player/person.gdshader")
		paint.set_shader_parameter("picture", load("%s%s_%s.jpg" % [FOLDER, file, part]))
		if part != "helmet":
			paint.set_shader_parameter("bump", load("%s%s_%s_bump.jpg" % [FOLDER, file, part]))
		paint.set_shader_parameter("is_skin", 1.0 if part == "head" else 0.0)
		paint.set_shader_parameter("coat", coat)
		paint.set_shader_parameter("belt", BELTS[kind % KINDS.size()])
		paint.set_shader_parameter("bloody", 0.0 if part == "helmet" else 1.0)
		paint.set_shader_parameter("dead", 1.0 if dead else 0.0)
		body.set_surface_override_material(i, paint)
		_paints.append(paint)
	_moves.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_moves.add_animation_library("", load(FOLDER + "movements.res"))
	add_child(_moves)


static func _hair_of(file: String) -> StandardMaterial3D:
	if not _hair.has(file):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load("%s%s_opacity.png" % [FOLDER, file])
		paint.albedo_color = Color(0.6, 0.6, 0.6)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.alpha_scissor_threshold = 0.4
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.roughness = 0.8
		_hair[file] = paint
	return _hair[file]


func play(move: String, speed: float, delta: float) -> void:
	_moves.play(move, 0.25, speed)
	_moves.advance(delta)


## Plays the walk or run that fits a speed in metres per second.
func travel(pace: float, delta: float) -> void:
	if pace < 0.3:
		play("idle", 1.0, delta)
	elif pace < 2.4:
		play("walk", maxf(pace / 1.01, 0.6), delta)
	else:
		play("run", clampf(pace / 2.88, 0.8, 1.7), delta)


func set_coat(color: Color) -> void:
	for paint in _paints:
		paint.set_shader_parameter("coat", color)


func flash(strength: float) -> void:
	for paint in _paints:
		paint.set_shader_parameter("flash", strength)


## Points one arm: first the upper part, then the lower.
func reach(side: String, upper: Vector3, lower: Vector3, weight: float) -> void:
	for i in 2:
		aim("%s %s" % [side, ARM[i]], "%s %s" % [side, ARM[i + 1]], upper if i == 0 else lower, weight)


## Turns a bone so that the next one lies in this direction, seen from the
## person: -z is forward and +x is right.
func aim(bone_name: String, next_name: String, direction: Vector3, weight: float) -> void:
	var bone := _numbers[bone_name]
	var now := bones.get_bone_global_pose(bone)
	var points := (bones.get_bone_global_pose(_numbers[next_name]).origin - now.origin).normalized()
	var wanted := points.slerp((bones.basis.inverse() * direction).normalized(), weight).normalized()
	var turned := Basis(Quaternion(points, wanted)) * now.basis.orthonormalized()
	var parent := bones.get_bone_global_pose(bones.get_bone_parent(bone)).basis.orthonormalized()
	bones.set_bone_pose_rotation(bone, (parent.inverse() * turned).get_rotation_quaternion())


func bone_place(bone_name: String) -> Vector3:
	return bones.global_transform * bones.get_bone_global_pose(_numbers[bone_name]).origin


func palm() -> Vector3:
	return bones.global_transform * bones.get_bone_global_pose(_numbers["R Finger2"]).origin
