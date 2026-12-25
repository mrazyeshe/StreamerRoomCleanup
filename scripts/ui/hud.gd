extends Control
## Интерфейс и сенсорное управление. Всё рисуется кодом.
## Слева плавающий джойстик, справа обзор, кнопки действий, магазин-телефон.
## Касания обрабатываются по индексу пальца, поэтому можно одновременно
## двигаться, смотреть и нажимать кнопки.

signal action_pressed
signal rag_pressed
signal vacuum_pressed
signal restart_pressed
signal menu_pressed
signal look_moved(relative: Vector2)

const STICK_RADIUS := 85.0
const ACTION_R := 72.0
const TOOL_R := 52.0

var move_vec: Vector2 = Vector2.ZERO
var looking: bool = false
var action_text: String = ""
var tool_kind: int = 0
var target_kind: String = ""
var prompt_text: String = ""
var shop_open: bool = false
var hint_on: bool = false
var hint_angle: float = 0.0
var hint_dist: float = 0.0
var hint_label: String = ""
var washer_text: String = ""

var s_money: int = 0
var s_level: int = 1
var s_xp: int = 0
var s_xp_need: int = 150
var s_carry: int = 0
var s_cap: int = 2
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
	_release_touches()


func _release_touches() -> void:
	move_vec = Vector2.ZERO
	_stick_touch = -1
	_look_touch = -1
	looking = false


func _vp() -> Vector2:
	return get_viewport_rect().size


func _action_center() -> Vector2:
	var s: Vector2 = _vp()
	return Vector2(s.x - 125.0, s.y - 135.0)


func _rag_center() -> Vector2:
	var s: Vector2 = _vp()
	return Vector2(s.x - 275.0, s.y - 95.0)


func _vac_center() -> Vector2:
	var s: Vector2 = _vp()
	return Vector2(s.x - 285.0, s.y - 205.0)


func _menu_button_rect() -> Rect2:
	return Rect2(12.0, 100.0, 120.0, 40.0)


func _shop_button_rect() -> Rect2:
	var s: Vector2 = _vp()
	return Rect2(s.x - 262.0, 88.0, 250.0, 44.0)


func _summary_rect() -> Rect2:
	var s: Vector2 = _vp()
	return Rect2(s.x * 0.5 - 130.0, s.y * 0.5 + 95.0, 260.0, 64.0)


func _shop_panel() -> Rect2:
	var s: Vector2 = _vp()
	var w: float = minf(1180.0, s.x - 40.0)
	return Rect2((s.x - w) * 0.5, 20.0, w, s.y - 40.0)


func _shop_close_rect() -> Rect2:
	var p: Rect2 = _shop_panel()
	return Rect2(p.position.x + p.size.x - 150.0, p.position.y + 14.0, 130.0, 50.0)


func _card_rect(i: int) -> Rect2:
	var p: Rect2 = _shop_panel()
	var cw: float = (p.size.x - 56.0) * 0.5
	var col: int = i % 2
	var row: int = i / 2
	return Rect2(p.position.x + 20.0 + float(col) * (cw + 16.0), p.position.y + 84.0 + float(row) * 118.0, cw, 106.0)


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
	if shop_open:
		_shop_tap(p)
		return
	if p.distance_to(_action_center()) <= ACTION_R + 14.0:
		action_pressed.emit()
		return
	if p.distance_to(_rag_center()) <= TOOL_R + 12.0:
		rag_pressed.emit()
		return
	if GameState.owns("vacuum") and p.distance_to(_vac_center()) <= TOOL_R + 12.0:
		vacuum_pressed.emit()
		return
	if _shop_button_rect().has_point(p):
		shop_open = true
		_release_touches()
		return
	if _menu_button_rect().has_point(p):
		menu_pressed.emit()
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


func _shop_tap(p: Vector2) -> void:
	if _shop_close_rect().has_point(p) or not _shop_panel().has_point(p):
		shop_open = false
		return
	for i in GameState.UPGRADES.size():
		if _card_rect(i).has_point(p):
			var u: Dictionary = GameState.UPGRADES[i]
			var problem: String = GameState.try_buy(String(u["id"]))
			if problem == "":
				Sfx.play("cash")
				toast("Куплено: " + String(u["name"]), 2.4)
			else:
				Sfx.play("error", -6.0)
				toast(problem, 2.0)
			return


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
		# Палец вверх = отрицательный Y = вперёд (инверсии нет).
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


