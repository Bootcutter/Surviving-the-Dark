@tool
class_name Item
extends RigidBody3D
## Something a player can take. Small items go in a hidden pocket; a large one
## is held in both hands, and gear is worn, where everyone can see it.

enum Place { WORLD, HELD, HIDDEN, WORN }

@export var label := "Item"
@export var large := false
@export var size := Vector3(0.2, 0.2, 0.2)
@export var color := Color(0.8, 0.6, 0.3)
@export var look := ""  ## A model from look.gd, or empty to pick one by size
@export var gives := ""  ## The kind of supply this counts as in the stockroom
@export var amount := 1

var text := ""  ## What it is like
var spoiled_text := ""
var icon := ""  ## Its picture in art/midjourney/items, if it has one
var wear := ""  ## The slot it is worn in: body, head or shoulder
var warmth_factor := 1.0  ## How much slower the cold bites
var damage_factor := 1.0  ## How much of a hit gets through
var gun := ""  ## rifle or pistol, if it can be fired
var tool := ""  ## What it can be used for, such as cutters
var fits := ""  ## The gun these rounds are for
var is_issued := false  ## Someone had it from the start. Only the host knows
var rounds := 0  ## Only the host and the owner know

## Secret: clients are only told this about things they have themselves.
var spoiled := false


## False on clients, where the host decides where items are.
var simulated := true
var place := Place.WORLD
var net_id := 0


static func create(spec: Dictionary) -> Item:
	var item := Item.new()
	item.label = spec["label"]
	item.gives = spec["gives"]
	item.amount = int(spec["amount"])
	item.large = spec["large"]
	item.size = Vector3(spec["size"][0], spec["size"][1], spec["size"][2])
	item.color = Color(spec["color"][0], spec["color"][1], spec["color"][2])
	item.look = spec["look"]
	item.text = spec.get("text", "")
	item.spoiled_text = spec.get("spoiled_text", "")
	item.icon = spec.get("icon", "")
	item.wear = spec.get("wear", "")
	item.warmth_factor = spec.get("warmth_factor", 1.0)
	item.damage_factor = spec.get("damage_factor", 1.0)
	item.gun = spec.get("gun", "")
	item.tool = spec.get("tool", "")
	item.fits = spec.get("fits", "")
	item.rounds = int(spec.get("rounds", 0))
	return item


func _ready() -> void:
	if look.is_empty():
		look = ("barrel" if size.y > size.x else "crate") if large else "tin"
	BoxParts.build(self, size, color, Vector3.ZERO, look, 0, true)
	_set_solid(place == Place.WORLD)
	if Engine.is_editor_hint() or not simulated:
		freeze = true
	if not simulated:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func prompt(_player: Player) -> String:
	return ("Take %s" if not wear.is_empty() else "Carry %s" if large else "Take %s") % label


func interact(player: Player) -> void:
	player.take(self)


func pick_up(new_place: Place) -> void:
	place = new_place
	freeze = true
	visible = place != Place.HIDDEN
	_set_solid(false)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func put_down(spot: Transform3D) -> void:
	place = Place.WORLD
	global_transform = spot
	if not simulated:
		visible = true
		_set_solid(true)
		return
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	reset_physics_interpolation()
	visible = true
	_set_solid(true)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = false


## Puts it down so that nothing moves it, as on a shelf.
func rest(spot: Transform3D) -> void:
	put_down(spot)
	freeze = true


func _set_solid(solid: bool) -> void:
	var own_layer := Player.LAYER_LARGE_ITEM if large else Player.LAYER_SMALL_ITEM
	collision_layer = own_layer if solid else 0
	collision_mask = 13 | Boards.LAYER_SOLID if solid else 0  # World, large and small items
