class_name GameServer
extends Node
## Runs the real match. Clients send commands; everything they see comes from here.

const QUEUE_TARGET := 3
const QUEUE_LIMIT := 40
## How many late ticks a player may catch up on. Stops sped-up clients.
const CREDIT_LIMIT := 20.0
const HELLO_TICKS := 300
## Keep reporting an item this long after it stops, in case messages are lost.
const ITEM_REPORT_TICKS := 60
const ITEMS_PER_SNAPSHOT := 40


class Member:
	var peer := 0
	var slot := 0
	var name := ""
	var body: Player
	var queue: Array[PlayerCommands] = []
	var newest_seq := 0
	var done_seq := 0
	var credit := 0.0


var map := "res://maps/test_room.tscn"
var tick := 0
var level: Level
var members: Dictionary[int, Member] = {}  # By peer

var _transport: Transport
var _waiting: Dictionary[int, int] = {}  # Peer to the tick it connected
var _item_places: Array[Transform3D] = []
var _item_moved: Array[int] = []


func _init(transport: Transport) -> void:
	_transport = transport
	transport.peer_joined.connect(func(peer: int) -> void: _waiting[peer] = tick)
	transport.peer_left.connect(_on_peer_left)
	transport.received.connect(_on_received)
	process_physics_priority = -10


func _ready() -> void:
	level = Level.new(map)
	add_child(level.root)
	for item in level.items:
		_item_places.append(item.global_transform)
		_item_moved.append(0)
	for door in level.doors:
		door.swung.connect(_on_door_swung.bind(door))


func _exit_tree() -> void:
	_transport.close()


func _physics_process(delta: float) -> void:
	tick += 1
	_transport.poll()
	for peer: int in _waiting.keys():
		if tick - _waiting[peer] > HELLO_TICKS:
			_waiting.erase(peer)
			_transport.drop_peer(peer)
	for member: Member in members.values():
		_run_commands(member, delta)
	_track_items()
	if tick % Wire.SNAPSHOT_EVERY == 0:
		_send_snapshots()


func _run_commands(member: Member, delta: float) -> void:
	member.credit = minf(member.credit + 1.0, CREDIT_LIMIT)
	var count := 1 if member.queue.size() <= QUEUE_TARGET else 2
	while count > 0 and member.credit >= 1.0 and not member.queue.is_empty():
		var commands: PlayerCommands = member.queue.pop_front()
		member.body.simulate(commands, delta)
		member.body.act(commands)
		member.done_seq = commands.seq
		member.credit -= 1.0
		count -= 1


func _track_items() -> void:
	for i in level.items.size():
		var item := level.items[i]
		if item.place != Item.Place.WORLD:
			continue
		var now := item.global_transform
		var before := _item_places[i]
		var moved := now.origin.distance_squared_to(before.origin) > 0.000001
		if moved or not now.basis.is_equal_approx(before.basis):
			_item_places[i] = now
			_item_moved[i] = tick


func _on_received(peer: int, bytes: PackedByteArray) -> void:
	if bytes.is_empty():
		return
	if bytes[0] == Wire.HELLO and _waiting.has(peer):
		_read_hello(peer, bytes)
	elif bytes[0] == Wire.COMMANDS and members.has(peer):
		_read_commands(members[peer], bytes)


func _read_hello(peer: int, bytes: PackedByteArray) -> void:
	if bytes.size() < 2 or bytes.size() > 2 + Wire.MAX_NAME * 4:
		return
	_waiting.erase(peer)
	if bytes[1] != Wire.VERSION:
		_refuse(peer, "The host has a different version of the game")
		return
	var slot := _free_slot()
	if slot < 0:
		_refuse(peer, "The game is full")
		return
	_add_member(peer, slot, Wire.clean_name(bytes.slice(2).get_string_from_utf8()))


func _read_commands(member: Member, bytes: PackedByteArray) -> void:
	if bytes.size() < 6:
		return
	var buffer := Wire.open(bytes)
	var first_seq := buffer.get_u32()
	var count := buffer.get_u8()
	if count > Wire.COMMANDS_PER_MESSAGE or bytes.size() != 6 + count * PlayerCommands.BYTES:
		return
	for i in count:
		var commands := PlayerCommands.read(buffer)
		commands.seq = first_seq + i
		if commands.seq > member.newest_seq:
			member.newest_seq = commands.seq
			member.queue.append(commands)
	while member.queue.size() > QUEUE_LIMIT:
		member.queue.pop_front()


func _refuse(peer: int, reason: String) -> void:
	var buffer := Wire.start(Wire.REFUSED)
	buffer.put_utf8_string(reason)
	_transport.send(peer, buffer.data_array, true)
	_transport.drop_peer(peer)


func _free_slot() -> int:
	var taken: Array[int] = []
	for member: Member in members.values():
		taken.append(member.slot)
	for slot in Wire.MAX_PLAYERS:
		if slot not in taken:
			return slot
	return -1


