extends Node3D
## Строит комнату стримера целиком из кода: стены, мебель, свет, экраны,
## RGB-подсветка, пыльные поверхности и расставленный мусор.
## Вся мебель склеена в 3 меша (обычный, светящийся, RGB) — это быстро на телефоне.

const MeshBatch = preload("res://scripts/core/mesh_batch.gd")
const TrashFactory = preload("res://scripts/world/trash_factory.gd")
const DustSurfaceScript = preload("res://scripts/world/dust_surface.gd")

var furniture
var glow
var rgb
var colliders: StaticBody3D
var rgb_material: StandardMaterial3D
var rgb_lights: Array = []
var dust_surfaces: Array = []
var trash_total: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var trash_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var hue: float = 0.0
var _screen_mats: Dictionary = {}


func build(seed_value: int, trash_seed: int = 1) -> void:
	rng.seed = seed_value
	trash_rng.seed = trash_seed
	furniture = MeshBatch.new()
	glow = MeshBatch.new()
	rgb = MeshBatch.new()
	rgb_material = StandardMaterial3D.new()
	rgb_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rgb_material.albedo_color = Color(0.2, 0.5, 1.0)
	colliders = StaticBody3D.new()
	colliders.name = "Colliders"
	add_child(colliders)
	_environment()
	_shell()
	_desk_area()
	_bed_area()
	_right_wall()
	_decor()
	_dropoff()
	_lights()
	_motes()
	_commit()
	_spawn_trash()


func _process(delta: float) -> void:
	hue = fposmod(hue + delta * 0.05, 1.0)
	rgb_material.albedo_color = Color.from_hsv(hue, 0.85, 1.0)
	for i in rgb_lights.size():
		var l: OmniLight3D = rgb_lights[i]
		l.light_color = Color.from_hsv(fposmod(hue + 0.35 * float(i + 1), 1.0), 0.75, 1.0)


# ---------- вспомогательные функции ----------

func _box(pos: Vector3, size: Vector3, col: Color, yaw: float = 0.0, solid: bool = false) -> void:
	furniture.box(MeshBatch.T(pos, Vector3(0.0, yaw, 0.0)), size, col)
	if solid:
		_collider(pos, size, yaw)


func _cyl(pos: Vector3, rb: float, rt: float, h: float, col: Color, euler: Vector3 = Vector3.ZERO, seg: int = 10) -> void:
	furniture.cyl(MeshBatch.T(pos, euler), rb, rt, h, col, seg)


func _ell(pos: Vector3, radii: Vector3, col: Color, seg: int = 8, rings: int = 5) -> void:
	furniture.ellipsoid(MeshBatch.T(pos), radii, col, seg, rings)


func _gbox(pos: Vector3, size: Vector3, col: Color, yaw: float = 0.0) -> void:
	glow.box(MeshBatch.T(pos, Vector3(0.0, yaw, 0.0)), size, col)


func _rbox(pos: Vector3, size: Vector3, euler: Vector3 = Vector3.ZERO) -> void:
	rgb.box(MeshBatch.T(pos, euler), size, Color(1, 1, 1, 1))


func _gpart(gpos: Vector3, gyaw: float, lpos: Vector3, size: Vector3, col: Color, leuler: Vector3 = Vector3.ZERO) -> void:
	var g: Transform3D = Transform3D(Basis(Vector3.UP, gyaw), gpos)
	furniture.box(g * MeshBatch.T(lpos, leuler), size, col)


func _collider(pos: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	colliders.add_child(cs)


func _omni(pos: Vector3, col: Color, energy: float, rng_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.shadow_enabled = false
	add_child(l)
	return l


func _add_dust(label: String, pos: Vector3, normal: Vector3, quad_size: Vector2, money: int, xp_amount: int) -> void:
	var d = DustSurfaceScript.new()
	d.name = "Dust_" + str(dust_surfaces.size())
	add_child(d)
	d.setup(label, pos, normal, quad_size, money, xp_amount)
	dust_surfaces.append(d)


func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	for y in range(maxi(0, y0), mini(img.get_height(), y1 + 1)):
		for x in range(maxi(0, x0), mini(img.get_width(), x1 + 1)):
			img.set_pixel(x, y, col)


# ---------- окружение, стены, пол ----------

func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.025, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.24, 0.40)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.08, 0.14)
	env.fog_density = 0.025
	we.environment = env
	add_child(we)


func _wood() -> Color:
	var f: float = rng.randf_range(0.85, 1.15)
	return Color(0.27 * f, 0.18 * f, 0.13 * f, 1.0)


