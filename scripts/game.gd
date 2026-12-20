extends Node3D

const WALK_SPEED := 4.2
const LOOK_SENSITIVITY := 0.003
const INTERACT_DISTANCE := 3.2

var player: CharacterBody3D
var camera: Camera3D
var pitch := 0.0
var yaw := 0.0
var carried_trash := 0
var credits := 0
var cleaned_dust := 0
var joystick_vector := Vector2.ZERO
var joystick_touch := -1
var look_touch := -1
var last_look_position := Vector2.ZERO
var hud_label: Label
var target_label: Label
var action_button: Button
var dust_total := 5

func _ready() -> void:
	_build_world()
	_build_player()
	_build_hud()
	_update_hud()
	if not OS.has_feature("android"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.34, 0.38, 0.55)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.12, 0.20)
	env.fog_density = 0.012
	world_env.environment = env
	add_child(world_env)

	_add_box("Floor", Vector3(0, -0.15, 0), Vector3(12, 0.3, 12), Color(0.12, 0.13, 0.19))
	_add_box("BackWall", Vector3(0, 2.0, -6), Vector3(12, 4, 0.25), Color(0.07, 0.08, 0.13))
	_add_box("LeftWall", Vector3(-6, 2.0, 0), Vector3(0.25, 4, 12), Color(0.08, 0.09, 0.15))
	_add_box("RightWall", Vector3(6, 2.0, 0), Vector3(0.25, 4, 12), Color(0.08, 0.09, 0.15))
	_add_box("Ceiling", Vector3(0, 4.1, 0), Vector3(12, 0.2, 12), Color(0.045, 0.05, 0.09))

	var key_light := OmniLight3D.new()
	key_light.position = Vector3(0, 3.4, 0)
	key_light.light_color = Color(0.45, 0.55, 1.0)
	key_light.light_energy = 1.6
	key_light.omni_range = 9
	add_child(key_light)

	var rgb_blue := OmniLight3D.new()
	rgb_blue.position = Vector3(-4.7, 2.2, -4.8)
	rgb_blue.light_color = Color(0.1, 0.35, 1.0)
	rgb_blue.light_energy = 2.2
	rgb_blue.omni_range = 5
	add_child(rgb_blue)
	var rgb_pink := OmniLight3D.new()
	rgb_pink.position = Vector3(4.5, 2.0, -3.8)
	rgb_pink.light_color = Color(1.0, 0.12, 0.45)
	rgb_pink.light_energy = 1.8
	rgb_pink.omni_range = 4.5
	add_child(rgb_pink)

	# Streamer desk and equipment
	_add_box("DeskTop", Vector3(0, 1.05, -4.1), Vector3(4.5, 0.18, 1.35), Color(0.16, 0.17, 0.23))
	_add_box("DeskLegL", Vector3(-1.9, 0.5, -4.1), Vector3(0.16, 1.0, 0.16), Color(0.06, 0.07, 0.1))
	_add_box("DeskLegR", Vector3(1.9, 0.5, -4.1), Vector3(0.16, 1.0, 0.16), Color(0.06, 0.07, 0.1))
	_add_box("MonitorLeft", Vector3(-0.9, 1.85, -4.55), Vector3(1.25, 0.85, 0.12), Color(0.025, 0.035, 0.07))
	_add_box("MonitorRight", Vector3(0.65, 1.82, -4.55), Vector3(1.2, 0.8, 0.12), Color(0.025, 0.035, 0.07))
	_add_box("MonitorGlowL", Vector3(-0.9, 1.85, -4.475), Vector3(1.12, 0.72, 0.025), Color(0.08, 0.28, 0.55), false)
	_add_box("MonitorGlowR", Vector3(0.65, 1.82, -4.475), Vector3(1.07, 0.67, 0.025), Color(0.35, 0.08, 0.4), false)
	_add_box("PCCase", Vector3(2.45, 0.75, -4.0), Vector3(0.65, 1.45, 0.8), Color(0.08, 0.09, 0.14))
	_add_box("RGBStrip", Vector3(0, 0.04, -5.75), Vector3(5.0, 0.06, 0.08), Color(0.15, 0.25, 0.9), false)

	# Recycle bin
	var bin := _add_interactable("RecycleBin", Vector3(-4.5, 0.55, -3.8), Vector3(0.9, 1.1, 0.9), Color(0.08, 0.42, 0.28), "bin")
	# Trash scattered around the room
	_add_interactable("CrumpledPaper", Vector3(1.8, 0.18, 1.0), Vector3(0.38, 0.3, 0.3), Color(0.75, 0.72, 0.62), "trash")
	_add_interactable("SodaCan", Vector3(-2.2, 0.28, 2.4), Vector3(0.25, 0.5, 0.25), Color(0.75, 0.16, 0.12), "trash")
	_add_interactable("SnackBox", Vector3(3.4, 0.25, -0.7), Vector3(0.45, 0.42, 0.35), Color(0.65, 0.42, 0.12), "trash")
	_add_interactable("PaperStack", Vector3(-3.1, 0.2, 0.2), Vector3(0.5, 0.22, 0.42), Color(0.72, 0.7, 0.62), "trash")
	_add_interactable("Bottle", Vector3(0.3, 0.32, 2.9), Vector3(0.22, 0.62, 0.22), Color(0.12, 0.48, 0.35), "trash")

	# Dusty surfaces are separate interactable targets.
	_add_interactable("DustyDesk", Vector3(0, 1.2, -4.0), Vector3(2.0, 0.12, 0.65), Color(0.42, 0.34, 0.26), "dust")
	_add_interactable("DustyShelf", Vector3(4.8, 1.5, 1.8), Vector3(0.8, 0.12, 1.4), Color(0.4, 0.32, 0.24), "dust")
	_add_interactable("DustyCabinet", Vector3(-4.8, 1.1, 1.7), Vector3(0.65, 0.12, 1.0), Color(0.4, 0.32, 0.24), "dust")
	_add_interactable("DustyPC", Vector3(2.45, 1.55, -4.0), Vector3(0.5, 0.12, 0.6), Color(0.4, 0.32, 0.24), "dust")
	_add_interactable("DustyWindow", Vector3(0, 2.8, 5.7), Vector3(1.2, 0.9, 0.12), Color(0.4, 0.32, 0.24), "dust")

