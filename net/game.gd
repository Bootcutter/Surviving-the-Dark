class_name Game
extends Node
## Starts the program as a menu, a hosted match, a joined match or a server with
## no player. After "--" on the command line it accepts:
##   --server  --host  --join=ADDRESS  --port=N  --name=TEXT
##   --map=small_town or test_room  --mission=radio_mast (or another in data/group_goals.json)
##   --characters=deal, open or random
##   --betrayers=none, possible or always  --secret=the_buyers (everyone gets that goal, for trying it)
##   --attackers=N  how many are kept alive besides those of the match
##   --speed=N  runs the days N times as fast  --start  begins the match at once
##   --bot=SEED  --delay-ms=N  --loss=PERCENT  --seconds=N  --report-at=N  (tests)

const MAPS := {"small_town": "Small town", "test_room": "Test room"}

var server: GameServer
var map := "small_town"
var mission := ""  ## "" draws one
var betrayers := "possible"
var characters := "deal"
var client: GameClient

var _options: Dictionary[String, String] = {}
var _hud: CanvasLayer
var _menu: Control
var _ticks := 0
var _sent := 0
var _slowest := 0.0
var _busy := 0.0
var _measured := 0
var _frames_before := 0
var _longest_frame := 0.0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=", true, 1)
		_options[parts[0]] = parts[1] if parts.size() > 1 else ""
	if MAPS.has(_options.get("map", "")):
		map = _options["map"]
	elif _options.has("seconds"):
		map = "test_room"
	var player_name: String = _options.get("name", "Player")
	if _options.has("server"):
		if not _start_server([EnetTransport.host(_port(), Wire.MAX_PLAYERS + 4)]):
			push_error("Could not open port %d" % _port())
			get_tree().quit(1)
	elif _options.has("host"):
		host(player_name)
	elif _options.has("join"):
		join(_options["join"], player_name)
	else:
		_show_menu("")


func _process(delta: float) -> void:
	if _ticks > 480:
		_longest_frame = maxf(_longest_frame, delta)
	else:
		_frames_before = Engine.get_frames_drawn()


func _physics_process(_delta: float) -> void:
	if not _options.has("seconds"):
		return
	_ticks += 1
	if server != null and _options.has("start") and _ticks == int(_options.get("start-at", "120")):
		server.start_match()
	if server != null:
		_sent += server.take_sent_bytes()
	if _ticks > 480:
		var spent := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		_slowest = maxf(_slowest, spent)
		_busy += spent
		_measured += 1
	var last := int(_options["seconds"]) * 60
	if _ticks == int(_options.get("report-at", _options["seconds"])) * 60:
		_report()
	if _ticks >= last:
		get_tree().quit()


## Returns false if the port is in use.
func host(player_name: String) -> bool:
	var network := EnetTransport.host(_port(), Wire.MAX_PLAYERS + 4)
	var own := LoopTransport.new()
	if not _start_server([network, own]):
		_show_menu("Port %d is in use. Is another copy already hosting?" % _port())
		return false
	_start_client(own.add_client(), player_name)
	return true


func join(address: String, player_name: String) -> void:
	var transport: Transport = EnetTransport.join(address.strip_edges(), _port())
	if transport == null:
		_show_menu("That address does not work")
		return
	var delay := int(_options.get("delay-ms", "0"))
	var loss := float(_options.get("loss", "0"))
	if delay > 0 or loss > 0.0:
		var random_seed := int(_options.get("bot", "1"))
		transport = BadLineTransport.new(transport, roundi(delay * 0.06), loss / 100.0, random_seed)
	_start_client(transport, player_name)


func leave(reason := "") -> void:
	for node: Node in [client, server, _hud]:
		if node != null:
			node.queue_free()
	if server != null:
		server.get_parent().queue_free()
	client = null
	server = null
	_hud = null
	_show_menu(reason)


func _start_server(parts: Array[Transport]) -> bool:
	if parts[0] == null:
		return false
	_hide_menu()
	server = GameServer.new(JoinedTransports.new(parts))
	server.map = "res://maps/%s.tscn" % map
	server.wanted_mission = _options.get("mission", mission)
	server.character_mode = _options.get("characters", characters)
	server.game.secrets.betrayer_mode = _options.get("betrayers", betrayers)
	server.game.secrets.wanted = _options.get("secret", "")
	var usual := 4 if map == "test_room" else 0
	server.game.speed = clampf(float(_options.get("speed", "1")), 0.1, 100.0)
	server.attackers_wanted = clampi(int(_options.get("attackers", str(usual))), 0, 100)
	# The host's match has its own physics world, apart from the host's view.
	var world := SubViewport.new()
	world.name = "ServerWorld"
	world.own_world_3d = true
	world.size = Vector2i(2, 2)
	world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world.add_child(server)
	add_child(world)
	print("Hosting on UDP port %d" % _port())
	return true


func _start_client(transport: Transport, player_name: String) -> void:
	client = GameClient.new(transport)
	client.player_name = player_name
	if _options.has("bot"):
		var bot := BotInput.new(int(_options["bot"]))
		if _options.has("seconds"):
			bot.active_ticks = (int(_options["seconds"]) - 12) * 60
		client.source = bot
	else:
		client.source = LocalInput.new()
	client.joined.connect(_on_joined)
	client.ended.connect(leave)
	add_child(client)


func _on_joined() -> void:
	_hide_menu()
	client.add_child(client.source)
	if client.source is LocalInput:
		client.source.body = client.body
	client.use_camera()
	_hud = (load("res://ui/hud.tscn") as PackedScene).instantiate()
	_hud.client = client
	_hud.hosting = server != null
	_hud.leave_pressed.connect(leave)
	add_child(_hud)


func _show_menu(message: String) -> void:
	if _options.has("seconds"):
		print("RESULT ", JSON.stringify({"error": message}))
		get_tree().quit(1)
		return
	_hide_menu()
	_menu = (load("res://ui/menu.tscn") as PackedScene).instantiate()
	_menu.game = self
	_menu.message = message
	add_child(_menu)


func _hide_menu() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null


func _port() -> int:
	return int(_options.get("port", str(Wire.DEFAULT_PORT)))


func _report() -> void:
	var result := {"seconds": _ticks / 60.0}
	if server != null:
		result["sent_bytes"] = _sent
		result["attackers"] = server.attackers.size()
		result["tick_ms"] = _busy / maxi(_measured, 1) * 1000.0
		result["slowest_tick_ms"] = _slowest * 1000.0
		result["summary"] = server.summary()
	elif client != null and client.slot >= 0:
		result["slot"] = client.slot
		result["summary"] = client.summary()
		result["attackers"] = client.attackers.size()
		result["corrections"] = client.corrections
		result["largest_correction"] = client.largest_correction
	result["frames_per_second"] = (Engine.get_frames_drawn() - _frames_before) / maxf(_measured / 60.0, 1.0)
	result["longest_frame_ms"] = _longest_frame * 1000.0
	print("RESULT ", JSON.stringify(result))
