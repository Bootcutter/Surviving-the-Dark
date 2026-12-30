@tool
class_name Look
extends RefCounted
## Builds what a block looks like: a textured box, a realistic model from
## art/polyhaven, or a simple model of our own. Only the picture changes. The block
## keeps its box for collisions, so a model should fill that box and never seem to
## leave a gap you can't use.

## Metres covered by one repeat of the texture, roughness, metal.
const SURFACES := {
	"snow": [4.0, 0.95, 0.0], "asphalt": [8.0, 0.9, 0.0], "brick": [1.6, 0.9, 0.0],
	"wood": [2.0, 0.85, 0.0], "plaster": [3.0, 0.95, 0.0], "concrete": [4.0, 0.9, 0.0],
	"sheet": [1.6, 0.6, 0.3], "metal": [1.5, 0.5, 0.4], "tile": [1.6, 0.5, 0.0], "cloth": [0.6, 1.0, 0.0],
	"stone": [2.4, 0.95, 0.0],
}
const SNOW := Color(0.93, 0.95, 1.0)
const DARK := Color(0.16, 0.17, 0.2)
const STEEL := Color(0.6, 0.63, 0.67)
const WOOD := Color(0.62, 0.46, 0.32)
const GOODS: Array[Color] = [
	Color(0.7, 0.3, 0.25), Color(0.35, 0.5, 0.62), Color(0.75, 0.65, 0.35), Color(0.45, 0.55, 0.38), Color(0.72, 0.68, 0.6),
]
const MODELS := "res://art/polyhaven/"

static var _materials: Dictionary[String, StandardMaterial3D] = {}
static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _cube: Array = []  # One box, stretched for every part that is a box

static var _models: Dictionary[String, Array] = {}

var _parts: Dictionary[Material, Array] = {}
var _frame := Transform3D.IDENTITY
var _moves := false
var _flipped := false


## Everything is a little greyer and dirtier than the colour it was given.
static func grim(color: Color) -> Color:
	return Color.from_hsv(color.h, color.s * 0.62, color.v * 0.8, color.a)


## Things that move carry their texture along; the rest share one world grid.
static func material(surface: String, color: Color, moves := false) -> StandardMaterial3D:
	var key := "%s %s %s" % [surface, color.to_html(), moves]
	if not _materials.has(key):
		var result := StandardMaterial3D.new()
		result.albedo_color = grim(color)
		if surface == "glass":
			result.roughness = 0.12
			result.metallic = 0.3
		else:
			var values: Array = SURFACES[surface]
			result.albedo_texture = load("res://art/textures/%s.png" % surface)
			result.normal_enabled = true
			result.normal_texture = load("res://art/textures/%s_bump.png" % surface)
			result.uv1_triplanar = true
			result.uv1_world_triplanar = not moves
			result.uv1_triplanar_sharpness = 8.0
			result.uv1_scale = Vector3.ONE / float(values[0])
			result.roughness = values[1]
			result.metallic = values[2]
			result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_materials[key] = result
	return _materials[key]


## look is a surface, for a plain box, or the name of a model below.
static func mesh(look: String, size: Vector3, color: Color, variant := 0, moves := false, flipped := false) -> ArrayMesh:
	var key := "%s %v %s %d %s %s" % [look, size, color.to_html(), variant, moves, flipped]
	if not _meshes.has(key):
		var builder := Look.new()
		builder._moves = moves
		builder._flipped = flipped
		if SURFACES.has(look):
			builder._box(look, color, Vector3.ZERO, size)
		else:
			builder.call("_" + look, size, color, variant)
		_meshes[key] = builder._finish()
	return _meshes[key]


func _add(surface: String, color: Color, shape: PrimitiveMesh, spot: Transform3D) -> void:
	_append(surface, color, shape.get_mesh_arrays(), spot, spot.basis)


## Straight copying of the lists, because a town has thousands of parts.
func _append(surface: String, color: Color, arrays: Array, spot: Transform3D, turn: Basis) -> void:
	_join(material(surface, color, _moves), arrays, spot, turn)


