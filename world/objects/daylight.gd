class_name Daylight
extends Node
## Turns day into night on a player's screen, and switches the base's lamps off
## when the generator stops. Only the picture; the host never needs it.

const NIGHT_SKY := Color(0.025, 0.035, 0.055)

var _sun: DirectionalLight3D
var _air: Environment
var _lamps: Array[OmniLight3D] = []
var _day_sky: Color
var _day_ambient := 0.0
var _day_sun := 0.0
var _light := -1.0


func _init(map: Node3D) -> void:
	_sun = map.get_node_or_null("Sun")
	var holder: WorldEnvironment = map.get_node_or_null("Environment")
	if _sun == null or holder == null:
		return
	holder.environment = holder.environment.duplicate()
	_air = holder.environment
	_day_sky = _air.background_color
	_day_ambient = _air.ambient_light_energy
	_day_sun = _sun.light_energy
	for lamp in map.get_node("Base").find_children("Lamp*", "OmniLight3D", true, false) if map.has_node("Base") else []:
		_lamps.append(lamp)


## How bright it is outside, from 0 at night to 1 by day.
static func brightness(phase: String, done: float) -> float:
	match phase:
		"dawn":
			return smoothstep(0.0, 1.0, done)
		"dusk":
			return 1.0 - smoothstep(0.0, 1.0, done)
		"night":
			return 0.0
	return 1.0


func show_time(phase: String, done: float, has_power: bool, delta: float) -> void:
	if _air == null:
		return
	for lamp in _lamps:
		lamp.visible = has_power
	var wanted := brightness(phase, done)
	_light = wanted if _light < 0.0 else move_toward(_light, wanted, delta * 0.5)
	var sky := NIGHT_SKY.lerp(_day_sky, _light)
	_air.background_color = sky
	_air.fog_light_color = sky
	_air.fog_density = lerpf(0.016, 0.009, _light)
	_air.ambient_light_energy = _day_ambient * lerpf(0.38, 1.25, _light)
	_sun.light_energy = _day_sun * lerpf(0.22, 1.35, _light)
