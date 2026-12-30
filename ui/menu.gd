extends Control
## Start screen: host a match or join a friend's.

const BETRAYERS := {"possible": "Betrayer: maybe, from 3 players", "always": "Betrayer: always", "none": "Betrayer: none"}
const CHARACTERS := {"deal": "Characters: choose 1 of 3", "open": "Characters: open pick", "random": "Characters: fully random"}
const SETTINGS := "user://menu.cfg"

var game: Game
var message := ""

@onready var _name: LineEdit = %Name
@onready var _address: LineEdit = %Address
@onready var _message: Label = %Message


func _ready() -> void:
	var settings := ConfigFile.new()
	settings.load(SETTINGS)
	_name.text = settings.get_value("menu", "name", "")
	_name.max_length = Wire.MAX_NAME
	_address.text = settings.get_value("menu", "address", "")
	_message.text = message
	for map: String in Game.MAPS:
		%Map.add_item(Game.MAPS[map])
	%Map.selected = Game.MAPS.keys().find(game.map)
	%Mission.add_item("Mission: surprise us")
	var goals := MatchRules.load_data("group_goals")
	for id: String in MatchRules.ready_goals():
		%Mission.add_item("Mission: " + str(goals[id]["title"]))
		if id == game.mission:
			%Mission.selected = %Mission.item_count - 1
	for mode: String in BETRAYERS:
		%Betrayers.add_item(BETRAYERS[mode])
	%Betrayers.selected = BETRAYERS.keys().find(game.betrayers)
	for mode: String in CHARACTERS:
		%Characters.add_item(CHARACTERS[mode])
	%Characters.selected = CHARACTERS.keys().find(game.characters)
	%Host.pressed.connect(_on_host)
	%Join.pressed.connect(_on_join)
	%Quit.pressed.connect(get_tree().quit)


func _on_host() -> void:
	_save()
	game.map = Game.MAPS.keys()[%Map.selected]
	game.mission = "" if %Mission.selected == 0 else MatchRules.ready_goals()[%Mission.selected - 1]
	game.betrayers = BETRAYERS.keys()[%Betrayers.selected]
	game.characters = CHARACTERS.keys()[%Characters.selected]
	game.host(_name.text)


func _on_join() -> void:
	if _address.text.strip_edges().is_empty():
		_message.text = "Type the host's address first"
		return
	_save()
	_message.text = "Joining..."
	%Background.texture = load("res://art/midjourney/screens/lobby.jpg")
	%Host.disabled = true
	%Join.disabled = true
	game.join(_address.text, _name.text)


func _save() -> void:
	var settings := ConfigFile.new()
	settings.set_value("menu", "name", _name.text)
	settings.set_value("menu", "address", _address.text)
	settings.save(SETTINGS)
