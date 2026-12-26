extends RefCounted

# Efectos de imagen compartidos por todas las zonas (renderizador Compatibilidad, apto para movil).
#  1 ruido procedural, 2 mapas de normales, 3 rugosidad, 4 oclusion ambiental -> textures.gd + capa "superficie"
#  5 sombras suaves -> quality.gd          6 dispersion subsuperficial -> sombreado translucido (sss)
#  7 reflexion planar -> espejo real        8 causticas -> agua            9 luz de borde Fresnel
# 10 niebla volumetrica -> rayos de luz y polvo   11 resplandor emisivo -> glow   12 tonos ACES -> quality.gd
# Compatibilidad no trae AO de pantalla, SSS, SSR ni niebla volumetrica: aqui van sus equivalentes baratos.

const CFG := "user://ajustes.cfg"
static var level: int = -1   # 0 normal, 1 alta, 2 maxima

static var _sh: Dictionary = {}
static var _mirror_vp: SubViewport = null
static var _mirror_cam: Camera3D = null
static var _mirror_y: float = 0.0
static var _frame: int = 0

const NOISE := """
float h21(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p){ float a = 0.5; float s = 0.0; for (int i = 0; i < 3; i++){ s += a * vn(p); p *= 2.03; a *= 0.5; } return s; }
"""


static func get_level() -> int:
	if level < 0:
		level = 2
		var cf := ConfigFile.new()
		if cf.load(CFG) == OK:
			level = clampi(int(cf.get_value("grafico", "nivel", 2)), 0, 2)
	return level


static func set_level(n: int) -> void:
	level = clampi(n, 0, 2)
	var cf := ConfigFile.new()
	cf.set_value("grafico", "nivel", level)
	cf.save(CFG)


static func level_name() -> String:
	return ["Normal", "Alta", "Máxima"][get_level()]


static func _shader(key: String, code: String) -> Shader:
	if _sh.has(key):
		return _sh[key]
	var s := Shader.new()
	s.code = code
	_sh[key] = s
	return s


# ---------- 4 + 9 + grime: capa de superficie (AO de contacto, manchas procedurales y luz de borde) ----------
static func surface(floor_h: float = 4.6, rim: float = 0.3, grime: float = 1.0, ao: float = 1.0) -> Material:
	if get_level() < 1:
		return null
	var m := ShaderMaterial.new()
	m.shader = _shader("surface", """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
uniform float floor_h = 4.6;
uniform float rim_amt = 0.3;
uniform float grime = 1.0;
uniform float ao_amt = 1.0;
uniform vec3 rim_col : source_color = vec3(1.0, 0.84, 0.68);
varying vec3 wp;
varying vec3 wn;
""" + NOISE + """
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment(){
	vec3 n = normalize(wn);
	vec2 uv = wp.xz;
	if (abs(n.y) < 0.6) { uv = abs(n.x) > abs(n.z) ? wp.zy : wp.xy; }
	float v = fbm(uv * 0.45);
	float g = clamp((0.5 - v) * 1.3, 0.0, 1.0) * 0.2 * grime;
	float yy = mod(wp.y + 0.02, floor_h);
	float vert = 1.0 - abs(n.y);
	float ao = vert * (smoothstep(1.1, 0.0, yy) * 0.34 + smoothstep(0.8, 0.0, floor_h - yy) * 0.2) * ao_amt;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_amt;
	float dark = clamp(g + ao, 0.0, 0.65);
	float a = 1.0 - (1.0 - dark) * (1.0 - rim);
	ALBEDO = (vec3(0.02, 0.014, 0.01) * dark * (1.0 - rim) + rim_col * rim) / max(a, 0.001);
	ALPHA = a;
}
""")
	m.set_shader_parameter("floor_h", floor_h)
	m.set_shader_parameter("rim_amt", rim)
	m.set_shader_parameter("grime", grime)
	m.set_shader_parameter("ao_amt", ao)
	m.render_priority = 1
	return m


# Anade la capa de superficie a un material (si el nivel de calidad lo permite)
static func dress(m: Material, floor_h: float = 4.6, rim: float = 0.3, grime: float = 1.0, ao: float = 1.0) -> void:
	var s: Material = surface(floor_h, rim, grime, ao)
	if s != null and m is BaseMaterial3D and (m as BaseMaterial3D).next_pass == null:
		(m as BaseMaterial3D).next_pass = s


