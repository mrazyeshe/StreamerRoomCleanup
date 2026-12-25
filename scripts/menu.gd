extends Node3D
## Главное меню: камера смотрит на включённый монитор, где идёт «трансляция» из комнаты.
## По кнопке ИГРАТЬ камера влетает в монитор, и мы оказываемся в игре.

const RoomBuilderScript = preload("res://scripts/world/room_builder.gd")
const MenuUiScript = preload("res://scripts/ui/menu_ui.gd")
const AmbienceScript = preload("res://scripts/core/ambience.gd")

const CAM_START := Vector3(-1.5, 1.27, -1.75)
const CAM_END := Vector3(-1.2, 1.2, -3.0)
const LOOK_AT := Vector3(-1.2, 1.2, -3.3)
const FLY_TIME := 1.7

var cam: Camera3D
var sub: SubViewport
var room
var ui
var ambience
var t: float = 0.0
var fly_t: float = -1.0
var fade_t: float = 0.0
var scene_changed: bool = false
var smoke: bool = false
var smoke_frames: int = 0


func _ready() -> void:
	smoke = OS.get_cmdline_user_args().has("--smoke")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.load_game()
	Settings.apply_viewport(get_viewport())

	# вид «веб-камеры стримера»: второй рендер той же комнаты в текстуру монитора
	sub = SubViewport.new()
	sub.size = Vector2i(640, 360)
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub)
	var scam := Camera3D.new()
	scam.fov = 72.0
	sub.add_child(scam)
	scam.position = Vector3(-1.2, 1.5, -3.2)
	scam.rotation.y = PI

	room = RoomBuilderScript.new()
	room.name = "Room"
	room.live_texture = sub.get_texture()
	room.door_open = false
	add_child(room)
	room.build(20261220, randi(), 1.0)
	room.apply_quality(Settings.quality)

	cam = Camera3D.new()
	cam.fov = 52.0
	cam.current = true
	add_child(cam)
	cam.look_at_from_position(CAM_START, LOOK_AT)

	ambience = AmbienceScript.new()
	add_child(ambience)
	ambience.start(room, true)

	var layer := CanvasLayer.new()
	add_child(layer)
	ui = MenuUiScript.new()
	layer.add_child(ui)
	ui.play_requested.connect(_on_play)
	ui.exit_requested.connect(_on_exit)
	ui.quality_changed.connect(_on_quality)


func _process(delta: float) -> void:
	t += delta
	if smoke:
		# в автотесте меню только строится, затем сразу запускается игровая сцена
		smoke_frames += 1
		if smoke_frames == 6:
			get_tree().change_scene_to_file("res://scenes/main.tscn")
		return
	if fly_t < 0.0:
		var sway: Vector3 = Vector3(sin(t * 0.35) * 0.06, sin(t * 0.5) * 0.02, sin(t * 0.27) * 0.04)
		cam.look_at_from_position(CAM_START + sway, LOOK_AT)
		return
	fly_t += delta
	var p: float = clampf(fly_t / FLY_TIME, 0.0, 1.0)
	var e: float = p * p * (3.0 - 2.0 * p)
	cam.look_at_from_position(CAM_START.lerp(CAM_END, e), LOOK_AT)
	cam.fov = lerpf(52.0, 40.0, e)
	if p >= 1.0:
		fade_t += delta
		ui.fade = clampf(fade_t / 0.45, 0.0, 1.0)
		if fade_t >= 0.5 and not scene_changed:
			scene_changed = true
			get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_play(level: int) -> void:
	GameState.set_job(level)
	fly_t = 0.0
	Sfx.play("levelup", -6.0, 0.8)


func _on_exit() -> void:
	get_tree().quit()


func _on_quality() -> void:
	Settings.apply_viewport(get_viewport())
	room.apply_quality(Settings.quality)
