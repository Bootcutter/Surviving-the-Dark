@tool
class_name Look
extends RefCounted
## Builds what a block looks like: a textured box, a model from the free packs in
## art/kenney, or a simple model of our own where the packs have none. Only the picture changes. The block keeps its box for collisions, so
## a model should fill that box and never seem to leave a gap you can't use.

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
const KENNEY := "res://art/kenney/"

static var _materials: Dictionary[String, StandardMaterial3D] = {}
static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _cube: Array = []  # One box, stretched for every part that is a box

static var _models: Dictionary[String, Array] = {}

var _parts: Dictionary[Material, Array] = {}
var _frame := Transform3D.IDENTITY
var _moves := false
var _flipped := false
var _repaint: Material  # Replaces the material of the next model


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
		var scene := (load(KENNEY + file + ".glb") as PackedScene).instantiate()
		var parts := []
		_collect(scene, Transform3D.IDENTITY, parts)
		scene.free()
		var bounds := AABB()
		for i in parts.size():
			var points: PackedVector3Array = parts[i][2] * (parts[i][1][Mesh.ARRAY_VERTEX] as PackedVector3Array)
			for point in points:
				bounds = AABB(point, Vector3.ZERO) if bounds == AABB() else bounds.expand(point)
		_models[file] = [parts, bounds]
	return _models[file]


static func _collect(node: Node, place: Transform3D, parts: Array) -> void:
	if node is Node3D:
		place = place * (node as Node3D).transform
	if node is MeshInstance3D:
		var source := (node as MeshInstance3D).mesh
		for i in source.get_surface_count():
			var paint := source.surface_get_material(i).duplicate() as StandardMaterial3D
			if paint.albedo_texture == null:  # Calmer than the pack's bright colours
				var c := paint.albedo_color
				paint.albedo_color = Color.from_hsv(c.h, minf(c.s * 1.25, 1.0), c.v * 0.55)
			paint.metallic = 0.0
			paint.roughness = 0.85
			parts.append([paint, source.surface_get_arrays(i), place])
	for child in node.get_children():
		_collect(child, place, parts)


## Stretches a model to exactly fill a box. quarter turns it first.
func _fit(file: String, at: Vector3, size: Vector3, quarter := 0) -> void:
	var model := _model(file)
	var turn := Basis(Vector3.UP, quarter * PI / 2.0)
	var bounds: AABB = Transform3D(turn, Vector3.ZERO) * (model[1] as AABB)
	var stretch := size / bounds.size
	var place := Transform3D(Basis.from_scale(stretch), at - bounds.get_center() * stretch) * Transform3D(turn, Vector3.ZERO)
	for part: Array in model[0]:
		var spot: Transform3D = place * (part[2] as Transform3D)
		_join(_repaint if _repaint != null else part[0], part[1], spot, spot.basis.inverse().transposed())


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


func _car(size: Vector3, color: Color, variant: int) -> void:
	var s := _lengthwise(size)
	var foot := -s.y / 2.0
	_box("metal", color, Vector3(0, foot + 0.6, 0), Vector3(s.x, 0.52, s.z))
	_box("metal", color, Vector3(-0.15, foot + 1.38, 0), Vector3(1.9, 0.1, s.z * 0.8))
	_box("glass", Color(0.12, 0.15, 0.2), Vector3(-0.15, foot + 1.1, 0), Vector3(2.0, 0.52, s.z * 0.82))
	for end: float in [-1.0, 1.0]:  # Sloping windscreens
		_box("glass", Color(0.12, 0.15, 0.2), Vector3(-0.15 + end * 1.1, foot + 1.07, 0), Vector3(0.08, 0.72, s.z * 0.78), Basis(Vector3.BACK, end * 0.75))
	for x: float in [-1.32, 1.32]:
		for z: float in [-1.0, 1.0]:
			var lie := Basis(Vector3.RIGHT, PI / 2.0)
			_tube("cloth", DARK, Vector3(x, foot + 0.33, z * (s.z / 2.0 - 0.1)), 0.33, 0.24, lie)
			_tube("metal", STEEL, Vector3(x, foot + 0.33, z * (s.z / 2.0 + 0.01)), 0.18, 0.06, lie)
	for end: float in [-1.0, 1.0]:
		_box("metal", DARK, Vector3(end * s.x / 2.0, foot + 0.42, 0), Vector3(0.14, 0.16, s.z * 0.96))
		for z: float in [-0.62, 0.62]:
			_box("glass", Color(0.9, 0.88, 0.75) if end > 0.0 else Color(0.6, 0.1, 0.08), Vector3(end * s.x / 2.0, foot + 0.68, z), Vector3(0.06, 0.15, 0.3))
	_box("snow", SNOW, Vector3(-0.15, foot + 1.5, 0), Vector3(1.94, 0.18, s.z * 0.82))
	_box("snow", SNOW, Vector3(1.55 if variant % 2 else -1.6, foot + 0.9, 0), Vector3(1.0, 0.12, s.z * 0.92))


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
					_box("cloth", tint, at, Vector3(0.28, tall, s.z * 0.4))


