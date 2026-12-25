extends Node
## Глобальное состояние: деньги, опыт, уровень, что несём, купленные улучшения, сохранение.

signal stats_changed
signal leveled_up(new_level: int)

const SAVE_PATH := "user://savegame.json"
const HANDS := 2

## Каталог магазина. "needs" — нужно сначала купить другое улучшение.
const UPGRADES: Array = [
	{"id": "bag1", "name": "Мусорный мешок", "desc": "+4 места для мусора", "price": 60, "level": 1, "needs": ""},
	{"id": "grabber", "name": "Хваталка", "desc": "Берёшь предметы издалека", "price": 90, "level": 1, "needs": ""},
	{"id": "rag2", "name": "Тряпка PRO", "desc": "Стирает пыль шире и быстрее", "price": 80, "level": 1, "needs": ""},
	{"id": "shoes", "name": "Кроссовки", "desc": "Бегаешь на 20% быстрее", "price": 120, "level": 2, "needs": ""},
	{"id": "bag2", "name": "Большой мешок", "desc": "Ещё +6 мест", "price": 220, "level": 2, "needs": "bag1"},
	{"id": "vacuum", "name": "Пылесос", "desc": "Втягивает мелкий мусор, быстро чистит пыль", "price": 400, "level": 3, "needs": ""},
	{"id": "cart", "name": "Тележка", "desc": "Ещё +10 мест", "price": 600, "level": 4, "needs": "bag2"},
	{"id": "drum", "name": "Большой барабан", "desc": "В стиралку влезает на 4 вещи больше", "price": 180, "level": 2, "needs": ""},
	{"id": "turbo", "name": "Турбо-стирка", "desc": "Стирка идёт 25 секунд вместо 45", "price": 260, "level": 3, "needs": ""},
]

const DIRT_DENSITY: Array = [0.7, 1.0, 1.4]
const DIRT_PAY: Array = [0.9, 1.0, 1.35]
const DIRT_NAMES: Array = ["Лёгкий", "Обычный", "Грязный"]
const LAUNDRY_MULT := 2

var money: int = 0
var xp: int = 0
var level: int = 1
var owned: Dictionary = {}
var carried: Array = []
var dirt_level: int = 1
var pay_mult: float = 1.0

var lifetime_items: int = 0
var lifetime_dust: int = 0
var lifetime_rooms: int = 0


func xp_needed() -> int:
	return 150 + 100 * (level - 1)


# ---------- улучшения ----------

func owns(id: String) -> bool:
	return owned.has(id)


func upgrade_info(id: String) -> Dictionary:
	for u in UPGRADES:
		if u["id"] == id:
			return u
	return {}


## Возвращает "" если купить можно, иначе причину.
func buy_problem(id: String) -> String:
	var u: Dictionary = upgrade_info(id)
	if u.is_empty():
		return "Нет такого товара"
	if owns(id):
		return "Уже куплено"
	if level < int(u["level"]):
		return "Нужен уровень %d" % int(u["level"])
	var need: String = String(u["needs"])
	if need != "" and not owns(need):
		return "Сначала: " + String(upgrade_info(need)["name"])
	if money < int(u["price"]):
		return "Не хватает денег"
	return ""


func try_buy(id: String) -> String:
	var problem: String = buy_problem(id)
	if problem != "":
		return problem
	money -= int(upgrade_info(id)["price"])
	owned[id] = true
	stats_changed.emit()
	return ""


func carry_capacity() -> int:
	var c: int = HANDS
	if owns("bag1"):
		c += 4
	if owns("bag2"):
		c += 6
	if owns("cart"):
		c += 10
	return c


func pickup_range() -> float:
	return 4.2 if owns("grabber") else 2.6


func wipe_radius() -> float:
	return 0.2 if owns("rag2") else 0.13


func wipe_strength() -> float:
	return 0.4 if owns("rag2") else 0.28


func walk_mult() -> float:
	return 1.2 if owns("shoes") else 1.0


func washer_capacity() -> int:
	return 6 + (4 if owns("drum") else 0)


func wash_seconds() -> float:
	return 25.0 if owns("turbo") else 45.0


func set_job(level: int) -> void:
	dirt_level = clampi(level, 0, 2)
	pay_mult = float(DIRT_PAY[dirt_level])


func dirt_density() -> float:
	return float(DIRT_DENSITY[dirt_level])


# ---------- что несём ----------

func carry_count() -> int:
	return carried.size()


func carry_free() -> int:
	return carry_capacity() - carried.size()


func laundry_count() -> int:
	var n: int = 0
	for e in carried:
		if e["laundry"]:
			n += 1
	return n


func trash_count() -> int:
	return carried.size() - laundry_count()


func trash_value() -> int:
	var v: int = 0
	for e in carried:
		if not e["laundry"]:
			v += int(e["value"])
	return int(round(float(v) * pay_mult))


func try_pick(type_id: String, item_name: String, value: int, item_xp: int, is_laundry: bool = false) -> bool:
	if carry_free() <= 0:
		return false
	carried.append({"type": type_id, "name": item_name, "value": value, "xp": item_xp, "laundry": is_laundry})
	lifetime_items += 1
	stats_changed.emit()
	return true


## Сдача обычного мусора в контейнер. Грязная одежда остаётся в руках.
func deliver_trash() -> Dictionary:
	var total_v: int = 0
	var total_xp: int = 0
	var n: int = 0
	var keep: Array = []
	for e in carried:
		if e["laundry"]:
			keep.append(e)
		else:
			total_v += int(e["value"])
			total_xp += int(e["xp"])
			n += 1
	carried = keep
	var pay: int = int(round(float(total_v) * pay_mult))
	money += pay
	add_xp(total_xp)
	stats_changed.emit()
	return {"money": pay, "xp": total_xp, "count": n}


## Достаёт из рук до max_n вещей для стирки.
func take_laundry(max_n: int) -> Array:
	var taken: Array = []
	var keep: Array = []
	for e in carried:
		if e["laundry"] and taken.size() < max_n:
			taken.append(e)
		else:
			keep.append(e)
	carried = keep
	stats_changed.emit()
	return taken


func reset_carry() -> void:
	carried.clear()


# ---------- деньги и опыт ----------

func add_job_money(amount: int) -> void:
	add_money(int(round(float(amount) * pay_mult)))


func add_money(amount: int) -> void:
	money += amount
	stats_changed.emit()


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		leveled_up.emit(level)
	stats_changed.emit()


# ---------- сохранение ----------

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	var data: Dictionary = {
		"money": money, "xp": xp, "level": level, "owned": owned.keys(),
		"lifetime_items": lifetime_items, "lifetime_dust": lifetime_dust,
		"lifetime_rooms": lifetime_rooms,
	}
	f.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	money = int(data.get("money", 0))
	xp = int(data.get("xp", 0))
	level = maxi(1, int(data.get("level", 1)))
	lifetime_items = int(data.get("lifetime_items", 0))
	lifetime_dust = int(data.get("lifetime_dust", 0))
	lifetime_rooms = int(data.get("lifetime_rooms", 0))
	owned.clear()
	var arr = data.get("owned", [])
	if typeof(arr) == TYPE_ARRAY:
		for id in arr:
			owned[String(id)] = true
	stats_changed.emit()
