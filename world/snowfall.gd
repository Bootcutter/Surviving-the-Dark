extends GPUParticles3D
## Snow around whoever is watching. Roofs stop it, so it stays dry indoors.

const AREA := Vector3(18, 7, 18)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		emitting = false
		set_process(false)
		return
	amount = 14000
	lifetime = 6.0
	preprocess = 6.0
	visibility_aabb = AABB(-AREA * 2.0, AREA * 4.0)
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = AREA
	fall.direction = Vector3(0.75, -0.65, 0.3)
	fall.spread = 14.0
	fall.initial_velocity_min = 1.6
	fall.initial_velocity_max = 3.2
	fall.gravity = Vector3.ZERO
	fall.scale_min = 0.5
	fall.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	process_material = fall
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.75, 0.8, 0.88, 0.75)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 0.6
	paint.distance_fade_max_distance = 2.5
	var flake := QuadMesh.new()
	flake.size = Vector2(0.035, 0.035)
	flake.material = paint
	draw_pass_1 = flake
	var roofs := GPUParticlesCollisionHeightField3D.new()
	roofs.size = Vector3(60, 30, 60)
	roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	roofs.follow_camera_enabled = true
	add_child(roofs)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_position = camera.global_position + Vector3(0, 3, 0)