func _shell() -> void:
	for i in 14:
		var z: float = -3.25 + 0.5 * float(i)
		var seam: float = rng.randf_range(-2.5, 2.5)
		furniture.box(MeshBatch.T(Vector3((-4.0 + seam) * 0.5, -0.02, z)), Vector3(seam + 4.0 - 0.01, 0.04, 0.48), _wood())
		furniture.box(MeshBatch.T(Vector3((seam + 4.0) * 0.5, -0.02, z)), Vector3(4.0 - seam - 0.01, 0.04, 0.48), _wood())
	_collider(Vector3(0, -0.1, 0), Vector3(8.6, 0.2, 7.6))

	var wall_a: Color = Color(0.11, 0.12, 0.21)
	var wall_b: Color = Color(0.09, 0.10, 0.17)
	var panel: Color = Color(0.07, 0.075, 0.13)
	var base: Color = Color(0.04, 0.04, 0.07)
	_box(Vector3(0, 1.5, -3.6), Vector3(8.4, 3.0, 0.2), wall_a, 0.0, true)
	_box(Vector3(-4.1, 1.5, 0), Vector3(0.2, 3.0, 7.0), wall_b, 0.0, true)
	_box(Vector3(4.1, 1.5, 0), Vector3(0.2, 3.0, 7.0), wall_b, 0.0, true)
	_box(Vector3(0, 1.5, 3.6), Vector3(8.4, 3.0, 0.2), wall_b, 0.0, true)
	_box(Vector3(0, 3.1, 0), Vector3(8.4, 0.2, 7.4), Color(0.05, 0.055, 0.09), 0.0, true)
	# нижние панели и плинтусы
	_box(Vector3(0, 0.5, -3.485), Vector3(8.0, 1.0, 0.03), panel)
	_box(Vector3(-3.985, 0.5, 0), Vector3(0.03, 1.0, 7.0), panel)
	_box(Vector3(3.985, 0.5, 0), Vector3(0.03, 1.0, 7.0), panel)
	_box(Vector3(0, 0.5, 3.485), Vector3(8.0, 1.0, 0.03), panel)
	_box(Vector3(0, 0.05, -3.47), Vector3(8.0, 0.1, 0.05), base)
	_box(Vector3(-3.97, 0.05, 0), Vector3(0.05, 0.1, 7.0), base)
	_box(Vector3(3.97, 0.05, 0), Vector3(0.05, 0.1, 7.0), base)
	_box(Vector3(0, 0.05, 3.47), Vector3(8.0, 0.1, 0.05), base)
	# дверь
	_box(Vector3(2.6, 1.025, 3.47), Vector3(0.95, 2.05, 0.05), Color(0.28, 0.18, 0.12))
	_box(Vector3(2.095, 1.05, 3.46), Vector3(0.06, 2.1, 0.07), Color(0.12, 0.09, 0.08))
	_box(Vector3(3.105, 1.05, 3.46), Vector3(0.06, 2.1, 0.07), Color(0.12, 0.09, 0.08))
	_box(Vector3(2.6, 2.1, 3.46), Vector3(1.07, 0.06, 0.07), Color(0.12, 0.09, 0.08))
	_ell(Vector3(2.25, 1.0, 3.43), Vector3(0.03, 0.03, 0.03), Color(0.8, 0.7, 0.3))
	_box(Vector3(2.6, 0.006, 3.1), Vector3(0.9, 0.012, 0.5), Color(0.18, 0.18, 0.24))
	# коврик и ковёр
	_box(Vector3(0.4, 0.008, 0.3), Vector3(3.2, 0.016, 2.4), Color(0.22, 0.1, 0.32))
	_box(Vector3(0.4, 0.014, 0.3), Vector3(2.9, 0.016, 2.1), Color(0.32, 0.16, 0.44))
	_box(Vector3(0.4, 0.02, 0.3), Vector3(1.6, 0.016, 1.1), Color(0.18, 0.1, 0.28))
	# светодиодные ленты по периметру
	_rbox(Vector3(0, 2.95, -3.46), Vector3(7.8, 0.03, 0.03))
	_rbox(Vector3(-3.96, 2.95, 0), Vector3(0.03, 0.03, 6.8))
	_rbox(Vector3(3.96, 2.95, 0), Vector3(0.03, 0.03, 6.8))
	_rbox(Vector3(-1.2, 1.0, -3.48), Vector3(3.0, 0.02, 0.02))


# ---------- рабочее место стримера ----------

func _make_screen(kind: int) -> ImageTexture:
	var w: int = 96
	var h: int = 54
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	if kind == 1:
		for y in h:
			for x in w:
				var t: float = float(y) / float(h)
				var c: Color = Color(0.12 + 0.55 * (1.0 - t), 0.08 + 0.12 * (1.0 - t), 0.35 + 0.25 * (1.0 - t), 1.0)
				if y > 32:
					c = Color(0.05, 0.12 + 0.01 * float((x + y) % 8), 0.18, 1.0)
				var dx: float = float(x - 48)
				var dy: float = float(y - 30)
				if dx * dx + dy * dy < 120.0:
					c = Color(1.0, 0.72, 0.3, 1.0)
				img.set_pixel(x, y, c)
		_rect(img, 4, 3, 30, 5, Color(0.2, 0.95, 0.4))
		_rect(img, 4, 7, 20, 8, Color(0.3, 0.6, 1.0))
		_rect(img, 76, 40, 92, 51, Color(0.1, 0.1, 0.15))
		_rect(img, 82, 44, 85, 47, Color(1.0, 0.3, 0.4))
	elif kind == 0:
		_rect(img, 0, 0, w - 1, h - 1, Color(0.06, 0.06, 0.1))
		for i in 9:
			var y0: int = 3 + i * 5
			var hc: Color = Color.from_hsv(rng.randf(), 0.6, 1.0)
			_rect(img, 3, y0, 3 + rng.randi_range(6, 14), y0 + 2, hc)
			_rect(img, 20, y0, 20 + rng.randi_range(18, 70), y0 + 2, Color(0.7, 0.7, 0.82))
	else:
		_rect(img, 0, 0, w - 1, h - 1, Color(0.05, 0.08, 0.12))
		_rect(img, 4, 4, 36, 26, Color(0.28, 0.22, 0.34))
		_rect(img, 15, 9, 25, 19, Color(0.9, 0.7, 0.6))
		for x in range(42, 92):
			var yy: int = 44 - int(7.0 * sin(float(x) * 0.25) + float(x - 42) * 0.1)
			_rect(img, x, yy, x, yy + 1, Color(0.2, 0.95, 0.5))
		for i in 6:
			_rect(img, 42 + i * 8, 50 - rng.randi_range(1, 6), 46 + i * 8, 51, Color(0.9, 0.4, 0.8))
	return ImageTexture.create_from_image(img)


