class_name JoinedTransports
extends Transport
## Lets one host serve its own player and players on the network together.

const STRIDE := 100000

var _parts: Array[Transport] = []


func _init(parts: Array[Transport]) -> void:
	_parts = parts
	for i in parts.size():
		var base := i * STRIDE
		parts[i].peer_joined.connect(func(peer: int) -> void: peer_joined.emit(base + peer))
		parts[i].peer_left.connect(func(peer: int) -> void: peer_left.emit(base + peer))
		parts[i].received.connect(
			func(peer: int, bytes: PackedByteArray) -> void: received.emit(base + peer, bytes)
		)


func send(peer: int, bytes: PackedByteArray, reliable: bool) -> void:
	_parts[peer / STRIDE].send(peer % STRIDE, bytes, reliable)


func poll() -> void:
	for part in _parts:
		part.poll()


func drop_peer(peer: int) -> void:
	_parts[peer / STRIDE].drop_peer(peer % STRIDE)


func close() -> void:
	for part in _parts:
		part.close()


func take_sent_bytes() -> int:
	var total := 0
	for part in _parts:
		total += part.take_sent_bytes()
	return total