# ---------- 6: translucidez tipo piel, tela y hojas (luz que atraviesa) ----------
static func sss(color: Color, glow: Color = Color(1.0, 0.45, 0.3), strength: float = 0.6, rough: float = 0.7, wrap: float = 0.35, emission: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("sss", """
shader_type spatial;
uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 glow_col : source_color = vec3(1.0, 0.45, 0.3);
uniform float strength = 0.6;
uniform float rough = 0.7;
uniform float wrap = 0.35;
uniform float emit = 0.0;
void fragment(){
	ALBEDO = albedo;
	ROUGHNESS = rough;
	RIM = 0.25;
	RIM_TINT = 0.5;
	EMISSION = albedo * emit;
}
void light(){
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	float soft = clamp(ndl, 0.0, 1.0);
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * (w * 0.6 + soft * 0.4) / PI;
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0) * clamp(0.6 - ndl, 0.0, 1.0);
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * glow_col * back * strength * 2.0;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * glow_col * edge * w * strength * 0.5;
}
""")
	m.set_shader_parameter("albedo", Color(color.r, color.g, color.b))
	m.set_shader_parameter("glow_col", Color(glow.r, glow.g, glow.b))
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("wrap", wrap)
	m.set_shader_parameter("emit", emission)
	return m


# ---------- 10: rayos de luz y polvo en suspension (sustituyen a la niebla volumetrica) ----------
static func shaft(root: Node3D, start: Vector3, dir: Vector3, width: float, length: float, col: Color = Color(1.0, 0.78, 0.5), inten: float = 0.5) -> void:
	if get_level() < 1:
		return
	var d: Vector3 = dir.normalized()
	var y: Vector3 = -d
	var x: Vector3 = y.cross(Vector3.UP)
	if x.length() < 0.05:
		x = Vector3.RIGHT
	x = x.normalized()
	var z: Vector3 = x.cross(y).normalized()
	var m := ShaderMaterial.new()
	m.shader = _shader("shaft", """
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.78, 0.5);
uniform float inten = 0.5;
""" + NOISE + """
void fragment(){
	float edge = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	float along = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.3, UV.y);
	float n = vn(vec2(UV.x * 5.0 + TIME * 0.03, UV.y * 2.0 - TIME * 0.05));
	float near = smoothstep(0.6, 3.0, length(VERTEX));
	ALBEDO = col * inten * edge * along * (0.45 + 0.9 * n) * near;
	ALPHA = 1.0;
}
""")
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("inten", inten * (1.0 if get_level() == 2 else 0.7))
	for k in 2:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(width, length)
		q.mesh = qm
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := Basis(x, y, z) if k == 0 else Basis(z, y, -x)
		q.transform = Transform3D(b, start + d * length * 0.5)
		root.add_child(q)


static func dust(root: Node3D, center: Vector3, size: Vector3, amount: int = 36) -> void:
	if get_level() < 2:
		return
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(-size * 0.6, size * 1.2)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = size * 0.5
	pm.direction = Vector3(0.2, 0.1, 0.1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.08
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.035, 0.035)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.albedo_color = Color(1.0, 0.9, 0.7, 0.55)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.emission_enabled = true
	dm.emission = Color(1.0, 0.85, 0.6)
	dm.emission_energy_multiplier = 1.4
	qm.material = dm
	p.draw_pass_1 = qm
	p.position = center
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)


# ---------- 8: agua con reflejo Fresnel y causticas en el fondo ----------
const CAUSTIC := """
float caustic(vec2 uv, float t){
	vec2 p = mod(uv * 6.28318, 6.28318) - 250.0;
	vec2 i = p; float c = 1.0; float kk = 0.005;
	for (int n = 0; n < 4; n++){
		float tt = t * (1.0 - (3.5 / float(n + 1)));
		i = p + vec2(cos(tt - i.x) + sin(tt + i.y), sin(tt - i.y) + cos(tt + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + tt) / kk), p.y / (cos(i.y + tt) / kk)));
	}
	c /= 4.0;
	c = 1.17 - pow(c, 1.4);
	return pow(abs(c), 8.0);
}
"""


