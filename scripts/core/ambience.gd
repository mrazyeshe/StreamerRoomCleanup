extends Node
## Фоновая музыка, шум комнаты и 3D-звуки техники (ПК, мониторы).

var music_player: AudioStreamPlayer
var tone_player: AudioStreamPlayer


static func loopable(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var st = load(path)
	if st is AudioStreamWAV:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.data.size() / 2)
	return st


func start(parent3d: Node3D, with_machines: bool) -> void:
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	music_player.stream = loopable("res://audio/music_lofi.wav")
	music_player.volume_db = -4.0
	add_child(music_player)
	if music_player.stream != null:
		music_player.play()

	tone_player = AudioStreamPlayer.new()
	tone_player.bus = "Ambient"
	tone_player.stream = loopable("res://audio/room_tone.wav")
	tone_player.volume_db = -16.0
	add_child(tone_player)
	if tone_player.stream != null:
		tone_player.play()

	if with_machines:
		add_machine(parent3d, "res://audio/hum_pc.wav", Vector3(0.75, 0.3, -3.0), -2.0, 3.0)
		add_machine(parent3d, "res://audio/buzz_monitor.wav", Vector3(-1.2, 1.2, -3.0), -8.0, 2.0)


## Зацикленный 3D-звук в точке мира. Возвращает плеер.
func add_machine(parent3d: Node3D, path: String, pos: Vector3, vol_db: float, unit: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "Ambient"
	p.stream = loopable(path)
	p.volume_db = vol_db
	p.unit_size = unit
	p.max_distance = 14.0
	p.position = pos
	parent3d.add_child(p)
	if p.stream != null:
		p.play()
	return p
