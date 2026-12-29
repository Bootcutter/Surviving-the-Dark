class_name PlayerCommands
extends RefCounted
## What a player wants to do in one tick. This is all a client may tell the
## host about its own player; the host works out what really happens.

const BYTES := 7
const SPRINT := 1
const CROUCH := 2
const INTERACT := 4
const DROP := 8

var seq := 0
var move := Vector2.ZERO  ## x is right, y is forward
var yaw := 0.0
var pitch := 0.0
var sprint := false
var crouch := false
var interact := false  ## True for a single tick
var drop := false  ## True for a single tick


func write(buffer: StreamPeerBuffer) -> void:
	buffer.put_8(roundi(clampf(move.x, -1.0, 1.0) * 100.0))
	buffer.put_8(roundi(clampf(move.y, -1.0, 1.0) * 100.0))
	buffer.put_16(roundi(wrapf(yaw, -PI, PI) / PI * 32767.0))
	buffer.put_16(roundi(clampf(pitch / (PI / 2.0), -1.0, 1.0) * 32767.0))
	buffer.put_u8(
		(SPRINT if sprint else 0) | (CROUCH if crouch else 0)
		| (INTERACT if interact else 0) | (DROP if drop else 0)
	)


static func read(buffer: StreamPeerBuffer) -> PlayerCommands:
	var result := PlayerCommands.new()
	result.move = Vector2(buffer.get_8(), buffer.get_8()) / 100.0
	result.yaw = buffer.get_16() / 32767.0 * PI
	result.pitch = clampf(buffer.get_16() / 32767.0, -1.0, 1.0) * (PI / 2.0)
	var flags := buffer.get_u8()
	result.sprint = flags & SPRINT != 0
	result.crouch = flags & CROUCH != 0
	result.interact = flags & INTERACT != 0
	result.drop = flags & DROP != 0
	return result


## The commands as the host will receive them. A client predicts with these, so
## rounding cannot make the two sides disagree.
func rounded() -> PlayerCommands:
	var buffer := StreamPeerBuffer.new()
	write(buffer)
	buffer.seek(0)
	var result := PlayerCommands.read(buffer)
	result.seq = seq
	return result