func _join(paint: Material, arrays: Array, spot: Transform3D, turn: Basis) -> void:
	if not _parts.has(paint):
		_parts[paint] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedVector2Array()]
	var place := _frame * spot
	var part: Array = _parts[paint]
	var first: int = part[0].size()
	part[0].append_array(place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	part[1].append_array(Transform3D(_frame.basis * turn, Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var spots: Variant = arrays[Mesh.ARRAY_TEX_UV]
	if spots is PackedVector2Array:
		part[3].append_array(spots)
	part[3].resize(part[0].size())
	if first == 0:
		part[2] = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
		return
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		part[2].append(index + first)


func _finish() -> ArrayMesh:
	var result := ArrayMesh.new()
	for paint in _parts:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _parts[paint][0]
		arrays[Mesh.ARRAY_NORMAL] = _parts[paint][1]
		arrays[Mesh.ARRAY_TEX_UV] = _parts[paint][3]
		arrays[Mesh.ARRAY_INDEX] = _parts[paint][2]
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(result.get_surface_count() - 1, paint)
	return result


func _box(surface: String, color: Color, at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	if _cube.is_empty():
		_cube = BoxMesh.new().get_mesh_arrays()
	_append(surface, color, _cube, Transform3D(turn * Basis.from_scale(size), at), turn)


func _tube(surface: String, color: Color, at: Vector3, radius: float, height: float, turn := Basis.IDENTITY, top := -1.0, sides := 12) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius if top < 0.0 else top
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 0
	_add(surface, color, shape, Transform3D(turn, at))


## Turns the work so that the longer side runs along x. Returns the turned size.
func _lengthwise(size: Vector3) -> Vector3:
	if size.x >= size.z:
		return size
	_frame = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	return Vector3(size.z, size.y, size.x)


# Models from the packs

## Every part of a pack model as [material, arrays, place], and its outer box.
static func _model(file: String) -> Array:
	if not _models.has(file):
		var source := load(MODELS + file + ".res") as ArrayMesh
		var parts := []
		for i in source.get_surface_count():
			parts.append([_painted(source.surface_get_name(i)), source.surface_get_arrays(i), Transform3D.IDENTITY])
		_models[file] = [parts, source.get_aabb()]
	return _models[file]


static func _painted(picture: String) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	if not ResourceLoader.exists(MODELS + picture + ".jpg"):  # The bulb of the lamp
		paint.albedo_color = Color(0.9, 0.75, 0.5)
		paint.emission_enabled = true
		paint.emission = Color(1.0, 0.7, 0.35)
		paint.emission_energy_multiplier = 2.0
		return paint
	paint.albedo_color = Color(0.68, 0.68, 0.7)
	paint.albedo_texture = load(MODELS + picture + ".jpg")
	paint.normal_enabled = true
	paint.normal_texture = load(MODELS + picture + "_bump.jpg")
	paint.roughness = 0.82
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return paint


## Stretches a model to exactly fill a box. quarter turns it first.
func _fit(file: String, at: Vector3, size: Vector3, quarter := 0) -> void:
	var model := _model(file)
	var turn := Basis(Vector3.UP, quarter * PI / 2.0)
	var bounds: AABB = Transform3D(turn, Vector3.ZERO) * (model[1] as AABB)
	var stretch := size / bounds.size
	var place := Transform3D(Basis.from_scale(stretch), at - bounds.get_center() * stretch) * Transform3D(turn, Vector3.ZERO)
	for part: Array in model[0]:
		var spot: Transform3D = place * (part[2] as Transform3D)
		_join(part[0], part[1], spot, spot.basis.inverse().transposed())


## Stacks copies in every direction, for crates.
func _fill(file: String, size: Vector3) -> void:
	var s := _lengthwise(size)
	var own: Vector3 = (_model(file)[1] as AABB).size
	var count := (s / own).round().max(Vector3.ONE)
	var each := s / count
	for x in int(count.x):
		for y in int(count.y):
			for z in int(count.z):
				_fit(file, (Vector3(x, y, z) + Vector3.ONE * 0.5) * each - s / 2.0, each * Vector3(0.98, 1.0, 0.98), 0 if (x + y) % 2 else 2)


## Fills a long box with as many copies as keep the model's own shape best.
func _row(file: String, size: Vector3, double := false) -> void:
	var s := _lengthwise(size)
	var own: Vector3 = (_model(file)[1] as AABB).size
	var count := maxi(1, roundi(s.x / (own.x * s.y / own.y)))
	var deep := s.z / 2.0 if double else s.z
	for i in count:
		var x := (i + 0.5) * s.x / count - s.x / 2.0
		for side: float in ([-1.0, 1.0] if double else [1.0 if not _flipped else -1.0]):
			_fit(file, Vector3(x, 0, side * deep / 2.0 if double else 0.0), Vector3(s.x / count, s.y, deep), 0 if side > 0.0 else 2)


## The model already holds the roof, so it stands taller than its box.
func _house(size: Vector3, color: Color, variant: int) -> void:
	var h := size / 2.0
	variant %= 3
	_box(["wood", "brick", "plaster"][variant], color, Vector3.ZERO, size)
	_box("snow", SNOW, Vector3(0, -h.y + 0.12, 0), Vector3(size.x + 0.5, 0.24, size.z + 0.5))
	var floors := 2 if size.y > 6.0 else 1
	for side in 4:
		_frame = Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO)
		var width := size.x if side % 2 == 0 else size.z
		var out := h.z if side % 2 == 0 else h.x
		for level in floors:
			var y := -h.y + 1.7 + level * 2.9
			for i in 3:
				var x := (i - 1) * width * 0.31
				if i == 1 and level == 0 and side == variant:
					_box("wood", Color(0.85, 0.85, 0.82), Vector3(x, -h.y + 1.1, out), Vector3(1.2, 2.2, 0.12))
					_box("wood", Color(0.4, 0.28, 0.2), Vector3(x, -h.y + 1.05, out + 0.03), Vector3(0.98, 2.1, 0.12))
					_box("concrete", STEEL, Vector3(x, -h.y + 0.15, out + 0.1), Vector3(1.6, 0.3, 0.36))
					continue
				_box("wood", Color(0.88, 0.88, 0.85), Vector3(x, y, out), Vector3(1.4, 1.5, 0.12))
				_box("glass", Color(0.13, 0.17, 0.22), Vector3(x, y, out + 0.02), Vector3(1.16, 1.26, 0.12))
				_box("snow", SNOW, Vector3(x, y - 0.75, out + 0.08), Vector3(1.5, 0.1, 0.24))
				if (i * 5 + side * 3 + level + variant) % 4 == 0:  # Boarded up
					for board in 3:
						_box("wood", WOOD, Vector3(x, y - 0.42 + board * 0.42, out + 0.1), Vector3(1.6, 0.24, 0.05), Basis(Vector3.BACK, 0.12 * (board - 1)))
				else:
					_box("wood", Color(0.88, 0.88, 0.85), Vector3(x, y, out + 0.05), Vector3(0.07, 1.26, 0.1))


## Drawn by the house below it.
func _fence(size: Vector3, color: Color, _variant: int) -> void:
	var s := _lengthwise(size)
	var count := roundi(s.x / 0.25)
	for i in count:
		var tall := s.y - (0.12 if i % 3 == 1 else 0.0)
		_box("wood", color * (1.15 if i % 2 else 1.4), Vector3((i + 0.5) / count * s.x - s.x / 2.0, (tall - s.y) / 2.0, 0), Vector3(0.24, tall, 0.05))
	for y: float in [-0.55, 0.55]:
		_box("wood", color, Vector3(0, y, 0), Vector3(s.x, 0.1, s.z))


func _pine(size: Vector3, _color: Color, variant: int) -> void:
	var foot := -size.y / 2.0
	_tube("wood", Color(0.42, 0.32, 0.26), Vector3(0, foot + 1.2, 0), size.x / 2.0, 2.4, Basis.IDENTITY, -1.0, 8)
	var tall := size.y + variant % 3 * 0.9
	for i in 4:
		var radius := 2.0 - i * 0.42
		var y := foot + 1.9 + i * (tall - 2.4) / 4.0
		_tube("cloth", Color(0.2, 0.33, 0.27), Vector3(0, y + 0.8, 0), radius, 1.9, Basis.IDENTITY, 0.12, 9)
		_tube("snow", SNOW, Vector3(0, y + 1.22, 0), radius * 0.68, 1.26, Basis.IDENTITY, 0.08, 9)


func _car(size: Vector3, _color: Color, variant: int) -> void:
	_fit("covered_car", Vector3.ZERO, _lengthwise(size), 1 if variant % 2 else 3)


## Two rows back to back, so nobody can look through.
func _shelf(size: Vector3, color: Color, variant: int) -> void:
	var s := _lengthwise(size)
	var foot := -s.y / 2.0
	_box("wood", color * 0.75, Vector3.ZERO, Vector3(s.x, s.y, 0.04))
	var bays := maxi(1, roundi(s.x / 1.6))
	for i in bays + 1:
		_box("metal", STEEL, Vector3((float(i) / bays - 0.5) * (s.x - 0.06), 0, 0), Vector3(0.06, s.y, s.z))
	var levels := maxi(2, roundi(s.y / 0.55))
	var dice := RandomNumberGenerator.new()
	dice.seed = variant * 97 + int(s.x * 10.0)
	for level in levels + 1:
		var y := foot + 0.08 + level * (s.y - 0.1) / levels
		_box("wood", color, Vector3(0, y, 0), Vector3(s.x, 0.04, s.z))
		if level == levels:
			break
		for i in int(s.x / 0.42):  # Mostly picked clean
			for side: float in [-1.0, 1.0]:
				if dice.randf() > 0.3:
					continue
				var tall := dice.randf_range(0.14, 0.32)
				var at := Vector3((i + 0.6) * 0.42 - s.x / 2.0, y + 0.02 + tall / 2.0, side * s.z * 0.26)
				var tint := GOODS[dice.randi() % GOODS.size()]
				if dice.randf() < 0.4:
					_tube("metal", tint, at, minf(0.08, s.z * 0.2), tall, Basis.IDENTITY, -1.0, 8)
				else:
					_fit("cardboard_box_01", at, Vector3(0.36, tall, s.z * 0.44), 1)


## Open at the front, for rack.gd, which puts real things on it.
func _rack(size: Vector3, color: Color, _variant: int) -> void:
	var foot := -size.y / 2.0
	_box("wood", color * 0.75, Vector3(0, 0, 0.02 - size.z / 2.0), Vector3(size.x, size.y, 0.04))
	for side: float in [-1.0, 1.0]:
		_box("metal", STEEL, Vector3(side * (size.x - 0.05) / 2.0, 0, 0), Vector3(0.05, size.y, size.z))
	for top in Rack.LEVELS:
		_box("wood", color, Vector3(0, foot + top - 0.02, 0), Vector3(size.x, 0.04, size.z))
	_box("wood", color, Vector3(0, -foot - 0.02, 0), Vector3(size.x, 0.04, size.z))


func _table(size: Vector3, _color: Color, _variant: int) -> void:
	_row("painted_wooden_table", size)


func _desk(size: Vector3, _color: Color, _variant: int) -> void:
	_row("metal_office_desk", size)


func _counter(size: Vector3, _color: Color, _variant: int) -> void:
	_row("painted_wooden_cabinet", size)


func _cupboard(size: Vector3, color: Color, _variant: int) -> void:
	var s := _lengthwise(size)
	_box("wood", color, Vector3.ZERO, s)
	_doors(s, color, 0.8)


func _bunk(size: Vector3, color: Color, variant: int) -> void:
	var s := _lengthwise(size)
	for y: float in [-0.25, 0.25]:
		_fit("old_bed_frame", Vector3(0, y * s.y, 0), Vector3(s.x, s.y / 2.0, s.z), 1)
		_bedding(s, (y - 0.05) * s.y, color if variant % 2 else Color(0.5, 0.42, 0.45))


func _bed(size: Vector3, _color: Color, _variant: int) -> void:
	var s := _lengthwise(size)
	_fit("old_bed_frame", Vector3(0, 0.1, 0), s + Vector3(0, 0.2, 0), 1)
	_bedding(s, s.y * 0.05, Color(0.75, 0.82, 0.85))


func _barrel(size: Vector3, _color: Color, _variant: int) -> void:
	_fit("barrel_01", Vector3.ZERO, size)


func _stove(size: Vector3, _color: Color, _variant: int) -> void:
	_row("barrel_stove", size)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.25, 0.07, 0.02)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.32, 0.06)
	var coals := CylinderMesh.new()
	coals.top_radius = size.z * 0.4
	coals.bottom_radius = coals.top_radius
	coals.height = 0.04
	for side: float in [-0.25, 0.25]:
		_join(glow, coals.get_mesh_arrays(), Transform3D(Basis.IDENTITY, Vector3(side * size.x, size.y * 0.3, 0)), Basis.IDENTITY)


func _radio(size: Vector3, color: Color, variant: int) -> void:
	_desk(size, color, variant)
	_fit("vintage_radio_transceiver", Vector3(0, size.y / 2.0 + 0.24, 0), Vector3(0.72, 0.48, 0.48), 2 if _flipped else 0)


# Our own buildings and landmarks

func _flat_roof(size: Vector3, color: Color, _variant: int) -> void:
	_box("concrete", color, Vector3.ZERO, size)
	_box("snow", SNOW, Vector3(0, size.y / 2.0 + 0.1, 0), Vector3(size.x - 0.2, 0.2, size.z - 0.2))


func _post(size: Vector3, color: Color, _variant: int) -> void:
	_tube("metal", color, Vector3.ZERO, minf(size.x, size.z) / 2.0, size.y)


func _tank(size: Vector3, color: Color, _variant: int) -> void:
	var radius := size.x / 2.0
	_tube("sheet", color, Vector3.ZERO, radius, size.y, Basis.IDENTITY, -1.0, 24)
	for y: float in [-0.4, 0.0, 0.4]:
		_tube("metal", color * 0.8, Vector3(0, y * size.y, 0), radius + 0.08, 0.2, Basis.IDENTITY, -1.0, 24)
	_tube("snow", SNOW, Vector3(0, size.y / 2.0 + radius * 0.22, 0), radius + 0.15, radius * 0.45, Basis.IDENTITY, 0.3, 24)


func _stack(size: Vector3, color: Color, _variant: int) -> void:
	var radius := size.x / 2.0
	_tube("brick", color, Vector3.ZERO, radius, size.y, Basis.IDENTITY, radius * 0.72, 20)
	_tube("concrete", STEEL, Vector3(0, size.y / 2.0, 0), radius * 0.82, 0.7, Basis.IDENTITY, -1.0, 20)


func _mast(size: Vector3, color: Color, _variant: int) -> void:
	var h := size / 2.0
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box("metal", color, Vector3(x * (h.x - 0.06), 0, z * (h.z - 0.06)), Vector3(0.12, size.y, 0.12))
	for i in 5:
		var y := -h.y + (i + 0.5) * size.y / 5.0
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI / 2.0)
			_box("metal", color, Vector3(0, y, 0) + turn * Vector3(0, 0, h.z - 0.06), Vector3(size.x * 1.35, 0.08, 0.06), turn * Basis(Vector3.BACK, 0.75 if i % 2 else -0.75))


