@tool
class_name Rack
extends StaticBody3D
## A shelf in the base for one kind of supply. Using it puts away everything of
## that kind you have on you; things are taken off one by one. The node stands
## on the ground, and its front faces +z. The back is closed, so tall shelves
## still hide what someone behind them is doing.

const LEVELS: Array[float] = [0.06, 0.66, 1.26, 1.86]  ## Height of each board's top
const CELL := 0.32  ## Small things take one cell in a row, large ones two
const EDGE := 0.04

@export var kind := "food"
@export var size := Vector3(2.5, 2.42, 0.5)

var _kept: Array = []  # Host only: [item, level, first cell, cells, place]


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_add_shape(self, Vector3(size.x, size.y, 0.04), Vector3(0, size.y / 2.0, 0.02 - size.z / 2.0))
	# Bodies cannot walk into the shelf, but a hand can reach in.
	var front := StaticBody3D.new()
	front.collision_layer = Boards.LAYER_SOLID | 16  # 16 is the walkable map
	front.collision_mask = 0
	_add_shape(front, size, Vector3(0, size.y / 2.0, 0))
	add_child(front)
	var visual := MeshInstance3D.new()
	visual.mesh = Look.mesh("rack", size, Color(0.55, 0.42, 0.3))
	visual.position.y = size.y / 2.0
	add_child(visual)
	for side: float in [1.0, -1.0]:
		var sign := Label3D.new()
		sign.text = "WEAPONS, GEAR" if kind == "weapons" else kind.to_upper()
		sign.font_size = 64
		sign.outline_size = 14
		sign.pixel_size = 0.0035
		sign.modulate = Color(1, 0.95, 0.8)
		sign.double_sided = false
		sign.position = Vector3(0, size.y + 0.14, side * size.z / 2.0)
		sign.rotation.y = 0.0 if side > 0.0 else PI
		add_child(sign)


func accepts(item: Item) -> bool:
	return item.gives == kind or kind == "weapons" and item.gives == "gear"


func prompt(player: Player) -> String:
	var mine := player.belongings().filter(accepts)
	if mine.is_empty():
		return "(This shelf is for %s)" % ("weapons and gear" if kind == "weapons" else kind)
	return "Put %s on the shelf" % (mine[0].label if mine.size() == 1 else "%d things" % mine.size())


func interact(player: Player) -> void:
	for item: Item in player.belongings().filter(accepts):
		var place: Variant = reserve(item)
		if place == null:
			player.noticed.emit("This shelf is full")
			return
		player.put_away(item, place)


## Finds room for a thing. Returns where to put it, or null.
func reserve(item: Item) -> Variant:
	_kept = _kept.filter(func(entry: Array) -> bool:
		return entry[0] != item and entry[0].place == Item.Place.WORLD and entry[0].global_position.distance_to(entry[4]) < 0.1)
	var across := int((size.x - EDGE * 2.0) / CELL)
	var cells := maxi(1, ceili(item.size.x / CELL - 0.01))
	for level: int in ([1, 0, 2, 3] if item.large else [2, 1, 3, 0]):
		for first in across - cells + 1:
			var is_free := _kept.all(func(entry: Array) -> bool:
				return entry[1] != level or first + cells <= entry[2] or first >= entry[2] + entry[3])
			if is_free:
				var spot := Vector3(
					EDGE - size.x / 2.0 + (first + cells / 2.0) * CELL,
					LEVELS[level] + item.size.y / 2.0,
					size.z / 2.0 - 0.02 - item.size.z / 2.0
				)
				var place := global_transform * Transform3D(Basis.IDENTITY, spot)
				_kept.append([item, level, first, cells, place.origin])
				return place
	return null


func _add_shape(body: Node3D, box_size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = box_size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	body.add_child(collision)
