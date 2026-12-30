class_name CharacterScreen
extends Control
## The cards a player was dealt, and all there is to know about the selected
## one. Arrow keys or a click select, Enter or the button chooses. It only asks;
## the host decides.

signal leave_pressed

const ANYONE := ""  ## Stands for a random one
const PLAIN := Color(0.3, 0.32, 0.34)
const SELECTED := Color(1.0, 0.78, 0.35)
const PARTS := {
	"strength": ["Strength", Color(0.66, 0.85, 0.6)], "weakness": ["Weakness", Color(0.95, 0.6, 0.5)],
	"later": ["Not in the game yet", Color(0.62, 0.64, 0.67)],
}

var client: GameClient
var selected := 0

var _ids: Array = []
var _row := HBoxContainer.new()
var _name: Label
var _who: Label
var _story: Label
var _wonder: Label
var _perks := VBoxContainer.new()
var _choose := Button.new()
var _hint: Label
var _large := TextureRect.new()  # Only when the cards are small


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.03, 0.985)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var rows := VBoxContainer.new()
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	rows.add_theme_constant_override("separation", 12)
	add_child(rows)
	rows.add_child(_text("Who are you?", 28))
	var scroll := ScrollContainer.new()  # Only needed when many cards are dealt
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	rows.add_child(scroll)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_theme_constant_override("separation", 10)
	scroll.add_child(_row)
	rows.add_child(_make_details())
	_hint = _text("", 14)
	_hint.modulate = PLAIN * 2.2
	rows.add_child(_hint)
	var leave := Button.new()
	leave.text = "Leave the game"
	leave.focus_mode = Control.FOCUS_NONE
	leave.position = Vector2(20, 16)
	leave.pressed.connect(func() -> void: leave_pressed.emit())
	add_child(leave)


func _make_details() -> Control:
	var box := PanelContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.custom_minimum_size.x = 1080
	box.add_theme_stylebox_override("panel", InventoryScreen.box_style(Color(0.08, 0.09, 0.1), PLAIN))
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 40)
	box.add_child(halves)
	_large.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_large.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_large.custom_minimum_size.x = 210
	halves.add_child(_large)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.3
	halves.add_child(left)
	_name = _text("", 26, true)
	_name.modulate = SELECTED
	_who = _text("", 15, true)
	_story = _text("", 15, true)
	_wonder = _text("", 15, true)
	_wonder.modulate = Color(0.75, 0.72, 0.62)
	for label: Label in [_name, _who, _story, _wonder]:
		left.add_child(label)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	halves.add_child(right)
	_perks.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_perks)
	_choose.focus_mode = Control.FOCUS_NONE
	_choose.custom_minimum_size.y = 44
	_choose.add_theme_font_size_override("font_size", 18)
	_choose.pressed.connect(confirm)
	right.add_child(_choose)
	return box


## Whatever grabs the pointer, it is always there while this screen is.
func _process(_delta: float) -> void:
	if visible and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		select(selected - 1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		select(selected + 1)
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and not event.is_echo():
		confirm()
	elif event.is_action_pressed("ui_cancel") and not _must_choose():
		close()


## Shows the cards, or shows them again after one was replaced.
func open() -> void:
	var before: String = _ids[selected] if visible and selected < _ids.size() else ""
	for card in _row.get_children():
		_row.remove_child(card)
		card.queue_free()
	_ids = client.hand.duplicate()
	_ids.append(ANYONE)
	for i in _ids.size():
		_add_card(i)
	select(maxi(_ids.find(before), 0) if not before.is_empty() else 0)
	_hint.text = "Arrow keys or a click to look at someone, Enter to choose. %s" % (
		"If you have not chosen %d seconds after the bell, you get a random one." % int(Characters.data()["auto_pick_seconds"])
		if _must_choose() else "Esc to stay who you are."
	)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func select(index: int) -> void:
	selected = posmod(index, _ids.size())
	for i in _row.get_child_count():
		var card := _row.get_child(i) as PanelContainer
		var style := InventoryScreen.box_style(Color(0.1, 0.11, 0.125), SELECTED if i == selected else PLAIN)
		style.set_border_width_all(4)
		card.add_theme_stylebox_override("panel", style)
		card.modulate = Color.WHITE if i == selected else Color(0.62, 0.62, 0.62)
	var card_scroll := _row.get_parent() as ScrollContainer
	card_scroll.ensure_control_visible.call_deferred(_row.get_child(selected))
	for perk in _perks.get_children():
		perk.queue_free()
	var id: String = _ids[selected]
	_large.visible = _ids.size() >= 7
	_large.texture = _picture(id)
	if id == ANYONE:
		_name.text = "Someone"
		_who.text = ""
		_story.text = "Any of those who are left, also from outside your cards. Nobody else can be the same person."
		_wonder.text = ""
		_choose.text = "Take a random one"
		return
	var spec := Characters.spec(id)
	_name.text = spec["name"]
	_who.text = "%s, %d" % [spec["title"], int(spec["age"])]
	_story.text = "\n" + str(spec["story"])
	_wonder.text = "\nWhat people wonder: %s" % spec["wonder"]
	_choose.text = "Be %s" % spec["name"]
	for part: String in PARTS:
		if str(spec[part]).is_empty():
			continue
		var heading := _text(PARTS[part][0], 14, true)
		heading.modulate = PARTS[part][1] * Color(0.8, 0.8, 0.8)
		_perks.add_child(heading)
		var text := _text(spec[part], 16, true)
		text.modulate = PARTS[part][1]
		_perks.add_child(text)


func confirm() -> void:
	if _ids[selected] == ANYONE:
		client.choose_random()
	else:
		client.choose(_ids[selected])


func _must_choose() -> bool:
	return str(client.characters.get(client.slot, "")).is_empty()


func _add_card(index: int) -> void:
	var id: String = _ids[index]
	var width := minf(get_viewport_rect().size.y * 0.252, (get_viewport_rect().size.x - 40.0) / _ids.size() - 10.0)
	var height := (width - 8.0) * 1.45
	var card := PanelContainer.new()
	card.custom_minimum_size.x = width
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var portrait := TextureRect.new()
	portrait.texture = _picture(id)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.custom_minimum_size = Vector2(0, height)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(portrait)
	column.add_child(_text("Random" if id == ANYONE else str(Characters.spec(id)["title"]), 17 if _ids.size() < 7 else 12))
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select(index)
			if event.double_click:
				confirm())
	_row.add_child(card)


## Some have no portrait yet.
func _picture(id: String) -> Texture2D:
	var path := "res://art/midjourney/characters/%s.jpg" % id
	return load(path if ResourceLoader.exists(path) else "res://art/midjourney/cards/card_back.jpg")


func _text(text: String, font_size: int, is_left := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if is_left else HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
