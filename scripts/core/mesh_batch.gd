extends RefCounted
## Склеивает много простых фигур (кубы, цилиндры, эллипсоиды) в ОДИН меш
## с цветами в вершинах. Это даёт один draw call на всю мебель/предмет —
## важно для слабых телефонов.

static var _lit_mat: StandardMaterial3D = null
static var _glow_mat: StandardMaterial3D = null

var st: SurfaceTool = SurfaceTool.new()
var tri_count: int = 0


func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


static func lit_material() -> StandardMaterial3D:
	if _lit_mat == null:
		_lit_mat = StandardMaterial3D.new()
		_lit_mat.vertex_color_use_as_albedo = true
		_lit_mat.vertex_color_is_srgb = true
		_lit_mat.roughness = 0.85
		_lit_mat.metallic_specular = 0.3
	return _lit_mat


static func glow_material() -> StandardMaterial3D:
	if _glow_mat == null:
		_glow_mat = StandardMaterial3D.new()
		_glow_mat.vertex_color_use_as_albedo = true
		_glow_mat.vertex_color_is_srgb = true
		_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _glow_mat


## Удобный конструктор трансформа: позиция + углы Эйлера (радианы: x, y, z).
static func T(pos: Vector3, euler: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(euler), pos)


func _tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color) -> void:
	# Godot считает лицевой стороной обход по часовой стрелке. Подсказка-нормаль
	# говорит, куда должна смотреть грань, и порядок вершин исправляется сам.
	var n_sum: Vector3 = na + nb + nc
	var g: Vector3 = (b - a).cross(c - a)
	if g.dot(n_sum) > 0.0:
		var tv: Vector3 = b
		b = c
		c = tv
		var tn: Vector3 = nb
		nb = nc
		nc = tn
	st.set_color(col)
	st.set_normal(na)
	st.add_vertex(a)
	st.set_color(col)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_color(col)
	st.set_normal(nc)
	st.add_vertex(c)
	tri_count += 1


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	_tri(a, b, c, n, n, n, col)
	_tri(a, c, d, n, n, n, col)


func box(xf: Transform3D, size: Vector3, col: Color) -> void:
	var h: Vector3 = size * 0.5
	var v000: Vector3 = xf * Vector3(-h.x, -h.y, -h.z)
	var v001: Vector3 = xf * Vector3(-h.x, -h.y, h.z)
	var v010: Vector3 = xf * Vector3(-h.x, h.y, -h.z)
	var v011: Vector3 = xf * Vector3(-h.x, h.y, h.z)
	var v100: Vector3 = xf * Vector3(h.x, -h.y, -h.z)
	var v101: Vector3 = xf * Vector3(h.x, -h.y, h.z)
	var v110: Vector3 = xf * Vector3(h.x, h.y, -h.z)
	var v111: Vector3 = xf * Vector3(h.x, h.y, h.z)
	var bs: Basis = xf.basis
	quad(v100, v110, v111, v101, (bs * Vector3.RIGHT).normalized(), col)
	quad(v000, v001, v011, v010, (bs * Vector3.LEFT).normalized(), col)
	quad(v010, v011, v111, v110, (bs * Vector3.UP).normalized(), col)
	quad(v000, v100, v101, v001, (bs * Vector3.DOWN).normalized(), col)
	quad(v001, v101, v111, v011, (bs * Vector3.BACK).normalized(), col)
	quad(v000, v010, v110, v100, (bs * Vector3.FORWARD).normalized(), col)


