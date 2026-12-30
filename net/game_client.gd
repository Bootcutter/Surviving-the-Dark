class_name GameClient
extends Node
## One player's view of a match. Moves its own player at once and corrects it
## when the host disagrees; shows everything else as the host reported it.

signal joined
signal ended(reason: String)

## Others are shown this many ticks in the past, which hides a lost snapshot.
const VIEW_DELAY := 8.0
const JOIN_TICKS := 600
const HISTORY_LIMIT := 240
const SNAP_DISTANCE := 2.5


class Step:
	var commands: PlayerCommands
	var after: PlayerState


var source: Node  ## Has next_commands(): LocalInput or BotInput
var player_name := "Player"
var slot := -1
var level: Level
var body: Player
var puppets: Dictionary[int, Puppet] = {}
var names: Dictionary[int, String] = {}
var characters: Dictionary[int, String] = {}  ## By slot; "" while they choose
var hand: Array = []  ## The characters this player may choose from
var hand_number := 0  ## Goes up each time there are new cards
var hint := ""  ## Something that only this player knows
var secret: Dictionary = {}  ## This player's own secret goal
var attackers: Dictionary[int, AttackerPuppet] = {}
var npcs: Dictionary[int, NpcPuppet] = {}
var look_target: Node = null
var helpable := ""  ## Name of a downed player close enough to help
var health := 100
var seconds_left := 0
var help_progress := 0
var can_search := false
var job := ""  ## The job spot next to the player, if there is something to do
var warmth := 100
var match_state: Dictionary = {"running": false, "over": false}
var phase_left := 0.0
var hits := 0
var notice := ""
var corrections := 0
var largest_correction := 0.0

var _transport: Transport
var _camera: Camera3D
var _weapon: HeldWeapon
var _seq := 0
var _tick := 0
var _history: Array[Step] = []
var _newest_snapshot := 0
var _truth: PlayerState = null
var _truth_seq := 0
var _clock := 0.0  # Host tick minus own tick
var _clock_set := false
var _item_ticks: Array[int] = []
var _item_paths: Array[MotionPath] = []
var _item_holders: Array[int] = []
var _notice_ticks := 0
var _search_reach := 0.0
var _daylight: Daylight
var _hideout: Label3D  # Marks the hiding place, for this player only
var _offset := Vector3.ZERO  # Hides corrections by fading them out
var _eye_before := Vector3.ZERO
var _eye_now := Vector3.ZERO
var _over := false


func _init(transport: Transport) -> void:
	_transport = transport
	transport.peer_joined.connect(_on_connected)
	transport.peer_left.connect(func(_peer: int) -> void: _end("The connection to the host was lost"))
	transport.received.connect(_on_received)


func _exit_tree() -> void:
	_transport.close()


func _physics_process(delta: float) -> void:
	if _over:
		return
	_tick += 1
	_transport.poll()
	if _over:
		return
	if slot < 0:
		if _tick > JOIN_TICKS:
			_end("Could not reach the host")
		return
	if _truth != null:
		_reconcile(delta)
	_predict(delta)
	if _tick % Wire.COMMANDS_EVERY == 0:
		_send_commands()
	look_target = body.find_target()
	_find_helpable()
	var at := level.find_job(body.global_position) if look_target == null and body.mode == Player.Mode.UP else ""
	job = Jobs.at(at, match_state, body.traits)
	phase_left = maxf(phase_left - delta, 0.0)
	can_search = (
		match_state["running"] and job.is_empty() and look_target == null and body.mode == Player.Mode.UP and not body.is_carrying
		and level.find_search(body.global_position, _search_reach) >= 0
	)
	_offset *= exp(-12.0 * delta)
	_eye_before = _eye_now
	_eye_now = body.eye_position() + _offset
	_notice_ticks -= 1
	if _notice_ticks <= 0:
		notice = ""


