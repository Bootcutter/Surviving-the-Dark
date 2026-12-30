class_name PlayerState
extends RefCounted
## Everything that decides how a player's body moves next. The host sends it to
## the owning player, who compares it with what they predicted.

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var stamina := 0.0
var recovery_wait := 0.0
var eye_height := 0.0
var sprinting := false
var crouching := false
var grounded := false
var carrying := false
var has_rifle := false
var has_pistol := false
var gun := 0
var mode := 0
var strike := 0
var strike_ticks := 0


func write(buffer: StreamPeerBuffer) -> void:
	for value: float in [
		position.x, position.y, position.z, velocity.x, velocity.y, velocity.z,
		stamina, recovery_wait, eye_height,
	]:
		buffer.put_float(value)
	buffer.put_u8(
		(1 if sprinting else 0) | (2 if crouching else 0)
		| (4 if grounded else 0) | (8 if carrying else 0)
		| (16 if has_rifle else 0) | (32 if has_pistol else 0) | gun << 6
	)
	buffer.put_u8(mode | strike << 4)
	buffer.put_u8(strike_ticks)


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
	result.has_rifle = flags & 16 != 0
	result.has_pistol = flags & 32 != 0
	result.gun = flags >> 6
	var action := buffer.get_u8()
	result.mode = action & 15
	result.strike = action >> 4
	result.strike_ticks = buffer.get_u8()
	return result


func matches(other: PlayerState) -> bool:
	return (
		position.distance_to(other.position) < 0.01
		and velocity.distance_to(other.velocity) < 0.05
		and absf(stamina - other.stamina) < 0.1
		and sprinting == other.sprinting
		and crouching == other.crouching
		and carrying == other.carrying
		and has_rifle == other.has_rifle
		and has_pistol == other.has_pistol
		and gun == other.gun
		and mode == other.mode
		and strike == other.strike
	)
