extends RefCounted
## Фабрика мусора: каждый вид собирается из примитивов с небольшой
## случайностью (цвет, размер, наклон), поэтому предметы не одинаковые.

const MeshBatch = preload("res://scripts/core/mesh_batch.gd")
const TrashItemScript = preload("res://scripts/world/trash_item.gd")

const TYPES: Dictionary = {
	"pizza": {"name": "Коробка от пиццы", "value": 12, "slots": 2},
	"burger": {"name": "Остатки бургера", "value": 6, "slots": 1},
	"fries": {"name": "Картофель фри", "value": 4, "slots": 1},
	"can": {"name": "Жестяная банка", "value": 3, "slots": 1},
	"energy": {"name": "Банка энергетика", "value": 5, "slots": 1},
	"bottle": {"name": "Пластиковая бутылка", "value": 3, "slots": 1},
	"cup": {"name": "Стаканчик", "value": 3, "slots": 1},
	"napkin": {"name": "Бумажная салфетка", "value": 1, "slots": 1},
	"crumbs": {"name": "Крошки", "value": 2, "slots": 1},
	"sock": {"name": "Грязный носок", "value": 3, "slots": 1, "laundry": true},
	"shirt": {"name": "Грязная футболка", "value": 6, "slots": 1, "laundry": true},
	"hoodie": {"name": "Грязная толстовка", "value": 9, "slots": 1, "laundry": true},
	"towel": {"name": "Мокрое полотенце", "value": 6, "slots": 1, "laundry": true},
	"jeans": {"name": "Грязные джинсы", "value": 8, "slots": 1, "laundry": true},
	"flyer": {"name": "Рекламный листок", "value": 1, "slots": 1},
	"tproll": {"name": "Пустая втулка", "value": 2, "slots": 1},
	"chips": {"name": "Пачка из-под чипсов", "value": 3, "slots": 1},
	"noodles": {"name": "Лапша быстрого приготовления", "value": 6, "slots": 1},
	"plate": {"name": "Тарелка с остатками", "value": 7, "slots": 1},
	"moldy": {"name": "Заплесневелый зелёный бургер", "value": 150, "slots": 1},
}


const POOL_FLOOR: Array = [["pizza", 2], ["burger", 2], ["fries", 2], ["can", 4], ["energy", 2], ["bottle", 3], ["cup", 2], ["napkin", 4], ["crumbs", 2], ["chips", 3], ["noodles", 2], ["plate", 1], ["sock", 2], ["shirt", 2], ["hoodie", 1], ["towel", 1]]
const POOL_DESK: Array = [["can", 3], ["energy", 3], ["cup", 2], ["noodles", 2], ["napkin", 2], ["fries", 2], ["bottle", 2], ["burger", 2], ["chips", 2], ["plate", 1]]
const POOL_BED: Array = [["shirt", 3], ["sock", 2], ["hoodie", 2], ["chips", 2], ["can", 1], ["pizza", 1], ["jeans", 1]]
const POOL_TOP: Array = [["can", 3], ["cup", 2], ["napkin", 2], ["energy", 2]]
const POOL_HALL: Array = [["burger", 2], ["fries", 2], ["can", 3], ["bottle", 2], ["napkin", 3], ["chips", 2], ["flyer", 4], ["pizza", 1]]
const POOL_BATH: Array = [["towel", 3], ["sock", 2], ["shirt", 2], ["hoodie", 1], ["jeans", 1], ["tproll", 2], ["bottle", 1], ["napkin", 1]]