# Street

func _pump(size: Vector3, color: Color, _variant: int) -> void:
	var h := size / 2.0
	_box("concrete", STEEL, Vector3(0, -h.y + 0.08, 0), Vector3(size.x + 0.3, 0.16, size.z + 0.3))
	_box("metal", color, Vector3.ZERO, size)
	for side: float in [-1.0, 1.0]:
		_box("glass", DARK, Vector3(side * h.x, 0.4, 0), Vector3(0.04, 0.35, 0.7))
		_box("metal", DARK, Vector3(side * (h.x + 0.05), -0.05, 0.35), Vector3(0.1, 0.3, 0.12))
		_tube("cloth", DARK, Vector3(side * (h.x + 0.06), -0.35, 0.2), 0.03, 0.7, Basis(Vector3.RIGHT, 0.5))
	_box("metal", Color(0.85, 0.85, 0.82), Vector3(0, h.y - 0.1, 0), Vector3(size.x + 0.08, 0.2, size.z + 0.08))


func _bin(size: Vector3, _color: Color, _variant: int) -> void:
	_row("metal_trash_can", size)


# Furniture

func _cabinet(size: Vector3, color: Color, _variant: int) -> void:
	var s := _lengthwise(size)
	_box("metal", color, Vector3.ZERO, s)
	_doors(s, color, 0.65)


