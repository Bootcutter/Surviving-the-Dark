class_name EnetTransport
extends Transport
## The real network, over UDP.

const CHANNELS := 2

var _connection := ENetConnection.new()
var _peers: Dictionary[int, ENetPacketPeer] = {}
var _next_id := 0


static func host(port: int, max_peers: int) -> EnetTransport:
	var transport := EnetTransport.new()
	transport._next_id = 1
	if transport._connection.create_host_bound("*", port, max_peers, CHANNELS) != OK:
		return null
	return transport


static func join(address: String, port: int) -> EnetTransport:
	var transport := EnetTransport.new()
	if transport._connection.create_host(1, CHANNELS) != OK:
		return null
	if transport._connection.connect_to_host(address, port, CHANNELS) == null:
		return null
	return transport


func send(peer: int, bytes: PackedByteArray, reliable: bool) -> void:
	if not _peers.has(peer) or _peers[peer].get_state() != ENetPacketPeer.STATE_CONNECTED:
		return
	var flags := ENetPacketPeer.FLAG_RELIABLE if reliable else 0
	_peers[peer].send(0 if reliable else 1, bytes, flags)


func poll() -> void:
	while _connection != null:
		var event := _connection.service(0)
		var peer: ENetPacketPeer = event[1]
		match event[0]:
			ENetConnection.EVENT_CONNECT:
				var id := _next_id
				_next_id += 1
				_peers[id] = peer
				peer.set_meta("id", id)
				peer.set_timeout(32, 4000, 10000)
				peer_joined.emit(id)
			ENetConnection.EVENT_DISCONNECT:
				var id: int = peer.get_meta("id", 0)
				_peers.erase(id)
				peer_left.emit(id)
			ENetConnection.EVENT_RECEIVE:
				received.emit(peer.get_meta("id", 0), peer.get_packet())
			_:
				return


func drop_peer(peer: int) -> void:
	if _peers.has(peer):
		_peers[peer].peer_disconnect_later()


func close() -> void:
	if _connection == null:
		return
	for peer: ENetPacketPeer in _peers.values():
		peer.peer_disconnect_now()
	_connection.flush()
	_connection.destroy()
	_connection = null
	_peers.clear()


func take_sent_bytes() -> int:
	if _connection == null:
		return 0
	return int(_connection.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA))