func _screen_material(kind: int) -> StandardMaterial3D:
	if not _screen_mats.has(kind):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = _make_screen(kind)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_screen_mats[kind] = m
	return _screen_mats[kind]


func _monitor(pos: Vector3, yaw: float, kind: int) -> void:
	furniture.box(MeshBatch.T(pos, Vector3(0, yaw, 0)), Vector3(0.66, 0.4, 0.035), Color(0.03, 0.03, 0.04))
	_box(Vector3(pos.x, 0.885, pos.z - 0.04), Vector3(0.05, 0.2, 0.03), Color(0.05, 0.05, 0.07))
	_box(Vector3(pos.x, 0.79, pos.z - 0.02), Vector3(0.24, 0.012, 0.14), Color(0.05, 0.05, 0.07))
	var rot: Basis = Basis(Vector3.UP, yaw)
	var screen_pos: Vector3 = pos + rot * Vector3(0, 0, 0.0185)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.34)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = _screen_material(kind)
	mi.transform = Transform3D(rot, screen_pos)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_add_dust("Монитор", screen_pos, rot * Vector3(0, 0, 1), Vector2(0.6, 0.34), 15, 8)


func _desk_area() -> void:
	var wood: Color = Color(0.2, 0.15, 0.12)
	_box(Vector3(-1.2, 0.76, -3.1), Vector3(3.2, 0.05, 0.8), wood)
	_collider(Vector3(-1.2, 0.76, -3.1), Vector3(3.2, 0.05, 0.8))
	_box(Vector3(-2.775, 0.37, -3.1), Vector3(0.05, 0.74, 0.78), wood.darkened(0.2), 0.0, true)
	_box(Vector3(0.375, 0.37, -3.1), Vector3(0.05, 0.74, 0.78), wood.darkened(0.2), 0.0, true)
	_box(Vector3(-1.2, 0.5, -3.47), Vector3(3.1, 0.5, 0.02), wood.darkened(0.3))
	_rbox(Vector3(-1.2, 0.73, -2.72), Vector3(3.1, 0.015, 0.015))
	_add_dust("Стол", Vector3(-1.2, 0.785, -3.1), Vector3.UP, Vector2(3.1, 0.7), 45, 25)

	_monitor(Vector3(-1.9, 1.18, -3.2), 0.33, 0)
	_monitor(Vector3(-1.2, 1.2, -3.3), 0.0, 1)
	_monitor(Vector3(-0.5, 1.18, -3.2), -0.33, 2)

	# веб-камера на центральном мониторе
	_box(Vector3(-1.2, 1.42, -3.3), Vector3(0.08, 0.025, 0.03), Color(0.04, 0.04, 0.05))
	_gbox(Vector3(-1.2, 1.42, -3.283), Vector3(0.008, 0.008, 0.004), Color(0.2, 1.0, 0.4))

	# клавиатура с RGB-подсветкой и мышь
	_rbox(Vector3(-1.2, 0.795, -2.85), Vector3(0.44, 0.006, 0.17))
	_box(Vector3(-1.2, 0.805, -2.85), Vector3(0.42, 0.02, 0.15), Color(0.07, 0.07, 0.1))
	for r in 4:
		for c in 13:
			_box(Vector3(-1.2 - 0.18 + float(c) * 0.03, 0.82, -2.9 + float(r) * 0.03), Vector3(0.024, 0.012, 0.024), Color(0.16, 0.16, 0.2))
	_rbox(Vector3(-0.45, 0.788, -2.88), Vector3(0.34, 0.002, 0.28))
	_box(Vector3(-0.45, 0.789, -2.88), Vector3(0.32, 0.004, 0.26), Color(0.08, 0.06, 0.12))
	_box(Vector3(-0.45, 0.803, -2.88), Vector3(0.06, 0.025, 0.1), Color(0.06, 0.06, 0.09))
	_rbox(Vector3(-0.45, 0.817, -2.9), Vector3(0.012, 0.002, 0.03))

	# микрофон на штативе
	_box(Vector3(-0.1, 0.805, -3.35), Vector3(0.08, 0.04, 0.06), Color(0.06, 0.06, 0.08))
	_cyl(Vector3(-0.1, 1.03, -3.3), 0.012, 0.012, 0.45, Color(0.08, 0.08, 0.1))
	_ell(Vector3(-0.1, 1.26, -3.3), Vector3(0.022, 0.022, 0.022), Color(0.1, 0.1, 0.12))
	_cyl(Vector3(-0.1, 1.26, -3.1), 0.01, 0.01, 0.4, Color(0.08, 0.08, 0.1), Vector3(PI * 0.5, 0, 0))
	_cyl(Vector3(-0.1, 1.22, -2.9), 0.032, 0.032, 0.11, Color(0.12, 0.12, 0.15), Vector3(0.3, 0, 0))
	_cyl(Vector3(-0.1, 1.22, -2.83), 0.065, 0.065, 0.004, Color(0.08, 0.08, 0.1), Vector3(PI * 0.5, 0, 0), 14)

	# наушники на подставке
	_cyl(Vector3(-2.55, 0.79, -3.0), 0.05, 0.05, 0.012, Color(0.1, 0.1, 0.12))
	_cyl(Vector3(-2.55, 0.92, -3.0), 0.01, 0.01, 0.25, Color(0.1, 0.1, 0.12))
	for i in 9:
		var a: float = PI * float(i) / 8.0
		furniture.box(Transform3D(Basis(Vector3.BACK, a + PI * 0.5), Vector3(-2.55 + cos(a) * 0.085, 1.0 + sin(a) * 0.085, -3.0)), Vector3(0.02, 0.03, 0.026), Color(0.12, 0.12, 0.16))
	_cyl(Vector3(-2.465, 1.0, -3.0), 0.045, 0.045, 0.03, Color(0.85, 0.15, 0.35), Vector3(0, 0, PI * 0.5))
	_cyl(Vector3(-2.635, 1.0, -3.0), 0.045, 0.045, 0.03, Color(0.85, 0.15, 0.35), Vector3(0, 0, PI * 0.5))

	# колонки
	_box(Vector3(-2.5, 0.885, -3.3), Vector3(0.12, 0.2, 0.14), Color(0.07, 0.07, 0.1))
	_cyl(Vector3(-2.5, 0.86, -3.228), 0.04, 0.04, 0.01, Color(0.15, 0.15, 0.2), Vector3(PI * 0.5, 0, 0))
	_box(Vector3(0.25, 0.885, -3.3), Vector3(0.12, 0.2, 0.14), Color(0.07, 0.07, 0.1))
	_cyl(Vector3(0.25, 0.86, -3.228), 0.04, 0.04, 0.01, Color(0.15, 0.15, 0.2), Vector3(PI * 0.5, 0, 0))

	# системный блок со стеклом и RGB-вентиляторами
	_box(Vector3(0.75, 0.24, -3.1), Vector3(0.45, 0.48, 0.22), Color(0.05, 0.05, 0.07), 0.0, true)
	for i in 3:
		_rbox(Vector3(0.67, 0.1 + 0.14 * float(i), -2.987), Vector3(0.11, 0.11, 0.004))
		_cyl(Vector3(0.67, 0.1 + 0.14 * float(i), -2.985), 0.05, 0.05, 0.004, Color(0.03, 0.03, 0.04), Vector3(PI * 0.5, 0, 0), 12)
	_rbox(Vector3(0.88, 0.2, -2.988), Vector3(0.2, 0.025, 0.006))
	_add_dust("Стекло ПК", Vector3(0.75, 0.24, -2.99), Vector3(0, 0, 1), Vector2(0.42, 0.44), 15, 8)

	# игровое кресло
	var cp: Vector3 = Vector3(-1.2, 0.0, -2.1)
	var cy: float = 0.5
	var red: Color = Color(0.7, 0.1, 0.16)
	var blk: Color = Color(0.07, 0.07, 0.09)
	_gpart(cp, cy, Vector3(0, 0.07, 0), Vector3(0.5, 0.03, 0.05), blk)
	_gpart(cp, cy, Vector3(0, 0.07, 0), Vector3(0.05, 0.03, 0.5), blk)
	_gpart(cp, cy, Vector3(0, 0.07, 0), Vector3(0.38, 0.03, 0.04), blk, Vector3(0, 0.8, 0))
	_gpart(cp, cy, Vector3(0, 0.07, 0), Vector3(0.38, 0.03, 0.04), blk, Vector3(0, -0.8, 0))
	_gpart(cp, cy, Vector3(0, 0.26, 0), Vector3(0.05, 0.38, 0.05), Color(0.3, 0.3, 0.34))
	_gpart(cp, cy, Vector3(0, 0.48, 0), Vector3(0.5, 0.09, 0.5), blk)
	_gpart(cp, cy, Vector3(0.27, 0.52, 0), Vector3(0.06, 0.12, 0.46), red)
	_gpart(cp, cy, Vector3(-0.27, 0.52, 0), Vector3(0.06, 0.12, 0.46), red)
	_gpart(cp, cy, Vector3(0, 0.88, 0.24), Vector3(0.48, 0.7, 0.1), blk, Vector3(-0.12, 0, 0))
	_gpart(cp, cy, Vector3(0.0, 0.88, 0.19), Vector3(0.14, 0.64, 0.03), red, Vector3(-0.12, 0, 0))
	_gpart(cp, cy, Vector3(0, 1.3, 0.27), Vector3(0.28, 0.15, 0.09), red, Vector3(-0.12, 0, 0))
	_gpart(cp, cy, Vector3(0.3, 0.68, 0.0), Vector3(0.05, 0.03, 0.3), blk)
	_gpart(cp, cy, Vector3(-0.3, 0.68, 0.0), Vector3(0.05, 0.03, 0.3), blk)
	_collider(Vector3(cp.x, 0.6, cp.z), Vector3(0.6, 1.2, 0.6), cy)

	# мини-холодильник
	_box(Vector3(-3.55, 0.45, -3.1), Vector3(0.55, 0.9, 0.55), Color(0.5, 0.53, 0.58), 0.0, true)
	_box(Vector3(-3.55, 0.55, -2.822), Vector3(0.54, 0.01, 0.006), Color(0.15, 0.15, 0.2))
	_box(Vector3(-3.7, 0.7, -2.818), Vector3(0.02, 0.18, 0.02), Color(0.2, 0.2, 0.25))
	_box(Vector3(-3.4, 0.3, -2.824), Vector3(0.1, 0.1, 0.004), Color(0.9, 0.3, 0.5))
	_box(Vector3(-3.55, 0.32, -2.824), Vector3(0.08, 0.12, 0.004), Color(0.3, 0.8, 0.9))
	_add_dust("Холодильник", Vector3(-3.55, 0.9, -3.1), Vector3.UP, Vector2(0.5, 0.5), 15, 8)

	# кольцевая лампа на стойке
	_cyl(Vector3(1.55, 0.015, -2.4), 0.2, 0.2, 0.03, Color(0.06, 0.06, 0.08))
	_cyl(Vector3(1.55, 0.78, -2.4), 0.012, 0.012, 1.5, Color(0.1, 0.1, 0.12))
	for i in 16:
		var a: float = TAU * float(i) / 16.0
		_gbox_rot(Vector3(1.55 + cos(a) * 0.22, 1.5 + sin(a) * 0.22, -2.4), Vector3(0.06, 0.035, 0.03), a + PI * 0.5)
	_box(Vector3(1.55, 1.5, -2.4), Vector3(0.07, 0.13, 0.012), Color(0.05, 0.05, 0.07))