## Door panels with handles along both long sides, since either can face out.
func _doors(s: Vector3, color: Color, width: float) -> void:
	var count := maxi(1, roundi(s.x / width))
	var each := s.x / count
	for i in count:
		for side: float in [-1.0, 1.0]:
			var at := Vector3((i + 0.5) * each - s.x / 2.0, 0, side * (s.z / 2.0 + 0.005))
			_box("metal", color * 1.12, at, Vector3(each - 0.05, s.y - 0.08, 0.03))
			_box("metal", DARK, at + Vector3(each * 0.33, 0, side * 0.025), Vector3(0.03, 0.16, 0.03))


func _bench(size: Vector3, color: Color, _variant: int) -> void:
	_box("wood", color, Vector3(0, size.y / 2.0 - 0.04, 0), Vector3(size.x, 0.08, size.z))
	for x: float in [-0.38, 0.38]:
		_box("metal", DARK, Vector3(x * size.x, -0.04, 0), Vector3(0.08, size.y - 0.08, size.z * 0.8))


func _tin(size: Vector3, color: Color, _variant: int) -> void:
	var radius := minf(size.x, size.z) / 2.0
	_tube("cloth", color, Vector3.ZERO, radius, size.y * 0.84, Basis.IDENTITY, -1.0, 14)
	for y: float in [-0.46, 0.46]:
		_tube("metal", STEEL, Vector3(0, y * size.y, 0), radius * 1.04, size.y * 0.08, Basis.IDENTITY, -1.0, 14)


