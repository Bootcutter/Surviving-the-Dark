class_name HeldWeapon
extends Node3D
## The pipe a player swings, seen in their own view and in other players' hands.

var _pipe: MeshInstance3D


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.5, 0.52, 0.55)
	metal.metallic = 0.6
	metal.roughness = 0.45
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.022
	mesh.bottom_radius = 0.022
	mesh.height = 0.75
	mesh.radial_segments = 10
	mesh.material = metal
	_pipe = MeshInstance3D.new()
	_pipe.mesh = mesh
	_pipe.position.y = 0.28
	add_child(_pipe)


## progress runs from 0 to 1 over a strike.
func pose(strike: int, progress: float) -> void:
	var lift := sin(clampf(progress, 0.0, 1.0) * PI)
	rotation = Vector3(-0.35, 0.0, 0.15)
	match strike:
		Player.Strike.LIGHT:
			rotation += Vector3(-1.3 * lift, 0.0, 0.7 * lift)
		Player.Strike.HEAVY:
			var back := 1.0 - smoothstep(0.3, 0.5, progress)
			rotation += Vector3(0.9 * back * minf(progress * 5.0, 1.0) - 1.7 * lift * (1.0 - back), 0.0, 0.0)
		Player.Strike.SHOVE:
			rotation += Vector3(-0.3 * lift, 0.0, 1.35 * lift)
