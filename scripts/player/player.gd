extends CharacterBody3D
## Игрок от первого лица: движение, камера, луч взаимодействия, тряпка в руке.

const WALK_SPEED := 3.1
const GRAVITY := 18.0
const FALL_LIMIT := -4.0
const RESPAWN_POSITION := Vector3(1.0, 0.9, 6.0)
const EYE_HEIGHT := 0.62

var move_input: Vector2 = Vector2.ZERO
var wiping: bool = false
var camera: Camera3D
var rag: MeshInstance3D
var tool_kind: int = 0
var speed_mult: float = 1.0
var vac: Node3D
var yaw: float = 0.0
var pitch: float = 0.0
var _bob: float = 0.0
var _t: float = 0.0
var _rag_base: Vector3 = Vector3(0.24, -0.24, -0.5)


func _ready() -> void:
	collision_layer = 16
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	cs.shape = cap
	add_child(cs)

	camera = Camera3D.new()
	camera.position = Vector3(0, EYE_HEIGHT, 0)
	camera.fov = 75.0
	camera.near = 0.05
	camera.far = 30.0
	camera.current = true
	add_child(camera)

	rag = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.2, 0.04, 0.14)
	rag.mesh = bm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.9, 0.82, 0.35)
	rm.roughness = 1.0
	rag.material_override = rm
	rag.position = _rag_base
	rag.rotation = Vector3(0.25, -0.35, 0.1)
	rag.visible = false
	camera.add_child(rag)

	vac = Node3D.new()
	var vb := MeshInstance3D.new()
	var vbm := BoxMesh.new()
	vbm.size = Vector3(0.11, 0.11, 0.5)
	vb.mesh = vbm
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color(0.2, 0.42, 0.85)
	vm.roughness = 0.5
	vb.material_override = vm
	vac.add_child(vb)
	var vn := MeshInstance3D.new()
	var vnm := BoxMesh.new()
	vnm.size = Vector3(0.26, 0.04, 0.1)
	vn.mesh = vnm
	vn.position = Vector3(0, -0.02, -0.28)
	var vm2 := StandardMaterial3D.new()
	vm2.albedo_color = Color(0.15, 0.15, 0.2)
	vn.material_override = vm2
	vac.add_child(vn)
	vac.position = Vector3(0.26, -0.27, -0.55)
	vac.rotation = Vector3(0.1, 0.15, 0.0)
	vac.visible = false
	camera.add_child(vac)


func set_tool(kind: int) -> void:
	tool_kind = kind
	rag.visible = (kind == 1)
	vac.visible = (kind == 2)


func set_yaw(value: float) -> void:
	yaw = value
	rotation.y = yaw


func apply_look(relative: Vector2) -> void:
	yaw -= relative.x
	pitch = clampf(pitch - relative.y, -1.3, 1.3)
	rotation.y = yaw
	camera.rotation.x = pitch


func cast_ray(distance: float, mask: int) -> Dictionary:
	var from: Vector3 = camera.global_position
	var to: Vector3 = from + (-camera.global_transform.basis.z) * distance
	var q := PhysicsRayQueryParameters3D.create(from, to, mask)
	return get_world_3d().direct_space_state.intersect_ray(q)


func _physics_process(delta: float) -> void:
	var v: Vector2 = move_input
	v.x += Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	v.y += Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	v = v.limit_length(1.0)
	var dir: Vector3 = global_transform.basis * Vector3(v.x, 0.0, v.y)
	velocity.x = dir.x * WALK_SPEED * speed_mult
	velocity.z = dir.z * WALK_SPEED * speed_mult
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	if v.length() > 0.1 and is_on_floor():
		_bob += delta * 8.5 * v.length()
		camera.position.y = EYE_HEIGHT + sin(_bob) * 0.012
	else:
		camera.position.y = lerpf(camera.position.y, EYE_HEIGHT, minf(1.0, delta * 8.0))

	if global_position.y < FALL_LIMIT or global_position.x < -8.2 or global_position.x > 5.0 or global_position.z < -5.0 or global_position.z > 8.0:
		global_position = RESPAWN_POSITION
		velocity = Vector3.ZERO


func _process(delta: float) -> void:
	_t += delta
	if tool_kind == 0:
		return
	var node: Node3D = rag if tool_kind == 1 else vac
	var base: Vector3 = _rag_base if tool_kind == 1 else Vector3(0.26, -0.27, -0.55)
	var target: Vector3 = base
	if wiping:
		target.x += sin(_t * 16.0) * (0.07 if tool_kind == 1 else 0.025)
		target.z += cos(_t * 16.0) * 0.03
	else:
		target.y += sin(_t * 1.6) * 0.004
	node.position = node.position.lerp(target, minf(1.0, delta * 14.0))