static func create(type_id: String, pos: Vector3, yaw_deg: float, rng: RandomNumberGenerator) -> StaticBody3D:
	var b = MeshBatch.new()
	var extent: Vector3 = Vector3(0.2, 0.1, 0.2)
	match type_id:
		"pizza":
			extent = _pizza(b, rng)
		"burger":
			extent = _burger(b, rng)
		"fries":
			extent = _fries(b, rng)
		"can":
			extent = _can(b, rng, false)
		"energy":
			extent = _can(b, rng, true)
		"bottle":
			extent = _bottle(b, rng)
		"cup":
			extent = _cup(b, rng)
		"napkin":
			extent = _napkin(b, rng)
		"crumbs":
			extent = _crumbs(b, rng)
		"sock":
			extent = _sock(b, rng)
		"shirt":
			extent = _shirt(b, rng)
		"chips":
			extent = _chips(b, rng)
		"noodles":
			extent = _noodles(b, rng)
		"plate":
			extent = _plate(b, rng)
		"hoodie":
			extent = _hoodie(b, rng)
		"towel":
			extent = _towel(b, rng)
		"jeans":
			extent = _jeans(b, rng)
		"flyer":
			extent = _flyer(b, rng)
		"tproll":
			extent = _tproll(b, rng)
		"moldy":
			extent = _moldy(b, rng)
		_:
			extent = _can(b, rng, false)
	var info: Dictionary = TYPES[type_id] if TYPES.has(type_id) else TYPES["can"]
	var item = TrashItemScript.new()
	item.name = type_id
	item.position = pos
	item.rotation.y = deg_to_rad(yaw_deg)
	item.type_id = type_id
	item.item_name = String(info["name"])
	item.value = int(info["value"])
	item.slots = int(info["slots"])
	item.xp_reward = 2 + int(item.value / 2)
	item.secret = (type_id == "moldy")
	item.laundry = bool(info.get("laundry", false))
	item.setup(b.make_instance(MeshBatch.lit_material()), extent, Vector3(0.0, extent.y * 0.5, 0.0))
	return item


static func _vary(c: Color, rng: RandomNumberGenerator) -> Color:
	var f: float = rng.randf_range(0.85, 1.15)
	return Color(c.r * f, c.g * f, c.b * f, 1.0)


static func _pizza(b, rng: RandomNumberGenerator) -> Vector3:
	var s: float = rng.randf_range(0.85, 1.1)
	var card: Color = _vary(Color(0.72, 0.54, 0.34), rng)
	b.box(MeshBatch.T(Vector3(0, 0.02, 0)), Vector3(0.36 * s, 0.04, 0.36 * s), card)
	var open: float = rng.randf_range(0.5, 1.1)
	var lb: Basis = Basis(Vector3.RIGHT, -open)
	var hinge: Vector3 = Vector3(0, 0.04, -0.18 * s)
	b.box(Transform3D(lb, hinge + lb * Vector3(0, 0.01, 0.18 * s)), Vector3(0.36 * s, 0.02, 0.36 * s), card.darkened(0.12))
	b.cyl(MeshBatch.T(Vector3(0, 0.0425, 0.02)), 0.11 * s, 0.11 * s, 0.005, Color(0.8, 0.4, 0.15), 10)
	b.box(MeshBatch.T(Vector3(0.07 * s, 0.055, 0.06), Vector3(0, rng.randf_range(-0.6, 0.6), 0)), Vector3(0.1, 0.03, 0.05), Color(0.82, 0.58, 0.26))
	for i in 3:
		var p: Vector3 = Vector3(rng.randf_range(-0.08, 0.08), 0.047, rng.randf_range(-0.08, 0.08))
		b.cyl(MeshBatch.T(p), 0.025, 0.025, 0.006, Color(0.65, 0.15, 0.12), 8)
	return Vector3(0.38 * s, 0.06 + 0.36 * s * sin(open), 0.38 * s)