func _process(delta: float) -> void:
	if slot < 0 or _over:
		return
	var fraction := Engine.get_physics_interpolation_fraction()
	var look := Basis.from_euler(Vector3(source.pitch, source.yaw, 0.0)) if source is LocalInput else body.look_basis()
	_camera.global_transform = Transform3D(look, _eye_before.lerp(_eye_now, fraction))
	var view_tick := _tick + fraction + _clock - VIEW_DELAY
	for puppet: Puppet in puppets.values():
		puppet.show_at(view_tick, delta)
	for id: int in attackers.keys():
		if _newest_snapshot - attackers[id].last_seen > 30:
			attackers[id].queue_free()
			attackers.erase(id)
		else:
			attackers[id].show_at(view_tick, delta)
	var looked_at := _find_looked_at()
	for id: int in npcs.keys():
		npcs[id].is_looked_at = id == looked_at
		if not npcs[id].path.is_empty() and _newest_snapshot - npcs[id].last_seen > 30:
			npcs[id].queue_free()
			npcs.erase(id)
		else:
			npcs[id].show_at(view_tick, delta)
	if match_state["running"]:
		_daylight.show_time(match_state["phase"], 1.0 - phase_left / float(match_state["length"]), match_state["power"], delta)
	_weapon.visible = body.mode == Player.Mode.UP and not body.is_carrying
	_weapon.gun = body.gun
	_weapon.pose(body.strike, body.strike_progress() + fraction / 45.0)
	var coats: Dictionary[int, Item] = {}
	for i in level.items.size():
		var item := level.items[i]
		if item.place == Item.Place.WORN:
			_show_worn(item, _item_holders[i], coats)
		elif item.place == Item.Place.WORLD and not _item_paths[i].is_empty():
			item.global_transform = _item_paths[i].sample(view_tick)
		elif item.place == Item.Place.HELD:
			_show_held(item, _item_holders[i])
	for other: int in puppets:
		puppets[other].show_coat(coats.get(other))


## The person nearest to the middle of the view, or -1.
func _find_looked_at() -> int:
	var best := -1
	var widest := 0.35  # Radians
	for id: int in npcs:
		var gap := npcs[id].global_position + Vector3.UP * 1.3 - _camera.global_position
		var angle := (-_camera.global_basis.z).angle_to(gap)
		if angle < widest:
			widest = angle
			best = id
	return best


func _show_worn(item: Item, holder: int, coats: Dictionary[int, Item]) -> void:
	item.visible = false  # Nobody sees their own, and a coat colours the clothes
	if not puppets.has(holder):
		return
	var puppet := puppets[holder]
	if item.wear == "body":
		coats[holder] = item
	elif puppet.visible and not (item.wear == "shoulder" and puppet.gun == Player.Gun.RIFLE):
		item.visible = true
		item.global_transform = puppet.worn_place(item.wear)


func use_camera() -> void:
	_camera.current = true


## Asks the host to move something this player has.
func move_item(item: Item, to: Wire.Move) -> void:
	var buffer := Wire.start(Wire.MOVE)
	buffer.put_u16(item.net_id)
	buffer.put_u8(to)
	_transport.send(0, buffer.data_array, true)


func choose(id: String) -> void:
	_send_choice(Characters.ids().find(id))


func choose_random() -> void:
	_send_choice(Wire.RANDOM_CHARACTER)


## Only before the match.
func ask_for_new_cards() -> void:
	_send_choice(Wire.NEW_CARDS)


func _send_choice(choice: int) -> void:
	var buffer := Wire.start(Wire.CHOOSE)
	buffer.put_u8(choice)
	_transport.send(0, buffer.data_array, true)


func summary() -> Dictionary:
	var players := {slot: body.global_position}
	for other: int in puppets:
		players[other] = puppets[other].global_position
	return LevelSummary.make(level, players)


