class_name PlayerState
extends RefCounted
## Everything that decides how a player's body moves next. The host sends it to
## the owning player, who compares it with what they predicted.

const BYTES := 37

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var stamina := 0.0
var recovery_wait := 0.0
var eye_height := 0.0
var sprinting := false
var crouching := false
var grounded := false
var carrying := false


func write(buffer: StreamPeerBuffer) -> void:
	for value: float in [
		position.x, position.y, position.z, velocity.x, velocity.y, velocity.z,
		stamina, recovery_wait, eye_height,
	]:
		buffer.put_float(value)
	buffer.put_u8(
		(1 if sprinting else 0) | (2 if crouching else 0)
		| (4 if grounded else 0) | (8 if carrying else 0)
	)


static func read(buffer: StreamPeerBuffer) -> PlayerState:
	var result := PlayerState.new()
	result.position = Vector3(buffer.get_float(), buffer.get_float(), buffer.get_float())
	result.velocity = Vector3(buffer.get_float(), buffer.get_float(), buffer.get_float())
	result.stamina = buffer.get_float()
	result.recovery_wait = buffer.get_float()
	result.eye_height = buffer.get_float()
	var flags := buffer.get_u8()
	result.sprinting = flags & 1 != 0
	result.crouching = flags & 2 != 0
	result.grounded = flags & 4 != 0
	result.carrying = flags & 8 != 0
	return result


func matches(other: PlayerState) -> bool:
	return (
		position.distance_to(other.position) < 0.01
		and velocity.distance_to(other.velocity) < 0.05
		and absf(stamina - other.stamina) < 0.1
		and sprinting == other.sprinting
		and crouching == other.crouching
		and carrying == other.carrying
	)
