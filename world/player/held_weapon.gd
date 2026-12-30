class_name HeldWeapon
extends Node3D
## The crowbar a player swings or the gun they fire, seen in their own view and
## in other players' hands.

var gun := Player.Gun.NONE
var _bar: MeshInstance3D
var _rifle: MeshInstance3D
var _pistol: MeshInstance3D
var _flash := OmniLight3D.new()


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_bar = MeshInstance3D.new()
	_bar.mesh = Look.mesh("crowbar", Vector3(0.05, 0.72, 0.17), Color.WHITE, 0, true)
	_bar.position.y = 0.26
	add_child(_bar)
	_rifle = MeshInstance3D.new()
	_rifle.mesh = Look.mesh("rifle", Vector3(1.1, 0.1, 0.2), Color(0.3, 0.2, 0.13), 0, true)
	_rifle.rotation.y = PI / 2.0
	_rifle.position = Vector3(0, 0.1, -0.12)
	add_child(_rifle)
	_pistol = MeshInstance3D.new()
	_pistol.mesh = Look.mesh("pistol", Vector3(0.2, 0.13, 0.04), Color(0.12, 0.12, 0.13), 0, true)
	_pistol.rotation.y = PI / 2.0
	_pistol.position = Vector3(0, 0.12, -0.05)
	add_child(_pistol)
	_flash.position = Vector3(0, 0.12, -0.8)
	_flash.light_color = Color(1.0, 0.75, 0.4)
	_flash.light_energy = 6.0
	_flash.omni_range = 12.0
	_flash.visible = false
	add_child(_flash)


## progress runs from 0 to 1 over a strike.
func pose(strike: int, progress: float) -> void:
	var is_shot := strike == Player.Strike.SHOOT or strike == Player.Strike.PISTOL
	_bar.visible = gun == Player.Gun.NONE
	_rifle.visible = gun == Player.Gun.RIFLE
	_pistol.visible = gun == Player.Gun.PISTOL
	_flash.visible = gun != Player.Gun.NONE and is_shot and progress < 0.08
	if gun != Player.Gun.NONE:
		var kick := maxf(0.0, 1.0 - progress * 4.0) if is_shot else 0.0
		var push := sin(clampf(progress, 0.0, 1.0) * PI) if strike == Player.Strike.SHOVE else 0.0
		rotation = Vector3(0.02 + kick * 0.22, 0.05, push * 0.9)
		return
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