func _show_held(item: Item, holder: int) -> void:
	var eye := Vector3.ZERO
	var yaw := 0.0
	if holder == slot:
		eye = _camera.global_position
		yaw = _camera.global_basis.get_euler().y
	elif puppets.has(holder):
		eye = puppets[holder].eye_position()
		yaw = puppets[holder].look_yaw()
	else:
		return
	var turn := Basis(Vector3.UP, yaw)
	item.global_transform = Transform3D(turn, eye + turn * Vector3(0.0, -0.6, -0.85))


func _find_helpable() -> void:
	helpable = ""
	if body.mode != Player.Mode.UP or body.is_carrying:
		return
	for other: int in puppets:
		if puppets[other].mode == Player.Mode.DOWN and body.can_help(puppets[other].global_position):
			helpable = names[other]


func _predict(delta: float) -> void:
	_seq += 1
	var commands: PlayerCommands = source.next_commands()
	commands.seq = _seq
	var step := Step.new()
	step.commands = commands.rounded()
	body.simulate(step.commands, delta)
	step.after = body.save_state()
	_history.append(step)
	if _history.size() > HISTORY_LIMIT:
		_history.pop_front()


## Compares the host's answer with the prediction for that tick. If they differ,
## starts from the host's version and replays the commands it has not seen yet.
func _reconcile(delta: float) -> void:
	var truth := _truth
	_truth = null
	var predicted: PlayerState = null
	while not _history.is_empty() and _history[0].commands.seq <= _truth_seq:
		var step: Step = _history.pop_front()
		if step.commands.seq == _truth_seq:
			predicted = step.after
	if predicted != null and predicted.matches(truth):
		return
	var shown := body.global_position
	body.load_state(truth)
	for step in _history:
		body.simulate(step.commands, delta)
		step.after = body.save_state()
	var change := shown - body.global_position
	if predicted == null:
		return
	corrections += 1
	largest_correction = maxf(largest_correction, change.length())
	_offset = _offset + change if change.length() < SNAP_DISTANCE else Vector3.ZERO


func _send_commands() -> void:
	var count := mini(_history.size(), Wire.COMMANDS_PER_MESSAGE)
	if count == 0:
		return
	var buffer := Wire.start(Wire.COMMANDS)
	var first := _history.size() - count
	buffer.put_u32(_history[first].commands.seq)
	buffer.put_u32(maxi(roundi(_tick + _clock - VIEW_DELAY), 0))
	buffer.put_u8(count)
	for i in range(first, _history.size()):
		_history[i].commands.write(buffer)
	_transport.send(0, buffer.data_array, false)


func _on_connected(_peer: int) -> void:
	var buffer := Wire.start(Wire.HELLO)
	buffer.put_u8(Wire.VERSION)
	buffer.put_data(Wire.clean_name(player_name).to_utf8_buffer())
	_transport.send(0, buffer.data_array, true)


func _on_received(_peer: int, bytes: PackedByteArray) -> void:
	if bytes.is_empty() or _over:
		return
	var buffer := Wire.open(bytes)
	if bytes[0] == Wire.WELCOME and slot < 0:
		_read_welcome(buffer)
	elif bytes[0] == Wire.REFUSED:
		_end(buffer.get_utf8_string())
	if slot < 0 or _over:
		return
	match bytes[0]:
		Wire.PLAYER_JOINED:
			var other := buffer.get_u8()
			names[other] = Wire.clean_name(buffer.get_utf8_string())
			if other != slot and not puppets.has(other):
				puppets[other] = Puppet.create(other, names[other])
				add_child(puppets[other])
		Wire.PLAYER_LEFT:
			var other := buffer.get_u8()
			names.erase(other)
			characters.erase(other)
			if puppets.has(other):
				puppets[other].queue_free()
				puppets.erase(other)
		Wire.ITEM:
			_read_item(buffer)
		Wire.DOOR:
			var id := buffer.get_u8()
			var target := buffer.get_float()
			if id < level.doors.size():
				level.doors[id].swing_to(target, buffer.get_u8() == 1)
				level.doors[id].is_locked = buffer.get_u8() == 1
		Wire.BOARDS:
			var id := buffer.get_u8()
			if id < level.boards.size():
				level.boards[id].show_planks(buffer.get_u8())
		Wire.SEARCHED:
			var id := buffer.get_u16()
			if id < level.searches.size():
				level.searches[id].searched = true
		Wire.SUPPLIES:
			_read_supplies(buffer)
		Wire.MATCH:
			_read_match(buffer)
		Wire.INVENTORY:
			_read_inventory(buffer)
		Wire.NOTICE:
			notice = buffer.get_utf8_string()
			_notice_ticks = 150
		Wire.CARDS:
			hand.clear()
			for i in buffer.get_u8():
				hand.append(Characters.ids()[mini(buffer.get_u8(), Characters.ids().size() - 1)])
			hand_number += 1
		Wire.CHARACTER:
			_read_character(buffer)
		Wire.HINT:
			hint = buffer.get_utf8_string()
		Wire.NPCS:
			for i in buffer.get_u8():
				var id := buffer.get_u8()
				var who := buffer.get_u8()
				if not npcs.has(id):
					npcs[id] = NpcPuppet.new(who)
					add_child(npcs[id])
		Wire.SECRET:
			_read_secret(buffer)
		Wire.SNAPSHOT:
			_read_snapshot(buffer)