static func _burger(b, rng: RandomNumberGenerator) -> Vector3:
	var wrap: Color = _vary(Color(0.85, 0.7, 0.2), rng)
	b.box(MeshBatch.T(Vector3(0, 0.006, 0), Vector3(0, rng.randf_range(0.0, 3.0), 0)), Vector3(0.22, 0.012, 0.2), wrap)
	b.ellipsoid(MeshBatch.T(Vector3(-0.07, 0.035, 0.05)), Vector3(0.05, 0.035, 0.05), wrap.lightened(0.12))
	b.ellipsoid(MeshBatch.T(Vector3(0.08, 0.04, -0.05)), Vector3(0.04, 0.04, 0.045), Color(0.8, 0.2, 0.15))
	b.ellipsoid(MeshBatch.T(Vector3(0.0, 0.03, 0.0)), Vector3(0.06, 0.02, 0.06), Color(0.8, 0.55, 0.25))
	b.cyl(MeshBatch.T(Vector3(0, 0.048, 0)), 0.05, 0.05, 0.016, Color(0.3, 0.16, 0.1), 9)
	b.cyl(MeshBatch.T(Vector3(0, 0.06, 0)), 0.058, 0.058, 0.006, Color(0.3, 0.65, 0.2), 9)
	b.ellipsoid(MeshBatch.T(Vector3(0, 0.08, 0)), Vector3(0.062, 0.03, 0.062), Color(0.85, 0.6, 0.28))
	return Vector3(0.24, 0.12, 0.22)


static func _fries(b, rng: RandomNumberGenerator) -> Vector3:
	b.box(MeshBatch.T(Vector3(0, 0.05, 0)), Vector3(0.09, 0.1, 0.045), Color(0.8, 0.12, 0.1))
	b.box(MeshBatch.T(Vector3(0, 0.045, 0.024)), Vector3(0.07, 0.06, 0.006), Color(0.95, 0.9, 0.85))
	for i in 7:
		var x: float = -0.035 + 0.0117 * float(i)
		b.box(MeshBatch.T(Vector3(x, 0.125, rng.randf_range(-0.01, 0.01)), Vector3(0, 0, rng.randf_range(-0.25, 0.25))), Vector3(0.012, 0.07, 0.012), Color(0.95, 0.78, 0.25))
	for i in 3:
		b.box(MeshBatch.T(Vector3(rng.randf_range(-0.1, 0.1), 0.006, rng.randf_range(0.04, 0.12)), Vector3(0, rng.randf_range(0, 3.1), 0)), Vector3(0.012, 0.012, 0.07), Color(0.9, 0.72, 0.22))
	return Vector3(0.22, 0.17, 0.2)


static func _can(b, rng: RandomNumberGenerator, neon: bool) -> Vector3:
	var pal: Array = [Color(0.8, 0.15, 0.12), Color(0.15, 0.35, 0.85), Color(0.7, 0.72, 0.75), Color(0.2, 0.65, 0.3), Color(0.9, 0.55, 0.1)]
	if neon:
		pal = [Color(0.45, 1.0, 0.15), Color(1.0, 0.2, 0.6), Color(0.1, 0.9, 1.0)]
	var col: Color = pal[rng.randi() % pal.size()]
	var lying: bool = rng.randf() < 0.5
	var root: Transform3D = Transform3D(Basis(), Vector3(0, 0.06, 0))
	var extent: Vector3 = Vector3(0.075, 0.125, 0.075)
	if lying:
		root = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.034, 0))
		extent = Vector3(0.13, 0.075, 0.075)
	var dark: Color = Color(0.1, 0.1, 0.12) if neon else Color(0.95, 0.95, 0.95)
	b.cyl(root * MeshBatch.T(Vector3.ZERO), 0.033, 0.033, 0.12, col, 10)
	b.cyl(root * MeshBatch.T(Vector3(0, 0.0, 0)), 0.0335, 0.0335, 0.04, dark, 10)
	b.cyl(root * MeshBatch.T(Vector3(0, 0.063, 0)), 0.028, 0.03, 0.008, Color(0.75, 0.76, 0.8), 10)
	return extent


