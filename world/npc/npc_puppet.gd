class_name NpcPuppet
extends Node3D
## How someone who lives in the base looks on a player's screen. Their name shows
## when you come close, and what they say when you come closer.

var path := MotionPath.new()
var last_seen := 0
var is_looked_at := false  ## Only one at a time shows their name

var _spec: Dictionary
var _body: Person
var _label: Label3D
var _pace := 0.0
var _fall := 0.0
var _flash := 0.0
var _hurt_seen := 0
var _time := 0.0
var _was := Vector3.ZERO


func _init(person: int) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_spec = Npc.data()["people"][clampi(person, 0, Npc.data()["people"].size() - 1)]
	_body = Person.new(Person.KINDS.find(_spec["body"]), Color(_spec["coat"][0], _spec["coat"][1], _spec["coat"][2]))
	add_child(_body)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.0028
	_label.outline_size = 10
	_label.width = 620
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.position.y = 1.85
	_label.modulate = Color(0.85, 0.82, 0.74)
	add_child(_label)


func show_at(tick: float, delta: float) -> void:
	if path.is_empty():
		return
	var spot := path.sample(tick)
	global_position = spot.origin
	var bits := path.flag_at(tick)
	var pose := bits & 3
	if bits >> 2 & 3 != _hurt_seen:
		_hurt_seen = bits >> 2 & 3
		_flash = 1.0
	if _flash > 0.0:
		_flash = move_toward(_flash, 0.0, 5.0 * delta)
		_body.flash(_flash)
	var step := spot.origin.distance_to(_was)
	_was = spot.origin
	if delta > 0.0 and step < 0.5:
		_pace = lerpf(_pace, step / delta, minf(delta * 8.0, 1.0))
	_time += delta
	_fall = move_toward(_fall, 1.0 if pose == Npc.Pose.DEAD else 0.0, 2.5 * delta)
	if _fall < 1.0:
		if pose == Npc.Pose.CROUCH and _pace < 0.3:
			_body.play("crouch", 1.0, delta)
		else:
			_body.travel(_pace, delta)
		if pose == Npc.Pose.WORK:
			var stir := sin(_time * 5.0) * 0.18
			_body.reach("R", Vector3(0.2, -0.8, -0.5), Vector3(-0.1 + stir, -0.1, -1.0), 1.0)
			_body.reach("L", Vector3(-0.2, -0.8, -0.5), Vector3(0.15, -0.15 + stir * 0.5, -1.0), 1.0)
	_body.basis = Basis(Vector3.UP, spot.basis.get_euler().y) * Basis(Vector3.RIGHT, _fall * PI / 2.0)
	_body.position.y = _fall * 0.16
	_show_name(pose == Npc.Pose.DEAD)


func _show_name(is_dead: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	var away := camera.global_position.distance_to(global_position + Vector3.UP * 1.5) if camera != null else INF
	_label.visible = is_looked_at and away < float(Npc.data()["name_seen_from"])
	if not _label.visible:
		return
	_label.position.y = 0.6 if is_dead else 1.85
	_label.text = "%s, %s" % [_spec["name"], str(_spec["work"]).to_lower()]
	if not is_dead and away < float(Npc.data()["remark_seen_from"]):
		_label.text = "\"%s\"\n%s" % [_spec["remark"], _label.text]
