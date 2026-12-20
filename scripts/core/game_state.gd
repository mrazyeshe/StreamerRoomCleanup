extends Node
## Глобальное состояние игры: деньги, опыт, уровень, мешок, сохранение.

signal stats_changed
signal leveled_up(new_level: int)

const SAVE_PATH := "user://savegame.json"

var money: int = 0
var xp: int = 0
var level: int = 1

var bag_capacity: int = 12
var bag_slots: int = 0
var bag_value: int = 0
var bag_xp: int = 0
var bag_count: int = 0

var lifetime_items: int = 0
var lifetime_dust: int = 0
var lifetime_rooms: int = 0


func xp_needed() -> int:
	return 80 + 40 * (level - 1)


func bag_free() -> int:
	return bag_capacity - bag_slots


func try_add_to_bag(slots: int, value: int, item_xp: int) -> bool:
	if slots > bag_free():
		return false
	bag_slots += slots
	bag_value += value
	bag_xp += item_xp
	bag_count += 1
	lifetime_items += 1
	stats_changed.emit()
	return true


func deliver_bag() -> Dictionary:
	var result: Dictionary = {"money": bag_value, "xp": bag_xp, "count": bag_count}
	money += bag_value
	var gained_xp: int = bag_xp
	bag_slots = 0
	bag_value = 0
	bag_xp = 0
	bag_count = 0
	add_xp(gained_xp)
	stats_changed.emit()
	return result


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


func reset_bag() -> void:
	bag_slots = 0
	bag_value = 0
	bag_xp = 0
	bag_count = 0


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	var data: Dictionary = {
		"money": money, "xp": xp, "level": level,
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
	stats_changed.emit()