static func _bottle(b, rng: RandomNumberGenerator) -> Vector3:
	var body_col: Color = _vary(Color(0.55, 0.8, 0.7), rng)
	var lying: bool = rng.randf() < 0.4
	var root: Transform3D = Transform3D(Basis(), Vector3(0, 0.08, 0))
	var extent: Vector3 = Vector3(0.08, 0.22, 0.08)
	if lying:
		root = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.035, 0))
		extent = Vector3(0.22, 0.08, 0.08)
	b.cyl(root * MeshBatch.T(Vector3.ZERO), 0.033, 0.033, 0.16, body_col, 10)
	b.cyl(root * MeshBatch.T(Vector3(0, 0.1, 0)), 0.033, 0.014, 0.04, body_col, 10)
	b.cyl(root * MeshBatch.T(Vector3(0, 0.127, 0)), 0.015, 0.015, 0.014, Color(0.85, 0.15, 0.15), 8)
	b.cyl(root * MeshBatch.T(Vector3(0, -0.01, 0)), 0.0345, 0.0345, 0.06, Color(0.9, 0.9, 0.95), 10)
	return extent


static func _cup(b, rng: RandomNumberGenerator) -> Vector3:
	var col: Color = _vary(Color(0.85, 0.2, 0.2), rng)
	var lying: bool = rng.randf() < 0.3
	var root: Transform3D = Transform3D(Basis(), Vector3(0, 0.055, 0))
	var extent: Vector3 = Vector3(0.09, 0.19, 0.09)
	if lying:
		root = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.04, 0))
		extent = Vector3(0.13, 0.09, 0.09)
	b.cyl(root * MeshBatch.T(Vector3.ZERO), 0.028, 0.04, 0.11, col, 10)
	b.cyl(root * MeshBatch.T(Vector3(0, 0.0, 0)), 0.0335, 0.0345, 0.04, Color(0.95, 0.95, 0.9), 10)
	b.cyl(root * MeshBatch.T(Vector3(0, 0.058, 0)), 0.043, 0.043, 0.008, Color(0.95, 0.95, 0.95), 10)
	b.cyl(root * MeshBatch.T(Vector3(0.008, 0.1, 0), Vector3(0, 0, 0.15)), 0.004, 0.004, 0.09, Color(0.9, 0.9, 0.2), 5)
	return extent


static func _napkin(b, rng: RandomNumberGenerator) -> Vector3:
	var w: Color = _vary(Color(0.95, 0.93, 0.88), rng)
	b.box(MeshBatch.T(Vector3(0, 0.002, 0), Vector3(0, rng.randf_range(0, 3.1), 0)), Vector3(0.14, 0.004, 0.14), w)
	for i in 3:
		var p: Vector3 = Vector3(rng.randf_range(-0.04, 0.04), 0.02, rng.randf_range(-0.04, 0.04))
		b.ellipsoid(MeshBatch.T(p), Vector3(0.035, 0.025, 0.035), w.darkened(0.05), 6, 4)
	b.box(MeshBatch.T(Vector3(0.0, 0.006, 0.0), Vector3(0, 0.6, 0)), Vector3(0.05, 0.004, 0.05), Color(0.8, 0.25, 0.2))
	return Vector3(0.16, 0.06, 0.16)


static func _crumbs(b, rng: RandomNumberGenerator) -> Vector3:
	for i in 16:
		var p: Vector3 = Vector3(rng.randf_range(-0.12, 0.12), 0.006, rng.randf_range(-0.12, 0.12))
		var c: Color = Color(0.82, 0.62, 0.3) if rng.randf() < 0.6 else Color(0.55, 0.38, 0.2)
		var s: float = rng.randf_range(0.01, 0.022)
		b.box(MeshBatch.T(p, Vector3(0, rng.randf_range(0, 3.1), 0)), Vector3(s, s * 0.7, s), c)
	return Vector3(0.3, 0.05, 0.3)