func _carton(size: Vector3, _color: Color, _variant: int) -> void:
	_fit("cardboard_box_01", Vector3.ZERO, size)


func _first_aid(size: Vector3, color: Color, _variant: int) -> void:
	_box("metal", color, Vector3.ZERO, size)
	for arm: Vector2 in [Vector2(0.45, 0.14), Vector2(0.14, 0.45)]:
		_box("cloth", Color(0.7, 0.1, 0.08), Vector3(0, size.y / 2.0, 0), Vector3(size.z * arm.x, 0.012, size.z * arm.y))
	_box("metal", DARK, Vector3(0, 0, size.z / 2.0), Vector3(size.x * 0.3, 0.03, 0.02))


func _jerrycan(size: Vector3, color: Color, _variant: int) -> void:
	var body := size.y * 0.84
	_box("metal", color, Vector3(0, body / 2.0 - size.y / 2.0, 0), Vector3(size.x, body, size.z))
	for side: float in [-1.0, 1.0]:
		for turn: float in [-0.7, 0.7]:
			_box("metal", color * 0.8, Vector3(0, -size.y * 0.08, side * size.z / 2.0), Vector3(size.x * 0.8, 0.03, 0.015), Basis(Vector3.BACK, turn))
	_box("metal", color * 0.8, Vector3(-size.x * 0.1, size.y * 0.47, 0), Vector3(size.x * 0.5, size.y * 0.06, 0.03))
	for x: float in [-0.32, 0.12]:
		_box("metal", color * 0.8, Vector3(x * size.x, size.y * 0.4, 0), Vector3(0.03, size.y * 0.14, 0.03))
	_tube("metal", DARK, Vector3(size.x * 0.36, size.y * 0.42, 0), 0.03, size.y * 0.16)