static func water(root: Node3D, center: Vector3, size: Vector2, depth: float = 0.6, deep: Color = Color(0.05, 0.3, 0.42), shallow: Color = Color(0.3, 0.7, 0.75), bottom: Color = Color(0.55, 0.5, 0.4)) -> void:
	# fondo
	var fl := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(size.x, 0.05, size.y)
	fl.mesh = fm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = bottom
	bm.roughness = 0.9
	fl.material_override = bm
	fl.position = center + Vector3(0, -depth, 0)
	root.add_child(fl)
	# causticas sobre el fondo
	var cm := ShaderMaterial.new()
	cm.shader = _shader("caustic", """
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_back;
uniform vec3 col : source_color = vec3(0.75, 0.95, 1.0);
uniform float inten = 0.8;
varying vec3 wp;
""" + CAUSTIC + """
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float c = caustic(wp.xz * 0.35, TIME * 0.6) + caustic(wp.xz * 0.35 + 0.37, TIME * 0.45 + 3.0) * 0.6;
	ALBEDO = col * c * inten;
	ALPHA = 1.0;
}
""")
	cm.set_shader_parameter("inten", 0.9 if get_level() == 2 else 0.6)
	var cp := MeshInstance3D.new()
	var cpm := PlaneMesh.new()
	cpm.size = size
	cp.mesh = cpm
	cp.material_override = cm
	cp.position = center + Vector3(0, -depth + 0.04, 0)
	cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cp)
	# superficie
	var sm := ShaderMaterial.new()
	sm.shader = _shader("water", """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.05, 0.3, 0.42);
uniform vec3 shallow : source_color = vec3(0.3, 0.7, 0.75);
uniform float alpha = 0.55;
varying vec3 wp;
float wave(vec2 p, float t){
	return sin(p.x * 3.1 + t * 1.3) * 0.5 + sin(p.y * 2.3 - t * 1.1) * 0.5 + sin((p.x + p.y) * 5.3 + t * 2.1) * 0.25;
}
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float e = 0.04;
	float h0 = wave(wp.xz, TIME);
	float hx = wave(wp.xz + vec2(e, 0.0), TIME);
	float hz = wave(wp.xz + vec2(0.0, e), TIME);
	vec3 n = normalize(vec3((h0 - hx) / e * 0.05, 1.0, (h0 - hz) / e * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(shallow, deep, 0.45);
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	EMISSION = vec3(0.75, 0.85, 1.0) * f * 0.35;
	ALPHA = clamp(alpha + f * 0.4, 0.0, 0.95);
}
""")
	sm.set_shader_parameter("deep", deep)
	sm.set_shader_parameter("shallow", shallow)
	var sp := MeshInstance3D.new()
	var spm := PlaneMesh.new()
	spm.size = size
	spm.subdivide_width = 1
	spm.subdivide_depth = 1
	sp.mesh = spm
	sp.material_override = sm
	sp.position = center
	root.add_child(sp)


# Mar abierto: olas, reflejo Fresnel del cielo, color por profundidad (aguas someras turquesa cerca de la orilla)
# shore_z = z de la orilla; el mar se extiende hacia z negativa.
static func ocean(root: Node3D, center: Vector3, size: Vector2, shore_z: float = -9.0) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = _shader("ocean", """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
uniform float shore_z = -9.0;
uniform vec3 sky_col : source_color = vec3(0.7, 0.86, 0.97);
varying vec3 wp;
""" + CAUSTIC + """
float wave(vec2 p, float t){
	return sin(p.x * 0.9 + t * 1.2) * 0.5 + sin(p.y * 0.7 - t * 0.9) * 0.5 + sin((p.x + p.y) * 1.7 + t * 1.7) * 0.3 + sin((p.x - p.y) * 3.1 + t * 2.3) * 0.12;
}
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float e = 0.05;
	vec2 q = wp.xz;
	float h0 = wave(q, TIME);
	float hx = wave(q + vec2(e, 0.0), TIME);
	float hz = wave(q + vec2(0.0, e), TIME);
	vec3 n = normalize(vec3((h0 - hx) / e * 0.045, 1.0, (h0 - hz) / e * 0.045));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float d = clamp((shore_z - wp.z) / 18.0, 0.0, 1.0);
	vec3 shallow = vec3(0.22, 0.78, 0.76);
	vec3 deep = vec3(0.04, 0.27, 0.5);
	vec3 base = mix(shallow, deep, smoothstep(0.0, 1.0, d));
	float cs = (caustic(q * 0.5, TIME * 0.5) + caustic(q * 0.5 + 0.4, TIME * 0.4 + 2.0) * 0.6) * (1.0 - smoothstep(0.0, 0.35, d));
	ALBEDO = base;
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	EMISSION = sky_col * f * 0.6 + vec3(0.7, 1.0, 1.0) * cs * 0.18;
	ALPHA = clamp(mix(0.55, 0.97, smoothstep(0.0, 0.25, d)) + f * 0.3, 0.0, 1.0);
}
""")
	sm.set_shader_parameter("shore_z", shore_z)
	var sp := MeshInstance3D.new()
	var spm := PlaneMesh.new()
	spm.size = size
	sp.mesh = spm
	sp.material_override = sm
	sp.position = center
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sp)