static func _sock(b, rng: RandomNumberGenerator) -> Vector3:
	var c: Color = _vary(Color(0.85, 0.85, 0.88), rng)
	if rng.randf() < 0.5:
		c = _vary(Color(0.3, 0.45, 0.8), rng)
	b.box(MeshBatch.T(Vector3(0, 0.014, 0)), Vector3(0.07, 0.028, 0.16), c)
	b.box(MeshBatch.T(Vector3(0.07, 0.014, 0.05), Vector3(0, 0.5, 0)), Vector3(0.07, 0.028, 0.1), c)
	b.ellipsoid(MeshBatch.T(Vector3(0.11, 0.014, 0.09)), Vector3(0.04, 0.016, 0.045), c.darkened(0.1), 6, 4)
	b.box(MeshBatch.T(Vector3(0, 0.03, -0.08)), Vector3(0.075, 0.012, 0.03), Color(0.8, 0.2, 0.25))
	return Vector3(0.2, 0.05, 0.2)


static func _shirt(b, rng: RandomNumberGenerator) -> Vector3:
	var pal: Array = [Color(0.7, 0.2, 0.3), Color(0.2, 0.5, 0.7), Color(0.85, 0.7, 0.2), Color(0.3, 0.3, 0.35), Color(0.35, 0.65, 0.4)]
	var c: Color = pal[rng.randi() % pal.size()]
	b.box(MeshBatch.T(Vector3(0, 0.01, 0)), Vector3(0.28, 0.02, 0.34), c)
	b.box(MeshBatch.T(Vector3(-0.17, 0.012, 0.1), Vector3(0, 0.4, 0)), Vector3(0.18, 0.02, 0.1), c.darkened(0.05))
	b.box(MeshBatch.T(Vector3(0.17, 0.012, -0.05), Vector3(0, -0.5, 0)), Vector3(0.18, 0.02, 0.1), c.darkened(0.05))
	b.ellipsoid(MeshBatch.T(Vector3(0.02, 0.03, -0.02)), Vector3(0.09, 0.03, 0.08), c.lightened(0.08), 6, 4)
	return Vector3(0.5, 0.07, 0.38)


static func _chips(b, rng: RandomNumberGenerator) -> Vector3:
	var pal: Array = [Color(0.95, 0.5, 0.1), Color(0.6, 0.2, 0.75), Color(0.15, 0.6, 0.35), Color(0.9, 0.2, 0.25)]
	var c: Color = pal[rng.randi() % pal.size()]
	b.box(MeshBatch.T(Vector3(0, 0.025, 0), Vector3(0, 0, rng.randf_range(-0.1, 0.1))), Vector3(0.16, 0.05, 0.22), c)
	b.ellipsoid(MeshBatch.T(Vector3(0, 0.03, -0.11)), Vector3(0.08, 0.03, 0.025), Color(0.8, 0.8, 0.85), 6, 4)
	b.ellipsoid(MeshBatch.T(Vector3(0, 0.03, 0.11)), Vector3(0.08, 0.03, 0.025), Color(0.8, 0.8, 0.85), 6, 4)
	b.box(MeshBatch.T(Vector3(0, 0.052, 0.0)), Vector3(0.1, 0.004, 0.08), Color(0.98, 0.9, 0.4))
	return Vector3(0.18, 0.08, 0.26)


static func _noodles(b, rng: RandomNumberGenerator) -> Vector3:
	var c: Color = _vary(Color(0.85, 0.2, 0.15), rng)
	b.cyl(MeshBatch.T(Vector3(0, 0.055, 0)), 0.045, 0.062, 0.11, c, 10)
	b.cyl(MeshBatch.T(Vector3(0, 0.055, 0)), 0.0505, 0.0555, 0.035, Color(0.95, 0.85, 0.2), 10)
	b.cyl(MeshBatch.T(Vector3(0, 0.112, 0)), 0.058, 0.058, 0.006, Color(0.9, 0.85, 0.65), 10)
	b.cyl(MeshBatch.T(Vector3(0.02, 0.14, 0.02), Vector3(0.4, 0, 0.3)), 0.004, 0.004, 0.11, Color(0.85, 0.85, 0.9), 5)
	b.box(MeshBatch.T(Vector3(0.09, 0.01, 0.1), Vector3(0, 0.7, 0)), Vector3(0.06, 0.005, 0.03), Color(0.9, 0.8, 0.3))
	return Vector3(0.14, 0.18, 0.14)