func _panel_door(size: Vector3, color: Color, _variant: int) -> void:
	_box("wood", color * 1.3, Vector3.ZERO, size)
	for y: float in [-0.24, 0.24]:
		_box("wood", color, Vector3(0, y * size.y, 0), Vector3(size.x + 0.02, size.y * 0.38, size.z * 0.7))
	for side: float in [-1.0, 1.0]:
		_box("metal", STEEL, Vector3(side * (size.x / 2.0 + 0.03), -0.02, size.z / 2.0 - 0.1), Vector3(0.05, 0.05, 0.14))


func _steel_door(size: Vector3, color: Color, _variant: int) -> void:
	_box("metal", color, Vector3.ZERO, size)
	for side: float in [-1.0, 1.0]:
		var face := side * (size.x / 2.0 + 0.015)
		for y: float in [-0.36, 0.0, 0.36]:
			_box("metal", color * 0.75, Vector3(face, y * size.y, 0), Vector3(0.03, 0.16, size.z - 0.06))
		for z: float in [-0.44, 0.44]:
			_box("metal", color * 0.75, Vector3(face, 0, z * size.z), Vector3(0.03, size.y - 0.06, 0.1))
		_box("metal", STEEL, Vector3(side * (size.x / 2.0 + 0.06), -0.02, size.z / 2.0 - 0.16), Vector3(0.05, 0.3, 0.05))


