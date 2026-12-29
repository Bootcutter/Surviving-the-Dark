extends SceneTree
## Slims down the Poly Haven models and Rocketbox people for the game.
##
## Needs its own Godot project, outside this one, holding this script, the models
## in ph/<name>/ and the people and movements in rb/. Import that project, then:
##   godot --headless --path <that project> --script res://make_realistic.gd -- <this project>

## Name, and the most triangles it may keep.
const MODELS := {
	"Barrel_01": 900, "SchoolDesk_01": 900, "barrel_stove": 3000, "cardboard_box_01": 300,
	"covered_car": 5000, "crowbar_01": 1200, "hanging_industrial_lamp": 1200,
	"metal_office_desk": 1500, "metal_trash_can": 1800, "old_bed_frame": 2500,
	"painted_wooden_cabinet": 1200, "painted_wooden_table": 600, "portable_generator": 27000,
	"vintage_radio_transceiver": 5000, "wooden_crate_01": 700,
}
const PEOPLE := {
	"Male_Adult_05": "vest", "Wood_Male_01": "cap", "Construction_Female_01": "helmet", "Female_Adult_05": "jacket",
}
const MOVES := {
	"m_idle_breathe_01": "idle", "m_crouch_idle": "crouch", "m_walk_neutral_01": "walk",
	"m_run_neutral_01": "run", "m_walk_drunk": "stagger",
}
const RATE := 15.0

var _out := ""


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _run() -> void:
	for folder: String in ["polyhaven", "rocketbox"]:
		DirAccess.make_dir_recursive_absolute(_out + "/art/" + folder)
	for model: String in MODELS:
		_slim(model, MODELS[model])
	for person: String in PEOPLE:
		_person(person, PEOPLE[person])
	_movements()
	quit()


func _save_picture(texture: Texture2D, to: String, side: int, normal := false) -> void:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8 if to.ends_with(".png") else Image.FORMAT_RGB8)
	image.resize(side, side, Image.INTERPOLATE_LANCZOS)
	if normal:  # Compressed normal maps lose their blue
		for y in side:
			for x in side:
				var c := image.get_pixel(x, y)
				var n := Vector2(c.r * 2.0 - 1.0, c.g * 2.0 - 1.0)
				c.b = sqrt(maxf(0.0, 1.0 - n.length_squared())) * 0.5 + 0.5
				image.set_pixel(x, y, c)
	if to.ends_with(".png"):
		image.save_png(_out + "/art/" + to)
	else:
		image.save_jpg(_out + "/art/" + to, 0.88)