func _read_welcome(buffer: StreamPeerBuffer) -> void:
	var new_slot := buffer.get_u8()
	buffer.get_u32()
	var map := buffer.get_utf8_string()
	if not map.begins_with("res://maps/") or not ResourceLoader.exists(map):
		_end("This game does not have the host's map")
		return
	slot = new_slot
	level = Level.new(map)
	_search_reach = MatchRules.load_data("loot")["search_reach"]
	for item in level.items:
		item.simulated = false
	add_child(level.root)
	_track_new_items()
	_daylight = Daylight.new(level.root)
	add_child(_daylight)
	body = (load("res://world/player/player.tscn") as PackedScene).instantiate()
	body.position = level.spawns[slot % level.spawns.size()]
	add_child(body)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	_camera.near = 0.05
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_weapon = HeldWeapon.new()
	_weapon.position = Vector3(0.32, -0.36, -0.62)
	_camera.add_child(_weapon)
	_eye_now = body.eye_position()
	_eye_before = _eye_now
	joined.emit()


func _read_character(buffer: StreamPeerBuffer) -> void:
	var other := buffer.get_u8()
	var number := buffer.get_u8()
	var id: String = Characters.ids()[number] if number < Characters.ids().size() else ""
	characters[other] = id
	if other == slot:
		body.set_traits(Characters.traits(id))
		if not id.is_empty():
			hand.clear()
	elif puppets.has(other):
		puppets[other].dress(id)


func _read_secret(buffer: StreamPeerBuffer) -> void:
	var note: Variant = JSON.parse_string(buffer.get_utf8_string())
	if not note is Dictionary:
		return
	secret = note
	if secret.has("at") and _hideout == null:
		_hideout = Label3D.new()
		_hideout.text = "YOUR HIDING PLACE\nLeave supplies on the ground here"
		_hideout.font_size = 40
		_hideout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_hideout.modulate = Color(1.0, 0.78, 0.35)
		_hideout.visibility_range_end = 45.0
		_hideout.position = Vector3(secret["at"][0], 1.6, secret["at"][2])
		add_child(_hideout)


func _track_new_items() -> void:
	while _item_ticks.size() < level.items.size():
		_item_ticks.append(0)
		_item_paths.append(MotionPath.new())
		_item_holders.append(Wire.NOBODY)


func _read_supplies(buffer: StreamPeerBuffer) -> void:
	var kinds: Array = MatchRules.load_data("items").keys()
	var supplies := PackedStringArray()
	for i in buffer.get_u16():
		supplies.append(kinds[mini(buffer.get_u8(), kinds.size() - 1)])
	level.add_supplies(supplies, false)
	_track_new_items()