# Base equipment

func _generator(size: Vector3, _color: Color, _variant: int) -> void:
	_fit("portable_generator", Vector3.ZERO, size)


func _bell(size: Vector3, color: Color, _variant: int) -> void:
	_tube("metal", color, Vector3(0, 0, 0), size.x / 2.0, size.y * 0.8, Basis.IDENTITY, size.x * 0.24)
	_tube("metal", color * 0.85, Vector3(0, -size.y * 0.42, 0), size.x * 0.56, size.y * 0.1)
	_box("metal", DARK, Vector3(-size.x * 0.3, size.y * 0.5, 0), Vector3(size.x * 1.3, 0.06, 0.06))


func _crate(size: Vector3, _color: Color, _variant: int) -> void:
	_fill("wooden_crate_01", size)


func _roof(size: Vector3, _color: Color, variant: int) -> void:
	var s := _lengthwise(size)
	var rise := s.z * 0.27
	_box("wood", Color(0.5, 0.42, 0.36), Vector3.ZERO, Vector3(s.x - 0.3, s.y, s.z - 0.3))
	var gable := PrismMesh.new()
	gable.size = Vector3(s.z - 0.8, rise - 0.1, s.x - 0.8)
	_add("wood", Color(0.62, 0.55, 0.48), gable, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, s.y / 2.0 + rise / 2.0 - 0.05, 0)))
	var tilt := atan2(rise, s.z / 2.0)
	var slope := Vector2(rise, s.z / 2.0).length() + 0.12
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.RIGHT, side * tilt)
		var middle := Vector3(0, s.y / 2.0 + rise / 2.0, side * s.z / 4.0)
		_box("wood", Color(0.34, 0.27, 0.25), middle, Vector3(s.x, 0.14, slope), turn)
		_box("snow", SNOW, middle + turn * Vector3(0, 0.15, 0), Vector3(s.x - 0.06, 0.2, slope - 0.04), turn)
	if variant != 0:
		var at := Vector3(s.x * 0.28, rise * 0.9 + 0.2, s.z * 0.12)
		_box("brick", Color(0.6, 0.36, 0.3), at, Vector3(0.8, 1.8, 0.8))
		_box("snow", SNOW, at + Vector3(0, 0.95, 0), Vector3(0.9, 0.14, 0.9))


func _bedding(s: Vector3, y: float, color: Color) -> void:
	_box("metal", STEEL * 0.8, Vector3(0, y - 0.1, 0), Vector3(s.x, 0.06, s.z))
	_box("cloth", Color(0.85, 0.83, 0.78), Vector3(0, y, 0), Vector3(s.x - 0.08, 0.16, s.z - 0.06))
	_box("cloth", color, Vector3(0.22, y + 0.04, 0), Vector3(s.x * 0.68, 0.14, s.z - 0.02))
	_box("cloth", Color(0.92, 0.91, 0.88), Vector3(-s.x / 2.0 + 0.3, y + 0.12, 0), Vector3(0.34, 0.1, s.z * 0.62))


func _school_desk(size: Vector3, _color: Color, _variant: int) -> void:
	_row("schooldesk_01", size)


func _crowbar(size: Vector3, _color: Color, _variant: int) -> void:
	_fit("crowbar_01", Vector3.ZERO, size)