func _add_member(peer: int, slot: int, player_name: String) -> void:
	var member := Member.new()
	member.peer = peer
	member.slot = slot
	member.name = player_name
	member.body = (load("res://world/player/player.tscn") as PackedScene).instantiate()
	member.body.position = level.spawns[slot % level.spawns.size()]
	add_child(member.body)
	member.body.item_changed.connect(_on_item_changed)
	member.body.inventory_changed.connect(_send_inventory.bind(member))
	member.body.noticed.connect(_send_notice.bind(member))

	var welcome := Wire.start(Wire.WELCOME)
	welcome.put_u8(slot)
	welcome.put_u32(tick)
	welcome.put_utf8_string(map)
	_transport.send(peer, welcome.data_array, true)
	for other: Member in members.values():
		_transport.send(peer, _joined_message(other), true)
	members[peer] = member
	_send_to_all(_joined_message(member))
	for item in level.items:
		_transport.send(peer, _item_message(item), true)
	for door in level.doors:
		_transport.send(peer, _door_message(door, true), true)


func _on_peer_left(peer: int) -> void:
	_waiting.erase(peer)
	if not members.has(peer):
		return
	var member := members[peer]
	members.erase(peer)
	member.body.drop_everything()
	member.body.queue_free()
	var buffer := Wire.start(Wire.PLAYER_LEFT)
	buffer.put_u8(member.slot)
	_send_to_all(buffer.data_array)


func _joined_message(member: Member) -> PackedByteArray:
	var buffer := Wire.start(Wire.PLAYER_JOINED)
	buffer.put_u8(member.slot)
	buffer.put_utf8_string(member.name)
	return buffer.data_array


## Says where an item is. A pocketed item is only "hidden": who has it is secret.
func _item_message(item: Item) -> PackedByteArray:
	var buffer := Wire.start(Wire.ITEM)
	buffer.put_u16(item.net_id)
	buffer.put_u32(tick)
	buffer.put_u8(item.place)
	var holder := Wire.NOBODY
	if item.place == Item.Place.HELD:
		for member: Member in members.values():
			if member.body.carried == item:
				holder = member.slot
	buffer.put_u8(holder)
	Wire.put_place(buffer, item.global_transform if item.place == Item.Place.WORLD else Transform3D.IDENTITY)
	return buffer.data_array


func _door_message(door: Door, at_once: bool) -> PackedByteArray:
	var buffer := Wire.start(Wire.DOOR)
	buffer.put_u8(door.net_id)
	buffer.put_float(door.target)
	buffer.put_u8(1 if at_once else 0)
	return buffer.data_array


func _on_item_changed(item: Item) -> void:
	_item_moved[item.net_id] = tick
	_item_places[item.net_id] = item.global_transform
	_send_to_all(_item_message(item))


func _on_door_swung(door: Door) -> void:
	_send_to_all(_door_message(door, false))


## Pocket contents go to their owner and nobody else.
func _send_inventory(member: Member) -> void:
	var buffer := Wire.start(Wire.INVENTORY)
	buffer.put_u16(member.body.carried.net_id if member.body.carried != null else Wire.NO_ITEM)
	buffer.put_u8(member.body.pockets.size())
	for item in member.body.pockets:
		buffer.put_u16(item.net_id)
	_transport.send(member.peer, buffer.data_array, true)


func _send_notice(text: String, member: Member) -> void:
	var buffer := Wire.start(Wire.NOTICE)
	buffer.put_utf8_string(text)
	_transport.send(member.peer, buffer.data_array, true)


func _send_to_all(bytes: PackedByteArray) -> void:
	for peer: int in members:
		_transport.send(peer, bytes, true)


func _send_snapshots() -> void:
	var moving: Array[Item] = []
	for item in level.items:
		if item.place == Item.Place.WORLD and tick - _item_moved[item.net_id] < ITEM_REPORT_TICKS:
			moving.append(item)
	if moving.size() > ITEMS_PER_SNAPSHOT:
		moving.sort_custom(func(a: Item, b: Item) -> bool: return _item_moved[a.net_id] > _item_moved[b.net_id])
		moving.resize(ITEMS_PER_SNAPSHOT)
	for member: Member in members.values():
		var buffer := Wire.start(Wire.SNAPSHOT)
		buffer.put_u32(tick)
		buffer.put_u32(member.done_seq)
		member.body.save_state().write(buffer)
		buffer.put_u8(members.size() - 1)
		for other: Member in members.values():
			if other != member:
				buffer.put_u8(other.slot)
				Wire.put_place(buffer, Transform3D(other.body.look_basis(), other.body.global_position))
				buffer.put_u8(1 if other.body.is_crouching else 0)
		buffer.put_u8(moving.size())
		for item in moving:
			buffer.put_u16(item.net_id)
			Wire.put_place(buffer, item.global_transform)
		_transport.send(member.peer, buffer.data_array, false)


func take_sent_bytes() -> int:
	return _transport.take_sent_bytes()


## The match in comparable form, for sync tests.
func summary() -> Dictionary:
	var players := {}
	for member: Member in members.values():
		players[member.slot] = member.body.global_position
	return LevelSummary.make(level, players)
