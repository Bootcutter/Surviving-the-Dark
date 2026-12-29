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
const ITEMS_PER_SNAPSHOT := 20
const NAVIGATION_LAYER := 16
## The furthest back a strike may look, in ticks. Half a second.
const REWIND_LIMIT := 30
const USE_GRACE := 10
## How far each side of a wall attackers line up to pass an opening.
const LINK_REACH := 0.9
## Metres an attacker walks around to avoid tearing down boards.
const BOARDS_DETOUR := 10.0


class Member:
	var peer := 0
	var slot := 0
	var name := ""
	var body: Player
	var queue: Array[PlayerCommands] = []
	var newest_seq := 0
	var done_seq := 0
	var credit := 0.0
	var left := 0.0  # Seconds until a downed player dies, or a dead one returns
	var helped := 0.0  # Progress of being helped up, 0 to 1
	var helping: Member = null
	var used_at := -100
	var hits := 0


var map := "res://maps/test_room.tscn"
var tick := 0
var level: Level
var members: Dictionary[int, Member] = {}  # By peer

var attackers: Array[Attacker] = []
var attackers_wanted := 0  ## Test rooms keep this many alive
var attacker_return_seconds := 8.0
## Until night waves exist: how often idle attackers are sent to the base. 0 is never.
var raid_seconds := 0.0

var _transport: Transport
var _next_attacker := 1
var _attacker_wait := 0.0
var _raid_wait := 0.0
var _next_raider := 0
var _waiting: Dictionary[int, int] = {}  # Peer to the tick it connected
var _item_places: Array[Transform3D] = []
var _item_moved: Array[int] = []
var _blockers: Array[Node] = []


func _init(transport: Transport) -> void:
	_transport = transport
	transport.peer_joined.connect(func(peer: int) -> void: _waiting[peer] = tick)
	transport.peer_left.connect(_on_peer_left)
	transport.received.connect(_on_received)
	process_physics_priority = -10


func _ready() -> void:
	level = Level.new(map)
	add_child(level.root)
	_build_navigation()
	for item in level.items:
		_item_places.append(item.global_transform)
		_item_moved.append(0)
	for door in level.doors:
		door.swung.connect(_on_door_swung.bind(door))
	for boards in level.boards:
		boards.changed.connect(_on_boards_changed.bind(boards))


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
	for member: Member in members.values():
		_update_vitals(member, delta)
		_mend_boards(member, delta)
	_run_attackers(delta)
	_track_items()
	if tick % Wire.SNAPSHOT_EVERY == 0:
		_send_snapshots()


func _run_commands(member: Member, delta: float) -> void:
	member.credit = minf(member.credit + 1.0, CREDIT_LIMIT)
	var count := 1 if member.queue.size() <= QUEUE_TARGET else 2
	while count > 0 and member.credit >= 1.0 and not member.queue.is_empty():
		var commands: PlayerCommands = member.queue.pop_front()
		member.body.simulate(commands, delta)
		if member.body.landed != Player.Strike.NONE:
			_land_strike(member, commands.view_tick)
		member.body.act(commands)
		if commands.use:
			member.used_at = tick
		member.done_seq = commands.seq
		member.credit -= 1.0
		count -= 1


func _land_strike(member: Member, view_tick: int) -> void:
	var others: Array[Player] = []
	for other: Member in members.values():
		others.append(other.body)
	var seen := clampi(view_tick, tick - REWIND_LIMIT, tick)
	var spec := member.body.strike_spec(member.body.landed)
	member.hits += Combat.strike(member.body, spec, attackers, others, seen)
	for attacker in attackers:
		attacker.hear(member.body.global_position)


## Bleeding out, being helped up, and returning after death.
func _update_vitals(member: Member, delta: float) -> void:
	var body := member.body
	var rules: Dictionary = body.combat["player"]
	member.helping = _find_helped(member)
	if body.mode == Player.Mode.UP:
		member.left = rules["bleed_out_seconds"]
		member.helped = 0.0
		return
	member.left -= delta
	if body.mode == Player.Mode.DEAD:
		if member.left <= 0.0:
			_return_player(member)
		return
	var helped := false
	var anyone_up := false
	for other: Member in members.values():
		helped = helped or other.helping == member
		anyone_up = anyone_up or other.body.mode == Player.Mode.UP
	if not anyone_up:
		member.left = minf(member.left, rules["bleed_out_seconds_alone"])
	if helped:
		member.left += delta  # The clock stops while someone helps
	member.helped = member.helped + delta / float(rules["revive_seconds"]) if helped else 0.0
	if member.helped >= 1.0:
		body.mode = Player.Mode.UP
		body.health = rules["revived_health"]
	elif member.left <= 0.0:
		body.mode = Player.Mode.DEAD
		body.drop_everything()
		member.left = rules["return_seconds"]