static func _plate(b, rng: RandomNumberGenerator) -> Vector3:
	b.cyl(MeshBatch.T(Vector3(0, 0.008, 0)), 0.12, 0.12, 0.016, Color(0.92, 0.92, 0.95), 12)
	b.cyl(MeshBatch.T(Vector3(0, 0.0175, 0)), 0.085, 0.085, 0.004, Color(0.82, 0.84, 0.88), 12)
	b.ellipsoid(MeshBatch.T(Vector3(rng.randf_range(-0.03, 0.03), 0.03, rng.randf_range(-0.03, 0.03))), Vector3(0.06, 0.02, 0.045), Color(0.5, 0.28, 0.12), 7, 4)
	b.ellipsoid(MeshBatch.T(Vector3(0.05, 0.026, -0.04)), Vector3(0.025, 0.014, 0.025), Color(0.8, 0.75, 0.25), 6, 4)
	b.box(MeshBatch.T(Vector3(-0.02, 0.025, 0.06), Vector3(0, 0.8, 0)), Vector3(0.07, 0.01, 0.01), Color(0.9, 0.88, 0.8))
	return Vector3(0.26, 0.06, 0.26)


static func _moldy(b, _rng: RandomNumberGenerator) -> Vector3:
	b.box(MeshBatch.T(Vector3(0, 0.006, 0)), Vector3(0.2, 0.012, 0.2), Color(0.55, 0.55, 0.3))
	b.ellipsoid(MeshBatch.T(Vector3(0, 0.03, 0)), Vector3(0.065, 0.022, 0.065), Color(0.5, 0.62, 0.38))
	b.cyl(MeshBatch.T(Vector3(0, 0.05, 0)), 0.055, 0.055, 0.02, Color(0.22, 0.3, 0.2), 9)
	b.cyl(MeshBatch.T(Vector3(0, 0.063, 0)), 0.062, 0.062, 0.006, Color(0.35, 0.55, 0.2), 9)
	b.ellipsoid(MeshBatch.T(Vector3(0, 0.086, 0)), Vector3(0.068, 0.034, 0.068), Color(0.4, 0.62, 0.3))
	for i in 7:
		var a: float = TAU * float(i) / 7.0
		b.ellipsoid(MeshBatch.T(Vector3(cos(a) * 0.035, 0.1, sin(a) * 0.035)), Vector3(0.022, 0.016, 0.022), Color(0.45, 1.0, 0.3), 6, 4)
	return Vector3(0.22, 0.14, 0.22)


static func _hoodie(b, rng: RandomNumberGenerator) -> Vector3:
	var pal: Array = [Color(0.25, 0.25, 0.3), Color(0.55, 0.2, 0.55), Color(0.15, 0.35, 0.55), Color(0.6, 0.25, 0.2)]
	var c: Color = pal[rng.randi() % pal.size()]
	b.box(MeshBatch.T(Vector3(0, 0.02, 0)), Vector3(0.32, 0.04, 0.38), c)
	b.box(MeshBatch.T(Vector3(-0.22, 0.02, 0.06), Vector3(0, 0.5, 0)), Vector3(0.28, 0.035, 0.1), c.darkened(0.08))
	b.box(MeshBatch.T(Vector3(0.22, 0.02, -0.08), Vector3(0, -0.6, 0)), Vector3(0.28, 0.035, 0.1), c.darkened(0.08))
	b.ellipsoid(MeshBatch.T(Vector3(0, 0.05, -0.2)), Vector3(0.1, 0.05, 0.07), c.lightened(0.1), 7, 4)
	b.box(MeshBatch.T(Vector3(0, 0.045, 0.05)), Vector3(0.14, 0.012, 0.07), c.darkened(0.2))
	return Vector3(0.5, 0.09, 0.42)