## Folded, as it lies in town.
func _coat(size: Vector3, color: Color, _variant: int) -> void:
	_box("cloth", color, Vector3(0, -size.y * 0.2, 0), Vector3(size.x, size.y * 0.6, size.z))
	_box("cloth", color * 0.8, Vector3(0, size.y * 0.25, 0), Vector3(size.x * 0.86, size.y * 0.4, size.z * 0.8))
	_box("cloth", color * 1.5, Vector3(0, size.y * 0.42, -size.z * 0.3), Vector3(size.x * 0.6, size.y * 0.16, size.z * 0.25))


## Faces -z, with a cage in front of the face.
func _helmet(size: Vector3, color: Color, _variant: int) -> void:
	var dome := SphereMesh.new()
	dome.radius = 0.5
	dome.height = 1.0
	dome.radial_segments = 16
	dome.rings = 8
	_add("metal", color, dome, Transform3D(Basis.from_scale(Vector3(size.x, size.y * 0.95, size.z * 0.92)), Vector3(0, size.y * 0.1, size.z * 0.04)))
	for i in 4:
		_box("metal", STEEL, Vector3(0, -size.y * (0.05 + i * 0.14), -size.z * 0.5), Vector3(size.x * 0.75, 0.008, 0.008))
	for x: float in [-0.36, -0.12, 0.12, 0.36]:
		_box("metal", STEEL, Vector3(x * size.x, -size.y * 0.24, -size.z * 0.5), Vector3(0.008, size.y * 0.5, 0.008))


## Lies along x, with the muzzle at +x.
func _rifle(size: Vector3, color: Color, _variant: int) -> void:
	var lying := Basis(Vector3.BACK, PI / 2.0)
	_tube("metal", DARK, Vector3(size.x * 0.2, size.z * 0.12, 0), 0.013, size.x * 0.6, lying)
	_box("metal", DARK, Vector3(-size.x * 0.12, size.z * 0.1, 0), Vector3(size.x * 0.2, 0.045, 0.04))
	_box("wood", color, Vector3(size.x * 0.05, size.z * 0.0, 0), Vector3(size.x * 0.5, 0.04, 0.045))
	_box("wood", color, Vector3(-size.x * 0.34, -size.z * 0.12, 0), Vector3(size.x * 0.32, 0.085, 0.045), Basis(Vector3.BACK, 0.12))
	_box("metal", STEEL, Vector3(-size.x * 0.14, size.z * 0.12, 0.045), Vector3(0.015, 0.015, 0.07))
	_box("cloth", color * 0.7, Vector3(0, -size.z * 0.42, 0), Vector3(size.x * 0.75, 0.012, 0.03), Basis(Vector3.BACK, 0.05))


## Lies along x, with the jaws at +x.
func _bolt_cutters(size: Vector3, color: Color, _variant: int) -> void:
	for side: float in [-1.0, 1.0]:
		_box("metal", color, Vector3(-size.x * 0.15, 0, side * size.z * 0.28), Vector3(size.x * 0.7, size.y * 0.6, 0.025), Basis(Vector3.UP, side * 0.1))
		_box("metal", STEEL, Vector3(size.x * 0.36, 0, side * size.z * 0.14), Vector3(size.x * 0.26, size.y * 0.8, 0.035), Basis(Vector3.UP, side * 0.25))


## Lies along x, with the muzzle at +x.
func _pistol(size: Vector3, color: Color, _variant: int) -> void:
	_box("metal", color, Vector3(0, size.y * 0.3, 0), Vector3(size.x, size.y * 0.3, size.z * 0.8))
	_box("metal", color * 0.7, Vector3(-size.x * 0.32, -size.y * 0.15, 0), Vector3(size.x * 0.26, size.y * 0.7, size.z * 0.75), Basis(Vector3.BACK, -0.2))
	_box("metal", color, Vector3(-size.x * 0.05, -size.y * 0.05, 0), Vector3(size.x * 0.22, size.y * 0.05, size.z * 0.3))


func _hanging_lamp(size: Vector3, _color: Color, _variant: int) -> void:
	_fit("hanging_industrial_lamp", Vector3.ZERO, size)