func _find_helped(member: Member) -> Member:
	var body := member.body
	if tick - member.used_at > USE_GRACE or body.mode != Player.Mode.UP or body.is_carrying:
		return null
	for other: Member in members.values():
		if other != member and other.body.mode == Player.Mode.DOWN and body.can_help(other.body.global_position):
			return other
	return null


## Holding the use key while looking at an opening boards it up.
func _mend_boards(member: Member, delta: float) -> void:
	var body := member.body
	if tick - member.used_at > USE_GRACE or body.mode != Player.Mode.UP or body.is_carrying:
		return
	var boards := body.find_target() as Boards
	if boards != null and not boards.mend(delta) and tick % 30 == 0:
		_send_notice("Something is in the way", member)


## Until there is a day cycle, the dead come back after a short wait.
func _return_player(member: Member) -> void:
	member.body.mode = Player.Mode.UP
	member.body.health = member.body.combat["player"]["health"]
	member.body.velocity = Vector3.ZERO
	member.body.global_position = level.spawns[member.slot % level.spawns.size()]


func _run_attackers(delta: float) -> void:
	var bodies: Array[Player] = []
	for member: Member in members.values():
		bodies.append(member.body)
	var living := 0
	for attacker in attackers:
		attacker.tick(tick, delta, bodies, attackers)
		if not attacker.is_dead():
			living += 1
	for i in range(attackers.size() - 1, -1, -1):
		if attackers[i].is_gone():
			attackers[i].queue_free()
			attackers.remove_at(i)
	if raid_seconds > 0.0 and not level.raid_goals.is_empty():
		_raid_wait -= delta
		if _raid_wait <= 0.0:
			# One at a time, because planning a way across town takes a moment.
			_raid_wait = raid_seconds / maxi(attackers.size(), 1)
			_next_raider += 1
			if not attackers.is_empty():
				var attacker := attackers[_next_raider % attackers.size()]
				if attacker.is_idle():
					attacker.raid(level.raid_goals[_next_raider % level.raid_goals.size()])
	if living >= attackers_wanted or level.attacker_spawns.is_empty():
		return
	_attacker_wait -= delta
	if _attacker_wait <= 0.0:
		add_attacker(level.attacker_spawns[_next_attacker % level.attacker_spawns.size()])
		_attacker_wait = 0.05 if _next_attacker <= attackers_wanted else attacker_return_seconds


func add_attacker(place: Vector3) -> Attacker:
	var attacker := Attacker.create(_next_attacker)
	_next_attacker = _next_attacker % 65535 + 1
	attacker.position = place
	attacker.boards = level.boards
	attackers.append(attacker)
	add_child(attacker)
	return attacker


## Works out where attackers can walk, from the solid parts of the map. Inner
## doors are left out, so attackers walk up to a closed one and stop there.
## Boards and sturdy doors are gaps in the map, each bridged by links.
func _build_navigation() -> void:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = NAVIGATION_LAYER
	for boards in level.boards:
		_add_blocker(boards, Vector3(boards.size.x, boards.size.y, Boards.DEPTH), Vector3.UP * boards.size.y / 2.0)
		_link_boards(boards)
	for door in level.doors:
		if door.sturdy:
			_add_blocker(door, door.size, Vector3(0.0, door.size.y / 2.0, door.size.z / 2.0))
			_link_door(door)
	mesh.cell_size = level.cell_size
	mesh.cell_height = 0.1
	mesh.agent_radius = maxf(level.cell_size, 0.25) if level.cell_size > 0.2 else 0.3
	mesh.agent_height = 1.7
	mesh.agent_max_climb = 0.3
	NavigationServer3D.map_set_cell_size(level.root.get_world_3d().navigation_map, level.cell_size)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = mesh
	add_child(region)
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, level.root)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	region.navigation_mesh = mesh
	for blocker in _blockers:
		blocker.free()
	_blockers.clear()


