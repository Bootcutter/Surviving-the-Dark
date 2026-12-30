class_name Wire
extends RefCounted
## Message types and shared limits. The first byte of every message is its type.

const VERSION := 14
const DEFAULT_PORT := 24842
const MAX_PLAYERS := 10
const MAX_NAME := 20
const NOBODY := 255
const NO_ITEM := 65535
const NO_CHARACTER := 255
const RANDOM_CHARACTER := 254
const NEW_CARDS := 253
const SNAPSHOT_EVERY := 3  ## Ticks between snapshots: 20 a second
const COMMANDS_EVERY := 2  ## Ticks between command messages: 30 a second
const COMMANDS_PER_MESSAGE := 12  ## Repeats recent ticks, so losing a few is harmless

enum {
	HELLO, COMMANDS, MOVE, CHOOSE,  # Client to host
	WELCOME, REFUSED, PLAYER_JOINED, PLAYER_LEFT, ITEM, DOOR, BOARDS, SEARCHED, SUPPLIES, MATCH, INVENTORY, NOTICE, CARDS, CHARACTER, HINT, SECRET, NPCS,  # Host to client
	SNAPSHOT,
}

## Where a player wants to move something they have.
enum Move { GROUND, CRATE, HANDS, WEAR }


static func start(type: int) -> StreamPeerBuffer:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(type)
	return buffer


static func open(bytes: PackedByteArray) -> StreamPeerBuffer:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	buffer.seek(1)
	return buffer


## Whole centimetres, for things that are many and need no more.
static func put_rough(buffer: StreamPeerBuffer, value: Vector3) -> void:
	for axis: float in [value.x, value.y, value.z]:
		buffer.put_16(clampi(roundi(axis * 100.0), -32767, 32767))


static func get_rough(buffer: StreamPeerBuffer) -> Vector3:
	return Vector3(buffer.get_16(), buffer.get_16(), buffer.get_16()) / 100.0


static func put_vector(buffer: StreamPeerBuffer, value: Vector3) -> void:
	buffer.put_float(value.x)
	buffer.put_float(value.y)
	buffer.put_float(value.z)


static func get_vector(buffer: StreamPeerBuffer) -> Vector3:
	return Vector3(buffer.get_float(), buffer.get_float(), buffer.get_float())


static func put_place(buffer: StreamPeerBuffer, place: Transform3D) -> void:
	put_vector(buffer, place.origin)
	var turn := place.basis.get_rotation_quaternion()
	for value: float in [turn.x, turn.y, turn.z, turn.w]:
		buffer.put_16(roundi(value * 32767.0))


static func get_place(buffer: StreamPeerBuffer) -> Transform3D:
	var origin := get_vector(buffer)
	var turn := Quaternion(
		buffer.get_16() / 32767.0, buffer.get_16() / 32767.0,
		buffer.get_16() / 32767.0, buffer.get_16() / 32767.0
	)
	if turn.length_squared() < 0.5:
		turn = Quaternion.IDENTITY
	return Transform3D(Basis(turn.normalized()), origin)


## Names come from other computers, so keep them short and printable.
static func clean_name(text: String) -> String:
	var result := ""
	for character in text.strip_edges().left(MAX_NAME):
		if character.unicode_at(0) >= 32:
			result += character
	return result if not result.is_empty() else "Player"
