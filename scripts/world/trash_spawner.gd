extends RefCounted
## Случайная раскладка мусора по «зонам» (пол, стол, кровать и т.д.).
## Зона: {"rect": Rect2(x, z, ширина, глубина), "y": высота, "pool": [[тип, вес], ...],
##        "density": штук на м², "excl": [Rect2 ...] запретные области, "gap": мин. расстояние}

const TrashFactory = preload("res://scripts/world/trash_factory.gd")


static func _blocked(p: Vector2, excl: Array) -> bool:
	for r in excl:
		var rr: Rect2 = r
		if rr.grow(0.12).has_point(p):
			return true
	return false


static func _pick(pool: Array, rng: RandomNumberGenerator) -> String:
	var total: float = 0.0
	for e in pool:
		total += float(e[1])
	var r: float = rng.randf() * total
	for e in pool:
		r -= float(e[1])
		if r <= 0.0:
			return String(e[0])
	return String(pool[0][0])


static func spawn(parent: Node3D, zone: Dictionary, density: float, rng: RandomNumberGenerator) -> int:
	var rect: Rect2 = zone["rect"]
	var y: float = float(zone["y"])
	var excl: Array = zone.get("excl", [])
	var gap: float = float(zone.get("gap", 0.32))
	var pool: Array = zone["pool"]
	var ok_pts: int = 0
	for i in 150:
		var q: Vector2 = Vector2(rect.position.x + rng.randf() * rect.size.x, rect.position.y + rng.randf() * rect.size.y)
		if not _blocked(q, excl):
			ok_pts += 1
	var usable: float = rect.get_area() * float(ok_pts) / 150.0
	var want_f: float = usable * float(zone["density"]) * density
	var want: int = maxi(0, int(round(want_f)) + (rng.randi_range(-1, 1) if want_f >= 2.5 else 0))
	var placed: Array = []
	var tries: int = 0
	while placed.size() < want and tries < want * 40 + 40:
		tries += 1
		var p: Vector2 = Vector2(rect.position.x + rng.randf() * rect.size.x, rect.position.y + rng.randf() * rect.size.y)
		if _blocked(p, excl):
			continue
		var close: bool = false
		for o in placed:
			if p.distance_to(o) < gap:
				close = true
				break
		if close:
			continue
		placed.append(p)
		var t: String = _pick(pool, rng)
		var item = TrashFactory.create(t, Vector3(p.x, y, p.y), rng.randf_range(0.0, 360.0), rng)
		parent.add_child(item)
	return placed.size()


## Секретная находка появляется не всегда и в одном из укромных мест.
static func spawn_secret(parent: Node3D, nooks: Array, chance: float, rng: RandomNumberGenerator) -> int:
	if nooks.is_empty() or rng.randf() > chance:
		return 0
	var pos: Vector3 = nooks[rng.randi() % nooks.size()]
	var item = TrashFactory.create("moldy", pos, rng.randf_range(0.0, 360.0), rng)
	parent.add_child(item)
	return 1
