extends Node3D
## Главный скрипт: собирает комнату, игрока и интерфейс и ведёт игровой цикл
## «подобрал мусор -> сдал -> протёр пыль -> получил деньги и опыт».

const RoomBuilderScript = preload("res://scripts/world/room_builder.gd")
const PlayerScript = preload("res://scripts/player/player.gd")
const HudScript = preload("res://scripts/ui/hud.gd")

const INTERACT_RANGE := 2.6
const WIPE_RANGE := 2.2
const WIPE_RADIUS := 0.13
const WIPE_STRENGTH := 0.28
const LOOK_SENSITIVITY := 0.0042
const MOUSE_SENSITIVITY := 0.003
const ROOM_BONUS_MONEY := 150
const ROOM_BONUS_XP := 60
const MASK_ALL := 15
const MASK_DUST := 4

var room
var player
var hud
var puff: CPUParticles3D
var rag_equipped: bool = false
var room_done: bool = false
var smoke: bool = false
var session_time: float = 0.0
var items_picked: int = 0
var dust_cleaned: int = 0
var _last_surface = null
var _last_point: Vector3 = Vector3.ZERO
var _swish_timer: float = 0.0


func _ready() -> void:
	smoke = OS.get_cmdline_user_args().has("--smoke")
	if not smoke:
		GameState.load_game()
	GameState.reset_bag()

	room = RoomBuilderScript.new()
	room.name = "Room"
	add_child(room)
	room.build(20261220)

	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	player.position = Vector3(2.0, 0.9, 2.3)
	player.set_yaw(0.5)

	_build_puff()

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HudScript.new()
	layer.add_child(hud)
	hud.action_pressed.connect(_on_action)
	hud.tool_pressed.connect(_on_tool)
	hud.look_moved.connect(_on_look)
	hud.restart_pressed.connect(_on_restart)

	GameState.stats_changed.connect(_refresh_hud)
	GameState.leveled_up.connect(_on_level_up)
	for s in room.dust_surfaces:
		s.finished.connect(_on_dust_finished)

	_refresh_hud()
	hud.toast("Собери мусор, сдай его в контейнер у двери и протри пыль тряпкой", 5.0)

	if smoke:
		call_deferred("_run_smoke")
	elif not OS.has_feature("android"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_puff() -> void:
	puff = CPUParticles3D.new()
	puff.amount = 16
	puff.lifetime = 0.55
	puff.emitting = false
	puff.direction = Vector3(0, 1, 0)
	puff.spread = 60.0
	puff.gravity = Vector3(0, -0.2, 0)
	puff.initial_velocity_min = 0.15
	puff.initial_velocity_max = 0.35
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.4
	var g := Gradient.new()
	g.set_color(0, Color(0.75, 0.68, 0.55, 0.85))
	g.set_color(1, Color(0.75, 0.68, 0.55, 0.0))
	puff.color_ramp = g
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	quad.material = m
	puff.mesh = quad
	add_child(puff)


# ---------- ввод ----------

func _on_look(rel: Vector2) -> void:
	if not room_done:
		player.apply_look(rel * LOOK_SENSITIVITY)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not OS.has_feature("android") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.apply_look(event.relative * MOUSE_SENSITIVITY)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_on_action()


# ---------- каждый кадр ----------

func _process(delta: float) -> void:
	if not room_done:
		session_time += delta


func _physics_process(delta: float) -> void:
	player.move_input = Vector2.ZERO if room_done else hud.move_vec
	_update_target()
	var wiping: bool = false
	if rag_equipped and not room_done and (hud.looking or (not OS.has_feature("android") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))):
		wiping = _do_wipe()
	player.wiping = wiping
	puff.emitting = wiping
	_swish_timer -= delta
	if wiping and _swish_timer <= 0.0:
		Sfx.play("swish", -12.0, randf_range(0.9, 1.15))
		_swish_timer = 0.26


