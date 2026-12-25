extends Node3D
## Игровой цикл: подобрал (2 руки + сумка) -> сдал мусор / загрузил одежду в стиралку
## -> протёр пыль -> получил деньги -> купил улучшения.

const ApartmentScript = preload("res://scripts/world/apartment.gd")
const PlayerScript = preload("res://scripts/player/player.gd")
const HudScript = preload("res://scripts/ui/hud.gd")
const AmbienceScript = preload("res://scripts/core/ambience.gd")

const WIPE_RANGE := 2.2
const LOOK_SENSITIVITY := 0.0042
const MOUSE_SENSITIVITY := 0.003
const ROOM_BONUS_MONEY := 200
const ROOM_BONUS_XP := 80
const MASK_ALL := 15
const MASK_DUST := 4
const HINT_THRESHOLD := 6
const VAC_TYPES: Array = ["crumbs", "napkin", "fries", "chips", "flyer"]

var room
var player
var hud
var puff: CPUParticles3D
var ambience
var washer_player: AudioStreamPlayer3D = null
var tool_kind: int = 0
var room_done: bool = false
var smoke: bool = false
var session_time: float = 0.0
var items_picked: int = 0
var dust_cleaned: int = 0
var washer_items: Array = []
var washer_state: int = 0
var washer_left: float = 0.0
var _last_washer_text: String = ""
var _last_surface = null
var _last_point: Vector3 = Vector3.ZERO
var _swish_timer: float = 0.0
var _vac_timer: float = 0.0


