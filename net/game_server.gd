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
	var task := ""  # The job or search spot being worked at
	var done := 0.0  # Progress of that, 0 to 1
	var warmth := 100.0
	var has_roof := true
	var character := ""
	var hand: Array = []  # The characters they may choose from
	var pick_left := 0.0  # Seconds until they get a random one
	var secret: Dictionary = {}  # Their secret goal; see SecretKeeper. Never send it to others


var map := "res://maps/test_room.tscn"
var game := MatchHost.new(self)
var tick := 0
var level: Level
var members: Dictionary[int, Member] = {}  # By peer

var attackers: Array[Attacker] = []
var attackers_wanted := 0  ## Test rooms keep this many alive
var attacker_return_seconds := 8.0
var supply_seed := 0  ## 0 places supplies differently each time
var picks_for_the_slow := true  ## Tests turn this off
var character_mode := "deal"  ## Cards to choose from; or "open", with everyone, or "random"
var wanted_mission := ""  ## "" draws one

var _transport: Transport
var _next_attacker := 1
var _attacker_wait := 0.0
var _waiting: Dictionary[int, int] = {}  # Peer to the tick it connected
var _item_places: Array[Transform3D] = []
var _item_moved: Array[int] = []
var _blockers: Array[Node] = []
var _supplies := PackedStringArray()
var _finds: Array = []  # Secret: the items at each search spot
var _loot: Dictionary = {}
var _locks: Dictionary = MatchRules.load_data("locks")
var _issue: Dictionary[String, int] = {}  # What a character starts with, until they have it
var _used_characters: Array = []  # Those who died in this match
var _luck := RandomNumberGenerator.new()
var _unseen: Dictionary[int, bool] = {}  # Supplies that only their finder knows about


func _init(transport: Transport) -> void:
	_transport = transport
	transport.peer_joined.connect(func(peer: int) -> void: _waiting[peer] = tick)
	transport.peer_left.connect(_on_peer_left)
	transport.received.connect(_on_received)
	process_physics_priority = -10


func _ready() -> void:
	if supply_seed != 0:
		_luck.seed = supply_seed
	level = Level.new(map)
	add_child(level.root)
	if not level.jobs.is_empty():
		game.set_mission(wanted_mission)
	_build_navigation()
	_loot = MatchRules.load_data("loot")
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
		_work(member, delta)
		_hurry_choice(member, delta)
		_hand_out(member)
	game.tick(delta)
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
	if member.body.landed in [Player.Strike.SHOOT, Player.Strike.PISTOL]:
		_shoot(member, spec, others, seen)
		return
	spec = spec.duplicate()
	spec["damage"] = float(spec["damage"]) * member.body.factor("melee_damage")
	var hit := Combat.strike(member.body, spec, attackers, others, seen)
	member.hits += hit
	var door := member.body.find_target() as Door
	var is_loud := hit == 0 and door != null and door.is_locked and float(spec["damage"]) > 0.0
	if is_loud:
		member.hits += 1
		if door.hurt_lock(float(spec["damage"])):
			_unlock_room(door.room)
			_send_notice("The lock is broken", member)
	for attacker in attackers:
		var reach := float(_locks["blow_heard_from"]) if is_loud else float(attacker.spec["hearing"])
		attacker.hear(member.body.global_position, reach * member.body.factor("noise"))


