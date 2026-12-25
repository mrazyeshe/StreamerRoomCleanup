extends "res://scripts/world/builder_base.gd"
## Санузел со стиральной машиной, унитазом, раковиной и ванной.

var washer_body: StaticBody3D
var washer_drum: Node3D
var washer_label: Label3D
var washer_pos: Vector3 = Vector3(-6.5, 0.44, 4.03)


func build(seed_value: int, trash_seed: int = 1, density: float = 1.0) -> void:
	begin(seed_value, trash_seed)
	_shell()
	_fixtures()
	_washer()
	_light()
	commit_meshes()
	_spawn_trash(density)


func _shell() -> void:
	for i in 6:
		for j in 6:
			var c: Color = Color(0.72, 0.77, 0.82) if (i + j) % 2 == 0 else Color(0.32, 0.48, 0.62)
			_flat(Vector3(-6.95 + 0.5 * float(i), -0.02, 3.93 + 0.46 * float(j)), Vector3(0.49, 0.04, 0.45), c)
	_collider(Vector3(-5.7, -0.1, 5.1), Vector3(3.4, 0.2, 3.0))
	var wall: Color = Color(0.1, 0.27, 0.32)
	var tile: Color = Color(0.55, 0.62, 0.68)
	_box(Vector3(-7.3, 1.5, 5.1), Vector3(0.2, 3.0, 3.2), wall, 0.0, true)
	_box(Vector3(-5.8, 1.5, 3.6), Vector3(3.2, 3.0, 0.2), wall, 0.0, true)
	_box(Vector3(-5.8, 1.5, 6.6), Vector3(3.2, 3.0, 0.2), wall, 0.0, true)
	_box(Vector3(-5.7, 3.1, 5.1), Vector3(3.4, 0.2, 3.2), Color(0.08, 0.1, 0.12))
	_collider(Vector3(-5.7, 3.1, 5.1), Vector3(3.4, 0.2, 3.2))
	_box(Vector3(-5.7, 0.65, 3.715), Vector3(3.0, 1.3, 0.03), tile)
	_box(Vector3(-7.185, 0.65, 5.1), Vector3(0.03, 1.3, 2.8), tile)
	_box(Vector3(-5.7, 0.65, 6.485), Vector3(3.0, 1.3, 0.03), tile)
	_box(Vector3(-4.185, 0.65, 4.175), Vector3(0.03, 1.3, 0.95), tile)
	_box(Vector3(-4.185, 0.65, 6.025), Vector3(0.03, 1.3, 0.95), tile)
	_box(Vector3(-5.55, 0.01, 5.0), Vector3(1.3, 0.02, 0.75), Color(0.2, 0.5, 0.55))


func _fixtures() -> void:
	var white: Color = Color(0.88, 0.9, 0.92)
	# унитаз
	_box(Vector3(-5.2, 0.6, 3.83), Vector3(0.4, 0.4, 0.18), white)
	_ell(Vector3(-5.2, 0.3, 4.05), Vector3(0.19, 0.15, 0.27), white)
	_cyl(Vector3(-5.2, 0.42, 4.07), 0.18, 0.18, 0.03, Color(0.8, 0.84, 0.88), Vector3.ZERO, 12)
	_box(Vector3(-5.2, 0.22, 3.88), Vector3(0.2, 0.44, 0.15), white)
	_collider(Vector3(-5.2, 0.4, 4.0), Vector3(0.45, 0.8, 0.7))
	# раковина
	_box(Vector3(-7.0, 0.4, 5.4), Vector3(0.5, 0.8, 0.7), Color(0.5, 0.4, 0.3), 0.0, true)
	_box(Vector3(-7.0, 0.82, 5.4), Vector3(0.55, 0.04, 0.75), white)
	_ell(Vector3(-6.98, 0.84, 5.4), Vector3(0.18, 0.03, 0.26), Color(0.7, 0.76, 0.82))
	_cyl(Vector3(-7.12, 0.9, 5.4), 0.012, 0.012, 0.14, Color(0.8, 0.8, 0.85))
	_box(Vector3(-7.18, 1.55, 5.4), Vector3(0.04, 0.9, 0.7), Color(0.2, 0.2, 0.25))
	_gbox(Vector3(-7.155, 1.55, 5.4), Vector3(0.01, 0.8, 0.6), Color(0.6, 0.72, 0.85))
	_add_dust("Зеркало в ванной", Vector3(-7.15, 1.55, 5.4), Vector3(1, 0, 0), Vector2(0.6, 0.8), 20, 10)
	# ванна и шторка
	_box(Vector3(-6.3, 0.275, 6.1), Vector3(1.7, 0.55, 0.8), Color(0.85, 0.88, 0.9), 0.0, true)
	_box(Vector3(-6.3, 0.56, 6.1), Vector3(1.5, 0.02, 0.6), Color(0.5, 0.75, 0.9))
	_cyl(Vector3(-6.3, 1.9, 5.7), 0.01, 0.01, 1.7, Color(0.7, 0.7, 0.75), Vector3(0, 0, PI * 0.5))
	_box(Vector3(-6.3, 1.35, 5.7), Vector3(1.6, 1.0, 0.02), Color(0.4, 0.7, 0.9))
	# корзина
	_cyl(Vector3(-4.6, 0.25, 6.1), 0.22, 0.25, 0.5, Color(0.65, 0.5, 0.28))
	_collider(Vector3(-4.6, 0.25, 6.1), Vector3(0.48, 0.5, 0.48))
	# полка над стиралкой
	_box(Vector3(-6.5, 1.5, 3.85), Vector3(0.8, 0.04, 0.28), Color(0.4, 0.3, 0.22))
	_cyl(Vector3(-6.75, 1.6, 3.85), 0.04, 0.04, 0.16, Color(0.9, 0.4, 0.5))
	_cyl(Vector3(-6.6, 1.58, 3.85), 0.035, 0.035, 0.12, Color(0.4, 0.75, 0.9))
	_box(Vector3(-6.3, 1.56, 3.85), Vector3(0.2, 0.08, 0.14), Color(0.9, 0.9, 0.95))


