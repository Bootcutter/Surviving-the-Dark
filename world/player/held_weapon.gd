class_name HeldWeapon
extends Node3D
## The crowbar a player swings, seen in their own view and in other players' hands.

var _bar: MeshInstance3D


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_bar = MeshInstance3D.new()
	_bar.mesh = Look.mesh("crowbar", Vector3(0.05, 0.72, 0.17), Color.WHITE, 0, true)
	_bar.position.y = 0.26
	add_child(_bar)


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
