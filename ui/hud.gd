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

const PHASES := {"dawn": "Dawn", "day": "Day", "dusk": "Dusk", "night": "Night"}
const HINTS := {
	"dawn": "The stock is counted", "day": "Search the town for supplies",
	"dusk": "Get back inside and fill the crate", "night": "They are coming. Hold the openings",
}
const REASONS := {
	"flock": "Too many of the people who trusted you are dead.",
	"goal": "You did what you set out to do.", "time": "The last night passed, but the goal was not met.",
	"collapse": "Nobody believed in this place any more.", "nobody_left": "Nobody was left alive.",
}
const CAUSES := {
	"unfed": "people went hungry", "crisis_failed": "crises were not solved",
	"crisis_solved": "crises were solved", "death": "people died",
	"npc_death": "people who lived here died", "spoiled_food": "spoiled food was served", "gathering": "people were gathered",
}

const RESULTS := {
	"loyal": {"win": "YOU WON: the group made it, and so did your secret.", "partial": "HALF A WIN: the group made it, but not your secret.", "loss": "YOU LOST with everyone else."},
	"betrayer": {"win": "YOU WON: they fell, and you got what you wanted.", "loss": "YOU LOST: your betrayal came to nothing."},
}

var inventory: InventoryScreen
var cards: CharacterScreen
var note: SecretNote
var _hand_seen := 0
var _match: Label
var _tasks: Label
var _banner: Label
var _cold: ProgressBar
var _end_shade := ColorRect.new()
var _phase_seen := ""
var _banner_left := 0.0
var _health_seen := 100
var _hits_seen := 0
var _hit_glow := 0.0


func _ready() -> void:
	_end_shade.color = Color(0.02, 0.025, 0.03, 0.88)
	_end_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_shade.visible = false
	add_child(_end_shade)
	_match = _add_label(Vector2(0.5, 0.0), Vector2(-300, 16), 22)
	_tasks = _add_label(Vector2(0.0, 0.0), Vector2(24, 150), 15)
	_tasks.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_banner = _add_label(Vector2(0.5, 0.25), Vector2(-300, 0), 30)
	_cold = _health.duplicate()
	_cold.offset_top = -78.0
	_cold.offset_bottom = -64.0
	_cold.modulate = Color(0.55, 0.75, 1.0)
	_cold.show_percentage = false
	add_child(_cold)
	inventory = InventoryScreen.new()
	inventory.client = client
	add_child(inventory)
	cards = CharacterScreen.new()
	cards.client = client
	cards.leave_pressed.connect(func() -> void: leave_pressed.emit())
	add_child(cards)
	note = SecretNote.new()
	note.client = client
	add_child(note)
	_leave.pressed.connect(func() -> void: leave_pressed.emit())
	if hosting:
		var addresses: Array[String] = []
		for address in IP.get_local_addresses():
			if address.begins_with("192.168.") or address.begins_with("10."):
				addresses.append(address)
		$Controls.text += "\nFriends on your network can join: %s" % ", ".join(addresses)


func _add_label(anchor: Vector2, offset: Vector2, size: int) -> Label:
	var label := Label.new()
	label.anchor_left = anchor.x
	label.anchor_right = anchor.x
	label.anchor_top = anchor.y
	label.anchor_bottom = anchor.y
	label.offset_left = offset.x
	label.offset_top = offset.y
	label.offset_right = offset.x + 600.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 7)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(label)
	return label