## Куб со скошенными рёбрами (фаской): ловит свет на гранях и не выглядит «майнкрафтом».
func rbox(xf: Transform3D, size: Vector3, col: Color, b: float) -> void:
	var h: Vector3 = size * 0.5
	var hi: Vector3 = Vector3(h.x - b, h.y - b, h.z - b)
	var bs: Basis = xf.basis
	var dark: Color = col.darkened(0.3)
	for s in [-1.0, 1.0]:
		var sg: float = float(s)
		var cx: Color = col
		var cy: Color = col if sg > 0.0 else dark
		quad(xf * Vector3(sg * h.x, -hi.y, -hi.z), xf * Vector3(sg * h.x, hi.y, -hi.z), xf * Vector3(sg * h.x, hi.y, hi.z), xf * Vector3(sg * h.x, -hi.y, hi.z), (bs * Vector3(sg, 0, 0)).normalized(), cx)
		quad(xf * Vector3(-hi.x, sg * h.y, -hi.z), xf * Vector3(hi.x, sg * h.y, -hi.z), xf * Vector3(hi.x, sg * h.y, hi.z), xf * Vector3(-hi.x, sg * h.y, hi.z), (bs * Vector3(0, sg, 0)).normalized(), cy)
		quad(xf * Vector3(-hi.x, -hi.y, sg * h.z), xf * Vector3(hi.x, -hi.y, sg * h.z), xf * Vector3(hi.x, hi.y, sg * h.z), xf * Vector3(-hi.x, hi.y, sg * h.z), (bs * Vector3(0, 0, sg)).normalized(), cx)
	for sa in [-1.0, 1.0]:
		for sb in [-1.0, 1.0]:
			var a: float = float(sa)
			var c: float = float(sb)
			var ce: Color = col if c > 0.0 else dark
			# рёбра вдоль Z, Y и X
			quad(xf * Vector3(a * h.x, c * hi.y, -hi.z), xf * Vector3(a * h.x, c * hi.y, hi.z), xf * Vector3(a * hi.x, c * h.y, hi.z), xf * Vector3(a * hi.x, c * h.y, -hi.z), (bs * Vector3(a, c, 0)).normalized(), ce)
			quad(xf * Vector3(a * h.x, -hi.y, c * hi.z), xf * Vector3(a * h.x, hi.y, c * hi.z), xf * Vector3(a * hi.x, hi.y, c * h.z), xf * Vector3(a * hi.x, -hi.y, c * h.z), (bs * Vector3(a, 0, c)).normalized(), col)
			quad(xf * Vector3(-hi.x, a * h.y, c * hi.z), xf * Vector3(hi.x, a * h.y, c * hi.z), xf * Vector3(hi.x, a * hi.y, c * h.z), xf * Vector3(-hi.x, a * hi.y, c * h.z), (bs * Vector3(0, a, c)).normalized(), col if a > 0.0 else dark)
			for sc in [-1.0, 1.0]:
				var d: float = float(sc)
				_tri(xf * Vector3(a * h.x, c * hi.y, d * hi.z), xf * Vector3(a * hi.x, c * h.y, d * hi.z), xf * Vector3(a * hi.x, c * hi.y, d * h.z), (bs * Vector3(a, c, d)).normalized(), (bs * Vector3(a, c, d)).normalized(), (bs * Vector3(a, c, d)).normalized(), col if c > 0.0 else dark)


## Цилиндр/конус вдоль локальной оси Y.
func cyl(xf: Transform3D, r_bottom: float, r_top: float, height: float, col: Color, seg: int = 10, caps: bool = true) -> void:
	var hy: float = height * 0.5
	var slope: float = (r_bottom - r_top) / height
	var bs: Basis = xf.basis
	var down: Vector3 = (bs * Vector3.DOWN).normalized()
	var up: Vector3 = (bs * Vector3.UP).normalized()
	var cb: Vector3 = xf * Vector3(0.0, -hy, 0.0)
	var ct: Vector3 = xf * Vector3(0.0, hy, 0.0)
	for i in seg:
		var a0: float = TAU * float(i) / float(seg)
		var a1: float = TAU * float(i + 1) / float(seg)
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)
		var b0: Vector3 = xf * Vector3(c0 * r_bottom, -hy, s0 * r_bottom)
		var b1: Vector3 = xf * Vector3(c1 * r_bottom, -hy, s1 * r_bottom)
		var t0: Vector3 = xf * Vector3(c0 * r_top, hy, s0 * r_top)
		var t1: Vector3 = xf * Vector3(c1 * r_top, hy, s1 * r_top)
		var n0: Vector3 = (bs * Vector3(c0, slope, s0)).normalized()
		var n1: Vector3 = (bs * Vector3(c1, slope, s1)).normalized()
		_tri(b0, t0, t1, n0, n0, n1, col)
		_tri(b0, t1, b1, n0, n1, n1, col)
		if caps:
			if r_bottom > 0.0:
				_tri(cb, b0, b1, down, down, down, col)
			if r_top > 0.0:
				_tri(ct, t0, t1, up, up, up, col)


func _sph(phi: float, theta: float) -> Vector3:
	return Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))


func ellipsoid(xf: Transform3D, radii: Vector3, col: Color, seg: int = 8, rings: int = 5) -> void:
	var bs: Basis = xf.basis
	var inv: Vector3 = Vector3(1.0 / radii.x, 1.0 / radii.y, 1.0 / radii.z)
	for r in rings:
		var p0: float = PI * float(r) / float(rings)
		var p1: float = PI * float(r + 1) / float(rings)
		for s in seg:
			var a0: float = TAU * float(s) / float(seg)
			var a1: float = TAU * float(s + 1) / float(seg)
			var d00: Vector3 = _sph(p0, a0)
			var d01: Vector3 = _sph(p0, a1)
			var d10: Vector3 = _sph(p1, a0)
			var d11: Vector3 = _sph(p1, a1)
			var q00: Vector3 = xf * (d00 * radii)
			var q01: Vector3 = xf * (d01 * radii)
			var q10: Vector3 = xf * (d10 * radii)
			var q11: Vector3 = xf * (d11 * radii)
			var m00: Vector3 = (bs * (d00 * inv)).normalized()
			var m01: Vector3 = (bs * (d01 * inv)).normalized()
			var m10: Vector3 = (bs * (d10 * inv)).normalized()
			var m11: Vector3 = (bs * (d11 * inv)).normalized()
			_tri(q00, q10, q11, m00, m10, m11, col)
			_tri(q00, q11, q01, m00, m11, m01, col)


func make_instance(mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if tri_count > 0:
		var mesh: ArrayMesh = st.commit()
		mi.mesh = mesh
		mi.material_override = mat
	return mi
