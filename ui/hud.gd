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
@onready var _health: ProgressBar = $Health
@onready var _hurt: ColorRect = $Hurt
@onready var _status: Label = $Status
@onready var _crosshair: ColorRect = $Crosshair

var _health_seen := 100
var _hits_seen := 0
var _hit_glow := 0.0


func _ready() -> void:
	_leave.pressed.connect(func() -> void: leave_pressed.emit())
	if hosting:
		var addresses: Array[String] = []
		for address in IP.get_local_addresses():
			if address.begins_with("192.168.") or address.begins_with("10."):
				addresses.append(address)
		$Controls.text += "\nFriends on your network can join: %s" % ", ".join(addresses)


func _process(delta: float) -> void:
	var player := client.body
	_show_vitals(player, delta)
	var text := client.notice
	if text.is_empty() and is_instance_valid(client.look_target):
		text = client.look_target.prompt(player)
		if not text.is_empty() and not text.begins_with("["):
			text = "[E] " + text
	if text.is_empty() and client.can_search:
		text = "[Hold E] Search"
		if client.help_progress > 0:
			text = "Searching  %d%%" % client.help_progress
	if not client.helpable.is_empty():
		text = "[Hold E] Help %s up" % client.helpable
		if client.help_progress > 0:
			text += "  %d%%" % client.help_progress
	_prompt.text = text if player.mode == Player.Mode.UP else ""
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


func _show_vitals(player: Player, delta: float) -> void:
	_health.value = client.health
	if client.health < _health_seen:
		_hurt.color.a = 0.4
	_health_seen = client.health
	_hurt.color.a = move_toward(_hurt.color.a, 0.18 if player.mode != Player.Mode.UP else 0.0, delta)
	if client.hits != _hits_seen:
		_hits_seen = client.hits
		_hit_glow = 1.0
	_hit_glow = move_toward(_hit_glow, 0.0, 4.0 * delta)
	_crosshair.color = Color(1, 1, 1, 0.8).lerp(Color(1.0, 0.45, 0.2, 1.0), _hit_glow)
	_crosshair.scale = Vector2.ONE * (1.0 + _hit_glow * 1.5)
	match player.mode:
		Player.Mode.UP:
			_status.text = ""
		Player.Mode.DOWN:
			_status.text = "You are down. A friend can help you up: %d s" % client.seconds_left
			if client.help_progress > 0:
				_status.text = "You are being helped up: %d%%" % client.help_progress
		Player.Mode.DEAD:
			_status.text = "You died. You return in %d s" % client.seconds_left
