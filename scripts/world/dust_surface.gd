extends Node3D
## Запылённая поверхность. Пыль рисуется шейдером поверх тонкого квада,
## а стирание хранится в маленькой картинке-маске (R8), которая обновляется
## прямо во время протирания — пыль исчезает под тряпкой.

signal finished(surface)

const SHADER_CODE := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled;

uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 quad_size = vec2(1.0, 1.0);
uniform vec4 dust_color : source_color = vec4(0.46, 0.42, 0.38, 1.0);
uniform float density = 0.92;
uniform float fade = 1.0;

varying vec2 uv_local;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	uv_local = vec2(VERTEX.x / quad_size.x + 0.5, 0.5 - VERTEX.y / quad_size.y);
}

void fragment() {
	float m = texture(mask, uv_local).r;
	vec2 wp = uv_local * quad_size;
	float n = vnoise(wp * 14.0) * 0.5 + vnoise(wp * 41.0) * 0.3 + vnoise(wp * 110.0) * 0.2;
	float a = clamp(0.38 + n * 0.8, 0.0, 1.0) * density * m * fade;
	ALBEDO = dust_color.rgb * (0.7 + n * 0.5);
	ROUGHNESS = 1.0;
	ALPHA = a;
}
"""

static var _shader: Shader = null

var surface_name: String = ""
var size: Vector2 = Vector2.ONE
var mask: Image
var tex: ImageTexture
var mat: ShaderMaterial
var body: StaticBody3D
var mw: int = 16
var mh: int = 16
var remaining: float = 1.0
var total: float = 1.0
var done: bool = false
var money_reward: int = 15
var xp_reward: int = 8
var dirty: bool = false


static func _get_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader


## normal — куда «смотрит» поверхность. x_hint нужен только для горизонтальных поверхностей.
func setup(label: String, pos: Vector3, normal: Vector3, quad_size: Vector2, money: int, xp_amount: int, x_hint: Vector3 = Vector3.RIGHT) -> void:
	surface_name = label
	size = quad_size
	money_reward = money
	xp_reward = xp_amount

	var z: Vector3 = normal.normalized()
	var x: Vector3 = x_hint.normalized()
	if absf(z.y) < 0.9:
		x = Vector3.UP.cross(z).normalized()
	var y: Vector3 = z.cross(x)
	transform = Transform3D(Basis(x, y, z), pos + z * 0.004)

	mw = clampi(roundi(quad_size.x * 36.0), 12, 110)
	mh = clampi(roundi(quad_size.y * 36.0), 12, 110)
	mask = Image.create_empty(mw, mh, false, Image.FORMAT_R8)
	mask.fill(Color(1.0, 0.0, 0.0, 1.0))
	total = float(mw * mh)
	remaining = total
	tex = ImageTexture.create_from_image(mask)

	mat = ShaderMaterial.new()
	mat.shader = _get_shader()
	mat.set_shader_parameter("mask", tex)
	mat.set_shader_parameter("quad_size", quad_size)

	var quad := QuadMesh.new()
	quad.size = quad_size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	body = StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(quad_size.x, quad_size.y, 0.03)
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
	body.set_meta("kind", "dust")
	body.set_meta("surface", self)
	add_to_group("dust")


func progress() -> float:
	return clampf(1.0 - remaining / total, 0.0, 1.0)


func erase_at_world(world_point: Vector3, radius: float, strength: float) -> void:
	if done:
		return
	var lp: Vector3 = to_local(world_point)
	var cx: float = (lp.x / size.x + 0.5) * float(mw)
	var cy: float = (0.5 - lp.y / size.y) * float(mh)
	var rx: float = maxf(radius / size.x * float(mw), 0.8)
	var ry: float = maxf(radius / size.y * float(mh), 0.8)
	var x0: int = maxi(0, int(floorf(cx - rx)))
	var x1: int = mini(mw - 1, int(ceilf(cx + rx)))
	var y0: int = maxi(0, int(floorf(cy - ry)))
	var y1: int = mini(mh - 1, int(ceilf(cy + ry)))
	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var dx: float = ((float(px) + 0.5) - cx) / rx
			var dy: float = ((float(py) + 0.5) - cy) / ry
			var d2: float = dx * dx + dy * dy
			if d2 > 1.0:
				continue
			var old: float = mask.get_pixel(px, py).r
			if old <= 0.0:
				continue
			var nv: float = maxf(0.0, old - strength * (1.0 - d2 * 0.5))
			mask.set_pixel(px, py, Color(nv, 0.0, 0.0, 1.0))
			remaining -= (old - nv)
	dirty = true
	if progress() >= 0.9:
		_finish()


func _finish() -> void:
	if done:
		return
	done = true
	body.collision_layer = 0
	var tw := create_tween()
	tw.tween_method(_set_fade, 1.0, 0.0, 0.4)
	finished.emit(self)


func _set_fade(v: float) -> void:
	mat.set_shader_parameter("fade", v)


func _process(_delta: float) -> void:
	if dirty:
		tex.update(mask)
		dirty = false