func _round_button(center: Vector2, r: float, label: String, fill: Color, size: int) -> void:
	draw_circle(center, r, fill)
	draw_arc(center, r, 0.0, TAU, 32, Color(1, 1, 1, 0.55), 3.0)
	_text(center + Vector2(-r, 6.0), label, size, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)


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

	# кнопки
	var ac: Vector2 = _action_center()
	var active: bool = action_text != ""
	draw_circle(ac, ACTION_R, Color(0.1, 0.75, 0.5, 0.6) if active else Color(0.2, 0.25, 0.35, 0.35))
	draw_arc(ac, ACTION_R, 0.0, TAU, 40, Color(1, 1, 1, 0.55 if active else 0.2), 3.0)
	if active:
		_text(ac + Vector2(-ACTION_R, 8.0), action_text, 24, white, HORIZONTAL_ALIGNMENT_CENTER, ACTION_R * 2.0)
	_round_button(_rag_center(), TOOL_R, "ТРЯПКА", Color(0.95, 0.78, 0.2, 0.75) if tool_kind == 1 else Color(0.2, 0.25, 0.45, 0.6), 16)
	if GameState.owns("vacuum"):
		_round_button(_vac_center(), TOOL_R - 4.0, "ПЫЛЕСОС", Color(0.25, 0.55, 1.0, 0.8) if tool_kind == 2 else Color(0.2, 0.25, 0.45, 0.6), 14)

	# статистика слева сверху
	_panel(Rect2(12.0, 10.0, 270.0, 84.0), Color(0, 0, 0, 0.38))
	_text(Vector2(26.0, 40.0), "%d $" % s_money, 26, Color(0.5, 1.0, 0.6))
	_text(Vector2(160.0, 40.0), "Ур. %d" % s_level, 22, Color(1.0, 0.9, 0.5))
	var frac: float = clampf(float(s_xp) / float(maxi(1, s_xp_need)), 0.0, 1.0)
	_panel(Rect2(26.0, 58.0, 240.0, 12.0), Color(1, 1, 1, 0.18), 6)
	if frac > 0.02:
		_panel(Rect2(26.0, 58.0, 240.0 * frac, 12.0), Color(0.4, 0.7, 1.0, 0.95), 6)
	_text(Vector2(26.0, 88.0), "XP %d / %d" % [s_xp, s_xp_need], 14, Color(0.8, 0.9, 1.0))

	# руки и сумка по центру сверху
	var hands: int = mini(s_carry, GameState.HANDS)
	var bag_used: int = maxi(0, s_carry - GameState.HANDS)
	var bag_cap: int = maxi(0, s_cap - GameState.HANDS)
	var full: bool = s_carry >= s_cap
	_panel(Rect2(s.x * 0.5 - 130.0, 10.0, 260.0, 56.0), Color(0, 0, 0, 0.38))
	_text(Vector2(s.x * 0.5 - 130.0, 34.0), "Руки %d/%d" % [hands, GameState.HANDS], 20, Color(1.0, 0.5, 0.4) if full else white, HORIZONTAL_ALIGNMENT_CENTER, 260.0)
	if bag_cap > 0:
		_text(Vector2(s.x * 0.5 - 130.0, 58.0), "Сумка %d/%d" % [bag_used, bag_cap], 18, Color(1.0, 0.5, 0.4) if full else Color(0.8, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 260.0)

	# прогресс и магазин справа сверху
	_panel(Rect2(s.x - 262.0, 10.0, 250.0, 70.0), Color(0, 0, 0, 0.38))
	_text(Vector2(s.x - 248.0, 38.0), "Мусор: %d / %d" % [s_trash_total - s_trash_left, s_trash_total], 20, white)
	_text(Vector2(s.x - 248.0, 66.0), "Пыль: %d / %d" % [s_dust_done, s_dust_total], 20, Color(0.7, 0.9, 1.0))
	_panel(_shop_button_rect(), Color(0.15, 0.45, 0.85, 0.85))
	var sr: Rect2 = _shop_button_rect()
	_text(Vector2(sr.position.x, sr.position.y + 31.0), "МАГАЗИН", 22, white, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x)

	var mr: Rect2 = _menu_button_rect()
	_panel(mr, Color(0.25, 0.25, 0.35, 0.8))
	_text(Vector2(mr.position.x, mr.position.y + 28.0), "МЕНЮ", 20, white, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x)
	if washer_text != "":
		_panel(Rect2(s.x * 0.5 - 150.0, 74.0, 300.0, 36.0), Color(0.1, 0.35, 0.5, 0.75))
		_text(Vector2(s.x * 0.5 - 150.0, 100.0), washer_text, 20, Color(0.8, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 300.0)

	# стрелка к последним предметам
	if hint_on:
		var hc: Vector2 = Vector2(s.x * 0.5, 185.0)
		var pts: PackedVector2Array = PackedVector2Array([Vector2(0, -26), Vector2(18, 14), Vector2(0, 6), Vector2(-18, 14)])
		for i in pts.size():
			pts[i] = hc + pts[i].rotated(hint_angle)
		draw_colored_polygon(pts, Color(1.0, 0.85, 0.25, 0.95))
		_text(hc + Vector2(-90.0, 52.0), "%s  (%.1f м)" % [hint_label, hint_dist], 18, Color(1.0, 0.95, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 180.0)

	# подсказка цели
	if prompt_text != "":
		_text(Vector2(s.x * 0.5 - 300.0, s.y - 190.0), prompt_text, 21, white, HORIZONTAL_ALIGNMENT_CENTER, 600.0)

	if shop_open:
		_draw_shop()

	# сообщение
	if _toast_time > 0.0:
		var a: float = clampf(_toast_time / 0.5, 0.0, 1.0)
		_panel(Rect2(s.x * 0.5 - 330.0, 78.0, 660.0, 48.0), Color(0, 0, 0, 0.7 * a))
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


func _draw_shop() -> void:
	var p: Rect2 = _shop_panel()
	draw_rect(Rect2(Vector2.ZERO, _vp()), Color(0, 0, 0, 0.55))
	_panel(p, Color(0.07, 0.09, 0.18, 0.97), 22)
	_text(Vector2(p.position.x + 28.0, p.position.y + 52.0), "Магазин уборщика", 32, Color(0.6, 0.85, 1.0))
	_text(Vector2(p.position.x + 380.0, p.position.y + 50.0), "%d $" % s_money, 30, Color(0.5, 1.0, 0.6))
	var cr: Rect2 = _shop_close_rect()
	_panel(cr, Color(0.7, 0.2, 0.25, 0.95), 14)
	_text(Vector2(cr.position.x, cr.position.y + 34.0), "ЗАКРЫТЬ", 22, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)
	for i in GameState.UPGRADES.size():
		var u: Dictionary = GameState.UPGRADES[i]
		var r: Rect2 = _card_rect(i)
		var id: String = String(u["id"])
		var owned: bool = GameState.owns(id)
		var problem: String = GameState.buy_problem(id)
		var can: bool = (problem == "")
		var bg: Color = Color(0.13, 0.16, 0.3, 1.0)
		if owned:
			bg = Color(0.1, 0.25, 0.18, 1.0)
		elif can:
			bg = Color(0.14, 0.22, 0.4, 1.0)
		_panel(r, bg, 14)
		_text(Vector2(r.position.x + 18.0, r.position.y + 36.0), String(u["name"]), 24, Color(1, 1, 1))
		_text(Vector2(r.position.x + 18.0, r.position.y + 66.0), String(u["desc"]), 16, Color(0.75, 0.82, 0.95))
		var status: String = "%d $" % int(u["price"])
		var scol: Color = Color(0.5, 1.0, 0.6) if can else Color(1.0, 0.6, 0.5)
		if owned:
			status = "Куплено"
			scol = Color(0.6, 0.9, 0.7)
		elif not can and problem != "Не хватает денег":
			status = problem
		_text(Vector2(r.position.x + 18.0, r.position.y + 94.0), status, 20, scol)
