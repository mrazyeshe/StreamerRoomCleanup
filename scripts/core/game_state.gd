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
]

var money: int = 0
var xp: int = 0
var level: int = 1
var owned: Dictionary = {}
var carried: Array = []
var carried_value: int = 0
var carried_xp: int = 0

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


# ---------- что несём ----------

func carry_count() -> int:
	return carried.size()


func carry_free() -> int:
	return carry_capacity() - carried.size()


func try_pick(type_id: String, item_name: String, value: int, item_xp: int) -> bool:
	if carry_free() <= 0:
		return false
	carried.append({"type": type_id, "name": item_name, "value": value})
	carried_value += value
	carried_xp += item_xp
	lifetime_items += 1
	stats_changed.emit()
	return true


func deliver_all() -> Dictionary:
	var result: Dictionary = {"money": carried_value, "xp": carried_xp, "count": carried.size()}
	money += carried_value
	var gained_xp: int = carried_xp
	reset_carry()
	add_xp(gained_xp)
	stats_changed.emit()
	return result


func reset_carry() -> void:
	carried.clear()
	carried_value = 0
	carried_xp = 0


# ---------- деньги и опыт ----------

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
