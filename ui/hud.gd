extends CanvasLayer
## Crosshair, prompts, stamina and pockets for the local player.

@export var player: Player

@onready var _prompt: Label = $Prompt
@onready var _pockets: Label = $Pockets
@onready var _stamina: ProgressBar = $Stamina


func _process(_delta: float) -> void:
	var text := player.notice
	if text.is_empty() and player.look_target != null:
		text = "[E] " + player.look_target.prompt(player)
	_prompt.text = text
	var names: Array[String] = []
	for item in player.pockets:
		names.append(item.label)
	_pockets.text = "Pockets %d/%d  %s" % [
		names.size(), int(player.tuning["pocket_slots"]), ", ".join(names)
	]
	if player.carried != null:
		_pockets.text += "\nCarrying %s" % player.carried.label
	_stamina.value = player.stamina
	_stamina.max_value = player.tuning["stamina_max"]
	_stamina.visible = player.stamina < _stamina.max_value