# ---------- 7: reflexion planar real (espejo) sobre suelos pulidos ----------
static func mirror_overlay(plane_y: float, strength: float = 0.5) -> Material:
	if get_level() < 2:
		return null
	var m := ShaderMaterial.new()
	m.shader = _shader("mirror", """
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_back;
uniform sampler2D refl : filter_linear, repeat_disable;
uniform float plane_y = 0.0;
uniform float strength = 0.5;
uniform vec2 px = vec2(0.003, 0.004);
uniform float ready = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment(){
	float on = step(abs(wp.y - plane_y), 0.12) * step(0.7, wn.y) * ready;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float k = (0.1 + 0.55 * f) * strength * on;
	vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y);
	vec3 c = texture(refl, uv).rgb * 0.4;
	c += texture(refl, uv + vec2(px.x, 0.0)).rgb * 0.15;
	c += texture(refl, uv - vec2(px.x, 0.0)).rgb * 0.15;
	c += texture(refl, uv + vec2(0.0, px.y)).rgb * 0.15;
	c += texture(refl, uv - vec2(0.0, px.y)).rgb * 0.15;
	ALBEDO = pow(c, vec3(2.2)) * k;
	ALPHA = 1.0;
}
""")
	m.set_shader_parameter("plane_y", plane_y)
	m.set_shader_parameter("strength", strength)
	m.render_priority = 2
	return m


static var _mirror_mats: Array = []


static func add_mirror(root: Node3D, plane_y: float, materials: Array, strength: float = 0.5) -> void:
	if get_level() < 2:
		return
	_mirror_y = plane_y
	_mirror_mats = []
	_mirror_vp = SubViewport.new()
	_mirror_vp.size = Vector2i(512, 288)
	_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_mirror_vp.msaa_3d = Viewport.MSAA_DISABLED
	_mirror_vp.transparent_bg = false
	root.add_child(_mirror_vp)
	_mirror_cam = Camera3D.new()
	_mirror_cam.cull_mask = 0xFFFFF & ~2
	_mirror_cam.far = 120.0
	_mirror_vp.add_child(_mirror_cam)
	for mm in materials:
		var ov: Material = mirror_overlay(plane_y, strength)
		if ov == null:
			continue
		(ov as ShaderMaterial).set_shader_parameter("refl", _mirror_vp.get_texture())
		_mirror_mats.append(ov)
		var bm: BaseMaterial3D = mm as BaseMaterial3D
		# la capa de espejo va detras de la de superficie
		if bm.next_pass == null:
			bm.next_pass = ov
		else:
			(bm.next_pass as Material).next_pass = ov


# Llamar cada fotograma con la camara del jugador
static func mirror_update(cam: Camera3D, main_vp: Viewport) -> void:
	if _mirror_vp == null or not is_instance_valid(_mirror_vp) or _mirror_cam == null or cam == null:
		return
	_frame += 1
	var py: float = _mirror_y
	var ct: Transform3D = cam.global_transform
	var pos: Vector3 = ct.origin
	if pos.y < py + 0.3 or pos.y > py + 6.0 or pos.x > 40.0 or pos.x < -40.0 or pos.z < -40.0 or pos.z > 40.0:
		_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		for m in _mirror_mats:
			(m as ShaderMaterial).set_shader_parameter("ready", 0.0)
		return
	var vs: Vector2 = main_vp.get_visible_rect().size
	var want := Vector2i(int(vs.x * 0.35), int(vs.y * 0.35))
	if _mirror_vp.size != want and want.x > 64:
		_mirror_vp.size = want
	_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if (_frame % 2 == 0) else SubViewport.UPDATE_DISABLED
	var fwd: Vector3 = -ct.basis.z
	var up: Vector3 = ct.basis.y
	var rpos := Vector3(pos.x, 2.0 * py - pos.y, pos.z)
	var rfwd := Vector3(fwd.x, -fwd.y, fwd.z)
	var rup := Vector3(up.x, -up.y, up.z)
	_mirror_cam.global_transform = Transform3D(Basis.looking_at(rfwd, rup), rpos)
	_mirror_cam.fov = cam.fov
	_mirror_cam.near = cam.near
	_mirror_cam.current = true
	for m in _mirror_mats:
		(m as ShaderMaterial).set_shader_parameter("ready", 1.0)
		(m as ShaderMaterial).set_shader_parameter("px", Vector2(2.0 / float(want.x), 2.0 / float(want.y)))


# Todo lo que queda a ras de suelo (o por debajo) no se dibuja en el espejo: taparia la sala
static func tag_floor_layers(root: Node) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var tr: Transform3D = mi.transform
		var par: Node = mi.get_parent()
		while par != null and par != root and par is Node3D:
			tr = (par as Node3D).transform * tr
			par = par.get_parent()
		var bb: AABB = tr * mi.mesh.get_aabb()
		if bb.end.y < 0.22:
			mi.layers = 2
