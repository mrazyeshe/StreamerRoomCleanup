extends Node3D
## Общая основа построителей помещений: склеенные меши, коллайдеры, свет, пыль.

const MeshBatch = preload("res://scripts/core/mesh_batch.gd")
const TrashFactory = preload("res://scripts/world/trash_factory.gd")
const TrashSpawner = preload("res://scripts/world/trash_spawner.gd")
const DustSurfaceScript = preload("res://scripts/world/dust_surface.gd")

var furniture
var glow
var rgb
var colliders: StaticBody3D
var rgb_material: StandardMaterial3D
var rgb_lights: Array = []
var lights: Array = []
var motes: Node = null
var env: Environment = null
var dust_surfaces: Array = []
var trash_total: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var trash_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var hue: float = 0.0


func begin(seed_value: int, trash_seed: int) -> void:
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


func _process(delta: float) -> void:
	if rgb_material == null:
		return
	hue = fposmod(hue + delta * 0.05, 1.0)
	rgb_material.albedo_color = Color.from_hsv(hue, 0.85, 1.0)
	for i in rgb_lights.size():
		var l: OmniLight3D = rgb_lights[i]
		l.light_color = Color.from_hsv(fposmod(hue + 0.35 * float(i + 1), 1.0), 0.75, 1.0)


func commit_meshes() -> void:
	var mf: MeshInstance3D = furniture.make_instance(MeshBatch.lit_material())
	mf.name = "Furniture"
	add_child(mf)
	var mg: MeshInstance3D = glow.make_instance(MeshBatch.glow_material())
	mg.name = "Glow"
	add_child(mg)
	var mr: MeshInstance3D = rgb.make_instance(rgb_material)
	mr.name = "RGB"
	add_child(mr)


func apply_quality(q: int) -> void:
	var limit: int = 2 if q == 0 else (4 if q == 1 else 99)
	for i in lights.size():
		var l: Light3D = lights[i]
		l.visible = i < limit
	if motes != null:
		motes.visible = q >= 1
	if env != null:
		env.fog_enabled = q >= 1
		env.glow_enabled = q >= 2
		env.glow_intensity = 0.8
		env.glow_strength = 1.0
		env.glow_bloom = 0.04
		env.glow_hdr_threshold = 0.8


# ---------- вспомогательные функции ----------

func _jitter(col: Color, pos: Vector3) -> Color:
	var h: float = fposmod(sin(pos.x * 12.9898 + pos.y * 78.233 + pos.z * 37.719) * 43758.5453, 1.0)
	var f: float = 0.95 + h * 0.1
	return Color(col.r * f, col.g * f, col.b * f, 1.0)


func _add_box(xf: Transform3D, size: Vector3, col: Color) -> void:
	var mn: float = minf(size.x, minf(size.y, size.z))
	var mx: float = maxf(size.x, maxf(size.y, size.z))
	if mn >= 0.045 and mx <= 2.6:
		furniture.rbox(xf, size, col, minf(0.014, mn * 0.22))
	else:
		furniture.box(xf, size, col)


func _box(pos: Vector3, size: Vector3, col: Color, yaw: float = 0.0, solid: bool = false) -> void:
	_add_box(MeshBatch.T(pos, Vector3(0.0, yaw, 0.0)), size, _jitter(col, pos))
	if solid:
		_collider(pos, size, yaw)


## Плоская коробка без фасок (пол, стены, плитка).
func _flat(pos: Vector3, size: Vector3, col: Color) -> void:
	furniture.box(MeshBatch.T(pos), size, col)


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
	_add_box(g * MeshBatch.T(lpos, leuler), size, col)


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
	lights.append(l)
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


func _label(text: String, pos: Vector3, yaw: float, size: int, col: Color, outline: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = col
	l.outline_modulate = outline
	l.outline_size = 12
	l.shaded = false
	l.position = pos
	l.rotation.y = yaw
	add_child(l)
	return l


func _spawn_zone(holder: Node3D, zone: Dictionary, density: float) -> void:
	trash_total += TrashSpawner.spawn(holder, zone, density, trash_rng)
