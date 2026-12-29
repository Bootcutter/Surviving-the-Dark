extends CanvasLayer
## Crosshair, prompts, stamina, pockets and player list for the local player.

signal leave_pressed

var client: GameClient
var hosting := false

@onready var _prompt: Label = $Prompt
@onready var _pockets: Label = $Pockets
@onready var _stamina: ProgressBar = $Stamina
@onready var _players: Label = $Players
@onready var _leave: Button = $Leave


func _ready() -> void:
	_leave.pressed.connect(func() -> void: leave_pressed.emit())
	if hosting:
		var addresses: Array[String] = []
		for address in IP.get_local_addresses():
			if address.begins_with("192.168.") or address.begins_with("10."):
				addresses.append(address)
		$Controls.text += "\nFriends on your network can join: %s" % ", ".join(addresses)


func _process(_delta: float) -> void:
	var player := client.body
	var text := client.notice
	if text.is_empty() and is_instance_valid(client.look_target):
		text = "[E] " + client.look_target.prompt(player)
	_prompt.text = text
	var labels: Array[String] = []
	for item in player.pockets:
		labels.append(item.label)
	_pockets.text = "Pockets %d/%d  %s" % [
		labels.size(), int(player.tuning["pocket_slots"]), ", ".join(labels)
	]
	if player.carried != null:
		_pockets.text += "\nCarrying %s" % player.carried.label
	_stamina.max_value = player.tuning["stamina_max"]
	_stamina.value = player.stamina
	_stamina.visible = player.stamina < _stamina.max_value
	_players.text = "\n".join(client.names.values())
	_leave.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
