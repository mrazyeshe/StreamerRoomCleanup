extends Control
## Интерфейс и сенсорное управление. Рисуется кодом (без картинок):
## плавающий джойстик слева, обзор справа, кнопки действий, статистика, подсказки.
## Все касания обрабатываются здесь по индексу пальца, поэтому можно
## одновременно двигаться, смотреть и нажимать кнопки.

signal action_pressed
signal tool_pressed
signal restart_pressed
signal look_moved(relative: Vector2)

const STICK_RADIUS := 85.0
const ACTION_R := 72.0
const TOOL_R := 54.0

var move_vec: Vector2 = Vector2.ZERO
var looking: bool = false
var action_text: String = ""
var tool_active: bool = false
var target_kind: String = ""
var prompt_text: String = ""

var s_money: int = 0
var s_level: int = 1
var s_xp: int = 0
var s_xp_need: int = 80
var s_bag: int = 0
var s_bag_cap: int = 12
var s_trash_left: int = 0
var s_trash_total: int = 0
var s_dust_done: int = 0
var s_dust_total: int = 0

var _stick_touch: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_pos: Vector2 = Vector2.ZERO
var _look_touch: int = -1
var _toast_text: String = ""
var _toast_time: float = 0.0
var _summary: PackedStringArray = PackedStringArray()
var _show_summary: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func toast(text: String, seconds: float = 2.6) -> void:
	_toast_text = text
	_toast_time = seconds


func show_summary(lines: PackedStringArray) -> void:
	_summary = lines
	_show_summary = true
	move_vec = Vector2.ZERO
	_stick_touch = -1
	_look_touch = -1
	looking = false


func _vp() -> Vector2:
	return get_viewport_rect().size


func _action_center() -> Vector2:
	var s: Vector2 = _vp()
	return Vector2(s.x - 125.0, s.y - 135.0)


func _tool_center() -> Vector2:
	var s: Vector2 = _vp()
	return Vector2(s.x - 275.0, s.y - 95.0)


func _summary_rect() -> Rect2:
	var s: Vector2 = _vp()
	return Rect2(s.x * 0.5 - 130.0, s.y * 0.5 + 95.0, 260.0, 64.0)


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
	queue_redraw()


# ---------- ввод ----------

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
	elif event is InputEventScreenDrag:
		_touch_drag(event.index, event.position, event.relative)


func _touch_down(index: int, p: Vector2) -> void:
	if _show_summary:
		if _summary_rect().has_point(p):
			restart_pressed.emit()
		return
	if p.distance_to(_action_center()) <= ACTION_R + 14.0:
		action_pressed.emit()
		return
	if p.distance_to(_tool_center()) <= TOOL_R + 14.0:
		tool_pressed.emit()
		return
	var s: Vector2 = _vp()
	if p.x < s.x * 0.42:
		if _stick_touch == -1:
			_stick_touch = index
			_stick_origin = p
			_stick_pos = p
			move_vec = Vector2.ZERO
	elif _look_touch == -1:
		_look_touch = index
		looking = true


func _touch_up(index: int) -> void:
	if index == _stick_touch:
		_stick_touch = -1
		move_vec = Vector2.ZERO
	if index == _look_touch:
		_look_touch = -1
		looking = false


func _touch_drag(index: int, p: Vector2, rel: Vector2) -> void:
	if index == _stick_touch:
		_stick_pos = p
		# Палец вверх = отрицательный Y = движение вперёд (инверсии нет).
		var d: Vector2 = (p - _stick_origin) / STICK_RADIUS
		move_vec = d.limit_length(1.0)
		if move_vec.length() < 0.12:
			move_vec = Vector2.ZERO
	elif index == _look_touch:
		look_moved.emit(rel)


# ---------- рисование ----------

func _text(pos: Vector2, text: String, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var font: Font = get_theme_default_font()
	draw_string_outline(font, pos, text, align, width, size, 5, Color(0, 0, 0, 0.75))
	draw_string(font, pos, text, align, width, size, col)


func _panel(rect: Rect2, col: Color, radius: int = 14) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, rect)