static func _towel(b, rng: RandomNumberGenerator) -> Vector3:
	var pal: Array = [Color(0.3, 0.6, 0.85), Color(0.9, 0.9, 0.95), Color(0.85, 0.4, 0.5), Color(0.35, 0.75, 0.6)]
	var c: Color = pal[rng.randi() % pal.size()]
	b.box(MeshBatch.T(Vector3(0, 0.035, 0), Vector3(0, rng.randf_range(0.0, 1.0), 0)), Vector3(0.4, 0.07, 0.22), c)
	b.box(MeshBatch.T(Vector3(0, 0.036, 0), Vector3(0, 0.0, 0)), Vector3(0.1, 0.074, 0.222), c.lightened(0.35))
	b.ellipsoid(MeshBatch.T(Vector3(0.12, 0.08, 0.02)), Vector3(0.09, 0.04, 0.08), c.darkened(0.08), 7, 4)
	return Vector3(0.44, 0.12, 0.26)


static func _jeans(b, _rng: RandomNumberGenerator) -> Vector3:
	var c: Color = Color(0.2, 0.3, 0.55)
	b.box(MeshBatch.T(Vector3(-0.06, 0.02, 0.0), Vector3(0, 0.1, 0)), Vector3(0.13, 0.04, 0.42), c)
	b.box(MeshBatch.T(Vector3(0.08, 0.03, 0.02), Vector3(0, -0.25, 0)), Vector3(0.13, 0.04, 0.42), c.darkened(0.06))
	b.box(MeshBatch.T(Vector3(0.0, 0.05, -0.2)), Vector3(0.3, 0.05, 0.07), c.lightened(0.08))
	b.box(MeshBatch.T(Vector3(0.0, 0.078, -0.2)), Vector3(0.05, 0.008, 0.02), Color(0.8, 0.7, 0.3))
	return Vector3(0.34, 0.1, 0.44)


static func _flyer(b, rng: RandomNumberGenerator) -> Vector3:
	var pal: Array = [Color(0.95, 0.85, 0.2), Color(0.9, 0.3, 0.35), Color(0.3, 0.7, 0.9), Color(0.95, 0.95, 0.9)]
	for i in 3:
		var c: Color = pal[rng.randi() % pal.size()]
		b.box(MeshBatch.T(Vector3(rng.randf_range(-0.05, 0.05), 0.002 + 0.003 * float(i), rng.randf_range(-0.05, 0.05)), Vector3(0, rng.randf_range(0.0, 3.1), 0)), Vector3(0.15, 0.003, 0.21), c)
	b.box(MeshBatch.T(Vector3(0, 0.012, 0), Vector3(0, 0.4, 0)), Vector3(0.1, 0.002, 0.04), Color(0.1, 0.1, 0.12))
	return Vector3(0.25, 0.03, 0.27)


static func _tproll(b, _rng: RandomNumberGenerator) -> Vector3:
	var root: Transform3D = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.05, 0))
	b.cyl(root * MeshBatch.T(Vector3.ZERO), 0.05, 0.05, 0.1, Color(0.85, 0.7, 0.5), 10, false)
	b.cyl(root * MeshBatch.T(Vector3.ZERO), 0.038, 0.038, 0.101, Color(0.55, 0.42, 0.28), 10, false)
	b.cyl(root * MeshBatch.T(Vector3(0, 0.0505, 0)), 0.05, 0.05, 0.002, Color(0.7, 0.55, 0.38), 10)
	return Vector3(0.12, 0.11, 0.12)