func _process(delta: float) -> void:
	var player := client.body
	_open_or_close(player)
	_show_match(delta)
	_show_vitals(player, delta)
	var text := client.notice
	if text.is_empty() and is_instance_valid(client.look_target):
		text = client.look_target.prompt(player)
		if not text.is_empty() and text[0] not in "[(":
			text = "[E] " + text
		if client.look_target is Door and client.look_target.is_locked and client.help_progress > 0:
			text = "Cutting  %d%%" % client.help_progress
	if text.is_empty() and not client.job.is_empty():
		var needs := Jobs.needs(client.job, client.match_state) if client.match_state["running"] else []
		text = Jobs.prompt(client.job, client.match_state, player.find_supply(needs) != null)
		if client.help_progress > 0:
			text = "%d%%" % client.help_progress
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
	var guns: Array[String] = []
	for own: Item in [player.worn.get("shoulder"), player.pistol()]:
		if own != null:
			guns.append("%s  %d rounds%s" % [own.label.capitalize(), own.rounds, "  (in hand)" if own == player.gun_in_hand() else ""])
	if not guns.is_empty():
		_pockets.text = "%s   [Q] %s\n" % ["     ".join(guns), "not for you" if player.traits.has("no_guns") else "switch"] + _pockets.text
	_stamina.max_value = player.tuning["stamina_max"]
	_stamina.value = player.stamina
	_stamina.visible = player.stamina < _stamina.max_value
	var people: Array[String] = []
	for other: int in client.names:
		var who: String = client.characters.get(other, "")
		people.append(client.names[other] + (", " + str(Characters.spec(who)["title"]).to_lower() if not who.is_empty() else ""))
	_players.text = "\n".join(people)
	var is_free := Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	var is_covered := inventory.visible or cards.visible
	if client.source is LocalInput:
		client.source.menu_open = is_covered
	note.is_held = inventory.visible and inventory.is_note_held
	note.update(delta, is_covered)
	_leave.visible = not is_covered and is_free
	# The keys are shown until the match starts, and again while the mouse is free.
	$Controls.visible = not is_covered and not client.match_state["over"] and (is_free or not client.match_state["running"])
	_tasks.offset_top = 150.0 if $Controls.visible else 60.0
	for part: CanvasItem in [_tasks, _banner, _prompt, _pockets, _crosshair]:
		part.modulate.a = 0.0 if is_covered else 1.0


## Tab opens the inventory anywhere, and the use key opens it at the crate.
func _open_or_close(player: Player) -> void:
	if client.hand_number != _hand_seen:
		_hand_seen = client.hand_number
		if inventory.visible:
			inventory.close()
		if client.hand.is_empty() and cards.visible:
			cards.close()
		elif not client.hand.is_empty() and not client.source is BotInput:
			cards.open()
	elif cards.visible and client.hand.is_empty():
		cards.close()
	if cards.visible:
		return
	var is_playing := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and player.mode == Player.Mode.UP
	if is_playing and Input.is_action_just_pressed("characters"):
		if not client.hand.is_empty():
			cards.open()
		elif not client.match_state["running"]:
			client.ask_for_new_cards()
		return
	if inventory.visible:
		if Input.is_action_just_pressed("inventory") or Input.is_action_just_pressed("interact"):
			inventory.close()
	elif is_playing and (
		Input.is_action_just_pressed("inventory")
		or client.job == "JobCrate" and Input.is_action_just_pressed("interact")
	):
		inventory.open()


func _show_match(delta: float) -> void:
	var state := client.match_state
	_cold.visible = state["running"]
	_cold.value = client.warmth
	_banner_left -= delta
	if state["over"]:
		_show_end(state)
		return
	if not state["running"]:
		_tasks.offset_top = 110.0
		var mission: Dictionary = state.get("mission", {})
		_tasks.text = "" if mission.is_empty() else "MISSION  %s\n%s\nThe story hangs on the board by the bell" % [mission["title"], mission["to_win"]]
		_match.text = "Ring the bell in the hall when everyone is here" if client.level.jobs.has("JobBell") else ""
		if not _match.text.is_empty() and state.get("characters", "") != "random":
			_match.text += "\nP  choose who you are" if client.characters.get(client.slot, "").is_empty() else "\nP  be someone else"
		return
	if state["phase"] != _phase_seen:
		_phase_seen = state["phase"]
		_banner.text = "%s of day %d\n%s" % [PHASES[_phase_seen], int(state["day"]), HINTS[_phase_seen]]
		_banner_left = 6.0
	_banner.visible = _banner_left > 0.0
	var left := ceili(client.phase_left)
	_match.text = "Day %d of %d    %s %d:%02d    Morale %d" % [
		int(state["day"]), int(state["days"]), PHASES[state["phase"]], left / 60, left % 60, int(state["morale"])
	]
	var lines: Array[String] = ["GOAL  %s: %s" % [state["goal"], _progress(state)]]
	if state["phase"] != "night":
		lines.append("CRISIS  %s\nPut %s in the crate before night. Things in it: %d" % [
			state["crisis"], NoticeBoard.amounts(state["crisis_needs"]), int(state["crated"])
		])
	lines.append("TONIGHT  %d of %d meals cooked. %s" % [int(state["meals"]), int(state["mouths"]), _heat(state)])
	lines.append("STOCK AT DAWN  %s" % NoticeBoard.amounts(state["counted"]))
	if not client.hint.is_empty():
		lines.append(client.hint)
	if not client.hand.is_empty():
		lines.append("[P] Choose who you are")
	_tasks.text = "\n\n".join(lines)