func _gbox_rot(pos: Vector3, size: Vector3, roll: float) -> void:
	glow.box(Transform3D(Basis(Vector3.BACK, roll), pos), size, Color(1.0, 0.95, 0.85))


# ---------- кровать, пуф, окно ----------

func _make_night() -> ImageTexture:
	var w: int = 64
	var h: int = 48
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var t: float = float(y) / float(h)
		_rect(img, 0, y, w - 1, y, Color(0.05 + 0.2 * t, 0.06 + 0.08 * t, 0.2 + 0.2 * t))
	for i in 9:
		var bx: int = i * 8 - 2
		var bh: int = rng.randi_range(10, 28)
		_rect(img, bx, h - bh, bx + 6, h - 1, Color(0.03, 0.03, 0.07))
		for k in 8:
			if rng.randf() < 0.5:
				var wx: int = bx + 1 + (k % 3) * 2
				var wy: int = h - bh + 2 + (k / 3) * 4
				_rect(img, wx, wy, wx, wy + 1, Color(1.0, 0.85, 0.4))
	for i in 12:
		var sx: int = rng.randi_range(0, w - 1)
		var sy: int = rng.randi_range(0, 12)
		_rect(img, sx, sy, sx, sy, Color(1, 1, 1))
	return ImageTexture.create_from_image(img)


