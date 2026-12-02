extends RefCounted

# Detalles de la playa: palmeras, barco naufragado, cangrejos, gaviotas, espuma y objetos varios.

const Tex = preload("res://textures.gd")
const Nature = preload("res://nature.gd")


static func _m(c: Color, rough: float = 0.9, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _wood(c: Color, tile: float = 1.3) -> StandardMaterial3D:
	return Tex.mat("wood", c, tile)


static func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, mat: Material, rot: Vector3 = Vector3.ZERO, seg: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _sph(parent: Node3D, pos: Vector3, r: float, sc: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = sc
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


# ---------- Palmeras ----------

static func palm(root: Node3D, pos: Vector3, lean: float, h: float, rng: RandomNumberGenerator) -> void:
	var yaw: float = rng.randf() * 360.0
	var yr: float = deg_to_rad(yaw)
	var n: int = 9
	var seg: float = h / float(n)
	var p: Vector3 = pos
	# Base ensanchada y raices
	Nature.add("cone", pos + Vector3(0, 0.35, 0), Vector3(0.75, 0.7, 0.75), Vector3.ZERO, Color(0.5, 0.4, 0.3))
	for r in 5:
		var ra: float = float(r) * 72.0 + rng.randf_range(-15.0, 15.0)
		Nature.add("blob", pos + Vector3(cos(deg_to_rad(ra)) * 0.4, 0.1, sin(deg_to_rad(ra)) * 0.4), Vector3(0.3, 0.14, 0.18), Vector3(0, -ra, 0), Color(0.48, 0.38, 0.28))
	for i in n:
		var t: float = float(i) / float(n)
		var a: float = deg_to_rad(lean * (0.2 + t * 1.0))
		var up := Vector3(sin(a) * cos(yr), cos(a), -sin(a) * sin(yr))
		var w: float = 0.36 - 0.14 * t
		var rot := Vector3(0, yaw, -rad_to_deg(a))
		var col := Color(1.0, 0.88, 0.7) if i % 2 == 0 else Color(0.88, 0.76, 0.6)
		Nature.add("cyl", p + up * seg * 0.5, Vector3(w, seg * 1.04, w), rot, col)
		# Anillo marcado en la union
		Nature.add("cyl", p, Vector3(w * 1.18, 0.09, w * 1.18), rot, Color(0.6, 0.46, 0.32))
		p += up * seg
	# Corona de hojas
	Nature.add("blob", p + Vector3(0, 0.1, 0), Vector3(0.38, 0.3, 0.38), Vector3.ZERO, Color(0.42, 0.34, 0.2))
	var count: int = 15
	for i2 in count:
		var fy: float = float(i2) * 360.0 / float(count) + rng.randf_range(-10.0, 10.0)
		var fr: float = deg_to_rad(fy)
		var d := Vector3(cos(fr), 0, -sin(fr))
		var q: Vector3 = p + Vector3(0, 0.15, 0)
		var base: float = rng.randf_range(-22.0, -6.0)
		var col2: Color = Nature.green(rng, 0.14)
		var roll: float = rng.randf_range(-8.0, 8.0)
		for k in 6:
			var tilt: float = base + float(k) * 13.0 + float(k * k) * 0.9
			var tr: float = deg_to_rad(tilt)
			var L: float = 0.8
			var dv: Vector3 = d * cos(tr) + Vector3(0, -sin(tr), 0)
			var wd: float = maxf(0.5, 3.0 - 0.5 * float(k))
			Nature.add("leaf", q + dv * L * 0.5, Vector3(L * 1.1, 1.0, wd), Vector3(roll, fy, -tilt), col2.darkened(0.04 * float(k)))
			q += dv * L
	# Hojas secas colgando
	for i3 in 3:
		var dy: float = rng.randf() * 360.0
		var dr: float = deg_to_rad(dy)
		var dd := Vector3(cos(dr), 0, -sin(dr))
		var qq: Vector3 = p + Vector3(0, -0.1, 0)
		for k2 in 3:
			var tl: float = 55.0 + float(k2) * 12.0
			var tlr: float = deg_to_rad(tl)
			var dv2: Vector3 = dd * cos(tlr) + Vector3(0, -sin(tlr), 0)
			Nature.add("leaf", qq + dv2 * 0.35, Vector3(0.75, 1.0, 2.2 - 0.4 * float(k2)), Vector3(0, dy, -tl), Color(0.55, 0.43, 0.22))
			qq += dv2 * 0.7
	# Cocos
	for c in 5:
		var ca: float = rng.randf() * TAU
		Nature.add("blob", p + Vector3(cos(ca) * 0.28, -0.38, sin(ca) * 0.28), Vector3(0.2, 0.22, 0.2), Vector3.ZERO, Color(0.3, 0.2, 0.1))
	# Cocos y hojas caidas al pie
	for c2 in 2:
		var cx: float = rng.randf_range(-1.6, 1.6)
		var cz: float = rng.randf_range(-1.6, 1.6)
		Nature.add("blob", pos + Vector3(cx, 0.12, cz), Vector3(0.19, 0.17, 0.2), Vector3(0, rng.randf() * 360.0, 0), Color(0.35, 0.24, 0.12))
	var gy: float = rng.randf() * 360.0
	for k3 in 3:
		Nature.add("leaf", pos + Vector3(cos(deg_to_rad(gy)) * (1.6 + 0.8 * float(k3)), 0.05, -sin(deg_to_rad(gy)) * (1.6 + 0.8 * float(k3))), Vector3(0.9, 1.0, 2.4), Vector3(0, gy + float(k3) * 6.0, 0), Color(0.5, 0.45, 0.22))
	Nature.collider(root, pos, 0.42, 2.5)


# ---------- Barco naufragado ----------

static func _hw(z: float) -> float:
	if z < 0.0:
		return 2.9 * sqrt(maxf(0.0, 1.0 - pow(z / 9.4, 2.0)))
	return 2.9 * (1.0 - 0.012 * z)


static func wreck(root: Node3D, pos: Vector3, yaw_deg: float, roll_deg: float, rng: RandomNumberGenerator) -> void:
	var ship_b: Basis = Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), deg_to_rad(roll_deg)))
	var xf0 := Transform3D(ship_b, pos)
	var fr: Array = [0.32, 0.58, 0.78, 0.92, 1.0, 1.03]
	var wcol: Array = [Color(1.0, 0.82, 0.6), Color(0.92, 0.74, 0.54), Color(1.0, 0.88, 0.66), Color(0.82, 0.66, 0.48), Color(0.95, 0.78, 0.58)]
	# Casco: filas de tablones
	var zs: Array = []
	var zv: float = -8.6
	while zv <= 7.6:
		zs.append(zv)
		zv += 1.35
	for si in [-1.0, 1.0]:
		var side: float = si
		for j in 6:
			var yj: float = 0.1 + 0.62 * float(j)
			for z0 in zs:
				var z: float = float(z0)
				# Zonas rotas: costado de babor desde la altura media y trozos sueltos
				var broken: bool = false
				if side < 0.0 and j >= 3 and z > -2.5 and z < 6.0:
					broken = true
				if j >= 4 and rng.randf() < 0.22:
					broken = true
				if j == 5 and z < -4.0:
					broken = true
				var w1: float = _hw(z) * float(fr[j])
				var w2: float = _hw(z) * float(fr[mini(j + 1, 5)])
				var dz: float = 0.3
				var dw: float = (_hw(z + dz) - _hw(z - dz)) * float(fr[j])
				var yaw: float = atan2(dw, dz * 2.0)
				var roll: float = atan2(w2 - w1, 0.62) if j < 5 else 0.05
				if broken:
					# solo costilla
					var rib := Transform3D(Basis.from_euler(Vector3(0, 0, -side * roll)), Vector3(side * w1, yj, z))
					Nature.add_xf("plank", xf0 * rib * Transform3D(Basis.from_scale(Vector3(0.17, 0.7, 0.2)), Vector3.ZERO), wcol[(j + int(z * 3.0)) % 5])
					continue
				var bs: Basis = Basis.from_euler(Vector3(0, side * -yaw, -side * roll))
				var tf := Transform3D(bs, Vector3(side * w1, yj, z))
				var len_z: float = 1.4
				Nature.add_xf("plank", xf0 * tf * Transform3D(Basis.from_scale(Vector3(0.12, 0.6, len_z)), Vector3.ZERO), wcol[(j * 2 + int(z * 2.0 + 20.0)) % 5])
	# Costillas interiores y quilla
	var kz: float = -8.4
	while kz < 7.4:
		for si2 in [-1.0, 1.0]:
			var s2: float = si2
			for j2 in 5:
				var ww: float = _hw(kz) * float(fr[j2]) - 0.14
				var tfr := Transform3D(Basis.from_euler(Vector3(0, 0, -s2 * 0.15)), Vector3(s2 * ww, 0.1 + 0.62 * float(j2), kz))
				if s2 < 0.0 and j2 >= 3 and kz > -2.5 and kz < 6.0:
					pass
				Nature.add_xf("plank", xf0 * tfr * Transform3D(Basis.from_scale(Vector3(0.14, 0.64, 0.16)), Vector3.ZERO), Color(0.7, 0.52, 0.36))
		var beam := Transform3D(Basis.IDENTITY, Vector3(0, 1.55, kz))
		if kz < -0.5 and rng.randf() < 0.8:
			Nature.add_xf("plank", xf0 * beam * Transform3D(Basis.from_scale(Vector3(_hw(kz) * 1.8, 0.14, 0.2)), Vector3.ZERO), Color(0.42, 0.3, 0.18))
		kz += 1.7
	var keel := Transform3D(Basis.IDENTITY, Vector3(0, 0.0, -0.4))
	Nature.add_xf("plank", xf0 * keel * Transform3D(Basis.from_scale(Vector3(0.32, 0.3, 17.0)), Vector3.ZERO), Color(0.33, 0.23, 0.14))
	# Suelo interior (tablas transversales)
	var fz: float = -7.5
	while fz < 7.0:
		var fw: float = _hw(fz) * 0.6
		if rng.randf() < 0.85:
			Nature.add_xf("plank", xf0 * Transform3D(Basis.from_euler(Vector3(0, 0, rng.randf_range(-0.03, 0.03))), Vector3(0, 0.38, fz)) * Transform3D(Basis.from_scale(Vector3(fw * 2.0, 0.08, 0.4)), Vector3.ZERO), wcol[int(absf(fz) * 3.0) % 5].darkened(0.1))
		fz += 0.5
	# Cubierta de proa (parcial)
	var dz2: float = -8.0
	while dz2 < -1.5:
		var dwid: float = _hw(dz2) * 1.7
		if rng.randf() < 0.75:
			Nature.add_xf("plank", xf0 * Transform3D(Basis.from_euler(Vector3(0, 0, rng.randf_range(-0.06, 0.06))), Vector3(0, 2.0, dz2)) * Transform3D(Basis.from_scale(Vector3(dwid, 0.1, 0.42)), Vector3.ZERO), wcol[int(absf(dz2) * 5.0) % 5])
		dz2 += 0.46
	# Espejo de popa con tablas verticales de distinta altura
	var vx: float = -2.3
	while vx <= 2.3:
		var ph: float = rng.randf_range(1.5, 3.1)
		Nature.add_xf("plank", xf0 * Transform3D(Basis.from_euler(Vector3(0.08, 0, 0)), Vector3(vx, ph * 0.5 + 0.2, 7.9)) * Transform3D(Basis.from_scale(Vector3(0.44, ph, 0.14)), Vector3.ZERO), wcol[int(vx * 4.0 + 20.0) % 5])
		vx += 0.46
	Nature.add_xf("plank", xf0 * Transform3D(Basis.IDENTITY, Vector3(0, 1.9, 7.75)) * Transform3D(Basis.from_scale(Vector3(5.0, 0.2, 0.3)), Vector3.ZERO), Color(0.3, 0.2, 0.12))
	# Timon roto
	Nature.add_xf("plank", xf0 * Transform3D(Basis.from_euler(Vector3(0.2, 0, 0.1)), Vector3(0.6, 0.9, 8.6)) * Transform3D(Basis.from_scale(Vector3(0.3, 1.8, 0.16)), Vector3.ZERO), Color(0.36, 0.25, 0.15))
	# Palo mayor partido e inclinado
	var mast_base := Vector3(0.2, 0.6, -1.2)
	var mb := Basis.from_euler(Vector3(0.15, 0, -0.32))
	var mast_tf := xf0 * Transform3D(mb, mast_base + Vector3(0, 0, 0))
	var mast_len: float = 9.0
	Nature.add_xf("cyl", mast_tf * Transform3D(Basis.from_scale(Vector3(0.5, mast_len, 0.5)), Vector3(0, mast_len * 0.5, 0)), Color(0.55, 0.4, 0.28))
	for jag in 4:
		var jx: float = rng.randf_range(-0.12, 0.12)
		Nature.add_xf("plank", mast_tf * Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))), Vector3(jx, mast_len + 0.1, rng.randf_range(-0.12, 0.12))) * Transform3D(Basis.from_scale(Vector3(0.1, 0.5, 0.1)), Vector3.ZERO), Color(0.72, 0.58, 0.4))
	# Verga y vela rasgada colgando
	var yard_tf := mast_tf * Transform3D(Basis.from_euler(Vector3(0, 0, 0.08)), Vector3(0, 7.0, 0))
	Nature.add_xf("cyl", yard_tf * Transform3D(Basis.from_euler(Vector3(0, 0, PI * 0.5)) * Basis.from_scale(Vector3(0.22, 6.0, 0.22)), Vector3.ZERO), Color(0.5, 0.36, 0.24))
	for si3 in 3:
		var sx: float = -2.0 + float(si3) * 2.0
		var sh: float = rng.randf_range(2.2, 4.0)
		Nature.add_xf("slab", yard_tf * Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.1, 0.1))), Vector3(sx, -sh * 0.5 - 0.1, 0.1)) * Transform3D(Basis.from_scale(Vector3(1.7, sh, 0.04)), Vector3.ZERO), Color(0.92, 0.88, 0.78))
	# Cuerdas
	for rp in 4:
		var rx: float = rng.randf_range(-2.0, 2.0)
		Nature.add_xf("cyl", yard_tf * Transform3D(Basis.from_euler(Vector3(0, 0, rng.randf_range(-0.5, 0.5))), Vector3(rx, -1.2, 0.2)) * Transform3D(Basis.from_scale(Vector3(0.06, 4.0, 0.06)), Vector3.ZERO), Color(0.55, 0.45, 0.3))
	# Colision invisible del casco
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = Vector3(0, yaw_deg, roll_deg)
	var cs := CollisionShape3D.new()
	var bsx := BoxShape3D.new()
	bsx.size = Vector3(5.6, 3.0, 16.0)
	cs.shape = bsx
	cs.position = Vector3(0, 1.4, -0.4)
	sb.add_child(cs)
	root.add_child(sb)
	# Objetos alrededor (coordenadas del mundo, relativas al barco)
	var around := Node3D.new()
	around.position = pos
	around.rotation_degrees = Vector3(0, yaw_deg, 0)
	root.add_child(around)
	var iron: StandardMaterial3D = _m(Color(0.22, 0.22, 0.25), 0.5, 0.5)
	# Barriles
	var barrels: Array = [[Vector3(3.9, 0.0, 3.5), 0.0], [Vector3(4.7, 0.0, 4.4), 0.0], [Vector3(-4.6, 0.0, 1.0), 90.0], [Vector3(4.4, 0.0, -2.0), 0.0], [Vector3(-3.9, 0.0, -6.0), 90.0]]
	for bi in barrels.size():
		var bp: Vector3 = barrels[bi][0]
		var tip: float = float(barrels[bi][1])
		var bn := Node3D.new()
		bn.position = bp + Vector3(0, 0.45 if tip == 0.0 else 0.4, 0)
		bn.rotation_degrees = Vector3(tip, rng.randf() * 360.0, 0)
		around.add_child(bn)
		_cyl(bn, Vector3.ZERO, 0.4, 0.4, 0.9, _wood(Color(0.78, 0.6, 0.42)), Vector3.ZERO, 14)
		_sph(bn, Vector3.ZERO, 0.46, Vector3(1.0, 0.95, 1.0), _wood(Color(0.78, 0.6, 0.42)))
		for by in [-0.28, 0.28]:
			_cyl(bn, Vector3(0, by, 0), 0.435, 0.435, 0.06, iron, Vector3.ZERO, 14)
		_cyl(bn, Vector3(0, 0.45, 0), 0.38, 0.38, 0.03, _wood(Color(0.5, 0.36, 0.24)), Vector3.ZERO, 14)
	# Cajas
	var crates: Array = [Vector3(-4.4, 0.0, 5.2), Vector3(3.6, 0.0, 6.3), Vector3(-5.2, 0.0, -3.0)]
	for ci in crates.size():
		var cp: Vector3 = crates[ci]
		var cn := Node3D.new()
		cn.position = cp + Vector3(0, 0.4, 0)
		cn.rotation_degrees = Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(0.0, 90.0), rng.randf_range(-6.0, 6.0))
		around.add_child(cn)
		var cm := _wood(Color(0.85, 0.66, 0.46))
		_box(cn, Vector3.ZERO, Vector3(0.8, 0.8, 0.8), cm)
		for ex in [-0.4, 0.4]:
			for ez in [-0.4, 0.4]:
				_box(cn, Vector3(ex, 0, ez), Vector3(0.1, 0.84, 0.1), _wood(Color(0.55, 0.4, 0.26)))
		_box(cn, Vector3(0, 0.41, 0), Vector3(0.84, 0.06, 0.14), _wood(Color(0.55, 0.4, 0.26)))
		_box(cn, Vector3(0, 0, 0.41), Vector3(0.84, 0.14, 0.04), _wood(Color(0.55, 0.4, 0.26)))
	# Ancla de hierro semienterrada con cadena
	var an := Node3D.new()
	an.position = Vector3(-6.5, 0.0, -9.5)
	an.rotation_degrees = Vector3(0, 35, 0)
	around.add_child(an)
	_box(an, Vector3(0, 0.6, 0), Vector3(0.2, 2.6, 0.2), iron, Vector3(0, 0, 18))
	_box(an, Vector3(-0.2, 1.7, 0), Vector3(1.5, 0.18, 0.18), iron, Vector3(0, 0, 18))
	_cyl(an, Vector3(-0.28, 1.95, 0), 0.22, 0.22, 0.08, iron, Vector3(90, 0, 0), 12)
	_box(an, Vector3(0.36, -0.55, 0), Vector3(1.4, 0.2, 0.2), iron, Vector3(0, 0, -12))
	_box(an, Vector3(1.0, -0.2, 0), Vector3(0.18, 0.7, 0.18), iron, Vector3(0, 0, 30))
	_box(an, Vector3(-0.5, -0.2, 0), Vector3(0.18, 0.7, 0.18), iron, Vector3(0, 0, -35))
	for lk in 12:
		var lt: float = float(lk)
		_box(an, Vector3(-0.3 - lt * 0.3, 0.08, sin(lt * 0.7) * 0.35), Vector3(0.22, 0.07, 0.1), iron, Vector3(0, lk * 12.0, lk * 90.0))
	# Remos apoyados en el casco
	for oi in 2:
		var ox: float = 3.3 + float(oi) * 0.5
		_box(around, Vector3(ox, 1.6, -3.0 + float(oi) * 1.4), Vector3(0.1, 3.4, 0.1), _wood(Color(0.7, 0.52, 0.35)), Vector3(0, 0, -22 - float(oi) * 4.0))
		_box(around, Vector3(ox + 0.55, 0.45, -3.0 + float(oi) * 1.4), Vector3(0.5, 0.9, 0.06), _wood(Color(0.75, 0.57, 0.4)), Vector3(0, 0, -22 - float(oi) * 4.0))
	# Rollo de cuerda
	var rope := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.28
	tm.outer_radius = 0.55
	tm.rings = 16
	tm.ring_segments = 8
	rope.mesh = tm
	rope.material_override = _m(Color(0.72, 0.6, 0.38), 0.95)
	rope.position = Vector3(2.9, 0.12, 5.6)
	rope.scale = Vector3(1.0, 0.8, 1.0)
	around.add_child(rope)
	# Sacos
	for sk in 3:
		_sph(around, Vector3(-3.6 + float(sk) * 0.5, 0.25, 4.0 + float(sk % 2) * 0.4), 0.3, Vector3(1.1, 0.8, 0.9), _m(Color(0.72, 0.62, 0.45), 1.0), Vector3(0, rng.randf() * 90.0, 0))
	# Tablones sueltos y astillas por la arena
	for k in 16:
		var tx: float = rng.randf_range(-8.0, 8.0)
		var tz: float = rng.randf_range(-12.0, 11.0)
		if absf(tx) < 2.2 and tz > -9.0 and tz < 8.0:
			continue
		Nature.add("plank", pos + Vector3(tx, 0.06, tz), Vector3(rng.randf_range(0.9, 3.0), 0.1, rng.randf_range(0.2, 0.4)), Vector3(0, rng.randf() * 180.0, rng.randf_range(-8.0, 8.0)), wcol[k % 5])


