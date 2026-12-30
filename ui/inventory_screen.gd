class_name InventoryScreen
extends Control
## What you have on you. Drag things to the ground, or into the crate when you
## stand at it. It only asks; the host decides.

var client: GameClient
var _slots: Array[Slot] = []
var _worn: Dictionary[String, Slot] = {}
var _crate: Target
var _crate_text: Label
var _notice: Label
var is_note_held := false
var _folded: PanelContainer  # The secret note
var _about: Label  # What the thing under the mouse is like


## A plain box, brighter around things that react to the mouse.
static func box_style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)
	return style


## Its picture, or null. A spoiled tin has its own, seen only by who holds it.
static func picture_of(item: Item) -> Texture2D:
	if item == null or item.icon.is_empty():
		return null
	return load("res://art/midjourney/items/%s.jpg" % ("spoiled_tin" if item.spoiled else item.icon))


## Shows one thing, which can be dragged.
class Slot extends PanelContainer:
	signal dropped(item: Item)

	var item: Item = null
	var accepts: Callable  ## Which things may be dropped here
	var empty_text := ""
	var is_under_mouse := false
	var _label := Label.new()
	var _picture := TextureRect.new()

	func _init(text: String) -> void:
		empty_text = text
		custom_minimum_size = Vector2(150, 118)
		add_theme_stylebox_override("panel", InventoryScreen.box_style(Color(0.13, 0.14, 0.16), Color(0.35, 0.36, 0.38)))
		mouse_entered.connect(func() -> void: is_under_mouse = true)
		mouse_exited.connect(func() -> void: is_under_mouse = false)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_label.size_flags_vertical = Control.SIZE_FILL
		_label.add_theme_constant_override("outline_size", 6)
		_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_label.add_theme_font_size_override("font_size", 14)
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_picture)
		add_child(_label)

	func show_item(new_item: Item) -> void:
		item = new_item
		_label.text = empty_text if item == null else item.label
		_picture.texture = InventoryScreen.picture_of(item)
		if item != null and item.spoiled:
			_label.text += "\nsmells off"
		_label.self_modulate = Color(0.75, 0.85, 0.35) if item != null and item.spoiled else Color.WHITE
		_label.modulate.a = 0.4 if item == null else 1.0
		mouse_default_cursor_shape = Control.CURSOR_ARROW if item == null else Control.CURSOR_DRAG

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Item and accepts.is_valid() and accepts.call(data)

	func _drop_data(_at: Vector2, data: Variant) -> void:
		dropped.emit(data)

	func _get_drag_data(_at: Vector2) -> Variant:
		if item == null:
			return null
		var picture := InventoryScreen.picture_of(item)
		if picture != null:
			var card := TextureRect.new()
			card.texture = picture
			card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			card.size = Vector2(84, 84)
			card.modulate.a = 0.85
			set_drag_preview(card)
			return item
		var shown := Label.new()
		shown.text = item.label
		shown.add_theme_font_size_override("font_size", 20)
		shown.add_theme_constant_override("outline_size", 8)
		shown.add_theme_color_override("font_outline_color", Color.BLACK)
		set_drag_preview(shown)
		return item


## A place to drop things.
class Target extends PanelContainer:
	signal dropped(item: Item)

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Item

	func _drop_data(_at: Vector2, data: Variant) -> void:
		dropped.emit(data)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 48)
	middle.add_child(columns)

	var mine := VBoxContainer.new()
	mine.add_theme_constant_override("separation", 10)
	columns.add_child(mine)
	mine.add_child(_text("IN YOUR HANDS  everyone can see it", 15))
	_add_slots(mine, 1, "Empty hands", 1)
	mine.add_child(_text("POCKETS  only you know", 15))
	_add_slots(mine, int(client.body.tuning["pocket_slots"]), "Empty", 2)

	_slots[0].accepts = func(item: Item) -> bool: return item in client.body.gear()
	_slots[0].dropped.connect(func(item: Item) -> void: client.move_item(item, Wire.Move.HANDS))
	mine.add_child(_text("WORN  everyone can see it", 15))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	mine.add_child(row)
	var names := {"body": "Coat", "head": "Helmet", "shoulder": "Sling"}
	for place in Player.WEAR_SLOTS:
		var slot := Slot.new(names[place])
		slot.custom_minimum_size.x = 97
		slot.accepts = func(item: Item) -> bool: return item == client.body.carried and item.wear == place
		slot.dropped.connect(func(item: Item) -> void: client.move_item(item, Wire.Move.WEAR))
		_worn[place] = slot
		row.add_child(slot)

	var out := VBoxContainer.new()
	out.add_theme_constant_override("separation", 14)
	columns.add_child(out)
	_crate = _add_target(out, Vector2(360, 200), Wire.Move.CRATE)
	_crate_text = _text("", 17)
	_crate.add_child(_crate_text)
	var ground := _add_target(out, Vector2(360, 90), Wire.Move.GROUND)
	ground.add_child(_text("Drag here to put it on the ground", 17))
	_folded = PanelContainer.new()
	_folded.add_theme_stylebox_override("panel", box_style(Color(0.78, 0.74, 0.64), Color(0.55, 0.5, 0.4)))
	_folded.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var folded_text := _text("A folded note. Hold the mouse here to read your secret", 15)
	folded_text.add_theme_color_override("font_color", Color(0.13, 0.11, 0.09))
	_folded.add_child(folded_text)
	_folded.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			is_note_held = event.pressed)
	out.add_child(_folded)
	_about = _text("", 16)
	_about.custom_minimum_size = Vector2(360, 96)
	out.add_child(_about)
	_notice = _text("", 18)
	out.add_child(_notice)
	out.add_child(_text("Tab or Esc to close", 14))


## The slots from the first, then hands and pockets in order.
func _process(_delta: float) -> void:
	if not visible:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var body := client.body
	if body.mode != Player.Mode.UP:
		close()
		return
	_slots[0].show_item(body.carried)
	for i in range(1, _slots.size()):
		_slots[i].show_item(body.pockets[i - 1] if i <= body.pockets.size() else null)
	for place in _worn:
		_worn[place].show_item(body.worn.get(place))
	_folded.visible = not client.secret.is_empty()
	_crate.visible = client.job == "JobCrate"
	var state := client.match_state
	if _crate.visible:
		_crate_text.text = "CRISIS CRATE\n%s\n\nNeeds %s\nThings in it: %d\n\nDrag here to put it in. You cannot take it back." % [
			state["crisis"], NoticeBoard.amounts(state["crisis_needs"]), int(state["crated"])
		]
	_notice.text = client.notice
	_about.text = ""
	for slot: Slot in _slots + _worn.values():
		if slot.item != null and slot.is_under_mouse:
			_about.text = slot.item.spoiled_text if slot.item.spoiled and not slot.item.spoiled_text.is_empty() else slot.item.text


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	is_note_held = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _add_slots(to: Container, count: int, empty_text: String, columns: int) -> void:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	to.add_child(grid)
	for i in count:
		var slot := Slot.new(empty_text)
		if columns == 1:
			slot.custom_minimum_size.x = 310
		_slots.append(slot)
		grid.add_child(slot)


func _add_target(to: Container, target_size: Vector2, move: Wire.Move) -> Target:
	var target := Target.new()
	target.custom_minimum_size = target_size
	target.add_theme_stylebox_override("panel", box_style(Color(0.2, 0.15, 0.1), Color(0.65, 0.5, 0.3)))
	target.dropped.connect(func(item: Item) -> void: client.move_item(item, move))
	to.add_child(target)
	return target


func _text(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
