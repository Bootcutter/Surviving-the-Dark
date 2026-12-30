@tool
class_name NoticeBoard
extends Node3D
## A board on the wall with what everyone may know about the match. Its front
## faces +z. Only the picture; the host never needs it.

const LETTERS := {"crisis": 52, "stock": 52, "mission": 46, "rules": 34}

@export_enum("crisis", "stock", "mission", "rules") var shows := "crisis"
@export var size := Vector2(2.2, 1.35)

var _title: Label3D  # Made in _ready, or they would leak from a board that is never shown
var _text: Label3D


func _ready() -> void:
	var panel := MeshInstance3D.new()
	panel.mesh = Look.mesh("wood", Vector3(size.x, size.y, 0.05), Color(0.16, 0.14, 0.12))
	add_child(panel)
	_title = Label3D.new()
	_text = Label3D.new()
	for label: Label3D in [_title, _text]:
		label.double_sided = false
		label.pixel_size = 0.0022
		label.font_size = 50 if label == _title else int(LETTERS[shows])
		label.outline_size = 0
		label.width = (size.x - 0.2) / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		label.modulate = Color(0.95, 0.82, 0.5) if label == _title else Color(0.92, 0.9, 0.84)
		add_child(label)
	_title.position = Vector3(0, size.y / 2.0 - 0.08, 0.035)
	_text.position = Vector3(0, size.y / 2.0 - 0.34, 0.035)
	show_state({"running": false})


func show_state(state: Dictionary) -> void:
	var lines := lines_for(shows, state)
	_title.text = lines[0]
	_text.text = "\n".join(lines.slice(1))


static func lines_for(what: String, state: Dictionary) -> Array[String]:
	if what == "rules":
		var house := MatchRules.load_data("house_rules")
		var lines: Array[String] = [house["title"]]
		for line: String in house["lines"]:
			lines.append(line.format(MatchRules.load_data("match")).replace(".0 ", " "))
		lines.append(house["betrayers"].get(state.get("betrayers", ""), ""))
		return lines
	if what == "mission":
		var mission: Dictionary = state.get("mission", {})
		return [str(mission.get("title", "")).to_upper(), mission.get("story", ""), " ", "To win: %s" % mission.get("to_win", "")]
	if not state.get("running", false):
		return ["TODAY'S CRISIS" if what == "crisis" else "STOCK", "Ring the bell to start"]
	if what == "stock":
		var stock: Array[String] = ["COUNTED AT DAWN"]
		for kind: String in state["counted"]:
			stock.append("%s   %d" % [kind.capitalize(), int(state["counted"][kind])])
		if int(state.get("counted_spoiled", 0)) > 0:
			stock.append("Spoiled food   %d" % int(state["counted_spoiled"]))
		return stock
	if state["phase"] == "night":
		return ["TODAY'S CRISIS", "The crate is closed until dawn"]
	return [
		str(state["crisis"]).to_upper(), str(state["crisis_text"]),
		"Needs before dark: %s" % amounts(state["crisis_needs"]),
		"Things in the crate: %d" % int(state["crated"]),
	]


static func amounts(of: Dictionary) -> String:
	var parts: Array[String] = []
	for kind: String in of:
		var number := int(of[kind])
		parts.append("%d %s" % [number, kind.trim_suffix("s") if number == 1 else kind])
	return ", ".join(parts)
