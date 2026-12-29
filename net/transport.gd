class_name Transport
extends RefCounted
## Carries bytes between a host and its clients. On a client the host is peer 0.

signal peer_joined(peer: int)
signal peer_left(peer: int)
signal received(peer: int, bytes: PackedByteArray)


func send(_peer: int, _bytes: PackedByteArray, _reliable: bool) -> void:
	pass


## Delivers waiting messages. Called once per physics tick.
func poll() -> void:
	pass


func drop_peer(_peer: int) -> void:
	pass


func close() -> void:
	pass


## Bytes sent since the last call, where the transport can tell.
func take_sent_bytes() -> int:
	return 0
