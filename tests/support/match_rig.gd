class_name MatchRig
extends RefCounted
## Test tool: a host and any number of clients in one program, each with its own
## physics world, joined by slow and lossy lines.

var server: GameServer
var clients: Array[GameClient] = []
var hub := LoopTransport.new()
var messages: Array = []  ## Every [client number, bytes] a client received

var _tree: SceneTree
var _worlds: Array[SubViewport] = []


func _init(tree: SceneTree, map := "res://maps/test_room.tscn") -> void:
	_tree = tree
	server = GameServer.new(hub)
	server.map = map
	server.supply_seed = 5
	server.picks_for_the_slow = false
	_add_world(server)


func add_client(source: Node, delay_ticks := 0, loss := 0.0) -> GameClient:
	var number := clients.size()
	var line := BadLineTransport.new(hub.add_client(), delay_ticks, loss, number + 1)
	line.received.connect(
		func(_peer: int, bytes: PackedByteArray) -> void: messages.append([number, bytes])
	)
	var client := GameClient.new(line)
	client.player_name = "Player %d" % number
	client.source = source
	client.add_child(source)
	clients.append(client)
	_add_world(client)
	return client


func close() -> void:
	for world in _worlds:
		world.queue_free()


func _add_world(node: Node) -> void:
	var world := SubViewport.new()
	world.own_world_3d = true
	world.size = Vector2i(2, 2)
	world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world.add_child(node)
	_tree.root.add_child(world)
	_worlds.append(world)
