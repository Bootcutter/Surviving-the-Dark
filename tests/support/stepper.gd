class_name Stepper
extends Node
## Test tool: runs one player directly, without a network.

var commands := PlayerCommands.new()
var _player: Player


func _init(player: Player) -> void:
	_player = player


func _physics_process(delta: float) -> void:
	_player.simulate(commands, delta)
	_player.act(commands)
	commands.interact = false
	commands.drop = false