## Joins a model's parts per material, then keeps the finest version within budget.
func _slim(model: String, budget: int) -> void:
	var file := ""
	for name in DirAccess.get_files_at("res://ph/" + model):
		if name.ends_with(".gltf"):
			file = name
	var scene := (load("res://ph/%s/%s" % [model, file]) as PackedScene).instantiate()
	var tools: Dictionary[Material, SurfaceTool] = {}
	_join(scene, Transform3D.IDENTITY, tools)
	var total := 0
	for paint in tools:
		total += (tools[paint].commit_to_arrays()[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var result := ArrayMesh.new()
	for paint: StandardMaterial3D in tools:
		var arrays := tools[paint].commit_to_arrays()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var allowed := budget * indices.size() / total
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		importer.generate_lods(60.0, 25.0, [])
		if indices.size() > allowed:
			for lod in importer.get_surface_lod_count(0):
				indices = importer.get_surface_lod_indices(0, lod)
				if indices.size() <= allowed:
					break
		arrays[Mesh.ARRAY_INDEX] = indices
		var tool := SurfaceTool.new()
		tool.create_from_arrays(_used_only(arrays))
		var index := result.get_surface_count()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
		var picture := "%s%s" % [model.to_lower(), "" if index == 0 else str(index)]
		result.surface_set_name(index, picture)
		if paint.albedo_texture:
			_save_picture(paint.albedo_texture, "polyhaven/%s.jpg" % picture, 512)
		if paint.normal_texture:
			_save_picture(paint.normal_texture, "polyhaven/%s_bump.jpg" % picture, 512, true)
		print(picture, " ", indices.size() / 3, " of ", total, " alpha ", paint.transparency)
	ResourceSaver.save(result, _out + "/art/polyhaven/%s.res" % model.to_lower(), ResourceSaver.FLAG_COMPRESS)
	scene.free()


func _join(node: Node, place: Transform3D, tools: Dictionary[Material, SurfaceTool]) -> void:
	if node is Node3D:
		place = place * (node as Node3D).transform
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var paint := mesh.surface_get_material(i)
			if not tools.has(paint):
				tools[paint] = SurfaceTool.new()
			tools[paint].append_from(mesh, i, place)
	for child in node.get_children():
		_join(child, place, tools)


## Drops the points that no triangle uses any more.
func _used_only(arrays: Array) -> Array:
	var result := []
	result.resize(Mesh.ARRAY_MAX)
	var seen: Dictionary[int, int] = {}
	var order := PackedInt32Array()
	var indices := PackedInt32Array()
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		if not seen.has(index):
			seen[index] = order.size()
			order.append(index)
		indices.append(seen[index])
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for index in order:
		points.append(arrays[Mesh.ARRAY_VERTEX][index])
		normals.append(arrays[Mesh.ARRAY_NORMAL][index])
		uvs.append(arrays[Mesh.ARRAY_TEX_UV][index])
	result[Mesh.ARRAY_VERTEX] = points
	result[Mesh.ARRAY_NORMAL] = normals
	result[Mesh.ARRAY_TEX_UV] = uvs
	result[Mesh.ARRAY_INDEX] = indices
	return result


## Saves the body with its skeleton. The vertex colour holds the height in the
## resting pose (red) and how much a point belongs to a hand (green), so that the
## game can colour a coat.
func _person(file: String, to: String) -> void:
	var scene := (load("res://rb/%s.fbx" % file) as PackedScene).instantiate() as Node3D
	var bones: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var hands: Array[int] = []
	for bind in source.skin.get_bind_count():
		var bone_name := String(source.skin.get_bind_name(bind))
		if bone_name.is_empty():
			bone_name = bones.get_bone_name(source.skin.get_bind_bone(bind))
		if "Hand" in bone_name or "Finger" in bone_name:
			hands.append(bind)
	var mesh := ArrayMesh.new()
	for i in source.mesh.get_surface_count():
		var arrays := source.mesh.surface_get_arrays(i)
		var colors := PackedColorArray()
		for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			colors.append(Color(clampf(point.y / 2.0, 0.0, 1.0), 0, 0))
		var owners: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := owners.size() / colors.size()
		for k in colors.size():
			if absf(source.mesh.get_aabb().size.z) > 1.0:  # Points are stored lying down
				colors[k].r = clampf(arrays[Mesh.ARRAY_VERTEX][k].z / 2.0, 0.0, 1.0)
			for n in each:
				if owners[k * each + n] in hands:
					colors[k].g += weights[k * each + n]
		arrays[Mesh.ARRAY_COLOR] = colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, source.mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		var paint := source.mesh.surface_get_material(i) as StandardMaterial3D
		var part := paint.resource_name.get_slice("_", 1)
		mesh.surface_set_name(i, part)
		_save_picture(paint.albedo_texture, "rocketbox/%s_%s.%s" % [to, part, "png" if part == "opacity" else "jpg"], 512 if part == "opacity" else 1024)
		if part == "body" or part == "head":
			var short := (paint.albedo_texture as Texture2D).resource_path.replace("_color", "_normal")
			_save_picture(load(short), "rocketbox/%s_%s_bump.jpg" % [to, part], 512, true)
	var person := Skeleton3D.new()
	person.name = "Skeleton3D"
	for bone in bones.get_bone_count():
		person.add_bone(bones.get_bone_name(bone))
		person.set_bone_parent(bone, bones.get_bone_parent(bone))
		person.set_bone_rest(bone, bones.get_bone_rest(bone))
	person.reset_bone_poses()
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh
	body.skin = source.skin.duplicate()
	person.add_child(body)
	body.owner = person
	body.skeleton = NodePath("..")
	var packed := PackedScene.new()
	packed.pack(person)
	ResourceSaver.save(packed, _out + "/art/rocketbox/%s.scn" % to, ResourceSaver.FLAG_COMPRESS)
	print(to, " mesh box ", mesh.get_aabb(), " skeleton place ", bones.transform)
	person.free()
	scene.free()


## Samples each movement on its own skeleton and stores the turns of the bones
## the people have. Walking in place: the game moves the body.
func _movements() -> void:
	var model := (load("res://rb/Male_Adult_05.fbx") as PackedScene).instantiate()
	var target: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var library := AnimationLibrary.new()
	for file: String in MOVES:
		var scene := (load("res://rb/%s.max.fbx" % file) as PackedScene).instantiate()
		root.add_child(scene)
		var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		var source: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
		var name := player.get_animation_list()[0]
		var length := player.get_animation(name).length
		var frames := maxi(2, roundi(length * RATE))
		var result := Animation.new()
		result.length = length
		result.loop_mode = Animation.LOOP_LINEAR
		var worst := 0.0
		var tracks: Dictionary[int, int] = {}
		for bone in target.get_bone_count():
			var bone_name := target.get_bone_name(bone)
			var other := source.find_bone(bone_name)
			if other < 0 or target.get_bone_parent(bone) == target.find_bone("Bip01 Head"):
				continue
			worst = maxf(worst, target.get_bone_rest(bone).basis.get_rotation_quaternion().angle_to(source.get_bone_rest(other).basis.get_rotation_quaternion()))
			tracks[bone] = result.add_track(Animation.TYPE_ROTATION_3D)
			result.track_set_path(tracks[bone], "Skeleton3D:" + bone_name)
		var hips := result.add_track(Animation.TYPE_POSITION_3D)
		result.track_set_path(hips, "Skeleton3D:Bip01")
		player.play(name)
		player.seek(0.0, true)
		var root_bone := source.find_bone("Bip01")
		var first := source.get_bone_pose_position(root_bone)
		player.seek(length - 0.001, true)
		var travel := source.get_bone_pose_position(root_bone) - first
		var high := source.get_bone_global_rest(root_bone).origin
		for frame in frames + 1:
			var at := minf(length * frame / frames, length - 0.001)
			player.seek(at, true)
			for bone in tracks:
				result.rotation_track_insert_key(tracks[bone], length * frame / frames, source.get_bone_pose_rotation(source.find_bone(target.get_bone_name(bone))))
			var spot := source.get_bone_pose_position(root_bone) - travel * Vector3(1, 0, 1) * at / length
			result.position_track_insert_key(hips, length * frame / frames, spot - Vector3(first.x, 0, first.z))
		library.add_animation(MOVES[file], result)
		print(MOVES[file], " ", length, "s, rest differs by ", rad_to_deg(worst), " degrees, first ", first, " travel ", travel, " rest ", high, " skeleton ", source.global_transform)
		scene.free()
	ResourceSaver.save(library, _out + "/art/rocketbox/movements.res", ResourceSaver.FLAG_COMPRESS)
	model.free()
