class_name BotInput
extends Node
## A scripted player for load and sync tests: wanders, crouches, grabs and drops.

## Stops giving commands after this many ticks, so the match can settle.
var active_ticks := -1

var _random := RandomNumberGenerator.new()
var _tick := 0
var _current := PlayerCommands.new()
var _change_at := 0


func _init(random_seed := 1) -> void:
	_random.seed = random_seed


func next_commands() -> PlayerCommands:
	_tick += 1
	var commands := PlayerCommands.new()
	commands.yaw = _current.yaw
	if active_ticks >= 0 and _tick > active_ticks:
		return commands
	if _tick >= _change_at:
		_change_at = _tick + _random.randi_range(15, 90)
		_current.yaw = _random.randf_range(-PI, PI)
		_current.pitch = _random.randf_range(-1.0, 0.1)
		_current.move = Vector2(_random.randf_range(-0.4, 0.4), 1.0)
		_current.sprint = _random.randf() < 0.4
		_current.crouch = _random.randf() < 0.15
	commands.yaw = _current.yaw
	commands.pitch = _current.pitch
	commands.move = _current.move
	commands.sprint = _current.sprint
	commands.crouch = _current.crouch
	commands.interact = _tick % 7 == 0
	commands.use = _tick % 240 < 60
	commands.light = _tick % 60 < 25
	commands.heavy = _tick % 300 > 280
	commands.shove = _tick % 200 > 190
	commands.rifle = _tick % 400 < 200
	commands.drop = _random.randf() < 0.004
	return commands
