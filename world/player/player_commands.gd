class_name PlayerCommands
extends RefCounted
## What a player wants to do in one tick. This is all a client may tell the
## host about its own player; the host works out what really happens.

const BYTES := 8
const SPRINT := 1
const CROUCH := 2
const INTERACT := 4
const DROP := 8
const LIGHT := 16
const HEAVY := 32
const SHOVE := 64
const USE := 128
const RIFLE := 256
const PISTOL := 512

var seq := 0
var move := Vector2.ZERO  ## x is right, y is forward
var yaw := 0.0
var pitch := 0.0
var sprint := false
var crouch := false
var interact := false  ## True for a single tick
var drop := false  ## True for a single tick
var light := false
var heavy := false
var shove := false
var use := false  ## Held down, to help someone up
var gun := 0  ## The gun they want in their hands, a Player.Gun
var view_tick := 0  ## Host only: the moment the player was looking at


func write(buffer: StreamPeerBuffer) -> void:
	buffer.put_8(roundi(clampf(move.x, -1.0, 1.0) * 100.0))
	buffer.put_8(roundi(clampf(move.y, -1.0, 1.0) * 100.0))
	buffer.put_16(roundi(wrapf(yaw, -PI, PI) / PI * 32767.0))
	buffer.put_16(roundi(clampf(pitch / (PI / 2.0), -1.0, 1.0) * 32767.0))
	buffer.put_u16(
		(SPRINT if sprint else 0) | (CROUCH if crouch else 0)
		| (INTERACT if interact else 0) | (DROP if drop else 0)
		| (LIGHT if light else 0) | (HEAVY if heavy else 0)
		| (SHOVE if shove else 0) | (USE if use else 0)
		| (RIFLE if gun == Player.Gun.RIFLE else PISTOL if gun == Player.Gun.PISTOL else 0)
	)


static func read(buffer: StreamPeerBuffer) -> PlayerCommands:
	var result := PlayerCommands.new()
	result.move = Vector2(buffer.get_8(), buffer.get_8()) / 100.0
	result.yaw = buffer.get_16() / 32767.0 * PI
	result.pitch = clampf(buffer.get_16() / 32767.0, -1.0, 1.0) * (PI / 2.0)
	var flags := buffer.get_u16()
	result.sprint = flags & SPRINT != 0
	result.crouch = flags & CROUCH != 0
	result.interact = flags & INTERACT != 0
	result.drop = flags & DROP != 0
	result.light = flags & LIGHT != 0
	result.heavy = flags & HEAVY != 0
	result.shove = flags & SHOVE != 0
	result.use = flags & USE != 0
	result.gun = Player.Gun.RIFLE if flags & RIFLE != 0 else Player.Gun.PISTOL if flags & PISTOL != 0 else Player.Gun.NONE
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