func _target_collider() -> Object:
	var hit: Dictionary = player.cast_ray(INTERACT_RANGE, MASK_ALL)
	if hit.is_empty():
		return null
	return hit.get("collider", null)


func _update_target() -> void:
	var coll = _target_collider()
	var kind: String = ""
	var prompt: String = ""
	var action: String = ""
	if coll != null and coll is Node and coll.has_meta("kind"):
		kind = String(coll.get_meta("kind"))
		if kind == "trash":
			prompt = "%s (место в мешке: %d)" % [coll.item_name, coll.slots]
			action = "ВЗЯТЬ"
		elif kind == "dropoff":
			if GameState.bag_count > 0:
				prompt = "Сдать мусор: +%d $" % GameState.bag_value
				action = "СДАТЬ"
			else:
				prompt = "Контейнер для мусора. Сначала собери что-нибудь"
		elif kind == "dust":
			var surf = coll.get_meta("surface")
			if rag_equipped:
				prompt = "%s: %d%% чисто" % [surf.surface_name, int(surf.progress() * 100.0)]
			else:
				prompt = "%s — нужна тряпка (кнопка справа)" % surf.surface_name
	hud.target_kind = kind
	hud.prompt_text = prompt
	hud.action_text = action


func _do_wipe() -> bool:
	var hit: Dictionary = player.cast_ray(WIPE_RANGE, MASK_DUST)
	if hit.is_empty():
		_last_surface = null
		return false
	var coll = hit.get("collider", null)
	if coll == null or not coll.has_meta("surface"):
		_last_surface = null
		return false
	var surf = coll.get_meta("surface")
	if surf.done:
		_last_surface = null
		return false
	var p: Vector3 = hit["position"]
	if surf == _last_surface and _last_point.distance_to(p) < 0.7:
		var dist: float = _last_point.distance_to(p)
		var steps: int = maxi(1, int(dist / (WIPE_RADIUS * 0.5)))
		for i in range(1, steps + 1):
			surf.erase_at_world(_last_point.lerp(p, float(i) / float(steps)), WIPE_RADIUS, WIPE_STRENGTH)
	else:
		surf.erase_at_world(p, WIPE_RADIUS, WIPE_STRENGTH)
	_last_surface = surf
	_last_point = p
	puff.global_position = p
	return true


# ---------- действия ----------

func _on_action() -> void:
	if room_done:
		return
	var coll = _target_collider()
	if coll == null or not (coll is Node) or not coll.has_meta("kind"):
		return
	var kind: String = String(coll.get_meta("kind"))
	if kind == "trash":
		_pickup(coll)
	elif kind == "dropoff":
		_deliver()
	elif kind == "dust" and not rag_equipped:
		hud.toast("Возьми тряпку (кнопка справа) и води прицелом по пыли")


func _on_tool() -> void:
	if room_done:
		return
	rag_equipped = not rag_equipped
	hud.tool_active = rag_equipped
	player.set_rag(rag_equipped)
	Sfx.play("pop", -8.0, 0.7)
	if rag_equipped:
		hud.toast("Тряпка в руках: держи палец справа на экране и води прицелом по пыли")
	else:
		hud.toast("Тряпка убрана")


func _pickup(item) -> void:
	if item.collected:
		return
	if not GameState.try_add_to_bag(item.slots, item.value, item.xp_reward):
		hud.toast("Мешок полон! Отнеси мусор в контейнер у двери")
		Sfx.play("error", -4.0)
		return
	var cam: Camera3D = player.camera
	var dest: Vector3 = cam.global_position + cam.global_transform.basis * Vector3(0.15, -0.25, -0.35)
	item.collect(dest)
	items_picked += 1
	Sfx.play("pop", -4.0, randf_range(0.9, 1.15))
	if item.secret:
		Sfx.play("secret")
		hud.toast("СЕКРЕТНАЯ НАХОДКА: %s! (+%d $ при сдаче)" % [item.item_name, item.value], 4.0)
	_refresh_hud()


