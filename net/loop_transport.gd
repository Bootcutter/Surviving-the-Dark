class_name LoopTransport
extends Transport
## Connects a client to a host inside the same program: the hosting player's own
## game, and tests.

var _inbox: Array = []  # [peer, bytes], or [peer, true] joined, or [peer, false] left
var _others: Dictionary[int, LoopTransport] = {}
var _my_id := 0
var _next_id := 1


## Call on the host's end. Returns the client's end.
func add_client() -> LoopTransport:
	var client := LoopTransport.new()
	client._my_id = _next_id
	client._others[0] = self
	_others[_next_id] = client
	_inbox.append([_next_id, true])
	client._inbox.append([0, true])
	_next_id += 1
	return client


func send(peer: int, bytes: PackedByteArray, _reliable: bool) -> void:
	if _others.has(peer):
		_others[peer]._inbox.append([_my_id, bytes])


func poll() -> void:
	var waiting := _inbox
	_inbox = []
	for entry: Array in waiting:
		if entry[1] is PackedByteArray:
			received.emit(entry[0], entry[1])
		elif entry[1]:
			peer_joined.emit(entry[0])
		else:
			_others.erase(entry[0])
			peer_left.emit(entry[0])


func drop_peer(peer: int) -> void:
	if _others.has(peer):
		_others[peer]._inbox.append([_my_id, false])
		_others.erase(peer)


func close() -> void:
	for peer: int in _others.keys():
		drop_peer(peer)