func _add_box(label: String, pos: Vector3, size: Vector3, color: Color, collision := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.78
	mesh.material_override = mat
	body.add_child(mesh)
	if collision:
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
	add_child(body)
	return body

func _add_interactable(label: String, pos: Vector3, size: Vector3, color: Color, kind: String) -> StaticBody3D:
	var body := _add_box(label, pos, size, color)
	body.set_meta("kind", kind)
	body.set_meta("base_color", color)
	return body

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 0.95, 3.8)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.5
	collision.shape = capsule
	player.add_child(collision)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.55, 0)
	camera.current = true
	player.add_child(camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	hud_label = Label.new()
	hud_label.position = Vector2(18, 14)
	hud_label.add_theme_font_size_override("font_size", 22)
	hud_label.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	root.add_child(hud_label)

	target_label = Label.new()
	target_label.anchor_left = 0.5
	target_label.anchor_right = 0.5
	target_label.anchor_top = 0.78
	target_label.anchor_bottom = 0.78
	target_label.offset_left = -220
	target_label.offset_right = 220
	target_label.offset_top = -32
	target_label.offset_bottom = 0
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_label.add_theme_font_size_override("font_size", 18)
	target_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	root.add_child(target_label)

	var cross := Label.new()
	cross.text = "+"
	cross.anchor_left = 0.5
	cross.anchor_right = 0.5
	cross.anchor_top = 0.5
	cross.anchor_bottom = 0.5
	cross.offset_left = -8
	cross.offset_right = 8
	cross.offset_top = -15
	cross.offset_bottom = 15
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.add_theme_font_size_override("font_size", 26)
	root.add_child(cross)

	action_button = Button.new()
	action_button.text = "ДЕЙСТВИЕ"
	action_button.anchor_left = 1.0
	action_button.anchor_right = 1.0
	action_button.anchor_top = 1.0
	action_button.anchor_bottom = 1.0
	action_button.offset_left = -176
	action_button.offset_right = -22
	action_button.offset_top = -104
	action_button.offset_bottom = -28
	action_button.add_theme_font_size_override("font_size", 18)
	action_button.pressed.connect(_interact)
	root.add_child(action_button)

	var hint := Label.new()
	hint.text = "Слева — движение • справа — осмотр"
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -190
	hint.offset_right = 190
	hint.offset_top = -28
	hint.offset_bottom = -6
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.65, 0.72, 0.85))
	root.add_child(hint)

