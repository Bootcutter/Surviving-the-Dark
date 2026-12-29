class_name MotionPath
extends RefCounted
## Recent places of one moving thing, by host tick. Clients draw other things a
## moment in the past, between two known places, so they move smoothly.

const KEEP := 40

var _ticks: Array[int] = []
var _places: Array[Transform3D] = []
var _flags: Array[bool] = []


func is_empty() -> bool:
	return _ticks.is_empty()


func clear() -> void:
	_ticks.clear()
	_places.clear()
	_flags.clear()


func add(tick: int, place: Transform3D, flag := false) -> void:
	if not _ticks.is_empty() and tick <= _ticks.back():
		return
	_ticks.append(tick)
	_places.append(place)
	_flags.append(flag)
	if _ticks.size() > KEEP:
		_ticks.pop_front()
		_places.pop_front()
		_flags.pop_front()


func sample(tick: float) -> Transform3D:
	for i in range(_ticks.size() - 1, -1, -1):
		if _ticks[i] <= tick:
			if i == _ticks.size() - 1:
				return _places[i]
			var weight := (tick - _ticks[i]) / float(_ticks[i + 1] - _ticks[i])
			return _places[i].interpolate_with(_places[i + 1], weight)
	return _places[0]


func flag_at(tick: float) -> bool:
	for i in range(_ticks.size() - 1, -1, -1):
		if _ticks[i] <= tick:
			return _flags[i]
	return _flags[0]
