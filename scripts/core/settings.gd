extends Node
## Настройки игры: качество графики, громкость, ник стримера. Сохраняются в файл.

const PATH := "user://settings.json"
const NICKS: Array = ["xDarkStream", "NeonQueen", "ProGamerVasya", "SleepyOwl", "MrCrunch", "LiveFromBed"]
const QUALITY_NAMES: Array = ["Низкая", "Средняя", "Высокая"]

var quality: int = 1
var music: float = 0.7
var sfx: float = 0.9
var ambient: float = 0.8
var nick: String = "xDarkStream"


func _ready() -> void:
	for n in ["Music", "SFX", "Ambient"]:
		if AudioServer.get_bus_index(n) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, n)
			AudioServer.set_bus_send(idx, "Master")
	load_settings()
	apply_audio()


func apply_audio() -> void:
	_set_bus("Music", music)
	_set_bus("SFX", sfx)
	_set_bus("Ambient", ambient)


func _set_bus(bus_name: String, v: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(idx, v <= 0.001)


func apply_viewport(vp: Viewport) -> void:
	vp.msaa_3d = Viewport.MSAA_2X if quality >= 2 else Viewport.MSAA_DISABLED


func next_nick() -> void:
	var i: int = NICKS.find(nick)
	nick = String(NICKS[(i + 1) % NICKS.size()])


func save_settings() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"quality": quality, "music": music, "sfx": sfx, "ambient": ambient, "nick": nick}))


func load_settings() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	quality = clampi(int(data.get("quality", 1)), 0, 2)
	music = clampf(float(data.get("music", 0.7)), 0.0, 1.0)
	sfx = clampf(float(data.get("sfx", 0.9)), 0.0, 1.0)
	ambient = clampf(float(data.get("ambient", 0.8)), 0.0, 1.0)
	nick = String(data.get("nick", "xDarkStream"))