func _read_match(buffer: StreamPeerBuffer) -> void:
	var state: Variant = JSON.parse_string(buffer.get_utf8_string())
	if state is Dictionary and (state.has("phase") or state.has("mission")):
		match_state = state
		phase_left = state.get("left", 0.0)
		for board in level.notice_boards:
			board.show_state(state)


func _read_item(buffer: StreamPeerBuffer) -> void:
	var id := buffer.get_u16()
	if id >= level.items.size():
		return
	var tick := buffer.get_u32()
	var place := buffer.get_u8()
	_item_holders[id] = buffer.get_u8()
	_item_ticks[id] = tick
	_item_paths[id].clear()
	var where := Wire.get_place(buffer)
	if place == Item.Place.WORLD:
		_item_paths[id].add(tick, where)
		level.items[id].put_down(where)
	else:
		level.items[id].pick_up(place as Item.Place)


func _read_inventory(buffer: StreamPeerBuffer) -> void:
	for item in body.belongings():
		item.spoiled = false  # Nobody can tell once it is out of their hands
	var carried := buffer.get_u16()
	var is_spoiled := buffer.get_u8() == 1
	body.carried = level.items[carried] if carried < level.items.size() else null
	if body.carried != null:
		body.carried.spoiled = is_spoiled
	body.pockets.clear()
	for i in buffer.get_u8():
		var id := buffer.get_u16()
		is_spoiled = buffer.get_u8() == 1
		if id < level.items.size():
			level.items[id].spoiled = is_spoiled
			body.pockets.append(level.items[id])
	for item in body.pockets:
		item.rounds = buffer.get_u8()
	body.worn.clear()
	for i in buffer.get_u8():
		var id := buffer.get_u16()
		if id < level.items.size():
			body.worn[level.items[id].wear] = level.items[id]
	var rounds := buffer.get_u8()
	if body.worn.has("shoulder"):
		body.worn["shoulder"].rounds = rounds


func _read_snapshot(buffer: StreamPeerBuffer) -> void:
	var tick := buffer.get_u32()
	if tick <= _newest_snapshot:
		return
	_newest_snapshot = tick
	var clock := float(tick - _tick)
	if not _clock_set or absf(clock - _clock) > 30.0:
		_clock = clock
		_clock_set = true
	else:
		_clock = lerpf(_clock, clock, 0.05)
	_truth_seq = buffer.get_u32()
	_truth = PlayerState.read(buffer)
	health = buffer.get_u8()
	warmth = buffer.get_u8()
	seconds_left = buffer.get_u16()
	help_progress = buffer.get_u8()
	hits = buffer.get_u8()
	for i in buffer.get_u8():
		var other := buffer.get_u8()
		var place := Wire.get_place(buffer)
		var bits := buffer.get_u8()
		if puppets.has(other):
			puppets[other].path.add(tick, place, bits)
	for i in buffer.get_u8():
		var id := buffer.get_u16()
		var place := Wire.get_place(buffer)
		if id < level.items.size() and tick > _item_ticks[id]:
			_item_paths[id].add(tick, place)
	for i in buffer.get_u8():
		var id := buffer.get_u16()
		var place := Wire.get_rough(buffer)
		var turn := Basis(Vector3.UP, buffer.get_8() / 127.0 * PI)
		var bits := buffer.get_u8()
		if not attackers.has(id):
			attackers[id] = AttackerPuppet.new(bits >> 5)
			add_child(attackers[id])
		attackers[id].last_seen = tick
		attackers[id].path.add(tick, Transform3D(turn, place), bits)
	for i in buffer.get_u8():
		var id := buffer.get_u8()
		var place := Wire.get_rough(buffer)
		var turn := Basis(Vector3.UP, buffer.get_8() / 127.0 * PI)
		var bits := buffer.get_u8()
		if npcs.has(id):
			npcs[id].last_seen = tick
			npcs[id].path.add(tick, Transform3D(turn, place), bits)


func _end(reason: String) -> void:
	if _over:
		return
	_over = true
	ended.emit(reason)
