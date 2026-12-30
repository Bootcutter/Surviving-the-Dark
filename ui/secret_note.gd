class_name SecretNote
extends PanelContainer
## A folded note with your own secret goal. It opens by itself when you get it,
## and later while a key is held, so that nobody reads it over your shoulder.
## It looks the same for everyone, whichever side they are on.

var client: GameClient
var is_held := false  ## Held open with the mouse in the inventory

var _left := -1.0  # Seconds it stays open by itself; under 0 before it was dealt
var _title := Label.new()
var _story := Label.new()
var _task := Label.new()
var _progress := Label.new()


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(470, 0)
	var paper := InventoryScreen.box_style(Color(0.78, 0.74, 0.64), Color(0.55, 0.5, 0.4))
	paper.set_content_margin_all(24)
	add_theme_stylebox_override("panel", paper)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var sizes := {_title: 24, _story: 16, _task: 18, _progress: 15}
	for label: Label in sizes:
		label.add_theme_font_size_override("font_size", sizes[label])
		label.add_theme_color_override("font_color", Color(0.13, 0.11, 0.09))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(label)


## Call every frame. It waits while something else covers the screen.
func update(delta: float, is_covered: bool) -> void:
	var note := client.secret
	if note.is_empty() or client.match_state["over"]:
		visible = false
		return
	if _left < 0.0:
		_left = float(Secrets.data()["note_seconds"])
	var opens_itself := _left > 0.0 and not is_covered
	if opens_itself:
		_left = maxf(_left - delta, 0.0)
	visible = is_held or opens_itself or not is_covered and Input.is_action_pressed("secret")
	if not visible:
		return
	_title.text = note["title"]
	_story.text = note["story"]
	_task.text = note["task"]
	var lines: Array[String] = []
	for line: Array in note["progress"]:
		lines.append("%s: %s" % [line[0], "done" if line[1] >= line[2] else "%d of %d" % [int(line[1]), int(line[2])]])
	_progress.text = "%s\n\nOnly you can see this. Hold N to read it again." % "\n".join(lines)
	reset_size()
	position = (get_viewport_rect().size - size) / 2.0