## Fires the gun in their hands, or loads it when it is empty.
func _shoot(member: Member, spec: Dictionary, others: Array[Player], seen: int) -> void:
	var body := member.body
	var gun := body.gun_in_hand()
	if gun == null:
		return
	if gun.rounds <= 0:
		for item in body.pockets:
			if item.fits == gun.gun:
				gun.rounds = item.rounds
				body.use_up(item)
				_send_notice("Loaded %d rounds" % gun.rounds, member)
				return
		_send_notice("No rounds left", member)
		return
	gun.rounds -= 1
	spec = spec.duplicate()
	spec["damage"] = float(spec["damage"]) * body.factor(gun.gun + "_damage")
	var most := deg_to_rad(float(spec["spread_degrees"])) * body.factor(gun.gun + "_spread")
	var stray := Vector2.from_angle(_luck.randf() * TAU) * _luck.randf() * most
	if Combat.shoot(body, spec, attackers, others, seen, stray) != null:
		member.hits += 1
	game.heard_shot(int(spec["noise"]))
	var at := body.global_position
	var near := attackers.duplicate()
	near.sort_custom(func(a: Attacker, b: Attacker) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	for attacker: Attacker in near.slice(0, int(spec["most_who_come"])):
		attacker.hear(at, spec["heard_from"])
	_send_inventory(member)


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
		if game.rules != null:
			member.left = game.seconds_to_dawn() if game.is_running else 0.0
			return
		if member.left <= 0.0:
			_return_player(member)
		return
	var helped := false
	var anyone_up := false
	var helper: Player = null  # The best one
	for other: Member in members.values():
		if other.helping == member:
			helped = true
			if helper == null or other.body.factor("revive_time") < helper.factor("revive_time"):
				helper = other.body
		anyone_up = anyone_up or other.body.mode == Player.Mode.UP
	if not anyone_up:
		member.left = minf(member.left, rules["bleed_out_seconds_alone"])
	if helped:
		member.left += delta  # The clock stops while someone helps
	member.helped = member.helped + delta / (float(rules["revive_seconds"]) * helper.factor("revive_time")) if helped else 0.0
	if member.helped >= 1.0:
		body.mode = Player.Mode.UP
		body.health = minf(float(rules["revived_health"]) * helper.factor("revived_health"), rules["health"])
	elif member.left <= 0.0:
		body.mode = Player.Mode.DEAD
		body.drop_everything()
		member.left = rules["return_seconds"]
		game.someone_died()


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
	if tick - member.used_at > USE_GRACE or body.mode != Player.Mode.UP:
		return
	var boards := body.find_target() as Boards
	if boards == null or boards.health >= boards.full_health:
		return
	if game.is_running and boards.paid <= 0.0:
		var part := body.find_supply(["parts"])
		if part == null:
			if tick % 30 == 0:
				_send_notice("You need spare parts to board this up", member)
			return
		boards.paid += part.amount * boards.health_per_part() * body.factor("part_value")
		body.use_up(part)
	var before := boards.health
	if not boards.mend(delta * body.factor("mend_speed"), boards.paid if game.is_running else INF) and tick % 30 == 0:
		_send_notice("Something is in the way", member)
	boards.paid = maxf(boards.paid - (boards.health - before), 0.0) if boards.paid - (boards.health - before) > 0.01 else 0.0


## Rings in the match for everyone who is here now.
func start_match() -> void:
	if game.rules == null and not level.jobs.is_empty() and not members.is_empty():
		_used_characters.clear()
		for member: Member in members.values():
			member.pick_left = Characters.data()["auto_pick_seconds"]
			if not member.character.is_empty() and not member.hand.is_empty():
				member.hand = []  # From now on they stay who they are
				_send_cards(member)
		game.start(supply_seed if supply_seed != 0 else randi())


## Hides supplies at the search spots, and puts the first ones in the stockroom.
func place_supplies(scaling: Scaling, stock: Dictionary, people := 0) -> void:
	var specs := MatchRules.load_data("items")
	var spots := {}
	for spot in level.searches:
		spots[spot.place] = spots.get(spot.place, 0) + 1
	_lock_rooms()
	var behind := {}
	var numbers := {}
	for spot in level.searches:
		var number: int = numbers.get(spot.place, 0)
		numbers[spot.place] = number + 1
		if level.doors.any(func(door: Door) -> bool: return door.is_locked and door.room == spot.room):
			behind.get_or_add(spot.place, []).append(number)
	var piles := Loot.deal(_loot, specs, spots, scaling, supply_seed if supply_seed != 0 else randi(), {"Market": {"tin": people * int(Npc.data()["town_tins_each"])}}, behind, _locks)
	var all: Array = []  # [kind, spot], shuffled so that the order gives nothing away
	_finds.clear()
	for i in level.searches.size():
		_finds.append([])
		for kind: String in piles[level.searches[i].place].pop_front():
			all.append([kind, i])
	for kind: String in stock:
		var small: String = specs.keys().filter(func(id: String) -> bool: return specs[id]["gives"] == kind and int(specs[id]["amount"]) == 1)[0]
		for i: int in stock[kind]:
			all.append([small, -1])
	for id: String in Characters.ids():
		if Characters.traits(id).has("starts_with"):
			all.append([Characters.traits(id)["starts_with"], -2, id])
	all.shuffle()
	var luck := RandomNumberGenerator.new()
	luck.seed = supply_seed * 31 + 7 if supply_seed != 0 else randi()
	var first := level.items.size()
	for entry: Array in all:
		_supplies.append(entry[0])
	level.add_supplies(_supplies, true)
	_send_to_all(_supplies_message())
	for i in all.size():
		var item := level.items[first + i]
		_item_places.append(item.global_transform)
		_item_moved.append(0)
		if all[i][1] >= 0:
			_finds[all[i][1]].append(item.net_id)
			_unseen[item.net_id] = true
			item.spoiled = item.gives == "food" and luck.randf() < float(_loot["spoiled_share"])
		elif all[i][1] == -2:
			_issue[all[i][2]] = item.net_id
			_unseen[item.net_id] = true
			item.is_issued = true
		else:
			_shelve(item)
			_on_item_changed(item)


## Some of the rooms in town are locked, others in each match.
func _lock_rooms() -> void:
	var rooms: Array[String] = []
	for door in level.doors:
		if not door.room.is_empty() and door.room not in rooms:
			rooms.append(door.room)
	var luck := RandomNumberGenerator.new()
	luck.seed = supply_seed * 17 + 3 if supply_seed != 0 else randi()
	while rooms.size() > int(_locks["rooms_locked"]):
		rooms.remove_at(luck.randi_range(0, rooms.size() - 1))
	for door in level.doors:
		if door.room in rooms:
			door.is_locked = true
			door.lock_health = _locks["lock_health"]
			door.swing_to(0.0, true)


## Once inside, the other doors open from within.
func _unlock_room(room: String) -> void:
	for door in level.doors:
		if door.room == room and door.is_locked:
			door.unlock()


## Gives someone what their character starts with, once in a match.
func _hand_out(member: Member) -> void:
	if _issue.has(member.character) and member.body.mode == Player.Mode.UP and not member.body.pockets_full():
		member.body.take(level.items[_issue[member.character]])
		_issue.erase(member.character)


## Puts something on the shelf for its kind.
func _shelve(item: Item) -> void:
	for rack in level.racks:
		var place: Variant = rack.reserve(item) if rack.accepts(item) else null
		if place != null:
			item.rest(place)
			return
	item.put_down(Transform3D(Basis.IDENTITY, _free_place(item, level.jobs["JobBell"])))


## Holding the use key at a search or job spot. Letting go or walking off starts over.
func _work(member: Member, delta: float) -> void:
	var task := _find_task(member)
	if task != member.task:
		member.task = task
		member.done = 0.0
	if task.is_empty():
		return
	if task.begins_with("lock"):
		member.done += delta / float(_locks["cut_seconds"])
		if member.done >= 1.0:
			member.task = ""
			member.done = 0.0
			_unlock_room(level.doors[int(task.trim_prefix("lock"))].room)
			_send_notice("The lock is cut", member)
		return
	var is_job: bool = Jobs.data()["jobs"].has(task)
	var seconds := float(Jobs.spec(task)["seconds"] if is_job else _loot["search_seconds"])
	member.done += delta / (seconds * member.body.factor(Jobs.spec(task).get("time_trait", "") if is_job else "search_time"))
	if member.done < 1.0:
		return
	member.task = ""
	member.done = 0.0
	if is_job:
		var told := game.finish_job(task, member)
		if not told.is_empty():
			_send_notice(told, member)
	else:
		_find_supplies(member, int(task))


## A job, the number of a search spot, or "".
func _find_task(member: Member) -> String:
	var body := member.body
	if tick - member.used_at > USE_GRACE or body.mode != Player.Mode.UP or member.helping != null:
		return ""
	var target := body.find_target()
	if target is Door and target.is_locked and body.find_tool("cutters") != null:
		return "lock%d" % target.net_id
	if target != null:
		return ""
	var job := Jobs.at(level.find_job(body.global_position), game.state, body.traits)
	if not job.is_empty():
		if Jobs.spec(job).get("opens", false):
			return ""
		var needs := Jobs.needs(job, game.state) if game.is_running else []
		return job if needs.is_empty() or body.find_supply(needs) != null else ""
	if not game.is_running or body.is_carrying:
		return ""
	var spot := level.find_search(body.global_position, _loot["search_reach"])
	return str(spot) if spot >= 0 else ""


## Small finds go straight into the pockets, so nobody else knows what they were.
func _find_supplies(member: Member, spot: int) -> void:
	level.searches[spot].searched = true
	_send_to_all(_searched_message(spot))
	var names: Array[String] = []
	for id: int in _finds[spot]:
		var item := level.items[id]
		names.append(item.label)
		if not item.large and not member.body.pockets_full():
			member.body.take(item)
		else:
			item.put_down(Transform3D(Basis.IDENTITY, _free_place(item, level.searches[spot].at)))
			_on_item_changed(item)
	_send_notice("Nothing here" if names.is_empty() else "Found: " + ", ".join(names), member)


## A place on the floor beside a spot where nobody and nothing stands.
func _free_place(item: Item, around: Vector3) -> Vector3:
	var shape := BoxShape3D.new()
	shape.size = item.size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Player.LAYER_WORLD | Player.LAYER_BODY | Player.LAYER_LARGE_ITEM | Boards.LAYER_SOLID
	var space := level.root.get_world_3d().direct_space_state
	var up := Vector3.UP * (item.size.y / 2.0 + 0.05)
	for away: float in [0.75, 1.0, 1.3]:
		for step in 12:
			var place := around + Vector3.RIGHT.rotated(Vector3.UP, step * TAU / 12.0) * away + up
			query.transform = Transform3D(Basis.IDENTITY, place)
			if space.intersect_shape(query, 1).is_empty() and Combat.is_clear(level.root.get_world_3d(), around + Vector3.UP, place):
				return place
	return around + up


## During a match, the dead come back at dawn as someone new.
func return_the_dead() -> void:
	for member: Member in members.values():
		if member.body.mode == Player.Mode.DEAD:
			member.warmth = 100.0
			_used_characters.append(member.character)
			_set_character(member, "")
			_deal_cards(member)
			_return_player(member)


## Without a match, the dead come back after a short wait.
func _return_player(member: Member) -> void:
	member.body.mode = Player.Mode.UP
	member.body.health = member.body.combat["player"]["health"]
	member.body.velocity = Vector3.ZERO
	member.body.global_position = level.spawns[member.slot % level.spawns.size()]


func _run_attackers(delta: float) -> void:
	var bodies: Array = []
	for member: Member in members.values():
		bodies.append(member.body)
	bodies.append_array(game.people.living())
	var living := 0
	for attacker in attackers:
		attacker.tick(tick, delta, bodies, attackers)
		if not attacker.is_dead():
			living += 1
	for i in range(attackers.size() - 1, -1, -1):
		if attackers[i].is_gone():
			attackers[i].queue_free()
			attackers.remove_at(i)
	if living >= attackers_wanted or level.attacker_spawns.is_empty():
		return
	_attacker_wait -= delta
	if _attacker_wait <= 0.0:
		add_attacker(level.attacker_spawns[_next_attacker % level.attacker_spawns.size()])
		_attacker_wait = 0.05 if _next_attacker <= attackers_wanted else attacker_return_seconds


func add_attacker(place: Vector3, kind := "walker") -> Attacker:
	var attacker := Attacker.create(_next_attacker, kind)
	_next_attacker = _next_attacker % 65535 + 1
	attacker.position = place
	attacker.boards = level.boards
	attackers.append(attacker)
	add_child(attacker)
	return attacker


func remove_attacker(attacker: Attacker) -> void:
	attackers.erase(attacker)
	attacker.queue_free()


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
		link.navigation_layers = 2  # Only zombies go through
		link.enter_cost = 0.0 if boards.is_broken else BOARDS_DETOUR
		boards.changed.connect(func() -> void: link.enter_cost = 0.0 if boards.is_broken else BOARDS_DETOUR)


## A closed sturdy door is no way in, so attackers do not gather at it.
func _link_door(door: Door) -> void:
	var middle := door.size.z / 2.0
	var link := _add_link(door, Vector3(-LINK_REACH, 0.05, middle), Vector3(LINK_REACH, 0.05, middle))
	link.navigation_layers = 2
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
	elif bytes[0] == Wire.MOVE and members.has(peer):
		_read_move(members[peer], bytes)
	elif bytes[0] == Wire.CHOOSE and members.has(peer) and bytes.size() == 2:
		_read_choice(members[peer], bytes[1])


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


## A player drags something out of their inventory.
func _read_move(member: Member, bytes: PackedByteArray) -> void:
	if bytes.size() != 4:
		return
	var buffer := Wire.open(bytes)
	var id := buffer.get_u16()
	var body := member.body
	if id >= level.items.size() or body.mode != Player.Mode.UP:
		return
	var is_worn := level.items[id] in body.gear()
	if not is_worn and level.items[id] not in body.belongings():
		return
	match buffer.get_u8():
		Wire.Move.GROUND:
			body.drop(level.items[id])
		Wire.Move.HANDS:
			if is_worn:
				body.take_off(level.items[id])
		Wire.Move.WEAR:
			if level.items[id] == body.carried:
				body.put_on()
		Wire.Move.CRATE:
			if level.find_job(body.global_position) == "JobCrate" and Jobs.is_open("JobCrate", game.state):
				game.put_in_crate(level.items[id], body)
			else:
				_send_notice("The crate is out of reach or closed", member)


# Characters

func _free_characters(member: Member) -> Array:
	var taken: Array = []
	for other: Member in members.values():
		if other != member and not other.character.is_empty():
			taken.append(other.character)
	return Characters.available(taken, _used_characters)


func _deal_cards(member: Member) -> void:
	if level.jobs.is_empty():
		return  # Test rooms have no match
	member.pick_left = Characters.data()["auto_pick_seconds"]
	if character_mode == "random":
		_choose_for(member)
		return
	var free := _free_characters(member)
	member.hand = free if character_mode == "open" else Characters.deal(free, int(Characters.data()["cards_dealt"]), _luck)
	_send_cards(member)


## A number from the list of characters, a random one, or new cards. New cards
## are only for trying things out before the match.
func _read_choice(member: Member, choice: int) -> void:
	if choice == Wire.NEW_CARDS:
		if not game.is_running and character_mode != "random":
			_deal_cards(member)
		return
	if member.hand.is_empty():
		return
	if choice == Wire.RANDOM_CHARACTER:
		_choose_for(member)
	elif choice < Characters.ids().size() and Characters.ids()[choice] in member.hand:
		_choose(member, Characters.ids()[choice])


func _choose_for(member: Member) -> void:
	_choose(member, Characters.deal(_free_characters(member), 1, _luck)[0])


## Whoever else had this card gets another in its place.
func _choose(member: Member, id: String) -> void:
	member.hand = []
	_set_character(member, id)
	for other: Member in members.values():
		if id not in other.hand:
			continue
		other.hand.erase(id)
		var left := _free_characters(other).filter(func(card: String) -> bool: return card not in other.hand)
		other.hand.append_array(Characters.deal(left, 1, _luck))
		_send_cards(other)


func _set_character(member: Member, id: String) -> void:
	member.character = id
	member.body.set_traits(Characters.traits(id))
	_send_to_all(_character_message(member))


## Nobody holds up a match by not choosing.
func _hurry_choice(member: Member, delta: float) -> void:
	if member.hand.is_empty() or not game.is_running or not picks_for_the_slow or not member.character.is_empty():
		return
	member.pick_left -= delta
	if member.pick_left <= 0.0:
		_choose_for(member)


func _send_cards(member: Member) -> void:
	var buffer := Wire.start(Wire.CARDS)
	buffer.put_u8(member.hand.size())
	for id: String in member.hand:
		buffer.put_u8(Characters.ids().find(id))
	_transport.send(member.peer, buffer.data_array, true)


## Who someone is can be seen by all. Which cards they were dealt cannot.
func _character_message(member: Member) -> PackedByteArray:
	var buffer := Wire.start(Wire.CHARACTER)
	buffer.put_u8(member.slot)
	buffer.put_u8(Characters.ids().find(member.character) if not member.character.is_empty() else Wire.NO_CHARACTER)
	return buffer.data_array


## Someone's own secret goal, as text. Only ever to them.
func send_secret(member: Member, text: String) -> void:
	var buffer := Wire.start(Wire.SECRET)
	buffer.put_utf8_string(text)
	_transport.send(member.peer, buffer.data_array, true)


## Something only this player knows, shown until it is replaced.
func send_hint(member: Member, text: String) -> void:
	var buffer := Wire.start(Wire.HINT)
	buffer.put_utf8_string(text)
	_transport.send(member.peer, buffer.data_array, true)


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
	if game.rules != null:
		_transport.send(peer, _supplies_message(), true)
		_transport.send(peer, _match_message(), true)
	else:
		_transport.send(peer, _match_message(), true)
	for other: Member in members.values():
		_transport.send(peer, _joined_message(other), true)
		_transport.send(peer, _character_message(other), true)
	members[peer] = member
	_send_to_all(_joined_message(member))
	for item in level.items:
		_transport.send(peer, _item_message(item), true)
	for door in level.doors:
		_transport.send(peer, _door_message(door, true), true)
	for boards in level.boards:
		_transport.send(peer, _boards_message(boards), true)
	for i in level.searches.size():
		if level.searches[i].searched:
			_transport.send(peer, _searched_message(i), true)
	_transport.send(peer, _npcs_message(), true)
	_deal_cards(member)
	game.describe_mission()
	if game.is_running:
		game.secrets.deal_late(member)


func _on_peer_left(peer: int) -> void:
	_waiting.erase(peer)
	if not members.has(peer):
		return
	var member := members[peer]
	members.erase(peer)
	member.body.drop_everything()
	member.body.queue_free()
	game.describe_mission()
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
	if item.place == Item.Place.HELD or item.place == Item.Place.WORN:
		for member: Member in members.values():
			if member.body.carried == item or item in member.body.gear():
				holder = member.slot
	buffer.put_u8(holder)
	Wire.put_place(buffer, item.global_transform if item.place == Item.Place.WORLD else Transform3D.IDENTITY)
	return buffer.data_array


func _door_message(door: Door, at_once: bool) -> PackedByteArray:
	var buffer := Wire.start(Wire.DOOR)
	buffer.put_u8(door.net_id)
	buffer.put_float(door.target)
	buffer.put_u8(1 if at_once else 0)
	buffer.put_u8(1 if door.is_locked else 0)
	return buffer.data_array


func _boards_message(boards: Boards) -> PackedByteArray:
	var buffer := Wire.start(Wire.BOARDS)
	buffer.put_u8(boards.net_id)
	buffer.put_u8(boards.planks)
	return buffer.data_array


## The kinds of supply in this match, in the order of their numbers.
func _supplies_message() -> PackedByteArray:
	var kinds: Array = MatchRules.load_data("items").keys()
	var buffer := Wire.start(Wire.SUPPLIES)
	buffer.put_u16(_supplies.size())
	for kind in _supplies:
		buffer.put_u8(kinds.find(kind))
	return buffer.data_array


func _match_message() -> PackedByteArray:
	var buffer := Wire.start(Wire.MATCH)
	buffer.put_utf8_string(JSON.stringify(game.state))
	return buffer.data_array


func send_match_state() -> void:
	_send_to_all(_match_message())


func tell(text: String, member: Member) -> void:
	_send_notice(text, member)


func tell_everyone(text: String) -> void:
	for member: Member in members.values():
		_send_notice(text, member)


func _searched_message(spot: int) -> PackedByteArray:
	var buffer := Wire.start(Wire.SEARCHED)
	buffer.put_u16(spot)
	return buffer.data_array


## Who lives in the base. Only what anyone can see: never what they are like.
func _npcs_message() -> PackedByteArray:
	var buffer := Wire.start(Wire.NPCS)
	buffer.put_u8(game.people.npcs.size())
	for npc in game.people.npcs:
		buffer.put_u8(npc.number)
		buffer.put_u8(npc.who)
	return buffer.data_array


func send_npcs() -> void:
	_send_to_all(_npcs_message())


func item_changed(item: Item) -> void:
	_on_item_changed(item)


func _on_item_changed(item: Item) -> void:
	_item_moved[item.net_id] = tick
	_item_places[item.net_id] = item.global_transform
	if item.place != Item.Place.HIDDEN:
		_unseen.erase(item.net_id)
	elif _unseen.has(item.net_id):
		return  # Straight from its hiding place into a pocket
	_send_to_all(_item_message(item))


func _on_door_swung(door: Door) -> void:
	_send_to_all(_door_message(door, false))


func _on_boards_changed(boards: Boards) -> void:
	_send_to_all(_boards_message(boards))


## Pocket contents go to their owner and nobody else.
func _send_inventory(member: Member) -> void:
	var buffer := Wire.start(Wire.INVENTORY)
	buffer.put_u16(member.body.carried.net_id if member.body.carried != null else Wire.NO_ITEM)
	buffer.put_u8(1 if member.body.carried != null and member.body.carried.spoiled else 0)
	buffer.put_u8(member.body.pockets.size())
	for item in member.body.pockets:
		buffer.put_u16(item.net_id)
		buffer.put_u8(1 if item.spoiled else 0)
	for item in member.body.pockets:
		buffer.put_u8(item.rounds)
	buffer.put_u8(member.body.worn.size())
	for item in member.body.gear():
		buffer.put_u16(item.net_id)
	buffer.put_u8(member.body.worn["shoulder"].rounds if member.body.worn.has("shoulder") else 0)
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
		# Take turns, so that none is left out when many come to rest at once.
		var turn := tick / Wire.SNAPSHOT_EVERY * ITEMS_PER_SNAPSHOT % moving.size()
		moving = moving.slice(turn) + moving.slice(0, turn)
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
			buffer.put_u8(attacker.state | attacker.hurt_count << 3 | attacker.kind << 5)
		buffer.put_u8(game.people.npcs.size())
		for npc in game.people.npcs:
			buffer.put_u8(npc.number)
			Wire.put_rough(buffer, npc.global_position)
			buffer.put_8(roundi(wrapf(npc.yaw, -PI, PI) / PI * 127.0))
			buffer.put_u8(npc.pose | npc.hurt_count << 2)
		_transport.send(member.peer, buffer.data_array, false)


## Health and timers, which only their owner is told exactly.
func _write_vitals(member: Member, buffer: StreamPeerBuffer) -> void:
	buffer.put_u8(ceili(member.body.health))
	buffer.put_u8(ceili(member.warmth))
	buffer.put_u16(clampi(ceili(member.left), 0, 65535))
	var progress := member.helping.helped if member.helping != null else maxf(member.helped, member.done)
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
