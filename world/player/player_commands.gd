class_name PlayerCommands
extends RefCounted
## What a player wants to do this tick. The body only ever reads this, so the
## commands can come from the keyboard, a test, or later the network (WP-03).

var move := Vector2.ZERO  ## x is right, y is forward
var yaw := 0.0
var pitch := 0.0
var sprint := false
var crouch := false
var interact := false  ## Used up after one tick
var drop := false  ## Used up after one tick
