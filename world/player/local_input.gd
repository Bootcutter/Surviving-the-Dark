class_name LocalInput
extends Node
## Turns this computer's keyboard and mouse into player commands.

const MOUSE_SENSITIVITY_KEY := "mouse_sensitivity"

var yaw := 0.0
var pitch := 0.0
var menu_open := false  ## A screen that needs the pointer is open
var _sensitivity := 0.002
var _rifle := false  # Whether they want the rifle in their hands
var _wait_for_release := false  # The click that grabs the mouse is not a strike


func _ready() -> void:
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/player.json"))
	_sensitivity = tuning[MOUSE_SENSITIVITY_KEY]
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if menu_open:
		return  # A click there must not grab the mouse
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		var turn: Vector2 = event.screen_relative * _sensitivity
		yaw = wrapf(yaw - turn.x, -PI, PI)
		pitch = clampf(pitch - turn.y, -Player.MAX_PITCH, Player.MAX_PITCH)
	elif event is InputEventMouseButton and event.pressed and not captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_wait_for_release = true
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func next_commands() -> PlayerCommands:
	var commands := PlayerCommands.new()
	commands.yaw = yaw
	commands.pitch = pitch
	commands.crouch = Input.is_action_pressed("crouch")
	if Input.is_action_just_pressed("switch_weapon") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rifle = not _rifle
	commands.rifle = _rifle
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return commands
	commands.move = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	commands.sprint = Input.is_action_pressed("sprint")
	commands.interact = Input.is_action_just_pressed("interact")
	commands.use = Input.is_action_pressed("interact")
	commands.shove = Input.is_action_pressed("shove")
	if _wait_for_release:
		_wait_for_release = Input.get_mouse_button_mask() != 0
	else:
		commands.light = Input.is_action_pressed("strike_light")
		commands.heavy = Input.is_action_pressed("strike_heavy")
	commands.drop = Input.is_action_just_pressed("drop")
	return commands