func _table(size: Vector3, color: Color, _variant: int) -> void:
	var h := size / 2.0
	_box("wood", color, Vector3(0, h.y - 0.04, 0), Vector3(size.x, 0.08, size.z))
	_box("wood", color * 0.8, Vector3(0, h.y - 0.14, 0), Vector3(size.x - 0.16, 0.12, size.z - 0.16))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box("wood", color * 0.8, Vector3(x * (h.x - 0.09), -0.04, z * (h.z - 0.09)), Vector3(0.09, size.y - 0.08, 0.09))


func _desk(size: Vector3, color: Color, variant: int) -> void:
	_table(size, color, variant)
	_box("wood", color * 0.9, Vector3(size.x / 2.0 - 0.3, -0.05, 0), Vector3(0.42, size.y - 0.2, size.z - 0.14))


func _counter(size: Vector3, color: Color, _variant: int) -> void:
	var s := _lengthwise(size)
	_box("wood", color * 1.1, Vector3(0, -0.04, 0), Vector3(s.x - 0.08, s.y - 0.08, s.z - 0.1))
	_box("metal", STEEL, Vector3(0, s.y / 2.0 - 0.03, 0), Vector3(s.x, 0.06, s.z))
	_doors(s - Vector3(0.08, 0.16, 0.1), color, 0.8)


func _cupboard(size: Vector3, color: Color, _variant: int) -> void:
	var s := _lengthwise(size)
	_box("wood", color, Vector3.ZERO, s)
	_doors(s, color, 0.8)


func _fridge(size: Vector3, _color: Color, _variant: int) -> void:
	_row("furniture/kitchenFridge", size)


func _bunk(size: Vector3, color: Color, variant: int) -> void:
	var s := _lengthwise(size)
	var h := s / 2.0
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box("metal", STEEL * 0.8, Vector3(x * (h.x - 0.03), 0, z * (h.z - 0.03)), Vector3(0.06, s.y, 0.06))
	for y: float in [-h.y + 0.35, h.y - 0.3]:
		_bedding(s, y, color if variant else Color(0.5, 0.42, 0.45))


func _bed(size: Vector3, _color: Color, _variant: int) -> void:
	var s := _lengthwise(size)
	for x: float in [-1.0, 1.0]:
		_box("metal", STEEL, Vector3(x * (s.x / 2.0 - 0.03), 0.08, 0), Vector3(0.05, s.y + 0.16, s.z))
	_bedding(s, s.y / 2.0 - 0.12, Color(0.75, 0.82, 0.85))


func _barrel(size: Vector3, _color: Color, _variant: int) -> void:
	_fit("survival/barrel", Vector3.ZERO, size)


func _stove(size: Vector3, color: Color, _variant: int) -> void:
	var h := size / 2.0
	_box("metal", color, Vector3.ZERO, size)
	_box("metal", DARK, Vector3(0, -0.05, h.z + 0.01), Vector3(size.x * 0.6, size.y * 0.5, 0.05))
	for x: float in [-0.35, 0.35]:
		_tube("metal", DARK, Vector3(x, h.y + 0.02, 0.05), 0.2, 0.05)
	_tube("metal", DARK, Vector3(h.x - 0.2, h.y + 1.2, -h.z + 0.15), 0.09, 2.4)