func _deliver() -> void:
	if GameState.bag_count == 0:
		hud.toast("Мешок пуст")
		return
	var r: Dictionary = GameState.deliver_bag()
	Sfx.play("drop")
	Sfx.play("cash", -2.0)
	hud.toast("Сдано: %d шт.  +%d $  +%d XP" % [r["count"], r["money"], r["xp"]])
	if not smoke:
		GameState.save_game()
	_check_complete()


func _on_dust_finished(surf) -> void:
	dust_cleaned += 1
	GameState.lifetime_dust += 1
	GameState.add_money(surf.money_reward)
	GameState.add_xp(surf.xp_reward)
	Sfx.play("cash", -6.0, 1.3)
	hud.toast("%s чисто!  +%d $" % [surf.surface_name, surf.money_reward])
	_refresh_hud()
	_check_complete()


func _on_level_up(new_level: int) -> void:
	Sfx.play("levelup")
	hud.toast("НОВЫЙ УРОВЕНЬ: %d!" % new_level, 3.5)


func _dust_done_count() -> int:
	var n: int = 0
	for s in room.dust_surfaces:
		if s.done:
			n += 1
	return n


func _trash_left() -> int:
	return get_tree().get_nodes_in_group("trash").size()


func _refresh_hud() -> void:
	if hud == null:
		return
	hud.s_money = GameState.money
	hud.s_level = GameState.level
	hud.s_xp = GameState.xp
	hud.s_xp_need = GameState.xp_needed()
	hud.s_bag = GameState.bag_slots
	hud.s_bag_cap = GameState.bag_capacity
	hud.s_trash_left = _trash_left()
	hud.s_trash_total = room.trash_total
	hud.s_dust_done = _dust_done_count()
	hud.s_dust_total = room.dust_surfaces.size()


func _check_complete() -> void:
	if room_done:
		return
	if _trash_left() > 0 or _dust_done_count() < room.dust_surfaces.size() or GameState.bag_count > 0:
		return
	room_done = true
	GameState.lifetime_rooms += 1
	GameState.add_money(ROOM_BONUS_MONEY)
	GameState.add_xp(ROOM_BONUS_XP)
	if not smoke:
		GameState.save_game()
	Sfx.play("levelup")
	var secs: int = int(session_time)
	var lines := PackedStringArray()
	lines.append("ЗАКАЗ ВЫПОЛНЕН")
	lines.append("Время: %d:%02d" % [secs / 60, secs % 60])
	lines.append("Мусора убрано: %d" % items_picked)
	lines.append("Поверхностей очищено: %d" % dust_cleaned)
	lines.append("Бонус: +%d $  +%d XP" % [ROOM_BONUS_MONEY, ROOM_BONUS_XP])
	lines.append("Всего денег: %d $" % GameState.money)
	hud.show_summary(lines)
	_refresh_hud()


func _on_restart() -> void:
	get_tree().reload_current_scene()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if not smoke:
			GameState.save_game()


# ---------- автотест логики (запускается в GitHub Actions, не в игре) ----------

func _run_smoke() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var ok: bool = true
	var trash_total: int = _trash_left()
	for item in get_tree().get_nodes_in_group("trash"):
		if GameState.bag_free() < item.slots:
			_deliver()
		_pickup(item)
	_deliver()
	if _trash_left() != 0:
		ok = false
		print("SMOKE_FAIL trash left: ", _trash_left())
	for s in room.dust_surfaces:
		s.erase_at_world(s.global_position, 99.0, 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	if _dust_done_count() != room.dust_surfaces.size():
		ok = false
		print("SMOKE_FAIL dust done: ", _dust_done_count(), "/", room.dust_surfaces.size())
	if not room_done:
		ok = false
		print("SMOKE_FAIL room not completed")
	print("SMOKE_STATS trash=", trash_total, " dust=", room.dust_surfaces.size(), " money=", GameState.money, " level=", GameState.level)
	if ok:
		print("SMOKE_OK")
	get_tree().quit(0 if ok else 1)
