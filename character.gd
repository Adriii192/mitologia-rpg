extends RefCounted

# Personaje humano low-poly con detalle. Mira hacia -Z. Pies en y=0, altura ~1.8.
# build(): cuerpo base; opts permite variar ropa y rasgos. equip(): equipo visible.


static func _mat(c: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = minf(metal, 0.3)
	# 9 y 6: luz de borde Fresnel y translucidez (luz que atraviesa piel y telas)
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.4
	m.backlight_enabled = true
	m.backlight = c * 0.3
	return m


static func _box(parent: Node3D, pos: Vector3, size: Vector3, c: Color, rot: Vector3 = Vector3.ZERO, rough: float = 0.85, metal: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(c, rough, metal)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _sph(parent: Node3D, pos: Vector3, r: float, c: Color, sc: Vector3 = Vector3.ONE, rough: float = 0.85, metal: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	mi.material_override = _mat(c, rough, metal)
	mi.position = pos
	mi.scale = sc
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, c: Color, rot: Vector3 = Vector3.ZERO, rough: float = 0.85, metal: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = _mat(c, rough, metal)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static var _rb_cache: Dictionary = {}


static func _samples(hh: float, r: float) -> Array:
	return [-hh, -hh + r * 0.4, -hh + r, hh - r, hh - r * 0.4, hh]


# Caja con bordes redondeados (malla propia, cacheada).
static func _rbox_mesh(size: Vector3, r_in: float) -> ArrayMesh:
	var r: float = minf(r_in, minf(size.x, minf(size.y, size.z)) * 0.48)
	var key: String = "%s|%s" % [size, r]
	if _rb_cache.has(key):
		return _rb_cache[key]
	var h: Vector3 = size * 0.5
	var inner: Vector3 = h - Vector3(r, r, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in 3:
		var u: int = (a + 1) % 3
		var v: int = (a + 2) % 3
		for sgn in [-1.0, 1.0]:
			var su: Array = _samples(h[u], r)
			var sv: Array = _samples(h[v], r)
			for i in su.size() - 1:
				for j in sv.size() - 1:
					var qs: Array = []
					var ns: Array = []
					for d in [[0, 0], [1, 0], [1, 1], [0, 1]]:
						var p := Vector3.ZERO
						p[a] = float(sgn) * h[a]
						p[u] = float(su[i + int(d[0])])
						p[v] = float(sv[j + int(d[1])])
						var cl := Vector3(clampf(p.x, -inner.x, inner.x), clampf(p.y, -inner.y, inner.y), clampf(p.z, -inner.z, inner.z))
						var dd: Vector3 = p - cl
						var n: Vector3 = dd.normalized()
						qs.append(cl + n * r)
						ns.append(n)
					var fn: Vector3 = ((qs[1] as Vector3) - (qs[0] as Vector3)).cross((qs[2] as Vector3) - (qs[0] as Vector3))
					var order: Array = [0, 1, 2, 0, 2, 3]
					if fn.dot(ns[0] as Vector3) < 0.0:
						order = [0, 2, 1, 0, 3, 2]
					for idx in order:
						st.set_normal(ns[idx])
						st.add_vertex(qs[idx])
	var mesh: ArrayMesh = st.commit()
	_rb_cache[key] = mesh
	return mesh


static func _rbox(parent: Node3D, pos: Vector3, size: Vector3, r: float, c: Color, rot: Vector3 = Vector3.ZERO, rough: float = 0.85, metal: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _rbox_mesh(size, r)
	mi.material_override = _mat(c, rough, metal)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _cap(parent: Node3D, pos: Vector3, r: float, h: float, c: Color, rot: Vector3 = Vector3.ZERO, rough: float = 0.85, metal: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = maxf(h, r * 2.0 + 0.01)
	cm.radial_segments = 12
	cm.rings = 4
	mi.mesh = cm
	mi.material_override = _mat(c, rough, metal)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _ell(parent: Node3D, pos: Vector3, r: float, sc: Vector3, c: Color, rot: Vector3 = Vector3.ZERO, rough: float = 0.85, metal: float = 0.0) -> MeshInstance3D:
	var mi: MeshInstance3D = _sph(parent, pos, r, c, sc, rough, metal)
	mi.rotation_degrees = rot
	return mi


# Cara pintada: malla curva pegada a la cabeza con una textura (prueba con Aris)
static func _face_decal(body: Node3D, tex: Texture2D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = 10
	var ny: int = 8
	var wd: float = 0.52
	var ht: float = 0.52 * 290.0 / 380.0
	var yc: float = 1.76
	var pts: Array = []
	for j in ny + 1:
		for i in nx + 1:
			var u: float = float(i) / float(nx)
			var v: float = float(j) / float(ny)
			var x: float = (u - 0.5) * wd
			var y: float = yc + (0.5 - v) * ht
			var yy: float = (y - 1.8) / 1.06
			var zz: float = -sqrt(maxf(0.2745 * 0.2745 - x * x - yy * yy, 0.001)) - 0.002
			pts.append([Vector3(x, y, zz), Vector2(u, v)])
	for j in ny:
		for i in nx:
			var i0: int = j * (nx + 1) + i
			var q: Array = [i0, i0 + 1, i0 + nx + 2, i0 + nx + 1]
			for idx in [0, 2, 1, 0, 3, 2]:
				var pp: Array = pts[q[idx]]
				var pv: Vector3 = pp[0]
				st.set_uv(pp[1])
				st.set_normal(Vector3(pv.x, (pv.y - 1.8) / 1.06, pv.z).normalized())
				st.add_vertex(pv)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	mi.material_override = m
	mi.name = "FaceDecal"
	body.add_child(mi)


# opts: tunic, sash, cloak, belt, beard, patch, bare_arms, sandals, armor, plume, eye, quiver, bandolier,
#       scarf, mustache, brow, bulk(float), tee(Color: sudadera abierta), necklace(bool), vest(Color),
#       harness(Color), pteruges(Color), mouth("smile"/"flat"/"open"), brow_tilt(float), eye_scale(float), blush(bool)
static func build(shirt: Color, pants: Color, skin: Color, hair: Color, hair_style: String = "short", hood: bool = false, shoes: Color = Color(0.93, 0.93, 0.95), opts: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "Char"
	var body := Node3D.new()
	body.name = "Body"
	body.scale = Vector3(0.88, 0.88, 0.88)
	root.add_child(body)
	var sandals: bool = bool(opts.get("sandals", false))
	var eye_col: Color = opts.get("eye", Color(0.08, 0.06, 0.05))
	var bulk: float = float(opts.get("bulk", 1.0))
	var has_armor: bool = opts.has("armor")
	# Piernas (pivote en la cadera)
	for sx in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.name = "LegL" if sx < 0.0 else "LegR"
		leg.position = Vector3(sx * 0.16 * bulk, 0.84, 0)
		body.add_child(leg)
		_cap(leg, Vector3(0, -0.4, 0), 0.125, 0.8, pants)
		_sph(leg, Vector3(0, -0.5, -0.02), 0.12, pants, Vector3(1, 0.7, 1.05))
		if sandals:
			_rbox(leg, Vector3(0, -0.8, -0.06), Vector3(0.24, 0.06, 0.42), 0.025, shoes)
			for k in 3:
				_rbox(leg, Vector3(0, -0.72 + 0.1 * float(k), -0.02), Vector3(0.265, 0.03, 0.05), 0.012, shoes.darkened(0.15))
			_sph(leg, Vector3(0, -0.73, -0.2), 0.065, skin, Vector3(1, 0.6, 1.2))
		else:
			_rbox(leg, Vector3(0, -0.74, -0.07), Vector3(0.27, 0.2, 0.44), 0.07, shoes)
			_rbox(leg, Vector3(0, -0.845, -0.07), Vector3(0.285, 0.05, 0.47), 0.02, Color(0.82, 0.82, 0.85) if shoes.v > 0.7 else shoes.darkened(0.4))
			_rbox(leg, Vector3(0, -0.7, -0.27), Vector3(0.2, 0.09, 0.04), 0.015, shoes.darkened(0.1))
			if shoes.v > 0.7:
				_box(leg, Vector3(0.138 * sx, -0.75, -0.07), Vector3(0.012, 0.05, 0.3), Color(0.2, 0.35, 0.8))
				for k2 in 3:
					_box(leg, Vector3(0, -0.66 + 0.0, -0.14 - 0.04 * float(k2)), Vector3(0.16, 0.012, 0.012), Color(0.75, 0.75, 0.8))
		if has_armor:
			_rbox(leg, Vector3(0, -0.6, -0.03), Vector3(0.27, 0.36, 0.3), 0.08, opts["armor"], Vector3.ZERO, 0.35, 0.65)
			_rbox(leg, Vector3(0, -0.42, -0.14), Vector3(0.2, 0.05, 0.1), 0.02, (opts["armor"] as Color).lightened(0.15), Vector3.ZERO, 0.3, 0.7)
	# Torso
	_rbox(body, Vector3(0, 1.22, 0), Vector3(0.64 * bulk, 0.76, 0.36), 0.12, shirt)
	_rbox(body, Vector3(0, 0.88, 0), Vector3(0.66 * bulk, 0.1, 0.38), 0.04, pants.darkened(0.35))
	if opts.has("tunic"):
		var tc: Color = opts["tunic"]
		_rbox(body, Vector3(0, 0.62, 0), Vector3(0.7 * bulk, 0.55, 0.42), 0.08, tc)
		_rbox(body, Vector3(0, 0.34, 0), Vector3(0.74 * bulk, 0.07, 0.46), 0.03, tc.darkened(0.25))
		_box(body, Vector3(0, 0.55, -0.22), Vector3(0.1, 0.34, 0.015), tc.lightened(0.15))
		for k in 4:
			_box(body, Vector3(-0.24 + 0.16 * float(k), 0.52, -0.215), Vector3(0.012, 0.4, 0.01), tc.darkened(0.12))
	if opts.has("peplos"):
		var pe: Color = opts["peplos"]
		# Falda larga hasta los tobillos y caida de tela sobre el torso
		_cyl(body, Vector3(0, 0.46, 0), 0.34 * bulk, 0.5 * bulk, 0.98, pe)
		_cyl(body, Vector3(0, 0.08, 0), 0.5 * bulk, 0.51 * bulk, 0.06, opts.get("hem", pe.darkened(0.3)))
		for k in 7:
			var fa: float = float(k) * TAU / 7.0
			_box(body, Vector3(sin(fa) * 0.42 * bulk, 0.42, cos(fa) * 0.42 * bulk), Vector3(0.012, 0.8, 0.012), pe.darkened(0.12))
		_rbox(body, Vector3(0, 1.28, -0.012), Vector3(0.68 * bulk, 0.56, 0.4), 0.1, pe)
		_box(body, Vector3(0, 1.0, -0.215), Vector3(0.5, 0.26, 0.02), pe.lightened(0.08), Vector3(0, 0, 0))
		_rbox(body, Vector3(0, 1.04, -0.01), Vector3(0.7 * bulk, 0.1, 0.42), 0.03, opts.get("rope", Color(0.8, 0.68, 0.35)))
		for sxp in [-1.0, 1.0]:
			_sph(body, Vector3(sxp * 0.3, 1.56, -0.02), 0.045, Color(0.85, 0.7, 0.3), Vector3.ONE, 0.35, 0.7)
	if opts.has("mantle"):
		var mc: Color = opts["mantle"]
		_rbox(body, Vector3(-0.08, 1.46, 0.0), Vector3(0.78, 0.2, 0.46), 0.08, mc, Vector3.ZERO, 0.95)
		_rbox(body, Vector3(0.2, 1.1, 0.2), Vector3(0.34, 0.8, 0.08), 0.03, mc, Vector3(4, 0, 0), 0.95)
		_rbox(body, Vector3(0.25, 1.15, -0.2), Vector3(0.3, 0.7, 0.04), 0.02, mc.darkened(0.06), Vector3(0, 0, -6), 0.95)
	if opts.has("loincloth"):
		var lc: Color = opts["loincloth"]
		# Torso desnudo: pectorales y abdomen marcados + taparrabos de cuero
		for sxc in [-1.0, 1.0]:
			_ell(body, Vector3(sxc * 0.17 * bulk, 1.36, -0.17), 0.15, Vector3(1.0, 0.8, 0.5), shirt.lightened(0.06))
			for k in 3:
				_ell(body, Vector3(sxc * 0.08 * bulk, 1.14 - 0.1 * float(k), -0.185), 0.07, Vector3(1.0, 0.7, 0.4), shirt.darkened(0.03))
		_rbox(body, Vector3(0, 0.93, 0), Vector3(0.7 * bulk, 0.1, 0.42), 0.03, lc.darkened(0.3))
		_rbox(body, Vector3(0, 0.66, -0.19), Vector3(0.36 * bulk, 0.5, 0.05), 0.03, lc)
		_rbox(body, Vector3(0, 0.66, 0.19), Vector3(0.36 * bulk, 0.5, 0.05), 0.03, lc.darkened(0.08))
		_box(body, Vector3(0, 0.45, -0.22), Vector3(0.36 * bulk, 0.04, 0.01), Color(0.8, 0.62, 0.25))
		_rbox(body, Vector3(0, 0.93, -0.215), Vector3(0.1, 0.1, 0.03), 0.015, Color(0.85, 0.7, 0.3), Vector3.ZERO, 0.4, 0.7)
	if opts.has("belt"):
		_rbox(body, Vector3(0, 0.93, 0), Vector3(0.68 * bulk, 0.08, 0.4), 0.025, opts["belt"])
		_rbox(body, Vector3(0, 0.93, -0.205), Vector3(0.1, 0.1, 0.03), 0.015, Color(0.85, 0.7, 0.3), Vector3.ZERO, 0.4, 0.7)
	if opts.has("sash"):
		_box(body, Vector3(0, 1.25, -0.185), Vector3(0.13, 0.95, 0.02), opts["sash"], Vector3(0, 0, 32))
	if opts.has("vest"):
		var vc: Color = opts["vest"]
		_rbox(body, Vector3(0, 1.24, -0.012), Vector3(0.68, 0.6, 0.4), 0.1, vc, Vector3.ZERO, 0.7)
		_box(body, Vector3(0, 1.43, -0.215), Vector3(0.3, 0.03, 0.01), vc.darkened(0.35))
		for k in 3:
			_box(body, Vector3(-0.18 + 0.18 * float(k), 1.02, -0.215), Vector3(0.012, 0.16, 0.01), vc.darkened(0.3))
	if opts.has("bandolier") or opts.has("harness"):
		var hc: Color = opts.get("harness", opts.get("bandolier", Color(0.45, 0.3, 0.18)))
		_rbox(body, Vector3(0, 1.25, -0.2), Vector3(0.1, 0.95, 0.03), 0.012, hc, Vector3(0, 0, 32))
		_rbox(body, Vector3(0, 1.25, -0.205), Vector3(0.1, 0.95, 0.03), 0.012, hc.darkened(0.12), Vector3(0, 0, -32))
		_rbox(body, Vector3(0, 1.25, -0.23), Vector3(0.07, 0.07, 0.03), 0.015, Color(0.75, 0.62, 0.3), Vector3.ZERO, 0.35, 0.7)
		_rbox(body, Vector3(0.17, 1.0, -0.21), Vector3(0.1, 0.12, 0.05), 0.02, hc.darkened(0.2))
	if opts.has("patch"):
		_box(body, Vector3(-0.16, 1.1, -0.19), Vector3(0.16, 0.14, 0.012), opts["patch"])
		_box(body, Vector3(0.18, 1.4, -0.19), Vector3(0.12, 0.12, 0.012), (opts["patch"] as Color).darkened(0.2))
		_box(body, Vector3(-0.16, 1.1, -0.197), Vector3(0.17, 0.012, 0.005), Color(0.25, 0.2, 0.15))
	if has_armor:
		var ac: Color = opts["armor"]
		_rbox(body, Vector3(0, 1.26, -0.01), Vector3(0.72 * bulk, 0.64, 0.42), 0.14, ac, Vector3.ZERO, 0.4, 0.65)
		for px in [-0.15, 0.15]:
			_ell(body, Vector3(px * bulk, 1.37, -0.19), 0.13, Vector3(1.0, 0.75, 0.45), ac.lightened(0.12), Vector3.ZERO, 0.35, 0.7)
		_box(body, Vector3(0, 1.2, -0.215), Vector3(0.012, 0.4, 0.01), ac.darkened(0.35))
		for k in 3:
			_rbox(body, Vector3(0, 1.1 - 0.0, -0.205), Vector3(0.5 - 0.0, 0.012, 0.012), 0.004, ac.darkened(0.3))
		var dents: Array = [Vector3(-0.2, 1.12, -0.2), Vector3(0.22, 1.28, -0.2), Vector3(-0.08, 1.2, -0.21), Vector3(0.12, 1.08, -0.2), Vector3(-0.25, 1.35, -0.18), Vector3(0.05, 1.42, -0.2)]
		for dp in dents:
			_ell(body, dp as Vector3, 0.035, Vector3(1, 1, 0.35), ac.darkened(0.28), Vector3.ZERO, 0.6, 0.4)
		for bi in 3:
			_rbox(body, Vector3(0, 0.98 - 0.075 * float(bi), 0), Vector3(0.7 * bulk - 0.02 * float(bi), 0.075, 0.42), 0.03, ac.darkened(0.05 * float(bi)), Vector3.ZERO, 0.4, 0.6)
		# Tira de cuero en diagonal
		_rbox(body, Vector3(0, 1.28, -0.235), Vector3(0.09, 0.95, 0.03), 0.012, Color(0.38, 0.24, 0.13), Vector3(0, 0, -28), 0.8)
		_rbox(body, Vector3(0.1, 1.2, -0.25), Vector3(0.07, 0.07, 0.03), 0.015, Color(0.8, 0.65, 0.25), Vector3.ZERO, 0.3, 0.8)
	if opts.has("pteruges"):
		var pc: Color = opts["pteruges"]
		for k in 11:
			var ang: float = lerpf(-1.35, 1.35, float(k) / 10.0)
			var pp := Vector3(sin(ang) * 0.36 * bulk, 0.66, -cos(ang) * 0.24)
			var st1 := _rbox(body, pp, Vector3(0.11, 0.34, 0.035), 0.012, pc)
			st1.rotation.y = ang
			var st2 := _rbox(body, pp + Vector3(0, -0.14, 0) + Vector3(sin(ang), 0, -cos(ang)) * 0.012, Vector3(0.1, 0.04, 0.036), 0.01, Color(0.85, 0.68, 0.25), Vector3.ZERO, 0.4, 0.6)
			st2.rotation.y = ang
		for k in 7:
			var ang2: float = lerpf(-1.4, 1.4, float(k) / 6.0)
			var pb := Vector3(sin(ang2) * 0.36 * bulk, 0.66, cos(ang2) * 0.24)
			var st3 := _rbox(body, pb, Vector3(0.11, 0.34, 0.035), 0.012, pc.darkened(0.1))
			st3.rotation.y = -ang2
	if hood:
		# Sudadera abierta o cerrada
		if opts.has("tee"):
			var tee: Color = opts["tee"]
			_rbox(body, Vector3(0, 1.2, -0.17), Vector3(0.24, 0.72, 0.04), 0.015, tee, Vector3.ZERO, 0.9)
			_ell(body, Vector3(0, 1.5, -0.14), 0.12, Vector3(1.0, 0.5, 0.7), skin.darkened(0.05))
			for sxl in [-1.0, 1.0]:
				_rbox(body, Vector3(sxl * 0.2, 1.2, -0.19), Vector3(0.2, 0.78, 0.04), 0.02, shirt, Vector3.ZERO, 0.9)
				_rbox(body, Vector3(sxl * 0.115, 1.2, -0.215), Vector3(0.015, 0.76, 0.012), 0.005, Color(0.9, 0.9, 0.92))
				_box(body, Vector3(sxl * 0.12, 1.62, -0.215), Vector3(0.012, 0.014, 0.01), Color(0.95, 0.95, 0.95))
			# bolsillo canguro y rayo del pecho
			_rbox(body, Vector3(0, 0.98, -0.215), Vector3(0.44, 0.2, 0.02), 0.01, shirt.darkened(0.14), Vector3.ZERO, 0.9)
			for lk in 3:
				var lx: float = 0.2 + 0.01 * float(lk % 2)
				_box(body, Vector3(lx, 1.2 - 0.045 * float(lk), -0.222), Vector3(0.05, 0.04, 0.01), Color(0.98, 0.85, 0.3), Vector3(0, 0, 24.0 - 48.0 * float(lk % 2)))
		else:
			_rbox(body, Vector3(0, 1.0, -0.19), Vector3(0.44, 0.22, 0.04), 0.015, shirt.darkened(0.18))
			_box(body, Vector3(0, 1.2, -0.185), Vector3(0.14, 0.14, 0.01), Color(0.95, 0.85, 0.35))
		_box(body, Vector3(-0.065, 1.42, -0.2), Vector3(0.02, 0.22, 0.02), Color(0.95, 0.95, 0.95))
		_box(body, Vector3(0.065, 1.42, -0.2), Vector3(0.02, 0.2, 0.02), Color(0.95, 0.95, 0.95))
		_rbox(body, Vector3(0, 0.84, 0), Vector3(0.68, 0.08, 0.4), 0.03, shirt.darkened(0.25))
	if bool(opts.get("necklace", false)):
		for sxn in [-1.0, 1.0]:
			_box(body, Vector3(sxn * 0.06, 1.5, -0.205), Vector3(0.012, 0.26, 0.012), Color(0.35, 0.22, 0.12), Vector3(0, 0, sxn * -22.0))
		_ell(body, Vector3(0, 1.34, -0.225), 0.04, Vector3(0.9, 1.35, 0.7), Color(0.72, 0.5, 0.22), Vector3.ZERO, 0.3, 0.8)
		_cyl(body, Vector3(0, 1.4, -0.225), 0.014, 0.02, 0.04, Color(0.72, 0.5, 0.22), Vector3.ZERO, 0.3, 0.8)
	if opts.has("scarf"):
		_rbox(body, Vector3(0, 1.55, 0), Vector3(0.44, 0.13, 0.36), 0.05, opts["scarf"])
		_rbox(body, Vector3(0.1, 1.3, -0.2), Vector3(0.12, 0.4, 0.03), 0.015, opts["scarf"])
	if opts.has("cloak"):
		var cc: Color = opts["cloak"]
		_rbox(body, Vector3(0, 1.05, 0.22), Vector3(0.76, 1.15, 0.07), 0.03, cc, Vector3(4, 0, 0))
		_box(body, Vector3(0, 1.62, 0.2), Vector3(0.7, 0.06, 0.1), cc.darkened(0.2))
		_sph(body, Vector3(-0.3, 1.55, -0.08), 0.06, Color(0.85, 0.7, 0.3), Vector3.ONE, 0.4, 0.7)
	if bool(opts.get("quiver", false)):
		_cyl(body, Vector3(0.14, 1.25, 0.26), 0.1, 0.09, 0.62, Color(0.4, 0.26, 0.14), Vector3(0, 0, 18), 0.9)
		_cyl(body, Vector3(0.23, 1.54, 0.26), 0.105, 0.105, 0.04, Color(0.3, 0.2, 0.1), Vector3(0, 0, 18), 0.9)
		for k in 4:
			_cyl(body, Vector3(0.2 + 0.025 * float(k), 1.62, 0.26 + 0.02 * float(k % 2)), 0.012, 0.012, 0.3, Color(0.75, 0.7, 0.55), Vector3(0, 0, 18 + 3.0 * float(k)))
			_rbox(body, Vector3(0.235 + 0.03 * float(k), 1.78, 0.26 + 0.02 * float(k % 2)), Vector3(0.06, 0.12, 0.012), 0.004, Color(0.9, 0.88, 0.8), Vector3(0, 0, 18 + 3.0 * float(k)))
	# Brazos (pivote en el hombro)
	for sx2 in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "ArmL" if sx2 < 0.0 else "ArmR"
		arm.position = Vector3(sx2 * 0.42 * bulk, 1.52, 0)
		body.add_child(arm)
		_sph(arm, Vector3(0, -0.02, 0), 0.13, skin if (opts.has("peplos") or opts.has("loincloth")) else shirt)
		if bool(opts.get("bare_arms", false)):
			var sleeve: Color = skin if (opts.has("peplos") or opts.has("loincloth")) else shirt
			_cap(arm, Vector3(0, -0.15, 0), 0.115, 0.34, sleeve)
			if sleeve == shirt:
				_rbox(arm, Vector3(0, -0.31, 0), Vector3(0.23, 0.04, 0.23), 0.015, shirt.darkened(0.18))
			_cap(arm, Vector3(0, -0.47, 0), 0.085, 0.4, skin)
		else:
			_cap(arm, Vector3(0, -0.3, 0), 0.105, 0.66, shirt)
			_rbox(arm, Vector3(0, -0.57, 0), Vector3(0.22, 0.07, 0.22), 0.03, shirt.darkened(0.2))
		_sph(arm, Vector3(0, -0.68, 0), 0.095, skin)
		if has_armor:
			_ell(arm, Vector3(0, 0.02, 0), 0.19, Vector3(1, 0.7, 1.1), opts["armor"], Vector3.ZERO, 0.35, 0.65)
			_ell(arm, Vector3(0, -0.07, 0), 0.18, Vector3(1.0, 0.6, 1.05), (opts["armor"] as Color).darkened(0.08), Vector3.ZERO, 0.35, 0.65)
	# Cuello y cabeza
	_cyl(body, Vector3(0, 1.64, 0), 0.075, 0.085, 0.14, skin)
	_sph(body, Vector3(0, 1.8, 0), 0.27, skin, Vector3(1, 1.06, 1))
	_sph(body, Vector3(0, 1.7, -0.06), 0.21, skin, Vector3(0.98, 0.78, 0.92))
	_sph(body, Vector3(-0.27, 1.78, 0.0), 0.06, skin, Vector3(0.5, 1.0, 0.8))
	_sph(body, Vector3(0.27, 1.78, 0.0), 0.06, skin, Vector3(0.5, 1.0, 0.8))
	var face_tex: Texture2D = null
	if opts.has("face_tex") and ResourceLoader.exists(str(opts["face_tex"])):
		face_tex = load(str(opts["face_tex"])) as Texture2D
	if face_tex != null:
		_face_decal(body, face_tex)
	else:
		_ell(body, Vector3(0, 1.755, -0.272), 0.04, Vector3(0.9, 1.2, 1.3), skin.darkened(0.06))
	var es: float = float(opts.get("eye_scale", 1.0))
	for ex in ([] if face_tex != null else [-0.1, 0.1]):
		_sph(body, Vector3(ex, 1.82, -0.235), 0.058 * es, Color(0.97, 0.97, 0.97), Vector3(1, 1.0, 0.5))
		_sph(body, Vector3(ex, 1.82, -0.256), 0.04 * es, eye_col, Vector3(1, 1.0, 0.5))
		_sph(body, Vector3(ex, 1.82, -0.264), 0.02 * es, Color(0.02, 0.02, 0.02), Vector3(1, 1, 0.5))
		_sph(body, Vector3(ex + 0.012, 1.835, -0.268), 0.011, Color(1, 1, 1))
		_box(body, Vector3(ex, 1.872 + (es - 1.0) * 0.03, -0.25), Vector3(0.125 * es, 0.018, 0.03), skin.darkened(0.2))
		if bool(opts.get("blush", true)):
			_ell(body, Vector3(ex * 1.55, 1.735, -0.22), 0.05, Vector3(1, 0.6, 0.3), skin.lerp(Color(0.9, 0.35, 0.3), 0.18))
	var brow: Color = opts.get("brow", hair.darkened(0.2))
	var bt: float = float(opts.get("brow_tilt", 6.0))
	if face_tex == null:
		_rbox(body, Vector3(-0.1, 1.915, -0.255), Vector3(0.125, 0.03, 0.03), 0.01, brow, Vector3(0, 0, bt))
		_rbox(body, Vector3(0.1, 1.915, -0.255), Vector3(0.125, 0.03, 0.03), 0.01, brow, Vector3(0, 0, -bt))
	var mouth: String = "none" if face_tex != null else str(opts.get("mouth", "smile"))
	var lip := Color(0.68, 0.32, 0.3)
	if mouth == "smile":
		_rbox(body, Vector3(0, 1.682, -0.262), Vector3(0.07, 0.02, 0.02), 0.008, lip)
		_rbox(body, Vector3(-0.052, 1.692, -0.256), Vector3(0.05, 0.018, 0.02), 0.007, lip, Vector3(0, 0, -25))
		_rbox(body, Vector3(0.052, 1.692, -0.256), Vector3(0.05, 0.018, 0.02), 0.007, lip, Vector3(0, 0, 25))
	elif mouth == "flat":
		_rbox(body, Vector3(0, 1.682, -0.262), Vector3(0.11, 0.018, 0.02), 0.007, lip)
	elif mouth == "open":
		_ell(body, Vector3(0, 1.675, -0.3), 0.04, Vector3(1.3, 1.0, 0.4), Color(0.25, 0.06, 0.06))
	if bool(opts.get("mustache", false)):
		for sxm in [-1.0, 1.0]:
			_ell(body, Vector3(sxm * 0.06, 1.725, -0.268), 0.05, Vector3(1.5, 0.5, 0.5), hair.lightened(0.05), Vector3(0, 0, sxm * -15.0))
	if opts.has("beard"):
		var bc: Color = opts["beard"]
		_ell(body, Vector3(0, 1.64, -0.12), 0.21, Vector3(1.0, 1.0, 0.85), bc)
		_ell(body, Vector3(0, 1.5, -0.15), 0.12, Vector3(1.0, 1.4, 0.9), bc)
		for sxb in [-1.0, 1.0]:
			_ell(body, Vector3(sxb * 0.2, 1.76, -0.08), 0.08, Vector3(0.6, 1.2, 1.0), bc)
			_ell(body, Vector3(sxb * 0.07, 1.735, -0.275), 0.055, Vector3(1.6, 0.55, 0.5), bc.lightened(0.04), Vector3(0, 0, sxb * -18.0))
		for k in 6:
			_ell(body, Vector3(-0.13 + 0.052 * float(k), 1.5 + 0.02 * float(k % 2), -0.255), 0.035, Vector3(1, 1.7, 0.6), bc.lightened(0.05))
	# Pelo
	if hair_style != "bald":
		_sph(body, Vector3(0, 1.9, 0.04), 0.29, hair, Vector3(1.0, 0.85, 1.04))
		_rbox(body, Vector3(0, 2.0, -0.2), Vector3(0.52, 0.1, 0.14), 0.04, hair)
	var hl: Color = hair.lightened(0.14)
	if hair_style == "messy":
		# Flequillo ladeado y mechas suaves (como en el retrato)
		for k in 6:
			var fx: float = 0.2 - 0.075 * float(k)
			_ell(body, Vector3(fx, 2.0 - 0.02 * float(k), -0.25 + 0.01 * float(k)), 0.07, Vector3(1.1, 0.8, 0.7), hl if k % 2 == 0 else hair, Vector3(0, 0, 25.0 - 3.0 * float(k)))
		var tufts: Array = [Vector3(-0.2, 2.05, 0.0), Vector3(-0.08, 2.11, 0.0), Vector3(0.06, 2.12, 0.0), Vector3(0.18, 2.08, 0.02), Vector3(0.0, 2.07, -0.13), Vector3(-0.14, 2.04, -0.13), Vector3(0.15, 2.03, -0.12)]
		var ti: int = 0
		for tp in tufts:
			var tv: Vector3 = tp
			_ell(body, tv, 0.085, Vector3(0.9, 0.95, 0.9), hl if ti % 2 == 0 else hair, Vector3(0, 0, -tv.x * 100.0))
			ti += 1
		_ell(body, Vector3(0.3, 2.02, -0.03), 0.07, Vector3(0.6, 0.6, 0.9), hl)
		_ell(body, Vector3(-0.31, 2.0, -0.03), 0.07, Vector3(0.6, 0.6, 0.9), hair)
		for sxl2 in [-1.0, 1.0]:
			_ell(body, Vector3(sxl2 * 0.265, 1.87, -0.1), 0.08, Vector3(0.55, 1.5, 0.9), hair)
			_ell(body, Vector3(sxl2 * 0.2, 1.68, 0.2), 0.08, Vector3(0.9, 1.4, 0.8), hair)
			_ell(body, Vector3(sxl2 * 0.06, 1.66, 0.26), 0.08, Vector3(0.9, 1.4, 0.8), hair.darkened(0.08))
	elif hair_style == "long":
		_rbox(body, Vector3(0, 1.55, 0.2), Vector3(0.56, 0.78, 0.14), 0.06, hair)
		_rbox(body, Vector3(-0.29, 1.72, 0.0), Vector3(0.08, 0.5, 0.3), 0.03, hair)
		_rbox(body, Vector3(0.29, 1.72, 0.0), Vector3(0.08, 0.5, 0.3), 0.03, hair)
		for sxl3 in [-1.0, 1.0]:
			_ell(body, Vector3(sxl3 * 0.12, 2.0, -0.26), 0.09, Vector3(1.4, 0.6, 0.6), hl, Vector3(0, 0, sxl3 * 30.0))
	elif hair_style == "bun":
		_sph(body, Vector3(0, 2.17, 0.08), 0.14, hair)
		_sph(body, Vector3(0, 2.1, 0.12), 0.12, hl)
		_ell(body, Vector3(0, 2.05, 0.2), 0.11, Vector3(1.0, 0.9, 0.9), hair)
		for k in 4:
			_ell(body, Vector3(-0.04 + 0.03 * float(k), 2.15 + 0.01 * float(k), 0.1), 0.03, Vector3(0.5, 2.0, 0.5), hair.darkened(0.1), Vector3(0, 0, -30 + 20.0 * float(k)))
		_ell(body, Vector3(-0.23, 1.8, -0.17), 0.025, Vector3(0.4, 3.0, 0.4), hair, Vector3(0, 0, 8))
		_ell(body, Vector3(0.21, 1.78, -0.19), 0.022, Vector3(0.4, 3.0, 0.4), hair, Vector3(0, 0, -10))
		_ell(body, Vector3(0.1, 2.0, -0.27), 0.02, Vector3(0.4, 3.5, 0.4), hair, Vector3(0, 0, -20))
		_box(body, Vector3(0, 1.75, 0.27), Vector3(0.14, 0.7, 0.1), hair)
		_box(body, Vector3(0, 1.36, 0.28), Vector3(0.09, 0.06, 0.09), Color(0.85, 0.3, 0.25))
	elif hair_style == "short" and has_armor:
		pass
	elif hair_style == "short":
		_rbox(body, Vector3(-0.27, 1.88, -0.05), Vector3(0.05, 0.16, 0.2), 0.02, hair)
		_rbox(body, Vector3(0.27, 1.88, -0.05), Vector3(0.05, 0.16, 0.2), 0.02, hair)
		for k in 4:
			_ell(body, Vector3(-0.15 + 0.1 * float(k), 2.02, -0.24), 0.06, Vector3(1.2, 0.6, 0.6), hl if k % 2 == 0 else hair, Vector3(0, 0, -10.0 + 7.0 * float(k)))
	elif hair_style == "bald":
		_rbox(body, Vector3(-0.27, 1.82, 0.1), Vector3(0.05, 0.14, 0.2), 0.02, hair)
		_rbox(body, Vector3(0.27, 1.82, 0.1), Vector3(0.05, 0.14, 0.2), 0.02, hair)
		_rbox(body, Vector3(0, 1.8, 0.27), Vector3(0.38, 0.14, 0.05), 0.02, hair)
	if opts.has("laurel"):
		for k in 9:
			var la: float = lerpf(-1.1, 1.1, float(k) / 8.0)
			_ell(body, Vector3(sin(la) * 0.28, 2.02 - absf(la) * 0.06, -cos(la) * 0.2 + 0.03), 0.04, Vector3(0.5, 0.3, 1.6), opts["laurel"], Vector3(0, rad_to_deg(la), 0), 0.3, 0.7)
	if opts.has("flowers"):
		for k in 7:
			var fa2: float = lerpf(-1.2, 1.2, float(k) / 6.0)
			_sph(body, Vector3(sin(fa2) * 0.29, 2.0 - absf(fa2) * 0.08, -cos(fa2) * 0.19), 0.035, Color(0.97, 0.97, 0.95), Vector3.ONE, 0.9)
			_sph(body, Vector3(sin(fa2) * 0.29, 2.0 - absf(fa2) * 0.08, -cos(fa2) * 0.19 - 0.02), 0.014, Color(0.95, 0.8, 0.2), Vector3.ONE, 0.9)
	if hood:
		_ell(body, Vector3(0, 1.6, 0.18), 0.25, Vector3(1.25, 0.75, 0.85), shirt)
		_ell(body, Vector3(0, 1.57, 0.14), 0.19, Vector3(1.2, 0.5, 0.9), shirt.darkened(0.1))
		if opts.has("tee"):
			# Cenefa griega en los bordes de la capucha
			for sxk in [-1.0, 1.0]:
				for k in 5:
					_box(body, Vector3(sxk * (0.2 - 0.02 * float(k)), 1.56 + 0.0, -0.19 - 0.01 * float(k % 2)), Vector3(0.035, 0.025, 0.012), Color(0.92, 0.92, 0.95))
	# Casco de bronce (Curete)
	if has_armor:
		var hc: Color = opts["armor"]
		_sph(body, Vector3(0, 1.94, 0.0), 0.3, hc, Vector3(1.0, 0.86, 1.08), 0.3, 0.7)
		_rbox(body, Vector3(0, 1.975, -0.04), Vector3(0.62, 0.07, 0.6), 0.03, hc.lightened(0.1), Vector3.ZERO, 0.3, 0.75)
		_rbox(body, Vector3(0, 1.77, -0.31), Vector3(0.05, 0.24, 0.03), 0.012, hc, Vector3.ZERO, 0.3, 0.7)
		for sxh in [-1.0, 1.0]:
			_rbox(body, Vector3(sxh * 0.29, 1.74, -0.06), Vector3(0.05, 0.3, 0.24), 0.02, hc, Vector3.ZERO, 0.3, 0.7)
			_ell(body, Vector3(sxh * 0.27, 1.62, 0.03), 0.085, Vector3(0.7, 1.9, 1.0), Color(0.08, 0.06, 0.05))
		_rbox(body, Vector3(0, 2.2, 0.0), Vector3(0.08, 0.09, 0.4), 0.03, hc.darkened(0.1), Vector3.ZERO, 0.3, 0.75)
		var pl: Color = opts.get("plume", Color(0.7, 0.15, 0.12))
		for k in 11:
			var tt: float = float(k) / 10.0
			var cz: float = lerpf(-0.34, 0.4, tt)
			var cy: float = 2.26 + 0.17 * sin(tt * PI)
			_rbox(body, Vector3(0, cy, cz), Vector3(0.07, 0.2 + 0.1 * sin(tt * PI), 0.085), 0.025, pl if k % 2 == 0 else pl.darkened(0.12), Vector3((tt - 0.5) * 55.0, 0, 0), 0.95)
	return root


# Anima piernas y brazos. speed: 0 (quieto) a 1 (corriendo)
static func animate(model: Node3D, t: float, speed: float) -> void:
	var body: Node3D = model.get_node_or_null("Body")
	if body == null:
		return
	var s: float = sin(t) * 0.75 * speed
	(body.get_node("LegL") as Node3D).rotation.x = lerpf((body.get_node("LegL") as Node3D).rotation.x, s, 0.5)
	(body.get_node("LegR") as Node3D).rotation.x = lerpf((body.get_node("LegR") as Node3D).rotation.x, -s, 0.5)
	(body.get_node("ArmL") as Node3D).rotation.x = lerpf((body.get_node("ArmL") as Node3D).rotation.x, -s * 0.9, 0.5)
	(body.get_node("ArmR") as Node3D).rotation.x = lerpf((body.get_node("ArmR") as Node3D).rotation.x, s * 0.9, 0.5)
	body.position.y = absf(sin(t)) * 0.05 * speed


# ---------- Modelos con nombre ----------

static func preset(label: String, col: Color) -> Node3D:
	if label == "Aris":
		return build(Color(0.25, 0.42, 0.72), Color(0.22, 0.28, 0.45), Color(0.94, 0.73, 0.56), Color(0.45, 0.28, 0.14), "messy", true, Color(0.95, 0.95, 0.97), {"eye": Color(0.38, 0.24, 0.12), "tee": Color(0.96, 0.92, 0.82), "necklace": true, "brow": Color(0.3, 0.18, 0.09)})
	if label == "Nika":
		return build(Color(0.42, 0.47, 0.24), Color(0.45, 0.3, 0.2), Color(0.82, 0.6, 0.43), Color(0.22, 0.14, 0.09), "bun", false, Color(0.3, 0.2, 0.12), {"tunic": Color(0.4, 0.45, 0.24), "belt": Color(0.4, 0.26, 0.14), "vest": Color(0.42, 0.27, 0.16), "harness": Color(0.4, 0.26, 0.15), "quiver": true, "bare_arms": true, "sandals": true, "eye": Color(0.3, 0.27, 0.22), "mouth": "flat", "brow_tilt": -10.0, "brow": Color(0.15, 0.09, 0.06)})
	if label == "Adrastea":
		return build(Color(0.93, 0.74, 0.76), Color(0.93, 0.74, 0.76), Color(0.82, 0.58, 0.42), Color(0.2, 0.12, 0.08), "bun", false, Color(0.45, 0.3, 0.18), {"peplos": Color(0.93, 0.74, 0.76), "mantle": Color(0.68, 0.6, 0.45), "sandals": true, "bare_arms": true, "laurel": Color(0.85, 0.68, 0.25), "eye": Color(0.35, 0.25, 0.15)})
	if label == "Ida":
		return build(Color(0.5, 0.72, 0.92), Color(0.5, 0.72, 0.92), Color(0.85, 0.62, 0.45), Color(0.78, 0.58, 0.3), "long", false, Color(0.45, 0.3, 0.18), {"peplos": Color(0.5, 0.72, 0.92), "rope": Color(0.82, 0.7, 0.38), "sandals": true, "bare_arms": true, "flowers": true, "necklace": false, "eye": Color(0.45, 0.3, 0.12)})
	if label == "Curete" or label == "Cirbas":
		return build(Color(0.5, 0.45, 0.38), Color(0.78, 0.56, 0.4), Color(0.78, 0.56, 0.4), Color(0.1, 0.07, 0.05), "short", false, Color(0.35, 0.24, 0.14), {"armor": Color(0.72, 0.5, 0.22), "sandals": true, "beard": Color(0.1, 0.07, 0.05), "bare_arms": true, "bulk": 1.1, "pteruges": Color(0.6, 0.15, 0.12), "eye_scale": 1.2, "mouth": "open", "brow_tilt": -8.0, "eye": Color(0.3, 0.18, 0.1), "plume": Color(0.72, 0.12, 0.1)})
	if label == "Anciano":
		return build(Color(0.78, 0.72, 0.6), Color(0.85, 0.7, 0.55), Color(0.85, 0.68, 0.55), Color(0.88, 0.88, 0.88), "bald", false, Color(0.35, 0.25, 0.16), {"tunic": Color(0.72, 0.66, 0.52), "cloak": Color(0.4, 0.28, 0.2), "beard": Color(0.9, 0.9, 0.9), "belt": Color(0.45, 0.35, 0.22), "sandals": true, "patch": Color(0.5, 0.4, 0.3), "brow": Color(0.85, 0.85, 0.85)})
	if label == "Aldeana":
		return build(col, Color(0.9, 0.74, 0.6), Color(0.93, 0.74, 0.6), Color(0.2, 0.12, 0.08), "long", false, Color(0.3, 0.2, 0.12), {"tunic": col.darkened(0.1), "belt": Color(0.6, 0.4, 0.2), "bare_arms": true, "sandals": true, "patch": Color(0.55, 0.5, 0.35), "scarf": Color(0.7, 0.35, 0.3)})
	if label == "Pastor":
		return build(Color(0.62, 0.52, 0.38), Color(0.8, 0.62, 0.48), Color(0.8, 0.62, 0.48), Color(0.3, 0.2, 0.1), "messy", false, Color(0.3, 0.2, 0.12), {"tunic": Color(0.55, 0.45, 0.32), "cloak": Color(0.45, 0.4, 0.35), "belt": Color(0.35, 0.22, 0.12), "sandals": true, "bare_arms": true, "mustache": true})
	if label == "Aldeano":
		return build(Color(0.58, 0.5, 0.4), Color(0.86, 0.7, 0.55), Color(0.88, 0.7, 0.55), Color(0.15, 0.1, 0.08), "short", false, Color(0.3, 0.2, 0.12), {"tunic": Color(0.5, 0.42, 0.34), "belt": Color(0.4, 0.3, 0.2), "sandals": true, "bare_arms": true, "patch": Color(0.35, 0.4, 0.45), "beard": Color(0.2, 0.14, 0.1)})
	if label == "Niño":
		var k: Node3D = build(Color(0.7, 0.62, 0.48), Color(0.93, 0.75, 0.6), Color(0.93, 0.75, 0.6), Color(0.45, 0.3, 0.12), "messy", false, Color(0.3, 0.2, 0.12), {"tunic": Color(0.7, 0.62, 0.48), "belt": Color(0.5, 0.3, 0.2), "sandals": true, "bare_arms": true, "patch": Color(0.5, 0.35, 0.3)})
		k.scale = Vector3(0.72, 0.72, 0.72)
		return k
	if label == "Mamá":
		return build(col, Color(0.3, 0.25, 0.35), Color(0.95, 0.78, 0.65), Color(0.3, 0.17, 0.08), "long")
	if label == "Papá":
		return build(col, Color(0.25, 0.28, 0.35), Color(0.93, 0.75, 0.6), Color(0.25, 0.17, 0.1), "short", false, Color(0.93, 0.93, 0.95), {"mustache": true})
	return build(col, Color(0.25, 0.28, 0.35), Color(0.93, 0.75, 0.6), Color(0.25, 0.17, 0.1), "short")


# ---------- Equipo visible ----------

static func _hand(model: Node3D, right: bool) -> Node3D:
	return model.get_node("Body/" + ("ArmR" if right else "ArmL")) as Node3D


static func _clear_eq(n: Node) -> void:
	for c in n.get_children():
		if str(c.name).begins_with("EQ_"):
			n.remove_child(c)
			c.queue_free()
		else:
			_clear_eq(c)


static func weapon_kind(id: String) -> String:
	if id == "arco":
		return "bow"
	if id == "":
		return "none"
	return "melee"


static func equip(model: Node3D, eq: Dictionary) -> void:
	_clear_eq(model)
	var body: Node3D = model.get_node("Body") as Node3D
	var w: String = str(eq.get("weapon", ""))
	if w != "":
		var hr: Node3D = _hand(model, true)
		var h := Node3D.new()
		h.name = "EQ_weapon"
		h.position = Vector3(0, -0.68, 0)
		hr.add_child(h)
		if w == "palo":
			h.rotation_degrees = Vector3(-40, 0, 0)
			_cyl(h, Vector3(0, -0.2, 0), 0.035, 0.05, 1.15, Color(0.45, 0.3, 0.16), Vector3(90, 0, 0), 0.95)
			_sph(h, Vector3(0, -0.2, -0.58), 0.055, Color(0.4, 0.26, 0.14))
			_cyl(h, Vector3(0, -0.2, -0.3), 0.015, 0.025, 0.22, Color(0.42, 0.28, 0.15), Vector3(90, 0, 40), 0.95)
			_sph(h, Vector3(0, -0.12, -0.2), 0.04, Color(0.35, 0.22, 0.11))
		elif w == "espada_bronce":
			h.rotation_degrees = Vector3(-40, 0, 0)
			_box(h, Vector3(0, -0.2, -0.0), Vector3(0.05, 0.05, 0.26), Color(0.35, 0.22, 0.12))
			_box(h, Vector3(0, -0.2, -0.14), Vector3(0.3, 0.05, 0.05), Color(0.78, 0.58, 0.25), Vector3.ZERO, 0.3, 0.8)
			_box(h, Vector3(0, -0.2, -0.62), Vector3(0.075, 0.018, 0.9), Color(0.82, 0.62, 0.28), Vector3.ZERO, 0.25, 0.85)
			_box(h, Vector3(0, -0.2, -1.1), Vector3(0.05, 0.018, 0.1), Color(0.85, 0.66, 0.3), Vector3.ZERO, 0.25, 0.85)
		elif w == "lanza_cretense":
			h.rotation_degrees = Vector3(-35, 0, 0)
			_cyl(h, Vector3(0, -0.2, -0.45), 0.03, 0.035, 2.0, Color(0.5, 0.36, 0.2), Vector3(90, 0, 0), 0.9)
			_box(h, Vector3(0, -0.2, -1.5), Vector3(0.1, 0.02, 0.32), Color(0.8, 0.6, 0.26), Vector3.ZERO, 0.25, 0.85)
			_box(h, Vector3(0, -0.2, -1.4), Vector3(0.06, 0.02, 0.2), Color(0.85, 0.66, 0.3), Vector3.ZERO, 0.25, 0.85)
			_box(h, Vector3(0, -0.2, 0.52), Vector3(0.05, 0.05, 0.1), Color(0.75, 0.55, 0.24), Vector3.ZERO, 0.3, 0.8)
			_box(h, Vector3(0, -0.2, -1.3), Vector3(0.08, 0.08, 0.05), Color(0.6, 0.12, 0.1))
		elif w == "espada_trueno":
			h.rotation_degrees = Vector3(-40, 0, 0)
			_box(h, Vector3(0, -0.2, 0.0), Vector3(0.05, 0.05, 0.28), Color(0.2, 0.2, 0.28))
			_box(h, Vector3(0, -0.2, -0.15), Vector3(0.36, 0.06, 0.06), Color(0.5, 0.4, 0.2), Vector3.ZERO, 0.3, 0.9)
			_box(h, Vector3(0, -0.2, -0.7), Vector3(0.09, 0.02, 1.05), Color(0.62, 0.8, 1.0), Vector3.ZERO, 0.15, 0.95)
			_box(h, Vector3(0, -0.2, -0.7), Vector3(0.03, 0.03, 1.0), Color(0.9, 0.97, 1.0), Vector3.ZERO, 0.1, 0.95)
			_box(h, Vector3(0, -0.2, -1.26), Vector3(0.06, 0.02, 0.1), Color(0.75, 0.9, 1.0), Vector3.ZERO, 0.1, 0.95)
		elif w == "arco":
			h.rotation_degrees = Vector3(-90, 0, 0)
			var wood := Color(0.5, 0.32, 0.16)
			for k in 7:
				var t: float = float(k) / 6.0
				var yy: float = lerpf(-0.6, 0.6, t)
				var zz: float = -0.18 * (1.0 - pow(2.0 * t - 1.0, 2.0))
				_box(h, Vector3(0, yy, zz), Vector3(0.04, 0.22, 0.045), wood, Vector3(rad_to_deg(atan2(-0.36 * (2.0 * t - 1.0) * 0.0, 1.0)) + (t - 0.5) * 40.0, 0, 0))
			_box(h, Vector3(0, 0, 0.02), Vector3(0.012, 1.24, 0.012), Color(0.9, 0.9, 0.8))
			_box(h, Vector3(0, 0, -0.17), Vector3(0.06, 0.14, 0.06), Color(0.3, 0.2, 0.1))
	var s: String = str(eq.get("shield", ""))
	if s != "":
		var hl: Node3D = _hand(model, false)
		var sh := Node3D.new()
		sh.name = "EQ_shield"
		sh.position = Vector3(-0.06, -0.5, -0.16)
		hl.add_child(sh)
		if s == "escudo_tablas":
			_cyl(sh, Vector3.ZERO, 0.4, 0.4, 0.06, Color(0.5, 0.34, 0.18), Vector3(90, 0, 0), 0.9)
			for k in 4:
				_box(sh, Vector3(-0.27 + 0.18 * float(k), 0, -0.04), Vector3(0.02, 0.7, 0.02), Color(0.3, 0.2, 0.1))
			_box(sh, Vector3(0, 0, -0.045), Vector3(0.74, 0.05, 0.03), Color(0.3, 0.3, 0.32), Vector3.ZERO, 0.4, 0.7)
			_sph(sh, Vector3(0, 0, -0.06), 0.09, Color(0.6, 0.6, 0.62), Vector3(1, 1, 0.5), 0.3, 0.8)
		elif s == "escudo_hoplita":
			_cyl(sh, Vector3.ZERO, 0.46, 0.46, 0.07, Color(0.72, 0.5, 0.22), Vector3(90, 0, 0), 0.35, 0.8)
			_cyl(sh, Vector3(0, 0, -0.045), 0.36, 0.36, 0.03, Color(0.55, 0.12, 0.1), Vector3(90, 0, 0), 0.7)
			_cyl(sh, Vector3(0, 0, -0.07), 0.12, 0.14, 0.05, Color(0.8, 0.6, 0.28), Vector3(90, 0, 0), 0.3, 0.85)
			for k in 3:
				_box(sh, Vector3(-0.16 + 0.16 * float(k), 0.5, -0.05), Vector3(0.05, 0.28, 0.02), Color(0.12, 0.1, 0.14), Vector3(0, 0, (float(k) - 1.0) * 12.0))
	var hm: String = str(eq.get("helmet", ""))
	if hm != "":
		var ho := Node3D.new()
		ho.name = "EQ_helmet"
		body.add_child(ho)
		var bc := Color(0.75, 0.52, 0.22)
		if hm == "yelmo_forja":
			bc = Color(0.42, 0.3, 0.2)
		_sph(ho, Vector3(0, 1.93, 0.0), 0.3, bc, Vector3(1.0, 0.85, 1.05), 0.3, 0.8)
		_box(ho, Vector3(0, 1.84, -0.3), Vector3(0.05, 0.2, 0.03), bc, Vector3.ZERO, 0.3, 0.8)
		_box(ho, Vector3(-0.285, 1.78, -0.04), Vector3(0.05, 0.28, 0.2), bc, Vector3.ZERO, 0.3, 0.8)
		_box(ho, Vector3(0.285, 1.78, -0.04), Vector3(0.05, 0.28, 0.2), bc, Vector3.ZERO, 0.3, 0.8)
		if hm == "yelmo_forja":
			_box(ho, Vector3(0, 2.2, 0.0), Vector3(0.07, 0.22, 0.46), Color(1.0, 0.5, 0.15), Vector3.ZERO, 0.3, 0.0)
		else:
			_box(ho, Vector3(0, 2.18, 0.0), Vector3(0.06, 0.16, 0.4), Color(0.65, 0.15, 0.12))
	var ar: String = str(eq.get("armor", ""))
	if ar != "":
		var ao := Node3D.new()
		ao.name = "EQ_armor"
		body.add_child(ao)
		if ar == "peto_bronce":
			var br := Color(0.72, 0.5, 0.22)
			_box(ao, Vector3(0, 1.2, -0.01), Vector3(0.74, 0.66, 0.44), br, Vector3.ZERO, 0.3, 0.8)
			_box(ao, Vector3(0, 1.2, -0.23), Vector3(0.5, 0.5, 0.03), Color(0.8, 0.6, 0.28), Vector3.ZERO, 0.3, 0.85)
			_box(ao, Vector3(-0.42, 1.52, 0), Vector3(0.22, 0.12, 0.46), br, Vector3.ZERO, 0.3, 0.8)
			_box(ao, Vector3(0.42, 1.52, 0), Vector3(0.22, 0.12, 0.46), br, Vector3.ZERO, 0.3, 0.8)
			for k in 6:
				_box(ao, Vector3(-0.3 + 0.12 * float(k), 0.78, -0.05), Vector3(0.1, 0.3, 0.44), Color(0.5, 0.18, 0.14))
			_box(ao, Vector3(0, 0.95, -0.23), Vector3(0.74, 0.06, 0.03), Color(0.3, 0.2, 0.1))
			return
		var fur := Color(0.62, 0.46, 0.3)
		_box(ao, Vector3(0, 1.22, -0.01), Vector3(0.7, 0.62, 0.41), fur)
		_box(ao, Vector3(0, 1.5, 0), Vector3(0.74, 0.1, 0.44), Color(0.9, 0.86, 0.78))
		for k in 5:
			_box(ao, Vector3(-0.26 + 0.13 * float(k), 0.9, -0.0), Vector3(0.1, 0.12, 0.43), Color(0.85, 0.8, 0.7))
		_box(ao, Vector3(0, 1.0, -0.215), Vector3(0.5, 0.05, 0.02), Color(0.3, 0.2, 0.1))


# Cíclope: torso y brazos desnudos, taparrabos de cuero, muy corpulento.
static func cyclops_model(col: Color) -> Node3D:
	var skin: Color = Color(0.82, 0.56, 0.4).lerp(col, 0.18)
	return build(skin, skin.darkened(0.04), skin, Color(0.14, 0.09, 0.06), "short", false, Color(0.35, 0.24, 0.14), {"loincloth": col.darkened(0.25).lerp(Color(0.5, 0.35, 0.2), 0.5), "bulk": 1.38, "sandals": true, "bare_arms": true, "beard": Color(0.14, 0.09, 0.06), "mouth": "flat", "brow_tilt": -12.0})