func _radio(size: Vector3, color: Color, variant: int) -> void:
	_desk(size, color, variant)
	var y := size.y / 2.0
	_box("metal", Color(0.32, 0.38, 0.34), Vector3(-0.2, y + 0.2, 0), Vector3(0.7, 0.4, 0.4))
	_box("glass", Color(0.85, 0.7, 0.35), Vector3(-0.3, y + 0.27, 0.2), Vector3(0.3, 0.12, 0.03))
	for x: float in [-0.35, -0.2, -0.05]:
		_tube("metal", DARK, Vector3(x, y + 0.1, 0.21), 0.04, 0.04, Basis(Vector3.RIGHT, PI / 2.0))
	_tube("metal", STEEL, Vector3(0.1, y + 0.75, -0.1), 0.01, 0.8, Basis(Vector3.BACK, -0.15), -1.0, 6)
	_box("metal", DARK, Vector3(0.4, y + 0.06, 0.1), Vector3(0.1, 0.12, 0.1))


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


func _bin(size: Vector3, color: Color, _variant: int) -> void:
	_box("metal", color * 0.8, Vector3(0, -0.06, 0), size - Vector3(0.1, 0.12, 0.1))
	_box("metal", DARK, Vector3(0, size.y / 2.0 - 0.06, 0), Vector3(size.x, 0.1, size.z))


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


func _panel_door(size: Vector3, color: Color, _variant: int) -> void:
	_box("wood", color * 1.3, Vector3.ZERO, size)
	for y: float in [-0.24, 0.24]:
		_box("wood", color, Vector3(0, y * size.y, 0), Vector3(size.x + 0.02, size.y * 0.38, size.z * 0.7))
	for side: float in [-1.0, 1.0]:
		_box("metal", STEEL, Vector3(side * (size.x / 2.0 + 0.03), -0.02, size.z / 2.0 - 0.1), Vector3(0.05, 0.05, 0.14))


# Base equipment

func _generator(size: Vector3, color: Color, _variant: int) -> void:
	var h := size / 2.0
	_box("metal", DARK, Vector3(0, -h.y + 0.12, 0), Vector3(size.x, 0.24, size.z))
	_box("metal", color, Vector3(-0.35, 0.05, 0), Vector3(size.x - 0.8, size.y - 0.4, size.z - 0.12))
	for i in 7:
		_box("metal", DARK, Vector3(h.x - 0.72 + i * 0.1, -0.05, 0), Vector3(0.04, size.y - 0.55, size.z - 0.25))
	_tube("metal", STEEL, Vector3(-0.35, h.y - 0.1, 0), 0.24, size.x - 1.1, Basis(Vector3.BACK, PI / 2.0))
	_tube("metal", DARK, Vector3(h.x - 0.25, h.y + 0.5, 0.3), 0.08, 1.6)
	for side: float in [-1.0, 1.0]:
		_box("glass", DARK, Vector3(-0.7, 0.2, side * (h.z - 0.05)), Vector3(0.6, 0.35, 0.04))
		_box("metal", Color(0.75, 0.2, 0.15), Vector3(-0.1, 0.2, side * (h.z - 0.05)), Vector3(0.14, 0.14, 0.06))


func _bell(size: Vector3, color: Color, _variant: int) -> void:
	_tube("metal", color, Vector3(0, 0, 0), size.x / 2.0, size.y * 0.8, Basis.IDENTITY, size.x * 0.24)
	_tube("metal", color * 0.85, Vector3(0, -size.y * 0.42, 0), size.x * 0.56, size.y * 0.1)
	_box("metal", DARK, Vector3(-size.x * 0.3, size.y * 0.5, 0), Vector3(size.x * 1.3, 0.06, 0.06))


func _crate(size: Vector3, color: Color, _variant: int) -> void:
	_box("wood", color, Vector3.ZERO, size - Vector3.ONE * minf(0.06, size.y * 0.1))
	var h := size / 2.0
	var beam := clampf(size.y * 0.12, 0.03, 0.1)
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			_box("wood", color * 0.72, Vector3(a * (h.x - beam / 2.0), 0, b * (h.z - beam / 2.0)), Vector3(beam, size.y, beam))
			_box("wood", color * 0.72, Vector3(0, a * (h.y - beam / 2.0), b * (h.z - beam / 2.0)), Vector3(size.x, beam, beam))
			_box("wood", color * 0.72, Vector3(b * (h.x - beam / 2.0), a * (h.y - beam / 2.0), 0), Vector3(beam, beam, size.z))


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