# ---------- Fauna ----------

static func crab(root: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var c := Node3D.new()
	c.position = pos
	root.add_child(c)
	var shell: StandardMaterial3D = _m(Color(0.86, 0.36, 0.2), 0.6)
	var dark: StandardMaterial3D = _m(Color(0.6, 0.22, 0.14), 0.7)
	_sph(c, Vector3(0, 0.1, 0), 0.15, Vector3(1.35, 0.55, 1.0), shell)
	for sx in [-1.0, 1.0]:
		var s: float = sx
		_cyl(c, Vector3(s * 0.07, 0.2, -0.1), 0.01, 0.01, 0.1, dark)
		_sph(c, Vector3(s * 0.07, 0.26, -0.1), 0.025, Vector3.ONE, _m(Color(0.05, 0.05, 0.05), 0.4))
		# pinza
		_cyl(c, Vector3(s * 0.2, 0.12, -0.12), 0.015, 0.015, 0.14, dark, Vector3(60, 0, s * 40.0))
		_sph(c, Vector3(s * 0.26, 0.14, -0.2), 0.055, Vector3(1.0, 0.6, 1.2), shell)
		for k in 3:
			_cyl(c, Vector3(s * 0.2, 0.07, 0.06 - 0.05 * float(k)), 0.008, 0.008, 0.16, dark, Vector3(0, 0, s * 65.0))
	c.rotation.y = rng.randf() * TAU
	var dx: float = rng.randf_range(1.2, 2.4)
	var tw := c.create_tween().set_loops()
	tw.tween_interval(rng.randf_range(0.5, 2.5))
	tw.tween_property(c, "position:x", pos.x + dx, 1.6 + dx * 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(rng.randf_range(0.8, 2.0))
	tw.tween_property(c, "position:x", pos.x, 1.6 + dx * 0.3).set_trans(Tween.TRANS_SINE)


static func gull(root: Node3D, center: Vector3, radius: float, speed: float, rng: RandomNumberGenerator) -> void:
	var pivot := Node3D.new()
	pivot.position = center
	pivot.rotation.y = rng.randf() * TAU
	root.add_child(pivot)
	var g := Node3D.new()
	g.position = Vector3(radius, rng.randf_range(-1.0, 1.0), 0)
	g.rotation_degrees = Vector3(0, 0, 0)
	pivot.add_child(g)
	var white: StandardMaterial3D = _m(Color(0.97, 0.97, 0.98), 0.8)
	_sph(g, Vector3.ZERO, 0.22, Vector3(0.6, 0.5, 1.5), white)
	_sph(g, Vector3(0, 0.05, 0.3), 0.1, Vector3.ONE, white)
	_box(g, Vector3(0, 0.03, 0.4), Vector3(0.04, 0.04, 0.14), _m(Color(0.95, 0.7, 0.2)))
	var wl := Node3D.new()
	var wr := Node3D.new()
	g.add_child(wl)
	g.add_child(wr)
	_box(wl, Vector3(-0.5, 0, 0), Vector3(1.0, 0.03, 0.34), _m(Color(0.88, 0.9, 0.92), 0.8))
	_box(wr, Vector3(0.5, 0, 0), Vector3(1.0, 0.03, 0.34), _m(Color(0.88, 0.9, 0.92), 0.8))
	_box(wl, Vector3(-0.95, 0, 0), Vector3(0.2, 0.035, 0.3), _m(Color(0.25, 0.27, 0.3), 0.8))
	_box(wr, Vector3(0.95, 0, 0), Vector3(0.2, 0.035, 0.3), _m(Color(0.25, 0.27, 0.3), 0.8))
	var fl := wl.create_tween().set_loops()
	fl.tween_property(wl, "rotation_degrees:z", -24.0, 0.35).set_trans(Tween.TRANS_SINE)
	fl.tween_property(wl, "rotation_degrees:z", 18.0, 0.35).set_trans(Tween.TRANS_SINE)
	var fr: Tween = wr.create_tween().set_loops()
	fr.tween_property(wr, "rotation_degrees:z", 24.0, 0.35).set_trans(Tween.TRANS_SINE)
	fr.tween_property(wr, "rotation_degrees:z", -18.0, 0.35).set_trans(Tween.TRANS_SINE)
	var orbit := pivot.create_tween().set_loops()
	orbit.tween_property(pivot, "rotation:y", pivot.rotation.y - TAU, speed)


# ---------- Espuma y arena mojada ----------

static func foam_material() -> StandardMaterial3D:
	var w: int = 256
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var nz := FastNoiseLite.new()
	nz.seed = 11
	nz.frequency = 0.045
	var nz2 := FastNoiseLite.new()
	nz2.seed = 29
	nz2.frequency = 0.16
	for x in w:
		var edge: float = 0.8 + 0.08 * nz.get_noise_2d(float(x), 3.0)
		for y in h:
			var v: float = float(y) / float(h - 1)
			var a: float = smoothstep(0.1, edge, v) * (1.0 - smoothstep(edge, edge + 0.07, v))
			var lace: float = nz2.get_noise_2d(float(x), float(y) * 1.4)
			a *= clampf(0.65 + 1.3 * lace, 0.0, 1.0)
			if absf(v - edge) < 0.025:
				a = maxf(a, 0.85)
			img.set_pixel(x, y, Color(0.97, 0.99, 1.0, clampf(a, 0.0, 0.92)))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.uv1_scale = Vector3(9.0, 1.0, 1.0)
	m.texture_repeat = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func foam_strip(root: Node3D, z: float, width: float, amp: float, period: float, phase: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(124.0, 0.03, width)
	mi.mesh = bm
	mi.material_override = foam_material()
	mi.position = Vector3(0, 0.04 + phase * 0.01, z)
	root.add_child(mi)
	var tw := mi.create_tween().set_loops()
	tw.tween_property(mi, "position:z", z + amp, period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(mi, "position:z", z - amp, period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func wet_sand(root: Node3D) -> void:
	# Franja de arena mojada, mas oscura y brillante, que se desvanece hacia la seca
	for k in 4:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(124.0, 0.02, 1.8)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.55, 0.42, 0.26, 0.16)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.4
		m.metallic_specular = 0.3
		mi.material_override = m
		mi.position = Vector3(0, 0.02 + 0.002 * float(k), -3.2 + float(k) * 1.5)
		root.add_child(mi)


# ---------- Arena y objetos pequenos ----------

static func sand_details(rng: RandomNumberGenerator) -> void:
	# Dunas suaves hacia el interior
	for i in 26:
		var dx: float = rng.randf_range(-50.0, 50.0)
		var dz: float = rng.randf_range(12.0, 38.0)
		if absf(dx) < 6.0 and dz < 10.0:
			continue
		var sx: float = rng.randf_range(4.0, 9.0)
		Nature.add("blob", Vector3(dx, -0.15, dz), Vector3(sx, rng.randf_range(0.4, 0.8), sx * rng.randf_range(0.5, 0.9)), Vector3(0, rng.randf() * 180.0, 0), Color(0.96, 0.87, 0.66).lerp(Color(0.9, 0.8, 0.6), rng.randf()))
	# Guijarros agrupados
	for g in 14:
		var gx: float = rng.randf_range(-40.0, 40.0)
		var gz: float = rng.randf_range(-5.0, 30.0)
		for k in rng.randi_range(4, 9):
			var ps: float = rng.randf_range(0.07, 0.2)
			Nature.add("rock", Vector3(gx + rng.randf_range(-0.7, 0.7), 0.02, gz + rng.randf_range(-0.7, 0.7)), Vector3(ps, ps * 0.6, ps), Vector3(0, rng.randf() * 360.0, 0), Color(0.55, 0.52, 0.5).lerp(Color(0.8, 0.75, 0.68), rng.randf()))
	# Conchas en espiral, almejas y estrellas de mar
	for s in 46:
		var sx2: float = rng.randf_range(-40.0, 40.0)
		var sz2: float = rng.randf_range(-6.5, 12.0)
		var r: float = rng.randf()
		if r < 0.3:
			Nature.add("blob", Vector3(sx2, 0.05, sz2), Vector3(0.1, 0.09, 0.1), Vector3(0, rng.randf() * 360.0, 0), Color(0.95, 0.85, 0.75))
			Nature.add("cone", Vector3(sx2 + 0.05, 0.1, sz2), Vector3(0.07, 0.14, 0.07), Vector3(0, 0, 70), Color(0.9, 0.78, 0.66))
		elif r < 0.6:
			Nature.add("blob", Vector3(sx2, 0.025, sz2), Vector3(0.17, 0.05, 0.14), Vector3(0, rng.randf() * 360.0, 0), Color(1.0, 0.93, 0.88))
			Nature.add("slab", Vector3(sx2, 0.05, sz2), Vector3(0.015, 0.02, 0.2), Vector3(0, rng.randf() * 360.0, 0), Color(0.85, 0.7, 0.6))
		else:
			var ya: float = rng.randf() * 360.0
			for a in 5:
				Nature.add("blob", Vector3(sx2 + cos(deg_to_rad(ya + float(a) * 72.0)) * 0.11, 0.025, sz2 - sin(deg_to_rad(ya + float(a) * 72.0)) * 0.11), Vector3(0.14, 0.03, 0.04), Vector3(0, ya + float(a) * 72.0, 0), Color(0.95, 0.5, 0.3))
			Nature.add("blob", Vector3(sx2, 0.035, sz2), Vector3(0.08, 0.04, 0.08), Vector3.ZERO, Color(0.9, 0.42, 0.25))
	# Algas amontonadas en la orilla
	for al in 20:
		var ax: float = rng.randf_range(-40.0, 40.0)
		var az: float = rng.randf_range(-6.5, -3.5)
		for k2 in 4:
			Nature.add("blob", Vector3(ax + rng.randf_range(-0.5, 0.5), 0.03, az + rng.randf_range(-0.3, 0.3)), Vector3(rng.randf_range(0.3, 0.7), 0.05, rng.randf_range(0.12, 0.25)), Vector3(0, rng.randf() * 360.0, 0), Color(0.18, 0.3, 0.14).lerp(Color(0.35, 0.4, 0.16), rng.randf()))
	# Troncos a la deriva con ramas
	for t in 6:
		var lx: float = rng.randf_range(-38.0, 38.0)
		var lz: float = rng.randf_range(-2.0, 30.0)
		var la: float = rng.randf() * 180.0
		var ln: float = rng.randf_range(2.5, 5.0)
		Nature.add("cyl", Vector3(lx, 0.22, lz), Vector3(0.38, ln, 0.38), Vector3(0, la, 90), Color(0.7, 0.62, 0.55))
		Nature.add("cyl", Vector3(lx, 0.22, lz), Vector3(0.3, 0.2, 0.3), Vector3(0, la, 90), Color(0.5, 0.4, 0.3))
		for br in 3:
			var off: float = rng.randf_range(-ln * 0.4, ln * 0.4)
			var bx: float = cos(deg_to_rad(la)) * off
			var bz: float = -sin(deg_to_rad(la)) * off
			Nature.add("cyl", Vector3(lx + bx, 0.4, lz + bz), Vector3(0.08, 0.9, 0.08), Vector3(rng.randf_range(-30.0, 30.0), la, rng.randf_range(20.0, 55.0)), Color(0.6, 0.5, 0.42))
	# Hierba de duna (carrizo) en las zonas altas
	for g2 in 60:
		var gx2: float = rng.randf_range(-48.0, 48.0)
		var gz2: float = rng.randf_range(14.0, 38.0)
		if absf(gx2) < 5.0:
			continue
		for k3 in 5:
			var ang: float = rng.randf() * 360.0
			Nature.add("leaf", Vector3(gx2 + rng.randf_range(-0.2, 0.2), 0.35, gz2 + rng.randf_range(-0.2, 0.2)), Vector3(0.9, 1.0, 0.35), Vector3(rng.randf_range(-6.0, 6.0), ang, -62.0 - rng.randf_range(0.0, 20.0)), Color(0.55, 0.62, 0.3).lerp(Color(0.75, 0.7, 0.35), rng.randf()))