func _draw() -> void:
	var s: Vector2 = _vp()
	var white: Color = Color(1, 1, 1, 1)

	# прицел
	var c: Vector2 = s * 0.5
	var cc: Color = Color(1, 1, 1, 0.7)
	if target_kind == "trash":
		cc = Color(0.4, 1.0, 0.5, 0.95)
	elif target_kind == "dust":
		cc = Color(0.4, 0.85, 1.0, 0.95)
	elif target_kind == "dropoff":
		cc = Color(1.0, 0.85, 0.3, 0.95)
	draw_circle(c, 3.0, cc)
	draw_arc(c, 11.0, 0.0, TAU, 24, cc, 2.0)

	# джойстик
	if _stick_touch != -1:
		var knob: Vector2 = _stick_origin + (_stick_pos - _stick_origin).limit_length(STICK_RADIUS)
		draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.08))
		draw_arc(_stick_origin, STICK_RADIUS, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 3.0)
		draw_circle(knob, 34.0, Color(1, 1, 1, 0.35))
	else:
		var hint: Vector2 = Vector2(170.0, s.y - 140.0)
		draw_arc(hint, 62.0, 0.0, TAU, 32, Color(1, 1, 1, 0.14), 3.0)
		_text(hint + Vector2(-60.0, 8.0), "ДВИЖЕНИЕ", 16, Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 120.0)

	# кнопка действия
	var ac: Vector2 = _action_center()
	var active: bool = action_text != ""
	draw_circle(ac, ACTION_R, Color(0.1, 0.75, 0.5, 0.6) if active else Color(0.2, 0.25, 0.35, 0.35))
	draw_arc(ac, ACTION_R, 0.0, TAU, 40, Color(1, 1, 1, 0.55 if active else 0.2), 3.0)
	if active:
		_text(ac + Vector2(-ACTION_R, 8.0), action_text, 24, white, HORIZONTAL_ALIGNMENT_CENTER, ACTION_R * 2.0)

	# кнопка тряпки
	var tc: Vector2 = _tool_center()
	draw_circle(tc, TOOL_R, Color(0.95, 0.78, 0.2, 0.75) if tool_active else Color(0.2, 0.25, 0.45, 0.6))
	draw_arc(tc, TOOL_R, 0.0, TAU, 32, Color(1, 1, 1, 0.55), 3.0)
	_text(tc + Vector2(-TOOL_R, 6.0), "ТРЯПКА", 17, white, HORIZONTAL_ALIGNMENT_CENTER, TOOL_R * 2.0)

	# статистика слева сверху
	_panel(Rect2(12.0, 10.0, 270.0, 84.0), Color(0, 0, 0, 0.38))
	_text(Vector2(26.0, 40.0), "%d $" % s_money, 26, Color(0.5, 1.0, 0.6))
	_text(Vector2(160.0, 40.0), "Ур. %d" % s_level, 22, Color(1.0, 0.9, 0.5))
	var frac: float = clampf(float(s_xp) / float(maxi(1, s_xp_need)), 0.0, 1.0)
	_panel(Rect2(26.0, 58.0, 240.0, 12.0), Color(1, 1, 1, 0.18), 6)
	if frac > 0.02:
		_panel(Rect2(26.0, 58.0, 240.0 * frac, 12.0), Color(0.4, 0.7, 1.0, 0.95), 6)
	_text(Vector2(26.0, 88.0), "XP %d / %d" % [s_xp, s_xp_need], 14, Color(0.8, 0.9, 1.0))

	# мешок сверху по центру
	var bag_full: bool = s_bag >= s_bag_cap
	_panel(Rect2(s.x * 0.5 - 105.0, 10.0, 210.0, 46.0), Color(0, 0, 0, 0.38))
	_text(Vector2(s.x * 0.5 - 105.0, 40.0), "Мешок %d/%d" % [s_bag, s_bag_cap], 24, Color(1.0, 0.5, 0.4) if bag_full else white, HORIZONTAL_ALIGNMENT_CENTER, 210.0)

	# прогресс справа сверху
	_panel(Rect2(s.x - 262.0, 10.0, 250.0, 70.0), Color(0, 0, 0, 0.38))
	_text(Vector2(s.x - 248.0, 38.0), "Мусор: %d / %d" % [s_trash_total - s_trash_left, s_trash_total], 20, white)
	_text(Vector2(s.x - 248.0, 66.0), "Пыль: %d / %d" % [s_dust_done, s_dust_total], 20, Color(0.7, 0.9, 1.0))

	# подсказка цели
	if prompt_text != "":
		_text(Vector2(s.x * 0.5 - 300.0, s.y - 190.0), prompt_text, 21, white, HORIZONTAL_ALIGNMENT_CENTER, 600.0)

	# всплывающее сообщение
	if _toast_time > 0.0:
		var a: float = clampf(_toast_time / 0.5, 0.0, 1.0)
		_panel(Rect2(s.x * 0.5 - 330.0, 78.0, 660.0, 48.0), Color(0, 0, 0, 0.55 * a))
		_text(Vector2(s.x * 0.5 - 330.0, 111.0), _toast_text, 21, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 660.0)

	# итог заказа
	if _show_summary:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.6))
		_panel(Rect2(s.x * 0.5 - 300.0, s.y * 0.5 - 200.0, 600.0, 280.0), Color(0.08, 0.1, 0.2, 0.95), 20)
		var y: float = s.y * 0.5 - 150.0
		for i in _summary.size():
			var sz: int = 34 if i == 0 else 22
			var col: Color = Color(0.5, 1.0, 0.6) if i == 0 else white
			_text(Vector2(s.x * 0.5 - 300.0, y), _summary[i], sz, col, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
			y += 50.0 if i == 0 else 34.0
		var br: Rect2 = _summary_rect()
		_panel(br, Color(0.1, 0.7, 0.5, 0.95), 16)
		_text(Vector2(br.position.x, br.position.y + 41.0), "ЕЩЁ РАЗ", 26, white, HORIZONTAL_ALIGNMENT_CENTER, br.size.x)
