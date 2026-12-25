extends "res://scripts/world/builder_base.gd"
## Прихожая: обувница, вешалка, консоль с зеркалом и контейнер для сдачи мусора.

var dropoff_body: StaticBody3D


func build(seed_value: int, trash_seed: int = 1, density: float = 1.0) -> void:
	begin(seed_value, trash_seed)
	_shell()
	_furnish()
	_dropoff()
	_light()
	commit_meshes()
	_spawn_trash(density)


func _shell() -> void:
	for i in 16:
		for j in 5:
			var c: Color = Color(0.5, 0.48, 0.46) if (i + j) % 2 == 0 else Color(0.28, 0.27, 0.3)
			_flat(Vector3(-3.75 + 0.5 * float(i), -0.02, 3.98 + 0.56 * float(j)), Vector3(0.49, 0.04, 0.55), c)
	_collider(Vector3(0, -0.1, 5.1), Vector3(8.6, 0.2, 3.0))
	var wall: Color = Color(0.2, 0.15, 0.17)
	var panel: Color = Color(0.1, 0.1, 0.14)
	_box(Vector3(4.1, 1.5, 5.1), Vector3(0.2, 3.0, 3.2), wall, 0.0, true)
	_box(Vector3(0, 1.5, 6.6), Vector3(8.4, 3.0, 0.2), wall, 0.0, true)
	_box(Vector3(-4.1, 1.5, 4.075), Vector3(0.2, 3.0, 1.15), wall, 0.0, true)
	_box(Vector3(-4.1, 1.5, 6.125), Vector3(0.2, 3.0, 1.15), wall, 0.0, true)
	_box(Vector3(-4.1, 2.55, 5.1), Vector3(0.2, 0.9, 0.9), wall)
	_box(Vector3(0, 3.1, 5.1), Vector3(8.4, 0.2, 3.2), Color(0.06, 0.055, 0.07))
	_collider(Vector3(0, 3.1, 5.1), Vector3(8.4, 0.2, 3.2))
	_box(Vector3(0, 0.5, 6.485), Vector3(8.0, 1.0, 0.03), panel)
	_box(Vector3(3.985, 0.5, 5.1), Vector3(0.03, 1.0, 2.8), panel)
	_box(Vector3(-3.985, 0.5, 4.175), Vector3(0.03, 1.0, 0.95), panel)
	_box(Vector3(-3.985, 0.5, 6.025), Vector3(0.03, 1.0, 0.95), panel)
	var frame: Color = Color(0.12, 0.09, 0.08)
	_box(Vector3(-4.1, 1.05, 4.62), Vector3(0.24, 2.1, 0.06), frame)
	_box(Vector3(-4.1, 1.05, 5.58), Vector3(0.24, 2.1, 0.06), frame)
	_box(Vector3(-4.1, 2.13, 5.1), Vector3(0.24, 0.06, 1.0), frame)
	_rbox(Vector3(0, 2.95, 6.46), Vector3(7.8, 0.03, 0.03))


func _furnish() -> void:
	# входная дверь
	_box(Vector3(-0.5, 1.025, 6.47), Vector3(0.95, 2.05, 0.05), Color(0.25, 0.17, 0.12))
	_box(Vector3(-0.5, 1.5, 6.44), Vector3(0.04, 0.04, 0.02), Color(0.8, 0.8, 0.85))
	_ell(Vector3(-0.1, 1.0, 6.43), Vector3(0.03, 0.03, 0.03), Color(0.8, 0.7, 0.3))
	_box(Vector3(-0.5, 2.1, 6.46), Vector3(1.07, 0.06, 0.07), Color(0.12, 0.09, 0.08))
	_box(Vector3(-0.5, 0.006, 6.1), Vector3(0.9, 0.012, 0.5), Color(0.15, 0.2, 0.3))

	# обувница
	_box(Vector3(-3.3, 0.25, 6.3), Vector3(1.2, 0.5, 0.35), Color(0.25, 0.18, 0.14), 0.0, true)
	_box(Vector3(-3.3, 0.26, 6.12), Vector3(1.1, 0.02, 0.02), Color(0.1, 0.07, 0.06))
	for i in 4:
		var sc: Color = Color.from_hsv(rng.randf(), 0.6, 0.85)
		var sx: float = -3.75 + 0.27 * float(i)
		_ell(Vector3(sx, 0.55, 6.28), Vector3(0.05, 0.04, 0.12), sc)
		_ell(Vector3(sx + 0.1, 0.55, 6.28), Vector3(0.05, 0.04, 0.12), sc.darkened(0.1))
	_add_dust("Обувница", Vector3(-3.3, 0.5, 6.3), Vector3.UP, Vector2(1.15, 0.32), 15, 8)

	# вешалка с куртками
	_box(Vector3(3.97, 1.7, 4.7), Vector3(0.04, 0.1, 1.3), Color(0.2, 0.15, 0.12))
	for i in 3:
		var jc: Color = Color.from_hsv(rng.randf(), 0.4, 0.5)
		var jz: float = 4.25 + 0.45 * float(i)
		_ell(Vector3(3.84, 1.38, jz), Vector3(0.1, 0.34, 0.2), jc)
		_ell(Vector3(3.9, 1.65, jz), Vector3(0.05, 0.05, 0.05), Color(0.7, 0.7, 0.75), 6, 4)

	# консоль с лампой и зеркалом
	_box(Vector3(1.9, 0.78, 6.3), Vector3(1.2, 0.04, 0.35), Color(0.3, 0.22, 0.17))
	for lx in [-0.55, 0.55]:
		for lz in [-0.14, 0.14]:
			_box(Vector3(1.9 + float(lx), 0.38, 6.3 + float(lz)), Vector3(0.04, 0.76, 0.04), Color(0.14, 0.1, 0.08))
	_collider(Vector3(1.9, 0.4, 6.3), Vector3(1.2, 0.8, 0.35))
	_cyl(Vector3(1.4, 0.83, 6.3), 0.05, 0.05, 0.06, Color(0.15, 0.12, 0.1))
	_cyl(Vector3(1.4, 0.95, 6.3), 0.015, 0.015, 0.2, Color(0.15, 0.12, 0.1))
	glow.ellipsoid(MeshBatch.T(Vector3(1.4, 1.1, 6.3)), Vector3(0.12, 0.09, 0.12), Color(1.0, 0.85, 0.55))
	_box(Vector3(2.3, 0.84, 6.3), Vector3(0.12, 0.05, 0.08), Color(0.8, 0.8, 0.85))
	_add_dust("Консоль", Vector3(1.9, 0.8, 6.3), Vector3.UP, Vector2(1.15, 0.32), 15, 8)
	_box(Vector3(1.9, 1.6, 6.47), Vector3(0.95, 1.15, 0.04), Color(0.18, 0.13, 0.1))
	_gbox(Vector3(1.9, 1.6, 6.445), Vector3(0.82, 1.02, 0.01), Color(0.5, 0.62, 0.78))
	_add_dust("Зеркало", Vector3(1.9, 1.6, 6.435), Vector3(0, 0, -1), Vector2(0.82, 1.02), 20, 10)

	# зонтичница
	_cyl(Vector3(2.85, 0.25, 6.2), 0.12, 0.12, 0.5, Color(0.1, 0.25, 0.4))
	_cyl(Vector3(2.85, 0.6, 6.2), 0.012, 0.012, 0.35, Color(0.1, 0.1, 0.12))
	_collider(Vector3(2.85, 0.25, 6.2), Vector3(0.26, 0.5, 0.26))


