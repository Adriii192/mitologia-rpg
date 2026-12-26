extends RefCounted

const Fx = preload("res://fx.gd")

# Detalles de calidad para la casa de Aris: molduras, marcos de puerta, ventanas con cortinas,
# lamparas, alfombras con borde, cuadros, plantas y todo el exterior (fachada, jardin, calle).
# Lo repetitivo va en lotes (Nature.add) para no cargar el movil con dibujados.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")

const H1 := 4.6
const TOP := 8.6

static var _cache: Dictionary = {}

const TRIM_COL := Color(0.96, 0.95, 0.91)


static func _m(c: Color, emission: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var key: String = "%s|%s|%s" % [c.to_html(), str(emission), str(alpha)]
	if _cache.has(key):
		return _cache[key]
	var m := Zones.mat(c, emission)
	if alpha < 1.0:
		m.albedo_color = Color(c.r, c.g, c.b, alpha)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache[key] = m
	return m


static func box(root: Node3D, pos: Vector3, size: Vector3, c: Color, rot: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _m(c, emission)
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


static func cyl(root: Node3D, pos: Vector3, rt: float, rb: float, h: float, c: Color, emission: float = 0.0, seg: int = 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = _m(c, emission)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


static func sph(root: Node3D, pos: Vector3, r: float, c: Color, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = _m(c)
	mi.position = pos
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


# Lote: caja decorativa en un solo dibujado
static func nb(pos: Vector3, size: Vector3, c: Color, rot: Vector3 = Vector3.ZERO) -> void:
	Nature.add("cube", pos, size, rot, c)


# ---------- Molduras ----------

# Rodapie y moldura de techo para un tramo de muro (tambien da remate sobre las puertas)
static func trim(along_z: bool, fixed: float, a: float, b: float, y0: float, y1: float, base: bool = true, crown: bool = true) -> void:
	var ln: float = b - a
	var mid: float = (a + b) * 0.5
	var t: float = 0.42
	var h: float = y1 - y0
	if along_z:
		if base:
			nb(Vector3(fixed, y0 + 0.13, mid), Vector3(t, 0.26, ln), TRIM_COL)
			nb(Vector3(fixed, y0 + 0.29, mid), Vector3(t - 0.06, 0.04, ln), Color(0.88, 0.86, 0.8))
		if crown and h > 0.2:
			nb(Vector3(fixed, y1 - 0.1, mid), Vector3(t + 0.06, 0.2, ln), TRIM_COL)
			nb(Vector3(fixed, y1 - 0.24, mid), Vector3(t - 0.08, 0.08, ln), Color(0.9, 0.88, 0.82))
	else:
		if base:
			nb(Vector3(mid, y0 + 0.13, fixed), Vector3(ln, 0.26, t), TRIM_COL)
			nb(Vector3(mid, y0 + 0.29, fixed), Vector3(ln, 0.04, t - 0.06), Color(0.88, 0.86, 0.8))
		if crown and h > 0.2:
			nb(Vector3(mid, y1 - 0.1, fixed), Vector3(ln, 0.2, t + 0.06), TRIM_COL)
			nb(Vector3(mid, y1 - 0.24, fixed), Vector3(ln, 0.08, t - 0.08), Color(0.9, 0.88, 0.82))


# Marco de puerta: dos jambas y dintel
static func casing(along_z: bool, fixed: float, c: float, w: float, gh: float, y0: float) -> void:
	var t: float = 0.46
	var jw: float = 0.14
	for s in [-1.0, 1.0]:
		var off: float = c + s * (w * 0.5 + jw * 0.5 - 0.02)
		if along_z:
			nb(Vector3(fixed, y0 + gh * 0.5, off), Vector3(t, gh, jw), Color(0.93, 0.92, 0.88))
		else:
			nb(Vector3(off, y0 + gh * 0.5, fixed), Vector3(jw, gh, t), Color(0.93, 0.92, 0.88))
	if along_z:
		nb(Vector3(fixed, y0 + gh + 0.06, c), Vector3(t + 0.04, 0.14, w + jw * 2.0), Color(0.95, 0.94, 0.9))
	else:
		nb(Vector3(c, y0 + gh + 0.06, fixed), Vector3(w + jw * 2.0, 0.14, t + 0.04), Color(0.95, 0.94, 0.9))


# ---------- Ventanas ----------

static func window(root: Node3D, x: float, y: float, z: float, along_x: bool, w: float, h: float) -> void:
	var g := Node3D.new()
	g.position = Vector3(x, y, z)
	if not along_x:
		g.rotation_degrees = Vector3(0, 90, 0)
	root.add_child(g)
	# En local: la ventana mira a lo largo de z; "dentro" es -sign
	var inward: float = -1.0
	if along_x:
		inward = -1.0 if z > 0.0 else 1.0
	else:
		# girado 90 grados, +z local apunta a +x (hacia fuera si x>0)
		inward = -1.0 if x > 0.0 else 1.0
	# 10: rayo de luz del sol que entra por la ventana (niebla volumetrica barata)
	var sd: Vector3 = -Basis.from_euler(Vector3(deg_to_rad(-18.0), deg_to_rad(160.0), 0.0)).z
	var inn: Vector3 = Vector3(0, 0, inward) if along_x else Vector3(inward, 0, 0)
	if sd.dot(inn) > 0.25 and y > 0.5:
		Fx.shaft(root, Vector3(x, y, z) + inn * 0.3, sd, minf(w, h) * 0.9, 7.0, Color(1.0, 0.72, 0.45), 0.5)
		Fx.dust(root, Vector3(x, y - 0.5, z) + inn * 2.5, Vector3(3.0, 2.5, 3.0), 18)
	# Cristal (cielo)
	box(g, Vector3(0, 0, 0), Vector3(w, h, 0.36), Color(0.62, 0.76, 1.0), Vector3.ZERO, 0.8)
	# Marco exterior
	var fc := Color(0.96, 0.96, 0.93)
	for s in [-1.0, 1.0]:
		box(g, Vector3(s * (w * 0.5 + 0.08), 0, 0), Vector3(0.18, h + 0.34, 0.4), fc)
		box(g, Vector3(0, s * (h * 0.5 + 0.08), 0), Vector3(w + 0.34, 0.18, 0.4), fc)
	# Cruceta
	box(g, Vector3(0, 0, 0), Vector3(0.07, h, 0.42), fc)
	box(g, Vector3(0, 0, 0), Vector3(w, 0.07, 0.42), fc)
	# Alfeizar
	box(g, Vector3(0, -h * 0.5 - 0.2, 0.0), Vector3(w + 0.6, 0.1, 0.62), Color(0.9, 0.88, 0.82))
	# Cortinas por dentro
	var hs: float = fmod(absf(x * 3.1 + z * 1.7), 3.0)
	var cc: Color = Color(0.9, 0.84, 0.72)
	if hs > 2.0:
		cc = Color(0.62, 0.72, 0.85)
	elif hs > 1.0:
		cc = Color(0.85, 0.62, 0.62)
	var zi: float = inward * 0.34
	box(g, Vector3(0, h * 0.5 + 0.34, zi), Vector3(w + 0.9, 0.06, 0.06), Color(0.3, 0.22, 0.15))
	for s2 in [-1.0, 1.0]:
		for k in 3:
			box(g, Vector3(s2 * (w * 0.5 + 0.02 - float(k) * 0.16), 0.05, zi + inward * float(k % 2) * 0.03), Vector3(0.15, h + 0.55, 0.05), cc.lerp(Color(1, 1, 1), 0.08 * float(k)))


# Contraventanas y jardinera por fuera (solo fachada)
static func shutters(root: Node3D, x: float, y: float, z: float, w: float, h: float, side: float, with_box: bool, rng: RandomNumberGenerator) -> void:
	var out: float = side
	for s in [-1.0, 1.0]:
		nb(Vector3(x + s * (w * 0.5 + 0.55), y, z + out * 0.28), Vector3(0.6, h + 0.3, 0.1), Color(0.28, 0.42, 0.55))
		for k in 5:
			nb(Vector3(x + s * (w * 0.5 + 0.55), y - h * 0.5 + 0.2 + float(k) * (h + 0.1) / 5.0, z + out * 0.34), Vector3(0.5, 0.04, 0.06), Color(0.2, 0.32, 0.44))
	if with_box:
		nb(Vector3(x, y - h * 0.5 - 0.42, z + out * 0.45), Vector3(w + 0.4, 0.34, 0.5), Color(0.5, 0.35, 0.22))
		for k in 7:
			var fx: float = x - w * 0.5 + 0.2 + float(k) * (w - 0.1) / 6.0
			nb(Vector3(fx, y - h * 0.5 - 0.15, z + out * 0.45), Vector3(0.26, 0.2, 0.26), Color(0.2, 0.5, 0.22))
			var fc: Color = [Color(0.95, 0.4, 0.45), Color(0.98, 0.85, 0.3), Color(0.95, 0.95, 0.95), Color(0.75, 0.5, 0.9)][rng.randi() % 4]
			nb(Vector3(fx, y - h * 0.5 + 0.0, z + out * 0.45), Vector3(0.16, 0.16, 0.16), fc)


# ---------- Lamparas ----------

static func fixture(root: Node3D, pos: Vector3) -> void:
	var ceil_y: float = 4.2
	if pos.y > H1:
		ceil_y = TOP
	var base_y: float = pos.y + 0.3
	var drop: float = maxf(0.05, ceil_y - base_y - 0.3)
	cyl(root, Vector3(pos.x, ceil_y - 0.04, pos.z), 0.2, 0.2, 0.08, Color(0.85, 0.82, 0.76))
	cyl(root, Vector3(pos.x, ceil_y - 0.04 - drop * 0.5, pos.z), 0.02, 0.02, drop, Color(0.25, 0.22, 0.2), 0.0, 6)
	# pantalla: tronco de cono calido + aro brillante
	cyl(root, Vector3(pos.x, base_y, pos.z), 0.26, 0.5, 0.32, Color(0.96, 0.9, 0.78), 0.55)
	cyl(root, Vector3(pos.x, base_y - 0.17, pos.z), 0.46, 0.46, 0.04, Color(1.0, 0.92, 0.7), 2.4)


# ---------- Alfombras ----------

static func rug(root: Node3D, pos: Vector3, w: float, d: float, c: Color) -> void:
	var m: Material = Tex.mat("carpet", c, 0.6)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 0.03, d)
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)
	var lc: Color = c.lightened(0.28)
	var dc: Color = c.darkened(0.3)
	var inset: float = 0.22
	var bw: float = 0.16
	nb(pos + Vector3(0, 0.02, d * 0.5 - inset), Vector3(w - inset * 2.0, 0.015, bw), lc)
	nb(pos + Vector3(0, 0.02, -d * 0.5 + inset), Vector3(w - inset * 2.0, 0.015, bw), lc)
	nb(pos + Vector3(w * 0.5 - inset, 0.02, 0), Vector3(bw, 0.015, d - inset * 2.0), lc)
	nb(pos + Vector3(-w * 0.5 + inset, 0.02, 0), Vector3(bw, 0.015, d - inset * 2.0), lc)
	nb(pos + Vector3(0, 0.02, 0), Vector3(w * 0.45, 0.012, d * 0.4), dc, Vector3(0, 0, 0))
	nb(pos + Vector3(0, 0.03, 0), Vector3(w * 0.3, 0.012, d * 0.26), lc.lerp(c, 0.4), Vector3(0, 45.0, 0))
	for k in int(w / 0.25):
		var fx: float = -w * 0.5 + 0.12 + float(k) * 0.25
		nb(pos + Vector3(fx, 0.0, d * 0.5 + 0.1), Vector3(0.05, 0.02, 0.2), Color(0.92, 0.9, 0.82))
		nb(pos + Vector3(fx, 0.0, -d * 0.5 - 0.1), Vector3(0.05, 0.02, 0.2), Color(0.92, 0.9, 0.82))


# ---------- Cuadros ----------

# normal: hacia donde mira el cuadro (en el plano horizontal)
static func frame(root: Node3D, pos: Vector3, normal: Vector3, w: float, h: float, kind: int) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = atan2(normal.x, normal.z)
	root.add_child(g)
	box(g, Vector3(0, 0, 0), Vector3(w + 0.2, h + 0.2, 0.08), Color(0.3, 0.2, 0.12))
	box(g, Vector3(0, 0, 0.03), Vector3(w + 0.04, h + 0.04, 0.05), Color(0.93, 0.9, 0.82))
	var z: float = 0.06
	if kind == 0:
		# atardecer sobre el mar
		box(g, Vector3(0, h * 0.25, z), Vector3(w, h * 0.5, 0.02), Color(0.95, 0.6, 0.35))
		box(g, Vector3(0, -h * 0.25, z), Vector3(w, h * 0.5, 0.02), Color(0.2, 0.4, 0.65))
		sph(g, Vector3(0, h * 0.02, z + 0.01), w * 0.12, Color(1.0, 0.88, 0.45), Vector3(1, 1, 0.1))
		box(g, Vector3(0, -h * 0.18, z + 0.01), Vector3(w * 0.3, 0.05, 0.02), Color(1.0, 0.85, 0.5))
	elif kind == 1:
		# montanas
		box(g, Vector3(0, 0, z), Vector3(w, h, 0.02), Color(0.65, 0.8, 0.92))
		box(g, Vector3(-w * 0.2, -h * 0.15, z + 0.01), Vector3(w * 0.5, h * 0.5, 0.02), Color(0.35, 0.45, 0.4), Vector3(0, 0, 45))
		box(g, Vector3(w * 0.22, -h * 0.2, z + 0.01), Vector3(w * 0.36, h * 0.36, 0.02), Color(0.3, 0.38, 0.45), Vector3(0, 0, 45))
		box(g, Vector3(0, -h * 0.42, z + 0.01), Vector3(w, h * 0.16, 0.02), Color(0.35, 0.55, 0.3))
	elif kind == 2:
		# templo griego
		box(g, Vector3(0, 0, z), Vector3(w, h, 0.02), Color(0.88, 0.8, 0.62))
		box(g, Vector3(0, h * 0.22, z + 0.01), Vector3(w * 0.7, h * 0.12, 0.02), Color(0.95, 0.93, 0.88))
		box(g, Vector3(0, h * 0.3, z + 0.01), Vector3(w * 0.5, h * 0.12, 0.02), Color(0.92, 0.9, 0.85), Vector3(0, 0, 45))
		for k in 4:
			box(g, Vector3(-w * 0.27 + float(k) * w * 0.18, -h * 0.08, z + 0.01), Vector3(w * 0.07, h * 0.5, 0.02), Color(0.96, 0.95, 0.9))
		box(g, Vector3(0, -h * 0.36, z + 0.01), Vector3(w * 0.8, h * 0.08, 0.02), Color(0.9, 0.88, 0.82))
	else:
		# abstracto calido
		box(g, Vector3(0, 0, z), Vector3(w, h, 0.02), Color(0.9, 0.86, 0.78))
		box(g, Vector3(-w * 0.2, h * 0.1, z + 0.01), Vector3(w * 0.38, h * 0.5, 0.02), Color(0.78, 0.35, 0.28))
		box(g, Vector3(w * 0.18, -h * 0.12, z + 0.01), Vector3(w * 0.4, h * 0.4, 0.02), Color(0.25, 0.45, 0.6))
		sph(g, Vector3(w * 0.1, h * 0.25, z + 0.01), w * 0.1, Color(0.95, 0.75, 0.3), Vector3(1, 1, 0.1))


# ---------- Plantas ----------

static func plant(root: Node3D, pos: Vector3, s: float = 1.0) -> void:
	cyl(root, pos + Vector3(0, 0.28 * s, 0), 0.3 * s, 0.2 * s, 0.56 * s, Color(0.72, 0.4, 0.28))
	cyl(root, pos + Vector3(0, 0.58 * s, 0), 0.31 * s, 0.31 * s, 0.05 * s, Color(0.62, 0.34, 0.24))
	cyl(root, pos + Vector3(0, 0.56 * s, 0), 0.26 * s, 0.26 * s, 0.05 * s, Color(0.22, 0.15, 0.1))
	for k in 9:
		var a: float = float(k) * 40.0
		var tilt: float = 35.0 + float(k % 3) * 14.0
		var gcol: Color = Color(0.16, 0.45, 0.2).lerp(Color(0.35, 0.65, 0.3), float(k % 4) / 4.0)
		nb(pos + Vector3(cos(deg_to_rad(a)) * 0.18 * s, (0.95 + float(k % 3) * 0.12) * s, sin(deg_to_rad(a)) * 0.18 * s), Vector3(0.65 * s, 0.05, 0.22 * s), gcol, Vector3(0, -a, tilt))


static func pillow(pos: Vector3, size: Vector3, c: Color, yaw: float = 0.0) -> void:
	nb(pos, size, c, Vector3(0, yaw, 0))
	nb(pos + Vector3(0, size.y * 0.5, 0), Vector3(size.x * 0.8, 0.02, size.z * 0.8), c.lightened(0.12), Vector3(0, yaw, 0))


# ---------- Muebles: detalles ----------

static func sofa(root: Node3D, x: float, z: float, length: float, dir: float, c: Color) -> void:
	# dir = hacia donde mira (-1 = -x). Asiento ya existe; anade cojines, brazos y respaldo mullido
	var back_x: float = x - dir * 0.7
	var seat_n: int = maxi(2, int(length / 1.1))
	for k in seat_n:
		var zz: float = z - length * 0.5 + (float(k) + 0.5) * length / float(seat_n)
		nb(Vector3(x + dir * 0.04, 0.6, zz), Vector3(0.92, 0.18, length / float(seat_n) - 0.08), c.lightened(0.1))
		nb(Vector3(back_x + dir * 0.18, 1.0, zz), Vector3(0.28, 0.62, length / float(seat_n) - 0.1), c.lightened(0.05), Vector3(0, 0, dir * 8.0))
	for sz in [-1.0, 1.0]:
		nb(Vector3(x - dir * 0.1, 0.72, z + sz * (length * 0.5 - 0.08)), Vector3(1.0, 0.55, 0.22), c.darkened(0.12))
	pillow(Vector3(x + dir * 0.05, 0.8, z - length * 0.5 + 0.35), Vector3(0.5, 0.3, 0.12), Color(0.9, 0.75, 0.4), 90.0)
	pillow(Vector3(x + dir * 0.05, 0.8, z + length * 0.5 - 0.35), Vector3(0.5, 0.3, 0.12), Color(0.85, 0.45, 0.4), 90.0)


static func bed_extra(root: Node3D, x: float, z: float, w: float, d: float, y0: float, head: float, c: Color) -> void:
	# almohadas, doblez de la manta y pie de cama
	var hx: float = x + head * (w * 0.5 - 0.5)
	nb(Vector3(hx, y0 + 0.78, z - d * 0.22), Vector3(0.5, 0.18, d * 0.4), Color(0.97, 0.97, 0.95))
	nb(Vector3(hx, y0 + 0.78, z + d * 0.22), Vector3(0.5, 0.18, d * 0.4), Color(0.93, 0.95, 0.98))
	nb(Vector3(x - head * 0.2, y0 + 0.7, z), Vector3(w * 0.45, 0.08, d - 0.1), c.lightened(0.18))
	nb(Vector3(x - head * (w * 0.5 - 0.05), y0 + 0.4, z), Vector3(0.1, 0.8, d + 0.1), Color(0.5, 0.34, 0.22))
	nb(Vector3(x - head * 0.8, y0 + 0.72, z), Vector3(w * 0.28, 0.05, d * 0.5), c.darkened(0.2), Vector3(0, 0, 0))


static func table_lamp(root: Node3D, pos: Vector3) -> void:
	cyl(root, pos + Vector3(0, 0.12, 0), 0.1, 0.12, 0.24, Color(0.35, 0.3, 0.3))
	cyl(root, pos + Vector3(0, 0.32, 0), 0.08, 0.18, 0.28, Color(1.0, 0.88, 0.62), 1.2)


static func floor_lamp(root: Node3D, pos: Vector3) -> void:
	cyl(root, pos + Vector3(0, 0.03, 0), 0.22, 0.25, 0.06, Color(0.25, 0.22, 0.22))
	cyl(root, pos + Vector3(0, 0.9, 0), 0.025, 0.025, 1.8, Color(0.3, 0.27, 0.25), 0.0, 6)
	cyl(root, pos + Vector3(0, 1.85, 0), 0.2, 0.34, 0.4, Color(1.0, 0.9, 0.68), 1.0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.6)
	l.light_energy = 0.5
	l.omni_range = 6.0
	l.position = pos + Vector3(0, 1.8, 0)
	root.add_child(l)


static func kitchen_details(root: Node3D) -> void:
	var tile: Material = Tex.mat("tile", Color(0.95, 0.96, 0.98), 0.8)
	var bs := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(7.5, 1.1, 0.04)
	bs.mesh = bm
	bs.material_override = tile
	bs.position = Vector3(8.25, 1.55, -13.83)
	root.add_child(bs)
	for k in 6:
		nb(Vector3(5.2 + float(k) * 1.3, 0.6, -12.88), Vector3(0.3, 0.05, 0.05), Color(0.75, 0.75, 0.78))
		nb(Vector3(5.2 + float(k) * 1.3, 0.6, -12.86), Vector3(0.015, 0.7, 0.02), Color(0.7, 0.7, 0.72))
	for k in 6:
		nb(Vector3(5.2 + float(k) * 1.3, 2.25, -13.37), Vector3(0.3, 0.05, 0.05), Color(0.78, 0.78, 0.8))
	# fogon + campana
	for p in [Vector2(6.2, -13.2), Vector2(6.8, -13.2), Vector2(6.2, -13.6), Vector2(6.8, -13.6)]:
		cyl(root, Vector3(p.x, 1.07, p.y), 0.14, 0.14, 0.02, Color(0.08, 0.08, 0.1), 0.0, 12)
	box(root, Vector3(6.5, 3.0, -13.4), Vector3(1.5, 0.45, 0.8), Color(0.75, 0.76, 0.8))
	box(root, Vector3(6.5, 3.6, -13.6), Vector3(0.4, 0.8, 0.35), Color(0.7, 0.71, 0.75))
	# fregadero
	box(root, Vector3(10.8, 1.045, -13.35), Vector3(1.3, 0.04, 0.7), Color(0.55, 0.57, 0.62))
	cyl(root, Vector3(11.1, 1.3, -13.7), 0.03, 0.03, 0.5, Color(0.8, 0.8, 0.85), 0.0, 8)
	box(root, Vector3(11.1, 1.52, -13.55), Vector3(0.05, 0.05, 0.3), Color(0.8, 0.8, 0.85))
	# nevera: puertas y asas
	nb(Vector3(13.2, 1.5, -12.58), Vector3(1.15, 0.03, 0.04), Color(0.55, 0.56, 0.6))
	nb(Vector3(12.8, 1.2, -12.56), Vector3(0.05, 0.6, 0.06), Color(0.7, 0.7, 0.74))
	nb(Vector3(12.8, 1.9, -12.56), Vector3(0.05, 0.4, 0.06), Color(0.7, 0.7, 0.74))
	# isla: encimera clara + frutero
	nb(Vector3(9.0, 1.05, -6.0), Vector3(4.3, 0.1, 1.9), Color(0.93, 0.9, 0.84))
	cyl(root, Vector3(9.8, 1.15, -6.0), 0.35, 0.22, 0.14, Color(0.85, 0.65, 0.35))
	for k in 5:
		sph(root, Vector3(9.8 + (float(k) - 2.0) * 0.09, 1.3 + float(k % 2) * 0.05, -6.0 + float(k % 3) * 0.05), 0.09, [Color(0.85, 0.2, 0.2), Color(0.95, 0.75, 0.2), Color(0.5, 0.7, 0.25)][k % 3])
	# taburetes: cojin
	for sx in [7.9, 9.0, 10.1]:
		nb(Vector3(sx, 0.72, -4.6), Vector3(0.5, 0.08, 0.5), Color(0.7, 0.3, 0.25))
		nb(Vector3(sx, 0.35, -4.6), Vector3(0.07, 0.7, 0.07), Color(0.25, 0.2, 0.18))


static func dining_details(root: Node3D) -> void:
	for px in [7.6, 8.8, 10.0]:
		for pz in [7.8, 9.2]:
			cyl(root, Vector3(px + 0.3, 1.06, pz - 0.1), 0.05, 0.04, 0.17, Color(0.78, 0.88, 0.95))
			nb(Vector3(px, 1.0, pz + 0.22), Vector3(0.18, 0.02, 0.03), Color(0.75, 0.75, 0.78))
	# jarron central con flores
	cyl(root, Vector3(9.0, 1.12, 8.5), 0.12, 0.09, 0.3, Color(0.35, 0.55, 0.75))
	for k in 6:
		nb(Vector3(9.0 + cos(float(k)) * 0.1, 1.38 + float(k % 3) * 0.08, 8.5 + sin(float(k)) * 0.1), Vector3(0.12, 0.12, 0.12), [Color(0.95, 0.4, 0.45), Color(0.98, 0.85, 0.3), Color(0.95, 0.95, 0.95)][k % 3])
		nb(Vector3(9.0 + cos(float(k)) * 0.06, 1.25, 8.5 + sin(float(k)) * 0.06), Vector3(0.02, 0.2, 0.02), Color(0.2, 0.5, 0.25))
	# aparador: manteles y objetos
	nb(Vector3(13.5, 1.02, 8.0), Vector3(0.6, 0.04, 3.2), Color(0.95, 0.93, 0.85))
	cyl(root, Vector3(13.5, 1.2, 6.9), 0.1, 0.08, 0.3, Color(0.8, 0.55, 0.3))
	cyl(root, Vector3(13.5, 1.15, 9.2), 0.18, 0.12, 0.2, Color(0.9, 0.9, 0.85))
	for k in 4:
		nb(Vector3(6.0 + float(k % 2) * 6.0, 0.8, 8.5 + float(k / 2) * 1.9 - 0.95), Vector3(0.44, 0.08, 0.44), Color(0.7, 0.3, 0.25))


static func living_details(root: Node3D) -> void:
	sofa(root, -8.4, 5.2, 3.4, -1.0, Color(0.3, 0.38, 0.6))
	sofa(root, -8.4, 10.2, 2.0, -1.0, Color(0.3, 0.38, 0.6))
	# sillon
	nb(Vector3(-9.6, 0.6, 2.0), Vector3(0.9, 0.16, 0.9), Color(0.6, 0.35, 0.3))
	nb(Vector3(-9.2, 1.0, 1.5), Vector3(0.2, 0.55, 0.95), Color(0.58, 0.32, 0.28))
	# mesa de centro: libros, taza y planta pequena
	nb(Vector3(-10.7, 0.56, 6.6), Vector3(0.5, 0.06, 0.38), Color(0.7, 0.2, 0.2), Vector3(0, 20, 0))
	nb(Vector3(-10.7, 0.62, 6.6), Vector3(0.44, 0.06, 0.34), Color(0.2, 0.4, 0.65), Vector3(0, -10, 0))
	cyl(root, Vector3(-10.5, 0.6, 8.3), 0.07, 0.06, 0.12, Color(0.95, 0.95, 0.92))
	cyl(root, Vector3(-10.9, 0.6, 7.6), 0.15, 0.12, 0.2, Color(0.4, 0.62, 0.55))
	sph(root, Vector3(-10.9, 0.82, 7.6), 0.16, Color(0.2, 0.55, 0.28), Vector3(1, 0.8, 1))
	# tele: bisel
	box(root, Vector3(-13.78, 1.35, 7.4), Vector3(0.1, 1.28, 2.1), Color(0.08, 0.08, 0.1))
	floor_lamp(root, Vector3(-12.9, 0, 12.2))
	plant(root, Vector3(-13.0, 0, 1.0), 1.3)
	plant(root, Vector3(-5.0, 0, 13.0), 1.0)
	# reloj de pared
	var g := Node3D.new()
	g.position = Vector3(-4.2, 3.3, 7.2)
	g.rotation.y = atan2(-1.0, 0.0)
	root.add_child(g)
	cyl(g, Vector3.ZERO, 0.4, 0.4, 0.06, Color(0.35, 0.22, 0.14), 0.0, 16).rotation_degrees = Vector3(90, 0, 0)
	cyl(g, Vector3(0, 0, 0.04), 0.33, 0.33, 0.03, Color(0.96, 0.94, 0.88), 0.0, 16).rotation_degrees = Vector3(90, 0, 0)
	box(g, Vector3(0, 0.1, 0.07), Vector3(0.03, 0.22, 0.02), Color(0.1, 0.1, 0.1))
	box(g, Vector3(0.08, 0, 0.07), Vector3(0.18, 0.03, 0.02), Color(0.1, 0.1, 0.1))


static func hall_details(root: Node3D) -> void:
	# banco de entrada, perchero y felpudo
	nb(Vector3(3.2, 0.5, 13.2), Vector3(1.6, 0.1, 0.55), Color(0.5, 0.35, 0.22))
	nb(Vector3(2.5, 0.25, 13.2), Vector3(0.08, 0.5, 0.45), Color(0.4, 0.28, 0.18))
	nb(Vector3(3.9, 0.25, 13.2), Vector3(0.08, 0.5, 0.45), Color(0.4, 0.28, 0.18))
	nb(Vector3(3.2, 0.62, 13.2), Vector3(1.3, 0.14, 0.45), Color(0.4, 0.5, 0.62))
	cyl(root, Vector3(3.4, 1.9, 13.7), 0.02, 0.02, 0.01, Color(0.3, 0.2, 0.1))
	nb(Vector3(3.2, 2.0, 13.75), Vector3(1.6, 0.08, 0.08), Color(0.35, 0.24, 0.14))
	for k in 4:
		nb(Vector3(2.6 + float(k) * 0.4, 1.9, 13.7), Vector3(0.06, 0.2, 0.06), Color(0.3, 0.2, 0.12))
	nb(Vector3(0, 0.04, 12.5), Vector3(1.6, 0.03, 0.9), Color(0.3, 0.25, 0.22))
	plant(root, Vector3(-3.3, 0, 5.5), 1.0)


# ---------- Exterior ----------

static func facade(root: Node3D, rng: RandomNumberGenerator) -> void:
	var stone := Tex.mat("concrete", Color(0.55, 0.53, 0.5), 1.5)
	# zocalo
	for p in [[Vector3(0, 0.3, 14.25), Vector3(28.9, 0.7, 0.5)], [Vector3(0, 0.3, -14.25), Vector3(28.9, 0.7, 0.5)], [Vector3(14.25, 0.3, 0), Vector3(0.5, 0.7, 28.9)], [Vector3(-14.25, 0.3, 0), Vector3(0.5, 0.7, 28.9)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		mi.mesh = bm
		mi.material_override = stone
		mi.position = p[0]
		root.add_child(mi)
	# esquineros, banda entre plantas
	for cx in [-14.2, 14.2]:
		for cz in [-14.2, 14.2]:
			nb(Vector3(cx, 4.4, cz), Vector3(0.5, 8.8, 0.5), Color(0.97, 0.96, 0.92))
	nb(Vector3(0, 4.4, 14.3), Vector3(29.0, 0.4, 0.5), Color(0.97, 0.96, 0.92))
	nb(Vector3(0, 4.4, -14.3), Vector3(29.0, 0.4, 0.5), Color(0.97, 0.96, 0.92))
	nb(Vector3(14.3, 4.4, 0), Vector3(0.5, 0.4, 29.0), Color(0.97, 0.96, 0.92))
	nb(Vector3(-14.3, 4.4, 0), Vector3(0.5, 0.4, 29.0), Color(0.97, 0.96, 0.92))
	# canalon y fascia
	for sx in [-1.0, 1.0]:
		nb(Vector3(sx * 15.2, 8.7, 0), Vector3(0.22, 0.22, 31.2), Color(0.55, 0.55, 0.58))
		nb(Vector3(sx * 15.15, 9.0, 0), Vector3(0.12, 0.55, 31.2), Color(0.35, 0.22, 0.17), Vector3(0, 0, sx * 12.0))
	# bajante
	nb(Vector3(14.9, 4.4, 14.6), Vector3(0.16, 8.6, 0.16), Color(0.55, 0.55, 0.58))
	# chimenea de ladrillo
	nb(Vector3(-9.5, 14.8, -6.0), Vector3(1.7, 6.0, 1.7), Color(0.62, 0.3, 0.22))
	for k in 12:
		nb(Vector3(-9.5, 12.2 + float(k) * 0.5, -6.0), Vector3(1.74, 0.04, 1.74), Color(0.8, 0.75, 0.7))
	nb(Vector3(-9.5, 17.9, -6.0), Vector3(2.1, 0.25, 2.1), Color(0.35, 0.34, 0.36))
	# contraventanas y jardineras en fachada
	for wx in [-10.0, -6.0, 6.0, 10.0]:
		shutters(root, wx, 2.3, 14.0, 2.4, 2.0, 1.0, true, rng)
		shutters(root, wx, H1 + 2.3, 14.0, 2.4, 2.0, 1.0, false, rng)
	shutters(root, 0.0, H1 + 2.2, 14.0, 3.2, 2.6, 1.0, false, rng)
	# puerta del garaje (fondo)
	nb(Vector3(-9.0, 1.7, -14.3), Vector3(5.6, 3.4, 0.1), Color(0.94, 0.93, 0.9))
	for k in 5:
		nb(Vector3(-9.0, 0.5 + float(k) * 0.65, -14.37), Vector3(5.5, 0.05, 0.04), Color(0.78, 0.76, 0.72))
	for k in 4:
		nb(Vector3(-10.6 + float(k) * 1.07, 3.0, -14.37), Vector3(0.8, 0.35, 0.03), Color(0.55, 0.7, 0.85))
	nb(Vector3(-9.0, 3.8, -14.3), Vector3(6.0, 0.2, 0.2), Color(0.97, 0.96, 0.92))
	# porche: banco, macetas, felpudo, farolillo
	nb(Vector3(3.3, 0.55, 15.2), Vector3(2.0, 0.1, 0.6), Color(0.55, 0.38, 0.24))
	nb(Vector3(3.3, 0.95, 14.95), Vector3(2.0, 0.5, 0.06), Color(0.55, 0.38, 0.24))
	for sx in [2.4, 4.2]:
		nb(Vector3(sx, 0.27, 15.2), Vector3(0.1, 0.54, 0.5), Color(0.4, 0.28, 0.18))
	nb(Vector3(3.3, 0.66, 15.2), Vector3(1.7, 0.13, 0.5), Color(0.85, 0.5, 0.4))
	nb(Vector3(0, 0.03, 15.0), Vector3(1.8, 0.04, 1.0), Color(0.45, 0.32, 0.25))
	plant(root, Vector3(-4.0, 0, 15.4), 1.5)
	plant(root, Vector3(-1.9, 0, 15.4), 1.1)
	# peldanos
	for k in 3:
		nb(Vector3(0, -0.12 - float(k) * 0.15, 20.4 + float(k) * 0.45), Vector3(4.2 - float(k) * 0.1, 0.16, 0.5), Color(0.75, 0.72, 0.68))


static func yard(root: Node3D, rng: RandomNumberGenerator) -> void:
	# valla blanca alrededor del jardin
	var fc := Color(0.97, 0.96, 0.93)
	var xl: float = 34.0
	var zf: float = 40.0
	var zb: float = -40.0
	var x: float = -xl
	while x <= xl:
		if absf(x) > 2.4:
			nb(Vector3(x, 0.55, zf), Vector3(0.14, 1.1, 0.06), fc)
			nb(Vector3(x, 1.1, zf), Vector3(0.14, 0.16, 0.06), fc, Vector3(0, 0, 45))
		nb(Vector3(x, 0.55, zb), Vector3(0.14, 1.1, 0.06), fc)
		x += 0.55
	var z: float = zb
	while z <= zf:
		nb(Vector3(-xl, 0.55, z), Vector3(0.06, 1.1, 0.14), fc)
		nb(Vector3(xl, 0.55, z), Vector3(0.06, 1.1, 0.14), fc)
		z += 0.55
	nb(Vector3(-18.2, 0.35, zf), Vector3(31.6, 0.1, 0.1), fc)
	nb(Vector3(-18.2, 0.8, zf), Vector3(31.6, 0.1, 0.1), fc)
	nb(Vector3(18.2, 0.35, zf), Vector3(31.6, 0.1, 0.1), fc)
	nb(Vector3(18.2, 0.8, zf), Vector3(31.6, 0.1, 0.1), fc)
	nb(Vector3(0, 0.35, zb), Vector3(68.0, 0.1, 0.1), fc)
	nb(Vector3(0, 0.8, zb), Vector3(68.0, 0.1, 0.1), fc)
	for sx in [-xl, xl]:
		nb(Vector3(sx, 0.35, 0), Vector3(0.1, 0.1, 80.0), fc)
		nb(Vector3(sx, 0.8, 0), Vector3(0.1, 0.1, 80.0), fc)
	Zones.wall(root, Vector3(-18.2, 1, zf), Vector3(31.6, 2, 0.3))
	Zones.wall(root, Vector3(18.2, 1, zf), Vector3(31.6, 2, 0.3))
	Zones.wall(root, Vector3(0, 1, zb), Vector3(68, 2, 0.3))
	Zones.wall(root, Vector3(-xl, 1, 0), Vector3(0.3, 2, 80))
	Zones.wall(root, Vector3(xl, 1, 0), Vector3(0.3, 2, 80))
	# postes del portillo
	for sx2 in [-2.5, 2.5]:
		nb(Vector3(sx2, 0.75, zf), Vector3(0.28, 1.5, 0.28), Color(0.92, 0.9, 0.86))
		nb(Vector3(sx2, 1.55, zf), Vector3(0.36, 0.1, 0.36), Color(0.8, 0.78, 0.74))
	# parterres con flores junto a la fachada
	for side in [-1.0, 1.0]:
		for k in 9:
			var bx: float = side * (6.5 + float(k) * 0.75)
			nb(Vector3(bx, 0.12, 15.6), Vector3(0.7, 0.24, 0.3), Color(0.72, 0.7, 0.66))
		for k2 in 6:
			Nature.bush(Vector3(side * (7.0 + float(k2) * 1.1), 0, 16.4), rng, 0.8)
			Nature.flowers(Vector3(side * (6.8 + float(k2) * 1.2), 0, 15.1), rng)
	# farolillos a lo largo del camino
	for lz in [24.0, 30.0, 36.0]:
		for sx3 in [-2.4, 2.4]:
			nb(Vector3(sx3, 0.55, lz), Vector3(0.1, 1.1, 0.1), Color(0.2, 0.2, 0.22))
			box(root, Vector3(sx3, 1.2, lz), Vector3(0.3, 0.3, 0.3), Color(1.0, 0.85, 0.5), Vector3.ZERO, 2.2)
			nb(Vector3(sx3, 1.42, lz), Vector3(0.4, 0.08, 0.4), Color(0.2, 0.2, 0.22))
	# buzon
	nb(Vector3(4.6, 0.6, 38.4), Vector3(0.12, 1.2, 0.12), Color(0.4, 0.28, 0.18))
	nb(Vector3(4.6, 1.3, 38.4), Vector3(0.45, 0.3, 0.7), Color(0.25, 0.4, 0.7))
	nb(Vector3(4.6, 1.48, 38.4), Vector3(0.4, 0.06, 0.6), Color(0.2, 0.32, 0.58))
	# calle: bordillos, lineas y farolas
	nb(Vector3(0, 0.08, 41.2), Vector3(140.0, 0.18, 0.4), Color(0.7, 0.68, 0.65))
	nb(Vector3(0, 0.08, 52.8), Vector3(140.0, 0.18, 0.4), Color(0.7, 0.68, 0.65))
	var lx: float = -66.0
	while lx < 68.0:
		nb(Vector3(lx, 0.0, 47.0), Vector3(2.6, 0.03, 0.22), Color(0.95, 0.85, 0.4))
		lx += 5.5
	var sl: float = -60.0
	while sl < 62.0:
		nb(Vector3(sl, 2.6, 41.6), Vector3(0.14, 5.2, 0.14), Color(0.22, 0.22, 0.25))
		nb(Vector3(sl, 5.2, 42.2), Vector3(0.12, 0.12, 1.3), Color(0.22, 0.22, 0.25))
		box(root, Vector3(sl, 5.05, 42.8), Vector3(0.5, 0.18, 0.3), Color(1.0, 0.85, 0.55), Vector3.ZERO, 2.6)
		sl += 24.0