func _ready() -> void:
	smoke = OS.get_cmdline_user_args().has("--smoke")
	if not smoke:
		GameState.load_game()
	GameState.reset_carry()
	Settings.apply_viewport(get_viewport())

	room = ApartmentScript.new()
	room.name = "Apartment"
	add_child(room)
	room.build(20261220, randi(), GameState.dirt_density())
	room.apply_quality(Settings.quality)

	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	player.position = Vector3(1.0, 0.9, 6.0)
	player.set_yaw(-0.6)

	_build_puff()

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HudScript.new()
	layer.add_child(hud)
	hud.action_pressed.connect(_on_action)
	hud.rag_pressed.connect(_on_rag)
	hud.vacuum_pressed.connect(_on_vacuum)
	hud.look_moved.connect(_on_look)
	hud.restart_pressed.connect(_on_restart)
	hud.menu_pressed.connect(_on_menu)

	GameState.stats_changed.connect(_refresh_hud)
	GameState.leveled_up.connect(_on_level_up)
	for s in room.dust_surfaces:
		s.finished.connect(_on_dust_finished)

	if not smoke:
		ambience = AmbienceScript.new()
		add_child(ambience)
		ambience.start(room, true)
		washer_player = ambience.add_machine(room, "res://audio/washer.wav", room.bath.washer_pos + Vector3(0.0, 0.3, 0.4), -3.0, 2.5)
		washer_player.stop()

	_refresh_hud()
	hud.toast("Мусор - в контейнер в прихожей, грязную одежду - в стиралку в санузле", 6.0)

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
	if not room_done and not hud.shop_open:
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
	var blocked: bool = room_done or hud.shop_open
	player.move_input = Vector2.ZERO if blocked else hud.move_vec
	player.speed_mult = GameState.walk_mult()
	_update_washer(delta)
	_update_target()
	_update_hint()
	var wiping: bool = false
	var holding: bool = hud.looking or (not OS.has_feature("android") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if tool_kind != 0 and not blocked and holding:
		if tool_kind == 1:
			wiping = _do_wipe(GameState.wipe_radius(), GameState.wipe_strength())
		else:
			wiping = _do_wipe(0.34, 0.6)
			_vac_timer -= delta
			if _vac_timer <= 0.0:
				_vac_timer = 0.12
				if _vacuum_pull():
					wiping = true
	player.wiping = wiping
	puff.emitting = wiping
	_swish_timer -= delta
	if wiping and _swish_timer <= 0.0:
		Sfx.play("swish", -12.0, randf_range(0.9, 1.15) if tool_kind == 1 else 0.6)
		_swish_timer = 0.26


func _target_collider() -> Object:
	var hit: Dictionary = player.cast_ray(GameState.pickup_range(), MASK_ALL)
	if hit.is_empty():
		return null
	return hit.get("collider", null)


func _washer_payout() -> int:
	var v: int = 0
	for e in washer_items:
		v += int(e["value"]) * GameState.LAUNDRY_MULT
	return int(round(float(v) * GameState.pay_mult))


func _update_target() -> void:
	var coll = _target_collider()
	var kind: String = ""
	var prompt: String = ""
	var action: String = ""
	if coll != null and coll is Node and coll.has_meta("kind"):
		kind = String(coll.get_meta("kind"))
		if kind == "trash":
			if coll.laundry:
				prompt = "%s (в стиралку)" % coll.item_name
			else:
				prompt = "%s (+%d $)" % [coll.item_name, coll.value]
			action = "ВЗЯТЬ"
		elif kind == "dropoff":
			if GameState.trash_count() > 0:
				prompt = "Сдать мусор: +%d $" % GameState.trash_value()
				action = "СДАТЬ"
			else:
				prompt = "Контейнер для мусора. Сначала собери что-нибудь"
		elif kind == "washer":
			var cap: int = GameState.washer_capacity()
			if washer_state == 1:
				prompt = "Идёт стирка: ещё %d с" % int(ceil(washer_left))
			elif washer_state == 2:
				prompt = "Забрать чистое бельё: +%d $" % _washer_payout()
				action = "ЗАБРАТЬ"
			elif GameState.laundry_count() > 0 and washer_items.size() < cap:
				prompt = "Загрузить одежду (в барабане %d/%d)" % [washer_items.size(), cap]
				action = "ЗАГРУЗИТЬ"
			elif washer_items.size() > 0:
				prompt = "Запустить стирку (%d с), загружено %d" % [int(GameState.wash_seconds()), washer_items.size()]
				action = "ЗАПУСК"
			else:
				prompt = "Стиральная машина. Принеси грязную одежду"
		elif kind == "dust":
			var surf = coll.get_meta("surface")
			if tool_kind != 0:
				prompt = "%s: %d%% чисто" % [surf.surface_name, int(surf.progress() * 100.0)]
			else:
				prompt = "%s - нужна тряпка (кнопка справа)" % surf.surface_name
	hud.target_kind = kind
	hud.prompt_text = prompt
	hud.action_text = action
	hud.tool_kind = tool_kind


## Когда осталось мало работы, показываем стрелку к ближайшему мусору, пыли или стиралке.
func _update_hint() -> void:
	var pool: Array = []
	for n in get_tree().get_nodes_in_group("trash"):
		pool.append(n.global_position)
	for s in room.dust_surfaces:
		if not s.done:
			pool.append(s.global_position)
	var washer_pending: bool = washer_items.size() > 0 or washer_state != 0
	if washer_pending or GameState.laundry_count() > 0:
		pool.append(room.bath.washer_pos)
	var total_left: int = pool.size()
	if room_done or total_left == 0 or total_left > HINT_THRESHOLD or hud.shop_open:
		hud.hint_on = false
		return
	var from: Vector3 = player.global_position
	var best: Vector3 = from
	var best_d: float = 99999.0
	for pos in pool:
		var d: float = from.distance_to(pos)
		if d < best_d:
			best_d = d
			best = pos
	var local: Vector3 = player.global_transform.basis.inverse() * (best - from)
	hud.hint_on = true
	hud.hint_angle = atan2(local.x, -local.z)
	hud.hint_dist = best_d
	hud.hint_label = "Осталось: %d" % total_left


func _do_wipe(radius: float, strength: float) -> bool:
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
		var steps: int = maxi(1, int(dist / (radius * 0.5)))
		for i in range(1, steps + 1):
			surf.erase_at_world(_last_point.lerp(p, float(i) / float(steps)), radius, strength)
	else:
		surf.erase_at_world(p, radius, strength)
	_last_surface = surf
	_last_point = p
	puff.global_position = p
	return true


## Пылесос втягивает мелкий мусор перед собой и сразу платит 70% цены.
func _vacuum_pull() -> bool:
	var cam: Camera3D = player.camera
	var origin: Vector3 = cam.global_position
	var fwd: Vector3 = -cam.global_transform.basis.z
	var got: bool = false
	for item in get_tree().get_nodes_in_group("trash"):
		if not VAC_TYPES.has(item.type_id):
			continue
		var to: Vector3 = item.global_position + Vector3(0.0, 0.05, 0.0) - origin
		var d: float = to.length()
		if d > 2.4 or d < 0.01:
			continue
		if to.normalized().dot(fwd) < 0.82:
			continue
		item.collect(origin + fwd * 0.4 + Vector3(0.0, -0.3, 0.0))
		GameState.add_job_money(int(round(float(item.value) * 0.7)))
		GameState.add_xp(item.xp_reward)
		GameState.lifetime_items += 1
		items_picked += 1
		got = true
	if got:
		Sfx.play("pop", -6.0, 1.5)
		_refresh_hud()
		_check_complete()
	return got


# ---------- действия ----------

func _on_action() -> void:
	if room_done or hud.shop_open:
		return
	var coll = _target_collider()
	if coll == null or not (coll is Node) or not coll.has_meta("kind"):
		return
	var kind: String = String(coll.get_meta("kind"))
	if kind == "trash":
		_pickup(coll)
	elif kind == "dropoff":
		_deliver()
	elif kind == "washer":
		_washer_action()
	elif kind == "dust" and tool_kind == 0:
		hud.toast("Возьми тряпку (кнопка справа) и води прицелом по пыли")


func _set_tool(kind: int) -> void:
	tool_kind = kind
	player.set_tool(kind)
	hud.tool_kind = kind
	Sfx.play("pop", -8.0, 0.7)
	if kind == 1:
		hud.toast("Тряпка: держи палец справа на экране и води прицелом по пыли")
	elif kind == 2:
		hud.toast("Пылесос: целься в мелкий мусор и пыль, держи палец справа")
	else:
		hud.toast("Инструмент убран")


func _on_rag() -> void:
	if room_done or hud.shop_open:
		return
	_set_tool(0 if tool_kind == 1 else 1)


func _on_vacuum() -> void:
	if room_done or hud.shop_open:
		return
	_set_tool(0 if tool_kind == 2 else 2)


func _pickup(item) -> void:
	if item.collected:
		return
	if not GameState.try_pick(item.type_id, item.item_name, item.value, item.xp_reward, item.laundry):
		hud.toast("Руки заняты! Сдай мусор в контейнер (или купи мешок в магазине)")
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
	if GameState.trash_count() == 0:
		if GameState.laundry_count() > 0:
			hud.toast("Одежду нужно стирать: неси её в санузел, в стиралку")
		else:
			hud.toast("Руки пусты")
		return
	var r: Dictionary = GameState.deliver_trash()
	Sfx.play("drop")
	Sfx.play("cash", -2.0)
	hud.toast("Сдано: %d шт.  +%d $  +%d XP" % [r["count"], r["money"], r["xp"]])
	if not smoke:
		GameState.save_game()
	_check_complete()


# ---------- стиральная машина ----------

func _washer_action() -> void:
	if washer_state == 1:
		hud.toast("Идёт стирка, подожди ещё %d с" % int(ceil(washer_left)))
		return
	if washer_state == 2:
		var pay: int = _washer_payout()
		var xp_sum: int = 0
		for e in washer_items:
			xp_sum += int(e["xp"]) * 2
		GameState.add_money(pay)
		GameState.add_xp(xp_sum)
		washer_items.clear()
		washer_state = 0
		Sfx.play("cash")
		hud.toast("Чистое бельё: +%d $  +%d XP" % [pay, xp_sum])
		if not smoke:
			GameState.save_game()
		_refresh_hud()
		_check_complete()
		return
	var cap: int = GameState.washer_capacity()
	if GameState.laundry_count() > 0 and washer_items.size() < cap:
		var moved: Array = GameState.take_laundry(cap - washer_items.size())
		washer_items.append_array(moved)
		Sfx.play("pop", -2.0, 0.8)
		hud.toast("Загружено: %d (в барабане %d/%d)" % [moved.size(), washer_items.size(), cap])
		_refresh_hud()
		return
	if washer_items.size() > 0:
		washer_state = 1
		washer_left = GameState.wash_seconds()
		if washer_player != null:
			washer_player.play()
		Sfx.play("pop", -2.0, 0.6)
		hud.toast("Стирка пошла: %d с. Пока займись уборкой!" % int(washer_left))
		return
	hud.toast("Принеси грязную одежду из комнат и прихожей")


func _update_washer(delta: float) -> void:
	var txt: String = "СТИРАЛКА"
	var htxt: String = ""
	if washer_state == 1:
		washer_left -= delta
		room.bath.washer_drum.rotation.z += delta * 9.0
		txt = "Стирка: %d с" % int(ceil(maxf(washer_left, 0.0)))
		htxt = "Стирка: %d с" % int(ceil(maxf(washer_left, 0.0)))
		if washer_left <= 0.0:
			washer_state = 2
			if washer_player != null:
				washer_player.stop()
			Sfx.play("ding")
			hud.toast("Стирка закончена! Забери бельё из стиралки", 4.0)
	elif washer_state == 2:
		txt = "ГОТОВО!"
		htxt = "Бельё готово - забери в санузле"
	elif washer_items.size() > 0:
		txt = "В барабане: %d" % washer_items.size()
	if txt != _last_washer_text:
		_last_washer_text = txt
		room.bath.washer_label.text = txt
	hud.washer_text = htxt


func _on_dust_finished(surf) -> void:
	dust_cleaned += 1
	GameState.lifetime_dust += 1
	GameState.add_job_money(surf.money_reward)
	GameState.add_xp(surf.xp_reward)
	Sfx.play("cash", -6.0, 1.3)
	hud.toast("%s чисто!  +%d $" % [surf.surface_name, int(round(float(surf.money_reward) * GameState.pay_mult))])
	_refresh_hud()
	_check_complete()


func _on_level_up(new_level: int) -> void:
	Sfx.play("levelup")
	hud.toast("НОВЫЙ УРОВЕНЬ: %d! Загляни в магазин" % new_level, 3.5)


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
	hud.s_carry = GameState.carry_count()
	hud.s_cap = GameState.carry_capacity()
	hud.s_trash_left = _trash_left()
	hud.s_trash_total = room.trash_total
	hud.s_dust_done = _dust_done_count()
	hud.s_dust_total = room.dust_surfaces.size()


func _check_complete() -> void:
	if room_done:
		return
	if _trash_left() > 0 or _dust_done_count() < room.dust_surfaces.size() or GameState.carry_count() > 0:
		return
	if washer_items.size() > 0 or washer_state != 0:
		return
	room_done = true
	GameState.lifetime_rooms += 1
	GameState.add_job_money(ROOM_BONUS_MONEY)
	GameState.add_xp(ROOM_BONUS_XP)
	if not smoke:
		GameState.save_game()
	Sfx.play("levelup")
	var secs: int = int(session_time)
	var lines := PackedStringArray()
	lines.append("ЗАКАЗ ВЫПОЛНЕН")
	lines.append("Заказ: %s  (x%.2f)" % [GameState.DIRT_NAMES[GameState.dirt_level], GameState.pay_mult])
	lines.append("Время: %d:%02d" % [secs / 60, secs % 60])
	lines.append("Предметов убрано: %d" % items_picked)
	lines.append("Поверхностей очищено: %d" % dust_cleaned)
	lines.append("Бонус: +%d $  +%d XP" % [int(round(float(ROOM_BONUS_MONEY) * GameState.pay_mult)), ROOM_BONUS_XP])
	hud.show_summary(lines)
	_refresh_hud()


func _on_restart() -> void:
	get_tree().reload_current_scene()


func _on_menu() -> void:
	if not smoke:
		GameState.save_game()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if not smoke:
			GameState.save_game()


# ---------- автотест логики (запускается в GitHub Actions, не в игре) ----------

func _smoke_wash() -> void:
	_washer_action()
	if washer_items.size() > 0 and washer_state == 0:
		_washer_action()
	if washer_state == 1:
		washer_left = 0.0
		_update_washer(0.1)
	if washer_state == 2:
		_washer_action()


func _run_smoke() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var ok: bool = true

	# магазин: без денег нельзя, с деньгами и уровнем можно, ёмкость растёт
	if GameState.try_buy("cart") == "":
		ok = false
		print("SMOKE_FAIL bought cart without money/level")
	GameState.money = 5000
	GameState.level = 10
	for u in GameState.UPGRADES:
		var problem: String = GameState.try_buy(String(u["id"]))
		if problem != "":
			ok = false
			print("SMOKE_FAIL buy ", u["id"], ": ", problem)
	if GameState.carry_capacity() != 22 or GameState.washer_capacity() != 10 or GameState.wash_seconds() != 25.0:
		ok = false
		print("SMOKE_FAIL capacities ", GameState.carry_capacity(), " ", GameState.washer_capacity())

	var trash_total: int = _trash_left()
	var laundry_items: int = 0
	for item in get_tree().get_nodes_in_group("trash"):
		if item.laundry:
			laundry_items += 1
	for item in get_tree().get_nodes_in_group("trash"):
		if GameState.carry_free() < 1:
			_deliver()
			_smoke_wash()
		_pickup(item)
	_deliver()
	_smoke_wash()
	_smoke_wash()
	if _trash_left() != 0 or GameState.carry_count() != 0:
		ok = false
		print("SMOKE_FAIL trash left: ", _trash_left(), " carried ", GameState.carry_count())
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
	print("SMOKE_STATS trash=", trash_total, " laundry=", laundry_items, " dust=", room.dust_surfaces.size(), " money=", GameState.money, " level=", GameState.level)
	if ok:
		print("SMOKE_OK")
	get_tree().quit(0 if ok else 1)