func _dropoff() -> void:
	var gr: Color = Color(0.1, 0.42, 0.26)
	var c: Vector3 = Vector3(3.4, 0.55, 5.5)
	_box(c, Vector3(0.9, 0.8, 0.6), gr)
	_box(c + Vector3(0, 0.425, 0), Vector3(0.94, 0.05, 0.64), gr.darkened(0.3))
	_cyl(c + Vector3(-0.3, -0.45, -0.05), 0.08, 0.08, 0.06, Color(0.05, 0.05, 0.06), Vector3(0, 0, PI * 0.5))
	_cyl(c + Vector3(0.3, -0.45, -0.05), 0.08, 0.08, 0.06, Color(0.05, 0.05, 0.06), Vector3(0, 0, PI * 0.5))
	var lb: Basis = Basis(Vector3.RIGHT, 1.9)
	var hinge: Vector3 = c + Vector3(0, 0.425, 0.3)
	furniture.box(Transform3D(lb, hinge + lb * Vector3(0, 0.02, -0.31)), Vector3(0.92, 0.04, 0.62), gr.darkened(0.15))
	_ell(c + Vector3(0, 0.45, 0), Vector3(0.3, 0.12, 0.2), Color(0.05, 0.05, 0.07))
	_ell(c + Vector3(-0.15, 0.5, 0.08), Vector3(0.14, 0.1, 0.12), Color(0.08, 0.08, 0.1))
	_gbox(c + Vector3(0, 0.27, -0.305), Vector3(0.7, 0.04, 0.006), Color(0.3, 1.0, 0.5))
	var label: Label3D = _label("СДАТЬ МУСОР", c + Vector3(0, 1.1, 0), 0.0, 90, Color(0.4, 1.0, 0.6), Color(0.0, 0.2, 0.1))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dropoff_body = StaticBody3D.new()
	dropoff_body.name = "Dropoff"
	dropoff_body.position = c
	dropoff_body.collision_layer = 1 | 8
	dropoff_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.95, 1.0, 0.65)
	cs.shape = sh
	dropoff_body.add_child(cs)
	add_child(dropoff_body)
	dropoff_body.set_meta("kind", "dropoff")


func _light() -> void:
	glow.box(MeshBatch.T(Vector3(0, 2.97, 5.1)), Vector3(0.7, 0.04, 0.4), Color(1.0, 0.9, 0.7))
	_omni(Vector3(0, 2.5, 5.1), Color(1.0, 0.85, 0.6), 0.9, 4.0)


func _spawn_trash(density: float) -> void:
	var holder := Node3D.new()
	holder.name = "Trash"
	add_child(holder)
	var zone: Dictionary = {
		"rect": Rect2(-3.8, 3.95, 7.6, 2.35), "y": 0.0, "pool": TrashFactory.POOL_HALL, "density": 0.55, "gap": 0.34,
		"excl": [Rect2(-3.9, 6.1, 1.3, 0.5), Rect2(1.3, 6.1, 1.2, 0.5), Rect2(2.9, 5.15, 1.0, 0.7), Rect2(2.0, 3.7, 1.3, 0.8), Rect2(-4.0, 4.6, 1.0, 1.0), Rect2(-1.0, 5.85, 1.0, 0.65), Rect2(2.65, 6.05, 0.4, 0.4)],
	}
	_spawn_zone(holder, zone, density)
