extends SceneTree
## Turns the downloaded ambientCG packs into the textures the game uses: smaller
## and evened out so that our own colours show.
## Run: godot --headless --path . --script res://art/tools/make_from_packs.gd -- <folder with the unpacked packs>

const TEXTURES := "res://art/textures/"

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
	print("done")
	quit()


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
