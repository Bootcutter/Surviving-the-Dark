class_name ScriptedInput
extends Node
## Test tool: a client whose commands are set by the test.

var commands := PlayerCommands.new()


func next_commands() -> PlayerCommands:
	var now := commands.rounded()
	commands.interact = false
	commands.drop = false
	return now
