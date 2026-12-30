class_name Stock
extends RefCounted
## What is on the stockroom shelves. The true amounts stay with the host;
## everyone else only knows the last public count, made at dawn.

const KINDS: Array[String] = ["food", "fuel", "medicine", "parts", "weapons"]

var counted: Dictionary[String, int] = {}  ## The last public count
var spoiled := 0  ## Food that is no use, kept apart from the rest
var counted_spoiled := 0  ## As found at the last count

var _amounts: Dictionary[String, int] = {}


func _init(start: Dictionary = {}) -> void:
	for kind in KINDS:
		_amounts[kind] = int(start.get(kind, 0))
	count()


func amount(kind: String) -> int:
	return _amounts.get(kind, 0)


func add(kind: String, number := 1) -> void:
	assert(kind in KINDS and number >= 0)
	_amounts[kind] += number


## Takes all of it or nothing.
func take(kind: String, number := 1) -> bool:
	if number < 0 or amount(kind) < number:
		return false
	_amounts[kind] -= number
	return true


func has_all(needs: Dictionary) -> bool:
	return needs.keys().all(func(kind: String) -> bool: return amount(kind) >= int(needs[kind]))


## What really lies in the stockroom, when that is counted in the world.
func set_amounts(amounts: Dictionary) -> void:
	for kind in KINDS:
		_amounts[kind] = int(amounts.get(kind, 0))
	spoiled = int(amounts.get("spoiled", 0))


## Returns how much each kind changed since the last count.
func count() -> Dictionary[String, int]:
	var change: Dictionary[String, int] = {}
	for kind in KINDS:
		change[kind] = _amounts[kind] - int(counted.get(kind, 0))
	counted = _amounts.duplicate()
	counted_spoiled = spoiled
	return change