func _bed_area() -> void:
	_box(Vector3(-3.1, 0.125, 0.2), Vector3(1.5, 0.25, 2.0), Color(0.15, 0.1, 0.11), 0.0, true)
	_box(Vector3(-3.1, 0.55, -0.84), Vector3(1.5, 0.7, 0.08), Color(0.12, 0.08, 0.1))
	_box(Vector3(-3.1, 0.36, 0.22), Vector3(1.4, 0.22, 1.9), Color(0.32, 0.3, 0.5))
	_box(Vector3(-3.35, 0.51, -0.55), Vector3(0.5, 0.12, 0.32), Color(0.85, 0.85, 0.9), 0.1)
	_box(Vector3(-2.85, 0.51, -0.5), Vector3(0.45, 0.12, 0.3), Color(0.8, 0.7, 0.8), -0.2)
	_box(Vector3(-3.1, 0.5, 0.55), Vector3(1.45, 0.06, 1.2), Color(0.5, 0.18, 0.3))
	_ell(Vector3(-3.3, 0.56, 0.7), Vector3(0.3, 0.1, 0.25), Color(0.55, 0.2, 0.34))
	_ell(Vector3(-2.8, 0.55, 0.3), Vector3(0.22, 0.08, 0.3), Color(0.45, 0.16, 0.28))
	# плюшевый мишка у изголовья (декор, не мусор)
	var fur: Color = Color(0.5, 0.33, 0.22)
	_ell(Vector3(-3.1, 0.62, -0.7), Vector3(0.11, 0.13, 0.09), fur)
	_ell(Vector3(-3.1, 0.79, -0.7), Vector3(0.085, 0.08, 0.08), fur)
	_ell(Vector3(-3.17, 0.86, -0.7), Vector3(0.03, 0.03, 0.02), fur)
	_ell(Vector3(-3.03, 0.86, -0.7), Vector3(0.03, 0.03, 0.02), fur)
	_ell(Vector3(-3.1, 0.77, -0.63), Vector3(0.035, 0.03, 0.02), Color(0.85, 0.7, 0.55))
	_ell(Vector3(-3.13, 0.81, -0.625), Vector3(0.012, 0.012, 0.008), Color(0.05, 0.04, 0.04), 5, 3)
	_ell(Vector3(-3.07, 0.81, -0.625), Vector3(0.012, 0.012, 0.008), Color(0.05, 0.04, 0.04), 5, 3)
	_ell(Vector3(-3.2, 0.6, -0.68), Vector3(0.04, 0.07, 0.04), fur)
	_ell(Vector3(-3.0, 0.6, -0.68), Vector3(0.04, 0.07, 0.04), fur)
	_rbox(Vector3(-3.1, 0.03, 0.2), Vector3(1.42, 0.02, 1.95))

	# пуф
	_ell(Vector3(2.9, 0.26, 0.9), Vector3(0.42, 0.28, 0.42), Color(0.15, 0.3, 0.55), 10, 6)
	_ell(Vector3(2.95, 0.46, 0.95), Vector3(0.2, 0.08, 0.2), Color(0.18, 0.34, 0.6), 8, 4)
	_collider(Vector3(2.9, 0.25, 0.9), Vector3(0.8, 0.5, 0.8))

	# окно с ночным городом и шторами
	var night := QuadMesh.new()
	night.size = Vector2(1.2, 0.9)
	var nm := StandardMaterial3D.new()
	nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nm.albedo_texture = _make_night()
	nm.albedo_color = Color(0.8, 0.85, 1.0)
	var nmi := MeshInstance3D.new()
	nmi.mesh = night
	nmi.material_override = nm
	nmi.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-3.99, 1.65, -1.6))
	add_child(nmi)
	var frame: Color = Color(0.1, 0.1, 0.14)
	_box(Vector3(-3.96, 2.13, -1.6), Vector3(0.06, 0.06, 1.32), frame)
	_box(Vector3(-3.96, 1.17, -1.6), Vector3(0.12, 0.05, 1.4), frame)
	_box(Vector3(-3.96, 1.65, -2.24), Vector3(0.06, 1.02, 0.05), frame)
	_box(Vector3(-3.96, 1.65, -0.96), Vector3(0.06, 1.02, 0.05), frame)
	_box(Vector3(-3.96, 1.65, -1.6), Vector3(0.05, 0.9, 0.03), frame)
	_box(Vector3(-3.9, 1.7, -2.35), Vector3(0.08, 1.3, 0.28), Color(0.28, 0.14, 0.34))
	_box(Vector3(-3.9, 1.7, -0.85), Vector3(0.08, 1.3, 0.28), Color(0.28, 0.14, 0.34))
	_add_dust("Окно", Vector3(-3.965, 1.65, -1.6), Vector3(1, 0, 0), Vector2(1.2, 0.9), 25, 14)