## Solid only while the walkable map is worked out.
func _add_blocker(at: Node3D, size: Vector3, middle: Vector3) -> void:
	var blocker := StaticBody3D.new()
	blocker.collision_layer = NAVIGATION_LAYER
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	blocker.add_child(collision)
	level.root.add_child(blocker)
	blocker.global_transform = at.global_transform * Transform3D(Basis.IDENTITY, middle)
	_blockers.append(blocker)


## Attackers may plan a way through boards, but rather take an open one nearby.
func _link_boards(boards: Boards) -> void:
	var lanes := maxi(1, floori(boards.size.x / 1.2))
	for i in lanes:
		var x := ((i + 0.5) / lanes - 0.5) * (boards.size.x - 0.6)
		var link := _add_link(boards, Vector3(x, 0.05, -LINK_REACH), Vector3(x, 0.05, LINK_REACH))
		link.enter_cost = 0.0 if boards.is_broken else BOARDS_DETOUR
		boards.changed.connect(func() -> void: link.enter_cost = 0.0 if boards.is_broken else BOARDS_DETOUR)


## A closed sturdy door is no way in, so attackers do not gather at it.
func _link_door(door: Door) -> void:
	var middle := door.size.z / 2.0
	var link := _add_link(door, Vector3(-LINK_REACH, 0.05, middle), Vector3(LINK_REACH, 0.05, middle))
	link.enabled = door.is_open
	door.swung.connect(func() -> void: link.enabled = door.is_open)


func _add_link(at: Node3D, from: Vector3, to: Vector3) -> NavigationLink3D:
	var link := NavigationLink3D.new()
	link.start_position = at.global_transform * from
	link.end_position = at.global_transform * to
	add_child(link)
	return link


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
	if bytes.size() < 10:
		return
	var buffer := Wire.open(bytes)
	var first_seq := buffer.get_u32()
	var view_tick := buffer.get_u32()
	var count := buffer.get_u8()
	if count > Wire.COMMANDS_PER_MESSAGE or bytes.size() != 10 + count * PlayerCommands.BYTES:
		return
	for i in count:
		var commands := PlayerCommands.read(buffer)
		commands.seq = first_seq + i
		commands.view_tick = view_tick - (count - 1 - i)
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
	for boards in level.boards:
		_transport.send(peer, _boards_message(boards), true)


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


func _boards_message(boards: Boards) -> PackedByteArray:
	var buffer := Wire.start(Wire.BOARDS)
	buffer.put_u8(boards.net_id)
	buffer.put_u8(boards.planks)
	return buffer.data_array


func _on_item_changed(item: Item) -> void:
	_item_moved[item.net_id] = tick
	_item_places[item.net_id] = item.global_transform
	_send_to_all(_item_message(item))


func _on_door_swung(door: Door) -> void:
	_send_to_all(_door_message(door, false))


func _on_boards_changed(boards: Boards) -> void:
	_send_to_all(_boards_message(boards))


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
		_write_vitals(member, buffer)
		buffer.put_u8(members.size() - 1)
		for other: Member in members.values():
			if other != member:
				buffer.put_u8(other.slot)
				Wire.put_place(buffer, Transform3D(other.body.look_basis(), other.body.global_position))
				buffer.put_u8(Puppet.pack(other.body))
		buffer.put_u8(moving.size())
		for item in moving:
			buffer.put_u16(item.net_id)
			Wire.put_place(buffer, item.global_transform)
		buffer.put_u8(attackers.size())
		for attacker in attackers:
			buffer.put_u16(attacker.id)
			Wire.put_rough(buffer, attacker.global_position)
			buffer.put_8(roundi(wrapf(attacker.yaw, -PI, PI) / PI * 127.0))
			buffer.put_u8(attacker.state | attacker.hurt_count << 3)
		_transport.send(member.peer, buffer.data_array, false)


## Health and timers, which only their owner is told exactly.
func _write_vitals(member: Member, buffer: StreamPeerBuffer) -> void:
	buffer.put_u8(ceili(member.body.health))
	buffer.put_u8(clampi(ceili(member.left), 0, 255))
	var progress := member.helping.helped if member.helping != null else member.helped
	buffer.put_u8(clampi(roundi(progress * 100.0), 0, 100))
	buffer.put_u8(member.hits % 256)


func take_sent_bytes() -> int:
	return _transport.take_sent_bytes()


## The match in comparable form, for sync tests.
func summary() -> Dictionary:
	var players := {}
	for member: Member in members.values():
		players[member.slot] = member.body.global_position
	return LevelSummary.make(level, players)
