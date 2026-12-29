class_name BadLineTransport
extends Transport
## Test tool: wraps a client's transport and makes the line slow and lossy in
## both directions. Lost reliable messages arrive late, as after a resend.

var _inner: Transport
var _delay_ticks: int
var _loss: float
var _random := RandomNumberGenerator.new()
var _tick := 0
var _outgoing: Array = []  # [due tick, peer, bytes, reliable]
var _incoming: Array = []
var _last_reliable_out := 0
var _last_reliable_in := 0


func _init(inner: Transport, delay_ticks: int, loss: float, random_seed := 1) -> void:
	_inner = inner
	_delay_ticks = delay_ticks
	_loss = loss
	_random.seed = random_seed
	inner.peer_joined.connect(func(peer: int) -> void: peer_joined.emit(peer))
	inner.peer_left.connect(_on_left)
	inner.received.connect(_on_received)


func send(peer: int, bytes: PackedByteArray, reliable: bool) -> void:
	var due := _due(reliable, _last_reliable_out)
	if due < 0:
		return
	if reliable:
		_last_reliable_out = due
	_outgoing.append([due, peer, bytes, reliable])


func poll() -> void:
	_tick += 1
	_inner.poll()
	for entry: Array in _take_due(_outgoing):
		_inner.send(entry[1], entry[2], entry[3])
	for entry: Array in _take_due(_incoming):
		if entry[2] == null:
			peer_left.emit(entry[1])
		else:
			received.emit(entry[1], entry[2])


func close() -> void:
	_inner.close()


func take_sent_bytes() -> int:
	return _inner.take_sent_bytes()


## Waits its turn behind messages that are still on the way.
func _on_left(peer: int) -> void:
	_last_reliable_in = _due(true, _last_reliable_in)
	_incoming.append([_last_reliable_in, peer, null, true])


func _on_received(peer: int, bytes: PackedByteArray) -> void:
	var reliable := bytes.size() > 0 and bytes[0] != Wire.SNAPSHOT
	var due := _due(reliable, _last_reliable_in)
	if due < 0:
		return
	if reliable:
		_last_reliable_in = due
	_incoming.append([due, peer, bytes, reliable])


func _due(reliable: bool, last_reliable: int) -> int:
	var due := _tick + _delay_ticks + _random.randi_range(0, 2)
	if _random.randf() < _loss:
		if not reliable:
			return -1
		due += _delay_ticks * 2
	return maxi(due, last_reliable) if reliable else due


func _take_due(queue: Array) -> Array:
	var due: Array = []
	var i := 0
	while i < queue.size():
		if queue[i][0] <= _tick:
			due.append(queue[i])
			queue.remove_at(i)
		else:
			i += 1
	return due
