extends Control
## Интерфейс главного меню (рисуется кодом). Работает и с касаниями, и с мышью.

signal play_requested(level: int)
signal exit_requested
signal quality_changed

var state: String = "main"
var fade: float = 0.0
var flying: bool = false
var _drag: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _vp() -> Vector2:
	return get_viewport_rect().size


func _process(_delta: float) -> void:
	queue_redraw()


# ---------- раскладка ----------

func _main_rect(i: int) -> Rect2:
	return Rect2(60.0, 250.0 + float(i) * 94.0, 440.0, 78.0)


func _job_rect(i: int) -> Rect2:
	return Rect2(60.0, 160.0 + float(i) * 110.0, 520.0, 96.0)


func _back_rect() -> Rect2:
	return Rect2(60.0, 620.0, 240.0, 60.0)


func _quality_rect(i: int) -> Rect2:
	return Rect2(60.0 + float(i) * 170.0, 190.0, 160.0, 56.0)


func _slider_rect(i: int) -> Rect2:
	return Rect2(60.0, 330.0 + float(i) * 80.0, 480.0, 20.0)


func _nick_rect() -> Rect2:
	return Rect2(60.0, 560.0, 480.0, 52.0)


func _slider_value(i: int) -> float:
	if i == 0:
		return Settings.music
	if i == 1:
		return Settings.sfx
	return Settings.ambient


func _set_slider(i: int, v: float) -> void:
	var cv: float = clampf(v, 0.0, 1.0)
	if i == 0:
		Settings.music = cv
	elif i == 1:
		Settings.sfx = cv
	else:
		Settings.ambient = cv
	Settings.apply_audio()


# ---------- ввод ----------

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.position)
		else:
			_release()
	elif event is InputEventScreenDrag:
		_move(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release()
	elif event is InputEventMouseMotion and _drag != -1:
		_move(event.position)


func _press(p: Vector2) -> void:
	if flying:
		return
	if state == "main":
		if _main_rect(0).has_point(p):
			state = "job"
		elif _main_rect(1).has_point(p):
			state = "settings"
		elif _main_rect(2).has_point(p):
			exit_requested.emit()
	elif state == "job":
		for i in 3:
			if _job_rect(i).has_point(p):
				flying = true
				play_requested.emit(i)
				return
		if _back_rect().has_point(p):
			state = "main"
	elif state == "settings":
		for i in 3:
			if _quality_rect(i).has_point(p):
				Settings.quality = i
				quality_changed.emit()
				Settings.save_settings()
		for i in 3:
			if _slider_rect(i).grow(18.0).has_point(p):
				_drag = i
				_move(p)
		if _nick_rect().has_point(p):
			Settings.next_nick()
			Settings.save_settings()
		if _back_rect().has_point(p):
			state = "main"
			Settings.save_settings()


func _move(p: Vector2) -> void:
	if _drag == -1:
		return
	var r: Rect2 = _slider_rect(_drag)
	_set_slider(_drag, (p.x - r.position.x) / r.size.x)


func _release() -> void:
	if _drag != -1:
		_drag = -1
		Settings.save_settings()
		Sfx.play("pop", -4.0)


# ---------- рисование ----------

func _text(pos: Vector2, text: String, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var font: Font = get_theme_default_font()
	draw_string_outline(font, pos, text, align, width, size, 6, Color(0, 0, 0, 0.8))
	draw_string(font, pos, text, align, width, size, col)


func _panel(rect: Rect2, col: Color, radius: int = 16) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, rect)


func _button(rect: Rect2, label: String, col: Color, size: int = 30) -> void:
	_panel(rect, col)
	_text(Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + float(size) * 0.35), label, size, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)


func _draw() -> void:
	var s: Vector2 = _vp()
	if not flying:
		draw_rect(Rect2(0.0, 0.0, 640.0, s.y), Color(0.02, 0.02, 0.06, 0.55))
		_text(Vector2(60.0, 90.0), "STREAMER ROOM", 54, Color(1.0, 0.3, 0.65))
		_text(Vector2(60.0, 150.0), "CLEANUP", 54, Color(0.3, 0.9, 1.0))
		_text(Vector2(60.0, 190.0), "уютный симулятор уборки", 20, Color(0.8, 0.85, 1.0))
		if state == "main":
			_draw_main()
		elif state == "job":
			_draw_job()
		else:
			_draw_settings()
		_text(Vector2(s.x - 330.0, 40.0), "Баланс: %d $   Ур. %d" % [GameState.money, GameState.level], 22, Color(0.6, 1.0, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 300.0)
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, fade))


func _draw_main() -> void:
	_button(_main_rect(0), "ИГРАТЬ", Color(0.1, 0.65, 0.45, 0.95), 34)
	_button(_main_rect(1), "НАСТРОЙКИ", Color(0.2, 0.35, 0.7, 0.95), 30)
	_button(_main_rect(2), "ВЫХОД", Color(0.6, 0.2, 0.25, 0.95), 30)


func _draw_job() -> void:
	var names: Array = GameState.DIRT_NAMES
	var descs: Array = ["Меньше мусора, платят x0.90", "Стандартный беспорядок, x1.00", "Много мусора, платят x1.35"]
	var cols: Array = [Color(0.15, 0.5, 0.35, 0.95), Color(0.2, 0.4, 0.7, 0.95), Color(0.65, 0.3, 0.2, 0.95)]
	_text(Vector2(60.0, 130.0), "Выбери заказ", 30, Color(1, 1, 1))
	for i in 3:
		var r: Rect2 = _job_rect(i)
		_panel(r, cols[i])
		_text(Vector2(r.position.x + 24.0, r.position.y + 42.0), String(names[i]) + " заказ", 30, Color(1, 1, 1))
		_text(Vector2(r.position.x + 24.0, r.position.y + 76.0), String(descs[i]), 20, Color(0.9, 0.95, 1.0))
	_button(_back_rect(), "НАЗАД", Color(0.3, 0.3, 0.4, 0.95), 26)


func _draw_settings() -> void:
	_text(Vector2(60.0, 150.0), "Графика", 26, Color(1, 1, 1))
	for i in 3:
		var on: bool = Settings.quality == i
		_button(_quality_rect(i), String(Settings.QUALITY_NAMES[i]), Color(0.1, 0.65, 0.45, 0.95) if on else Color(0.2, 0.25, 0.4, 0.9), 22)
	_text(Vector2(60.0, 285.0), "Громкость", 26, Color(1, 1, 1))
	var labels: Array = ["Музыка", "Звуки", "Фон и техника"]
	for i in 3:
		var r: Rect2 = _slider_rect(i)
		_text(Vector2(r.position.x, r.position.y - 8.0), String(labels[i]), 20, Color(0.85, 0.9, 1.0))
		_panel(r, Color(1, 1, 1, 0.2), 10)
		var v: float = _slider_value(i)
		_panel(Rect2(r.position.x, r.position.y, maxf(r.size.x * v, 12.0), r.size.y), Color(0.3, 0.8, 1.0, 0.95), 10)
		draw_circle(Vector2(r.position.x + r.size.x * v, r.position.y + r.size.y * 0.5), 16.0, Color(1, 1, 1))
		_text(Vector2(r.position.x + r.size.x + 14.0, r.position.y + 18.0), "%d%%" % int(v * 100.0), 20, Color(1, 1, 1))
	_button(_nick_rect(), "Ник стримера: %s (нажми)" % Settings.nick, Color(0.5, 0.2, 0.55, 0.95), 20)
	_button(_back_rect(), "НАЗАД", Color(0.3, 0.3, 0.4, 0.95), 26)