# ---------- правая стена: шкаф, стеллаж, комод ----------

func _right_wall() -> void:
	# шкаф
	_box(Vector3(3.7, 1.0, -3.0), Vector3(0.6, 2.0, 1.0), Color(0.14, 0.11, 0.16), 0.0, true)
	_box(Vector3(3.398, 1.0, -3.0), Vector3(0.006, 1.9, 0.012), Color(0.05, 0.04, 0.06))
	_box(Vector3(3.395, 1.0, -3.04), Vector3(0.02, 0.22, 0.02), Color(0.6, 0.6, 0.65))
	_box(Vector3(3.395, 1.0, -2.96), Vector3(0.02, 0.22, 0.02), Color(0.6, 0.6, 0.65))
	_box(Vector3(3.396, 1.55, -3.3), Vector3(0.006, 0.25, 0.2), Color(0.9, 0.7, 0.2))
	_box(Vector3(3.396, 1.25, -2.7), Vector3(0.006, 0.2, 0.2), Color(0.3, 0.8, 0.8))

	# стеллаж
	var shelf: Color = Color(0.22, 0.17, 0.14)
	var cx: float = 3.78
	for z in [-2.2, -1.0]:
		_box(Vector3(cx, 0.9, float(z)), Vector3(0.34, 1.75, 0.03), shelf)
	_box(Vector3(3.955, 0.9, -1.6), Vector3(0.01, 1.75, 1.2), shelf.darkened(0.3))
	for y in [0.05, 0.45, 0.85, 1.25, 1.65]:
		_box(Vector3(cx, float(y), -1.6), Vector3(0.34, 0.03, 1.2), shelf)
	_collider(Vector3(cx, 0.9, -1.6), Vector3(0.34, 1.75, 1.2))
	_rbox(Vector3(3.96, 0.9, -0.97), Vector3(0.015, 1.7, 0.015))
	var book_pal: Array = [Color(0.7, 0.2, 0.25), Color(0.2, 0.4, 0.7), Color(0.85, 0.65, 0.2), Color(0.25, 0.55, 0.4), Color(0.5, 0.3, 0.65)]
	for level in [0.45, 0.85, 1.25]:
		var ly: float = float(level) + 0.015
		for k in 6:
			var bh: float = rng.randf_range(0.16, 0.26)
			var bc: Color = book_pal[rng.randi() % book_pal.size()]
			_box(Vector3(cx, ly + bh * 0.5, -1.1 - 0.04 * float(k)), Vector3(0.22, bh, 0.034), bc, rng.randf_range(-0.05, 0.05))
		_ell(Vector3(cx, ly + 0.07, -2.0), Vector3(0.05, 0.07, 0.05), book_pal[rng.randi() % book_pal.size()])
		_box(Vector3(cx, ly + 0.015, -2.0), Vector3(0.1, 0.03, 0.1), Color(0.1, 0.1, 0.14))
		_add_dust("Полка", Vector3(cx, ly, -1.6), Vector3.UP, Vector2(0.32, 1.18), 15, 8)
	_box(Vector3(cx, 0.22, -1.6), Vector3(0.3, 0.3, 0.8), Color(0.62, 0.48, 0.3))
	_box(Vector3(cx - 0.15, 0.22, -1.6), Vector3(0.005, 0.1, 0.4), Color(0.9, 0.9, 0.85))

	# комод
	_box(Vector3(3.75, 0.425, 0.6), Vector3(0.5, 0.85, 1.1), Color(0.2, 0.15, 0.12), 0.0, true)
	for dy in [0.2, 0.42, 0.64]:
		_box(Vector3(3.498, float(dy), 0.6), Vector3(0.006, 0.02, 1.04), Color(0.06, 0.05, 0.05))
		_box(Vector3(3.49, float(dy) + 0.09, 0.6), Vector3(0.02, 0.025, 0.16), Color(0.6, 0.6, 0.65))
	_add_dust("Комод", Vector3(3.75, 0.85, 0.6), Vector3.UP, Vector2(0.5, 1.1), 20, 10)
	# растение на комоде
	_cyl(Vector3(3.75, 0.89, 0.15), 0.05, 0.04, 0.08, Color(0.55, 0.28, 0.16))
	for i in 5:
		var a: float = TAU * float(i) / 5.0
		_ell(Vector3(3.75 + cos(a) * 0.05, 1.0 + 0.03 * float(i % 2), 0.15 + sin(a) * 0.05), Vector3(0.05, 0.09, 0.03), Color(0.2, 0.55, 0.28))


