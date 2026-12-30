class_name Combat
extends RefCounted
## Works out what a strike hits. Only the host uses this.

const BODY_RADIUS := 0.3
const WORLD_LAYER := 1


## Returns how many bodies were hit. Attackers are hit where the striker saw
## them, which was a moment ago on a slow connection.
static func strike(
	by: Player, spec: Dictionary, attackers: Array, players: Array, view_tick: int
) -> int:
	var found: Array = []  # [distance, target, place]
	for attacker: Attacker in attackers:
		if attacker.is_dead():
			continue
		_consider(by, spec, attacker, attacker.place_at(view_tick), found)
	for other: Player in players:
		if other != by and other.mode == Player.Mode.UP:
			_consider(by, spec, other, other.global_position, found)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var hits := mini(found.size(), int(spec["targets"]))
	for i in hits:
		var away: Vector3 = found[i][2] - by.global_position
		away.y = 0.0
		found[i][1].hurt(spec["damage"], away.normalized() * float(spec["push"]), spec["stagger"], by)
	return hits


## Follows a bullet, which strays from the aim by these angles. Returns who it hit, or null. Boards do not stop it.
static func shoot(by: Player, spec: Dictionary, attackers: Array, players: Array, view_tick: int, stray := Vector2.ZERO) -> Node3D:
	var from := by.eye_position()
	var forward := by.look_basis() * Basis.from_euler(Vector3(stray.x, stray.y, 0.0)) * Vector3.FORWARD
	var to := from + forward * float(spec["reach"])
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER)
	var wall := by.get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		to = wall["position"]
	var best: Node3D = null
	var nearest := INF
	var is_head := false
	for target: Node3D in attackers + players:
		if target == by or target is Attacker and target.is_dead() or target is Player and target.mode != Player.Mode.UP:
			continue
		var place: Vector3 = target.place_at(view_tick) if target is Attacker else target.global_position
		var tall := 1.0 if target is Player and target.is_crouching else 1.65
		var near := Geometry3D.get_closest_points_between_segments(from, to, place + Vector3.UP * 0.2, place + Vector3.UP * tall)
		if near[0].distance_to(near[1]) > float(target.spec["width"] if target is Attacker else BODY_RADIUS):
			continue
		var distance := from.distance_to(near[0])
		if distance < nearest:
			nearest = distance
			best = target
			is_head = near[1].y - place.y > tall - 0.15
	if best != null:
		var damage := float(spec["damage"]) * (float(spec["head_factor"]) if is_head else 1.0)
		best.hurt(damage, Vector3(forward.x, 0, forward.z).normalized() * float(spec["push"]), spec["stagger"], by)
	return best


## True if nothing solid stands between two bodies.
static func is_clear(world: World3D, from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER)
	return world.direct_space_state.intersect_ray(query).is_empty()


static func in_front(from: Vector3, yaw: float, to: Vector3, arc_degrees: float) -> bool:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if flat.length() < 0.4:
		return true
	var forward := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	return forward.angle_to(flat) <= deg_to_rad(arc_degrees)


static func _consider(by: Player, spec: Dictionary, target: Node3D, place: Vector3, found: Array) -> void:
	var gap := place - by.global_position
	var distance := Vector2(gap.x, gap.z).length()
	if distance > float(spec["reach"]) + BODY_RADIUS or absf(gap.y) > 1.5:
		return
	if not in_front(by.global_position, by.yaw, place, spec["arc_degrees"]):
		return
	if is_clear(by.get_world_3d(), by.eye_position(), place + Vector3.UP * 1.1):
		found.append([distance, target, place])