func _update_hud() -> void:
	hud_label.text = "Мусор: %d  |  Деньги: %d  |  Пыль: %d/%d" % [carried_trash, credits, cleaned_dust, dust_total]

func _process(_delta: float) -> void:
	var hit := _get_target()
	if hit.is_empty():
		target_label.text = ""
	else:
		var obj: Object = hit.get("collider")
		if obj is Node and obj.has_meta("kind"):
			var kind: String = obj.get_meta("kind")
			if kind == "trash":
				target_label.text = "Мусор — нажми ДЕЙСТВИЕ / E"
			elif kind == "dust":
				target_label.text = "Пыль — нажми ДЕЙСТВИЕ / E"
			elif kind == "bin":
				target_label.text = "Пункт приёма — нажми ДЕЙСТВИЕ / E"

func _physics_process(_delta: float) -> void:
	var input_vec := Vector2.ZERO
	input_vec.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	input_vec.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	input_vec += joystick_vector
	input_vec = input_vec.limit_length(1.0)
	var direction := (player.global_transform.basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()
	player.velocity.x = direction.x * WALK_SPEED
	player.velocity.z = direction.z * WALK_SPEED
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * get_physics_process_delta_time()
	else:
		player.velocity.y = 0
	player.move_and_slide()

func _physics_process_delta() -> float:
	return get_physics_process_delta_time()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative)
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.48 and joystick_touch == -1:
				joystick_touch = event.index
				joystick_vector = Vector2.ZERO
			elif look_touch == -1:
				look_touch = event.index
				last_look_position = event.position
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_vector = Vector2.ZERO
			if event.index == look_touch:
				look_touch = -1
	if event is InputEventScreenDrag:
		if event.index == joystick_touch:
			var center := Vector2(125, get_viewport().get_visible_rect().size.y - 135)
			joystick_vector = ((event.position - center) / 85.0).limit_length(1.0)
			joystick_vector.y = -joystick_vector.y
		elif event.index == look_touch:
			_apply_look(event.relative)

func _apply_look(relative: Vector2) -> void:
	yaw -= relative.x * LOOK_SENSITIVITY
	pitch = clamp(pitch - relative.y * LOOK_SENSITIVITY, -1.25, 1.25)
	player.rotation.y = yaw
	camera.rotation.x = pitch

func _get_target() -> Dictionary:
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * INTERACT_DISTANCE
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)

func _interact() -> void:
	var hit := _get_target()
	if hit.is_empty():
		return
	var obj: Object = hit.get("collider")
	if not (obj is Node) or not obj.has_meta("kind"):
		return
	var kind: String = obj.get_meta("kind")
	if kind == "trash":
		carried_trash += 1
		obj.queue_free()
	elif kind == "dust":
		cleaned_dust += 1
		obj.queue_free()
	elif kind == "bin":
		if carried_trash > 0:
			credits += carried_trash * 10
			carried_trash = 0
	_update_hud()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_interact()