# ---------- декор ----------

func _poster(pos: Vector3, yaw: float, w: float, h: float, c1: Color, c2: Color, c3: Color) -> void:
	var g: Transform3D = Transform3D(Basis(Vector3.UP, yaw), pos)
	furniture.box(g * MeshBatch.T(Vector3.ZERO), Vector3(w, h, 0.012), c1)
	furniture.box(g * MeshBatch.T(Vector3(0, h * 0.1, 0.008)), Vector3(w * 0.8, h * 0.5, 0.01), c2)
	furniture.box(g * MeshBatch.T(Vector3(0, -h * 0.3, 0.008)), Vector3(w * 0.6, h * 0.08, 0.01), c3)


func _decor() -> void:
	_poster(Vector3(1.6, 1.75, -3.485), 0.0, 0.6, 0.85, Color(0.9, 0.9, 0.95), Color(0.9, 0.2, 0.5), Color(0.1, 0.1, 0.2))
	_poster(Vector3(2.45, 1.55, -3.485), 0.0, 0.5, 0.7, Color(0.1, 0.1, 0.2), Color(0.2, 0.7, 0.9), Color(0.9, 0.8, 0.2))
	_poster(Vector3(-3.985, 1.8, 0.2), PI * 0.5, 0.8, 0.55, Color(0.95, 0.9, 0.8), Color(0.3, 0.3, 0.8), Color(0.8, 0.2, 0.3))
	_poster(Vector3(-3.985, 1.7, 1.0), PI * 0.5, 0.5, 0.7, Color(0.1, 0.1, 0.15), Color(0.9, 0.5, 0.1), Color(0.9, 0.9, 0.9))
	_poster(Vector3(3.985, 1.8, 0.6), -PI * 0.5, 0.7, 0.9, Color(0.9, 0.9, 0.95), Color(0.2, 0.8, 0.5), Color(0.2, 0.2, 0.3))
	# неоновая вывеска
	var sign_label := Label3D.new()
	sign_label.text = "LIVE"
	sign_label.font_size = 180
	sign_label.pixel_size = 0.0045
	sign_label.modulate = Color(1.0, 0.25, 0.55)
	sign_label.outline_modulate = Color(0.5, 0.05, 0.25)
	sign_label.outline_size = 16
	sign_label.shaded = false
	sign_label.position = Vector3(-1.2, 2.25, -3.47)
	add_child(sign_label)
	_rbox(Vector3(-1.2, 2.02, -3.475), Vector3(1.2, 0.02, 0.02))
	_rbox(Vector3(-1.2, 2.5, -3.475), Vector3(1.2, 0.02, 0.02))


func _dropoff() -> void:
	var gr: Color = Color(0.1, 0.42, 0.26)
	_box(Vector3(3.5, 0.55, 2.7), Vector3(0.9, 0.8, 0.6), gr)
	_box(Vector3(3.5, 0.975, 2.7), Vector3(0.94, 0.05, 0.64), gr.darkened(0.3))
	_cyl(Vector3(3.2, 0.1, 2.45), 0.08, 0.08, 0.06, Color(0.05, 0.05, 0.06), Vector3(0, 0, PI * 0.5))
	_cyl(Vector3(3.8, 0.1, 2.45), 0.08, 0.08, 0.06, Color(0.05, 0.05, 0.06), Vector3(0, 0, PI * 0.5))
	var lb: Basis = Basis(Vector3.RIGHT, 1.9)
	var hinge: Vector3 = Vector3(3.5, 0.975, 3.0)
	furniture.box(Transform3D(lb, hinge + lb * Vector3(0, 0.02, -0.31)), Vector3(0.92, 0.04, 0.62), gr.darkened(0.15))
	_ell(Vector3(3.5, 1.0, 2.7), Vector3(0.3, 0.12, 0.2), Color(0.05, 0.05, 0.07))
	_ell(Vector3(3.35, 1.05, 2.78), Vector3(0.14, 0.1, 0.12), Color(0.08, 0.08, 0.1))
	_gbox(Vector3(3.5, 0.82, 2.395), Vector3(0.7, 0.04, 0.006), Color(0.3, 1.0, 0.5))
	var label := Label3D.new()
	label.text = "СДАТЬ МУСОР"
	label.font_size = 96
	label.pixel_size = 0.004
	label.modulate = Color(0.4, 1.0, 0.6)
	label.outline_size = 12
	label.outline_modulate = Color(0.0, 0.2, 0.1)
	label.shaded = false
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(3.5, 1.65, 2.7)
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "Dropoff"
	body.position = Vector3(3.5, 0.55, 2.7)
	body.collision_layer = 1 | 8
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.95, 1.0, 0.65)
	cs.shape = sh
	body.add_child(cs)
	add_child(body)
	body.set_meta("kind", "dropoff")


# ---------- свет и частицы ----------

func _lights() -> void:
	_omni(Vector3(-1.2, 1.35, -2.5), Color(0.35, 0.5, 1.0), 1.1, 4.4)
	rgb_lights.append(_omni(Vector3(-3.0, 1.5, 0.4), Color(1.0, 0.2, 0.6), 1.2, 4.2))
	rgb_lights.append(_omni(Vector3(3.2, 1.6, -1.0), Color(0.1, 0.9, 0.9), 0.9, 4.0))
	_omni(Vector3(0.0, 2.7, 1.0), Color(0.6, 0.55, 0.85), 0.55, 7.0)
	_omni(Vector3(-3.3, 1.6, -1.6), Color(0.3, 0.6, 1.0), 0.7, 3.2)


