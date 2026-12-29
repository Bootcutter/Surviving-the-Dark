extends SceneTree
## Turns the downloaded packs into the textures the game uses: smaller, evened
## out so that our own colours show, and with calmer, wintry palettes.
## Run: godot --headless --path . --script res://art/tools/make_from_packs.gd -- <folder with the unpacked packs>

const TEXTURES := "res://art/textures/"
const KENNEY := "res://art/kenney/"
const PALETTES := {
	"houses": "city-kit-suburban", "cars": "car-kit", "survival": "survival-kit", "winter": "holiday-kit",
}
const WALLS: Array[Color] = [Color(0.66, 0.73, 0.82), Color(0.68, 0.75, 0.66), Color(0.86, 0.77, 0.58), Color(0.76, 0.52, 0.44)]

var _packs := ""


func _initialize() -> void:
	_packs = OS.get_cmdline_user_args()[0]
	# Name, source, how much colour stays, brightness aimed for
	_surface("wood", "Planks037A", 0.35, 0.72)
	_surface("plaster", "PaintedPlaster017", 0.3, 0.88)
	_surface("concrete", "Concrete034", 0.3, 0.8)
	_surface("stone", "Bricks076C", 0.25, 0.7)
	_surface("snow", "Snow010A", 0.6, 0.95)
	_street()
	for folder: String in PALETTES:
		var palette := _open("%s/Models/GLB format/Textures/colormap.png" % PALETTES[folder])
		_repaint(palette, func(c: Color) -> Color: return Color.from_hsv(c.h, c.s * 0.75, c.v * (0.7 if folder == "survival" else 0.9)))
		palette.save_png(KENNEY + folder + "/Textures/colormap.png")
	for person: String in ["survivorMaleB", "survivorFemaleA"]:
		var skin := _open("animated-characters-survivors/Skins/%s.png" % person)
		skin.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		_repaint(skin, _natural)
		skin.save_png(KENNEY + "people/%s.png" % person)
	for i in WALLS.size():
		var town := _open("city-kit-suburban/Models/GLB format/Textures/colormap.png")
		_repaint(town, _winter.bind(WALLS[i]))
		town.save_png(KENNEY + "houses/town%d.png" % i)
	print("done")
	quit()


## Skin in the pack is bright orange and red; this brings it closer to life.
static func _natural(c: Color) -> Color:
	if c.s > 0.35 and (c.h < 0.08 or c.h > 0.95):
		return Color.from_hsv(0.055, c.s * 0.72, minf(c.v * 1.02, 0.92))
	return c


## Green roofs and bushes become snow; white walls get the street's colour.
static func _winter(c: Color, wall: Color) -> Color:
	if c.s > 0.3 and c.h > 0.35 and c.h < 0.5:
		return Color(0.9, 0.93, 0.98).lerp(Color(0.72, 0.79, 0.9), clampf((0.85 - c.v) * 2.0, 0.0, 1.0))
	if c.s < 0.2 and c.v > 0.7:
		return wall * c.v
	return Color.from_hsv(c.h, c.s * 0.7, c.v * 0.85)


func _open(file: String) -> Image:
	var image := Image.load_from_file(_packs.path_join(file))
	image.convert(Image.FORMAT_RGB8)
	return image


func _source(pack: String, kind: String) -> Image:
	var image := _open("%s/%s_1K-JPG_%s.jpg" % [pack, pack, kind])
	image.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	return image


func _repaint(image: Image, change: Callable) -> void:
	for y in image.get_height():
		for x in image.get_width():
			image.set_pixel(x, y, change.call(image.get_pixel(x, y)))


func _evened(pack: String, saturation: float, brightness: float) -> Image:
	var image := _source(pack, "Color")
	var sum := 0.0
	for y in range(0, 512, 4):
		for x in range(0, 512, 4):
			sum += image.get_pixel(x, y).v
	var gain := brightness / (sum / (128.0 * 128.0))
	_repaint(image, func(c: Color) -> Color: return Color.from_hsv(c.h, c.s * saturation, minf(c.v * gain, 1.0)))
	return image


func _surface(surface: String, pack: String, saturation: float, brightness: float) -> void:
	_evened(pack, saturation, brightness).save_png(TEXTURES + surface + ".png")
	_source(pack, "NormalGL").save_png(TEXTURES + surface + "_bump.png")


## Real asphalt with drifts of snow blown over it.
func _street() -> void:
	var road := _evened("Asphalt025C", 0.5, 0.36)
	var snow := _evened("Snow010A", 0.6, 0.88)
	var bump := _source("Asphalt025C", "NormalGL")
	var soft := _source("Snow010A", "NormalGL")
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.009
	noise.fractal_octaves = 5
	var drifts := noise.get_seamless_image(512, 512)
	for y in 512:
		for x in 512:
			var cover := smoothstep(0.52, 0.66, drifts.get_pixel(x, y).r)
			road.set_pixel(x, y, road.get_pixel(x, y).lerp(snow.get_pixel(x, y), cover * 0.9))
			bump.set_pixel(x, y, bump.get_pixel(x, y).lerp(soft.get_pixel(x, y), cover))
	road.save_png(TEXTURES + "asphalt.png")
	bump.save_png(TEXTURES + "asphalt_bump.png")
