extends Node
## Простой проигрыватель звуковых эффектов (пул из 8 каналов).

const NAMES: Array = ["pop", "drop", "swish", "cash", "levelup", "error", "secret", "ding"]

var _streams: Dictionary = {}
var _players: Array = []
var _next: int = 0


func _ready() -> void:
	for n in NAMES:
		var path: String = "res://audio/" + String(n) + ".wav"
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)


func play(sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()