func _motes() -> void:
	var p := CPUParticles3D.new()
	p.amount = 80
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(3.8, 1.3, 3.3)
	p.position = Vector3(0, 1.4, 0)
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.05
	var quad := QuadMesh.new()
	quad.size = Vector2(0.014, 0.014)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.82, 1.0, 0.4)
	quad.material = m
	p.mesh = quad
	add_child(p)


# ---------- сборка мешей ----------

func _commit() -> void:
	var mf: MeshInstance3D = furniture.make_instance(MeshBatch.lit_material())
	mf.name = "Furniture"
	add_child(mf)
	var mg: MeshInstance3D = glow.make_instance(MeshBatch.glow_material())
	mg.name = "Glow"
	add_child(mg)
	var mr: MeshInstance3D = rgb.make_instance(rgb_material)
	mr.name = "RGB"
	add_child(mr)


# ---------- мусор ----------

func _spawn_trash() -> void:
	var holder := Node3D.new()
	holder.name = "Trash"
	add_child(holder)
	var list: Array = [
		# пол
		["pizza", 1.4, 0.0, 1.2, 20], ["pizza", 1.62, 0.045, 1.28, -35], ["pizza", -1.4, 0.0, 0.3, 80], ["pizza", 0.2, 0.0, -1.0, -30],
		["burger", 0.3, 0.0, 1.9, 0], ["burger", -2.0, 0.0, 1.8, 45], ["burger", 2.3, 0.0, -1.4, 100],
		["fries", 1.0, 0.0, 0.2, 30], ["fries", -0.7, 0.0, 2.3, 200], ["fries", 2.8, 0.0, 0.2, 70],
		["can", 0.6, 0.0, -0.4, 0], ["can", -2.2, 0.0, -0.8, 60], ["can", 1.9, 0.0, 2.2, 120], ["can", 3.2, 0.0, -0.2, 10], ["can", -1.0, 0.0, -1.6, 140],
		["energy", 1.0, 0.0, -2.0, 0], ["energy", -0.3, 0.0, -1.9, 30],
		["bottle", -0.3, 0.0, 0.9, 15], ["bottle", 2.1, 0.0, 0.4, 100], ["bottle", -2.6, 0.0, 2.0, 0], ["bottle", 0.4, 0.0, 2.6, 50],
		["cup", -1.8, 0.0, 0.7, 0], ["cup", 1.2, 0.0, -0.7, 0], ["cup", 2.6, 0.0, 2.0, 0],
		["napkin", 0.1, 0.0, 0.4, 0], ["napkin", 0.9, 0.0, 1.0, 60], ["napkin", -1.2, 0.0, 1.6, 10], ["napkin", 1.8, 0.0, -0.5, 0], ["napkin", -2.2, 0.0, 0.6, 30],
		["crumbs", 0.5, 0.0, 0.9, 0], ["crumbs", -1.6, 0.0, -0.2, 0], ["crumbs", 1.4, 0.0, 1.9, 0],
		["sock", -2.2, 0.0, 1.5, 30], ["sock", 0.7, 0.0, -1.3, 80],
		["shirt", -0.8, 0.0, 2.9, 20], ["shirt", 1.7, 0.0, -1.9, 100],
		["chips", 1.9, 0.0, 0.8, 0], ["chips", -1.3, 0.0, -0.8, 45], ["chips", 2.6, 0.0, -2.0, 10],
		["noodles", -0.2, 0.0, 1.4, 0], ["noodles", 3.1, 0.0, 1.8, 0],
		["plate", 0.7, 0.0, -1.6, 0], ["plate", -3.0, 0.0, 2.0, 0],
		# кровать
		["shirt", -3.0, 0.52, 0.7, 10], ["chips", -3.3, 0.52, 0.2, 0], ["can", -2.7, 0.5, -0.2, 0], ["pizza", -3.15, 0.53, 0.95, 15],
		# стол
		["can", -2.25, 0.787, -3.0, 0], ["energy", -1.65, 0.787, -2.95, 0], ["cup", 0.1, 0.787, -2.95, 0], ["noodles", 0.25, 0.787, -3.0, 0],
		["napkin", -0.85, 0.787, -2.8, 0], ["fries", -2.05, 0.787, -3.1, 0], ["bottle", -0.85, 0.787, -3.0, 0], ["burger", -2.05, 0.787, -2.8, 0],
		# комод и холодильник
		["can", 3.7, 0.85, 0.2, 0], ["cup", 3.75, 0.85, 1.0, 0], ["napkin", 3.65, 0.85, 0.6, 30],
		["pizza", -3.55, 0.9, -3.1, 10], ["energy", -3.7, 0.9, -3.3, 0],
		# секрет
		["moldy", -3.6, 0.0, -2.2, 0],
	]
	for entry in list:
		var t: String = String(entry[0])
		# Каждый заход мусор раскладывается по-разному: часть предметов пропадает,
		# остальные слегка сдвигаются и поворачиваются. Секрет бывает не всегда.
		if t == "moldy":
			if trash_rng.randf() > 0.4:
				continue
		elif trash_rng.randf() < 0.2:
			continue
		var pos: Vector3 = Vector3(float(entry[1]), float(entry[2]), float(entry[3]))
		if pos.y < 0.01:
			pos.x += trash_rng.randf_range(-0.15, 0.15)
			pos.z += trash_rng.randf_range(-0.15, 0.15)
		var yaw: float = float(entry[4]) + trash_rng.randf_range(-40.0, 40.0)
		var item = TrashFactory.create(t, pos, yaw, trash_rng)
		holder.add_child(item)
		trash_total += 1