func _washer() -> void:
	var p: Vector3 = washer_pos
	_box(p, Vector3(0.62, 0.88, 0.6), Color(0.88, 0.9, 0.93))
	var fz: float = p.z + 0.3
	_cyl(Vector3(p.x, 0.42, fz + 0.005), 0.24, 0.24, 0.015, Color(0.75, 0.77, 0.8), Vector3(PI * 0.5, 0, 0), 16)
	_cyl(Vector3(p.x, 0.42, fz + 0.012), 0.2, 0.2, 0.02, Color(0.1, 0.17, 0.24), Vector3(PI * 0.5, 0, 0), 16)
	_gbox(Vector3(p.x + 0.12, 0.8, fz + 0.002), Vector3(0.22, 0.05, 0.004), Color(0.3, 0.95, 0.7))
	_cyl(Vector3(p.x - 0.18, 0.8, fz + 0.015), 0.025, 0.025, 0.02, Color(0.4, 0.4, 0.45), Vector3(PI * 0.5, 0, 0))
	_add_dust("Стиралка (верх)", Vector3(p.x, 0.885, p.z), Vector3.UP, Vector2(0.58, 0.56), 15, 8)

	# вращающийся барабан с бельём
	washer_drum = Node3D.new()
	washer_drum.position = Vector3(p.x, 0.42, fz + 0.0)
	var db = MeshBatch.new()
	db.cyl(MeshBatch.T(Vector3(0, 0, 0), Vector3(PI * 0.5, 0, 0)), 0.19, 0.19, 0.01, Color(0.3, 0.32, 0.36), 16)
	db.ellipsoid(MeshBatch.T(Vector3(0.07, 0.05, 0.015)), Vector3(0.06, 0.05, 0.03), Color(0.9, 0.3, 0.4), 7, 4)
	db.ellipsoid(MeshBatch.T(Vector3(-0.06, -0.06, 0.015)), Vector3(0.07, 0.04, 0.03), Color(0.3, 0.6, 0.95), 7, 4)
	db.ellipsoid(MeshBatch.T(Vector3(0.0, 0.1, 0.015)), Vector3(0.05, 0.05, 0.03), Color(0.95, 0.85, 0.3), 7, 4)
	db.box(MeshBatch.T(Vector3(0, 0, 0.01)), Vector3(0.34, 0.02, 0.005), Color(0.5, 0.52, 0.56))
	var dmi: MeshInstance3D = db.make_instance(MeshBatch.lit_material())
	washer_drum.add_child(dmi)
	add_child(washer_drum)

	washer_label = _label("СТИРАЛКА", Vector3(p.x, 1.18, fz + 0.04), 0.0, 40, Color(1, 1, 1), Color(0.0, 0.15, 0.2))

	washer_body = StaticBody3D.new()
	washer_body.name = "Washer"
	washer_body.position = p
	washer_body.collision_layer = 1 | 8
	washer_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.66, 0.9, 0.64)
	cs.shape = sh
	washer_body.add_child(cs)
	add_child(washer_body)
	washer_body.set_meta("kind", "washer")


func _light() -> void:
	glow.box(MeshBatch.T(Vector3(-5.7, 2.97, 5.1)), Vector3(0.8, 0.04, 0.3), Color(0.9, 0.97, 1.0))
	_omni(Vector3(-5.7, 2.5, 5.1), Color(0.85, 0.95, 1.0), 0.9, 3.4)


func _spawn_trash(density: float) -> void:
	var holder := Node3D.new()
	holder.name = "Trash"
	add_child(holder)
	var zone: Dictionary = {
		"rect": Rect2(-7.0, 3.95, 2.6, 2.35), "y": 0.0, "pool": TrashFactory.POOL_BATH, "density": 1.5, "gap": 0.34,
		"excl": [Rect2(-6.9, 3.7, 0.8, 0.7), Rect2(-5.5, 3.7, 0.6, 0.8), Rect2(-7.3, 5.0, 0.7, 0.8), Rect2(-7.2, 5.65, 1.8, 0.9), Rect2(-4.9, 5.85, 0.6, 0.6), Rect2(-4.7, 4.6, 0.5, 1.0)],
	}
	_spawn_zone(holder, zone, density)