func _show_end(state: Dictionary) -> void:
	_match.text = ""
	if not _end_shade.visible:
		# What everyone wanted on the left, how it went on the right.
		_end_shade.visible = true
		_tasks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tasks.offset_right = _tasks.offset_left + 500.0
		_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_banner.add_theme_font_size_override("font_size", 24)
		_banner.offset_left = 0.0
		_banner.offset_right = 560.0
	_tasks.text = _secrets_told(state)
	_banner.visible = true
	var lines: Array[String] = ["YOU MADE IT" if state["won"] else "THE COLONY FELL", REASONS.get(state["reason"], ""), state.get("ending", ""), ""]
	for own: Dictionary in state.get("secrets", []):
		if int(own["slot"]) == client.slot:
			lines.append("%s\n" % RESULTS[own["side"]][own["result"]])
	for cause: Array in state.get("causes", []).slice(0, 4):
		lines.append("%+d morale: %s" % [int(cause[1]), CAUSES.get(cause[0], cause[0])])
	lines.append("\nPress Esc and leave to play again")
	_banner.text = "\n".join(lines)


## Who had which secret, once it is over.
func _secrets_told(state: Dictionary) -> String:
	var lines: Array[String] = ["WHAT EVERYONE WANTED"]
	var is_short: bool = state.get("secrets", []).size() > 5  # Or they do not fit
	for one: Dictionary in state.get("secrets", []):
		var slot := int(one["slot"])
		var who: String = client.characters.get(slot, "")
		lines.append("%s%s%s\n%s\n%s %s" % [
			client.names.get(slot, "Someone who left"), ", " + str(Characters.spec(who)["title"]).to_lower() if not who.is_empty() else "",
			"   BETRAYER" if one["side"] == "betrayer" else "", one["title"], "" if is_short else one["task"], "Done." if one["done"] else "Not done."
		])
	return "\n\n".join(lines)


func _progress(state: Dictionary) -> String:
	if state["goal_type"] == "flock":
		return "%d of them alive, and %d must be after the last night" % [int(state["people"]), int(state["people_needed"])]
	if state["goal_type"] == "stockpile":
		return "have %s on the shelves at dawn, after night %d or later" % [NoticeBoard.amounts(state["goal_needs"]), int(state["earliest_night"])]
	var parts: Array[String] = []
	var is_done := true
	for kind: String in state["goal_needs"]:
		var done := int(state["delivered"].get(kind, 0))
		is_done = is_done and done >= int(state["goal_needs"][kind])
		parts.append("%d of %d %s" % [done, int(state["goal_needs"][kind]), kind])
	return "done, now hold one whole night" if is_done else ", ".join(parts)


func _heat(state: Dictionary) -> String:
	if not state["power"]:
		return "The generator is out of fuel"
	if not state["heat"]:
		return "The base cannot be heated"
	return "Fuel lasts until dawn" if int(state["power_days"]) == 1 else "Fuel for %d days" % int(state["power_days"])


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
			_status.text = "You died. You return in %d s" % client.seconds_left if not client.match_state["over"] else ""
