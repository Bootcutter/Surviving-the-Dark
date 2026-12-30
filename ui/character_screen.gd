class_name CharacterScreen
extends Control
## The cards a player was dealt. It only asks; the host decides.

var client: GameClient
var _cards := HFlowContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.03, 0.9)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var rows := VBoxContainer.new()
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	rows.add_theme_constant_override("separation", 14)
	add_child(rows)
	rows.add_child(_text("Who are you?", 30))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(scroll)
	_cards.alignment = FlowContainer.ALIGNMENT_CENTER
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("h_separation", 18)
	_cards.add_theme_constant_override("v_separation", 18)
	scroll.add_child(_cards)
	rows.add_child(_text("Nobody else can be the same person. If you have not chosen %d seconds after the bell, you get a random one." % int(Characters.data()["auto_pick_seconds"]), 14))


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	for card in _cards.get_children():
		card.queue_free()
	for id: String in client.hand:
		var spec := Characters.spec(id)
		_add_card("characters/" + id, spec["title"], spec, client.choose.bind(id), "Choose")
	_add_card("cards/card_back", "Someone", {"later": "Any of those who are left, also from outside your cards."}, client.choose_random, "Take a random one")
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _add_card(picture: String, title: String, spec: Dictionary, chosen: Callable, action: String) -> void:
	var card := PanelContainer.new()
	var height := get_viewport_rect().size.y * 0.52
	card.custom_minimum_size.x = maxf(height * 0.66, 236.0)
	card.add_theme_stylebox_override("panel", InventoryScreen.box_style(Color(0.1, 0.11, 0.125), Color(0.36, 0.38, 0.4)))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	var portrait := TextureRect.new()
	portrait.texture = load("res://art/midjourney/%s.jpg" % picture)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.custom_minimum_size = Vector2(0, height)
	column.add_child(portrait)
	column.add_child(_text(title, 21))
	for part: Array in [["strength", Color(0.66, 0.85, 0.6)], ["weakness", Color(0.95, 0.6, 0.5)], ["later", Color(0.65, 0.67, 0.7)]]:
		var text: String = spec.get(part[0], "")
		if text.is_empty():
			continue
		var label := _text(("Not in the game yet: " if part[0] == "later" and spec.has("traits") else "") + text, 14)
		label.modulate = part[1]
		column.add_child(label)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(space)
	var button := Button.new()
	button.text = action
	button.pressed.connect(chosen)
	column.add_child(button)
	_cards.add_child(card)


func _text(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
