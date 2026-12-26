extends RefCounted

# Modelos de monstruos para el mundo (miran hacia -Z).


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


static func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 3
	return c


static func _cone(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	return c


static func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 8
	return c


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func height(kind: String) -> float:
	if kind == "jabali":
		return 1.9
	if kind == "lobo":
		return 1.8
	if kind == "campe":
		return 4.2
	if kind == "cangrejo":
		return 1.4
	if kind == "medusa":
		return 2.2
	if kind == "golem":
		return 3.9
	if kind == "talos":
		return 4.4
	if kind == "cangrejo_rey":
		return 3.4
	if kind == "nereo":
		return 4.6
	return 3.6


static func _quad(root: Node3D, fur: Color, dark: Color, body_len: float, body_r: float, leg_h: float, stance_x: float, stance_z: float) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var leg := Node3D.new()
			leg.name = "Leg" + ("F" if sz < 0.0 else "B") + ("L" if sx < 0.0 else "R")
			leg.position = Vector3(sx * stance_x, leg_h + 0.05, sz * stance_z)
			root.add_child(leg)
			_part(leg, _cyl(0.1, 0.07, leg_h), Vector3(0, -leg_h * 0.5, 0), fur)
			_part(leg, _box(0.15, 0.1, 0.2), Vector3(0, -leg_h, -0.03), dark)


static func build(kind: String, col: Color) -> Node3D:
	var root := Node3D.new()
	if kind == "jabali":
		var fur: Color = col
		var dark: Color = col.darkened(0.45)
		var body := Node3D.new()
		body.name = "Beast"
		root.add_child(body)
		_quad(body, fur, dark, 1.4, 0.45, 0.42, 0.24, 0.5)
		_part(body, _cap(0.5, 1.5), Vector3(0, 0.88, 0.0), fur, Vector3(90, 0, 0))
		_part(body, _sph(0.52), Vector3(0, 0.92, -0.45), fur.lightened(0.05))
		_part(body, _sph(0.42), Vector3(0, 0.82, 0.55), fur.darkened(0.08))
		# cabeza y hocico
		_part(body, _sph(0.36), Vector3(0, 0.82, -0.98), fur.darkened(0.1))
		_part(body, _cyl(0.17, 0.2, 0.42), Vector3(0, 0.68, -1.3), Color(0.55, 0.38, 0.33), Vector3(90, 0, 0))
		_part(body, _sph(0.06), Vector3(-0.07, 0.7, -1.52), Color(0.1, 0.06, 0.06))
		_part(body, _sph(0.06), Vector3(0.07, 0.7, -1.52), Color(0.1, 0.06, 0.06))
		for sx2 in [-1.0, 1.0]:
			var s2: float = sx2
			_part(body, _cone(0.07, 0.42), Vector3(s2 * 0.17, 0.6, -1.4), Color(0.95, 0.92, 0.8), Vector3(-50, 0, s2 * 25.0))
			_part(body, _cone(0.1, 0.3), Vector3(s2 * 0.24, 1.18, -0.88), dark, Vector3(0, 0, -s2 * 20.0))
			_part(body, _sph(0.045), Vector3(s2 * 0.18, 0.92, -1.15), Color(1.0, 0.2, 0.1))
		# crin de cerdas
		for k in 7:
			_part(body, _cone(0.07, 0.3), Vector3(0, 1.42 - absf(float(k) - 3.0) * 0.03, -0.7 + float(k) * 0.22), dark, Vector3(-8, 0, 0))
		_part(body, _cyl(0.04, 0.02, 0.4), Vector3(0, 1.05, 0.98), dark, Vector3(-40, 0, 0))
		return root
	if kind == "lobo":
		var fur2: Color = col
		var dark2: Color = col.darkened(0.4)
		var belly: Color = col.lightened(0.35)
		var b2 := Node3D.new()
		b2.name = "Beast"
		root.add_child(b2)
		_quad(b2, fur2, dark2, 1.3, 0.3, 0.5, 0.17, 0.46)
		_part(b2, _cap(0.34, 1.5), Vector3(0, 0.92, 0.0), fur2, Vector3(90, 0, 0))
		_part(b2, _sph(0.36), Vector3(0, 1.0, -0.4), fur2.lightened(0.1), Vector3(1.0, 1.05, 1.1))
		_part(b2, _cap(0.2, 0.9), Vector3(0, 0.78, -0.1), belly, Vector3(90, 0, 0))
		_part(b2, _sph(0.27), Vector3(0, 1.1, -0.92), fur2.lightened(0.05))
		_part(b2, _box(0.2, 0.17, 0.4), Vector3(0, 1.02, -1.2), fur2.darkened(0.15))
		_part(b2, _sph(0.05), Vector3(0, 1.06, -1.4), Color(0.05, 0.04, 0.04))
		_part(b2, _box(0.18, 0.03, 0.3), Vector3(0, 0.94, -1.17), Color(0.9, 0.35, 0.35))
		for sx3 in [-1.0, 1.0]:
			var s3: float = sx3
			_part(b2, _cone(0.09, 0.3), Vector3(s3 * 0.14, 1.42, -0.84), fur2.darkened(0.1), Vector3(0, 0, -s3 * 12.0))
			_part(b2, _sph(0.04), Vector3(s3 * 0.11, 1.17, -1.1), Color(1.0, 0.75, 0.1))
			_part(b2, _cone(0.018, 0.1), Vector3(s3 * 0.06, 0.93, -1.3), Color(1, 1, 0.95), Vector3(180, 0, 0))
		# cola poblada
		_part(b2, _cap(0.13, 0.7), Vector3(0, 0.95, 0.95), fur2.darkened(0.15), Vector3(-50, 0, 0))
		_part(b2, _sph(0.1), Vector3(0, 0.7, 1.2), Color(0.9, 0.88, 0.85))
		for k2 in 5:
			_part(b2, _cone(0.07, 0.24), Vector3(0, 1.34 - absf(float(k2) - 2.0) * 0.03, -0.55 + float(k2) * 0.28), dark2, Vector3(-10, 0, 0))
		return root
	if kind == "campe":
		# Campe, carcelera: cuerpo de serpiente con escamas, cuatro patas, cuernos y cola con aguijon
		var sc: Color = col
		var scd: Color = col.darkened(0.45)
		var body3 := Node3D.new()
		body3.name = "Beast"
		root.add_child(body3)
		for k in 9:
			var t: float = float(k) / 8.0
			var r: float = 0.75 - 0.35 * t
			_part(body3, _sph(r), Vector3(sin(t * 3.0) * 0.55, 0.85 + 0.15 * sin(t * 5.0), 0.2 + t * 2.4), sc.lerp(scd, t * 0.6), Vector3(1.0, 0.9, 1.3))
			_part(body3, _cone(r * 0.4, r * 0.9), Vector3(sin(t * 3.0) * 0.55, 1.5 + 0.15 * sin(t * 5.0) - t * 0.35, 0.2 + t * 2.4), Color(0.85, 0.75, 0.55))
		_part(body3, _cone(0.22, 1.1), Vector3(sin(3.0) * 0.55, 1.0, 3.1), Color(0.8, 0.2, 0.15), Vector3(75, 0, 0))
		_part(body3, _sph(0.14), Vector3(sin(3.0) * 0.55, 0.95, 3.7), Color(0.95, 0.4, 0.2))
		_part(body3, _cap(0.6, 1.6), Vector3(0, 1.3, -0.5), sc, Vector3(70, 0, 0))
		_part(body3, _sph(0.52), Vector3(0, 2.0, -1.05), sc.lightened(0.1), Vector3(1.0, 0.9, 1.2))
		_part(body3, _box(0.5, 0.35, 0.8), Vector3(0, 1.9, -1.65), sc.darkened(0.15))
		_part(body3, _box(0.46, 0.08, 0.6), Vector3(0, 1.68, -1.6), Color(0.9, 0.4, 0.3))
		for sx5 in [-1.0, 1.0]:
			var s5: float = sx5
			_part(body3, _cone(0.1, 0.95), Vector3(s5 * 0.35, 2.7, -0.8), Color(0.9, 0.85, 0.7), Vector3(-25, 0, -s5 * 28.0))
			_part(body3, _sph(0.08), Vector3(s5 * 0.28, 2.1, -1.45), Color(1.0, 0.75, 0.1))
			_part(body3, _cone(0.05, 0.2), Vector3(s5 * 0.14, 1.65, -1.95), Color(1, 1, 0.95), Vector3(180, 0, 0))
			for sz5 in [-0.1, 1.2]:
				var leg3 := Node3D.new()
				leg3.name = "Leg" + ("F" if sz5 < 0.0 else "B") + ("L" if s5 < 0.0 else "R")
				leg3.position = Vector3(s5 * 0.7, 0.9, sz5)
				body3.add_child(leg3)
				_part(leg3, _cyl(0.22, 0.14, 0.85), Vector3(s5 * 0.15, -0.4, 0), scd, Vector3(0, 0, s5 * 12.0))
				_part(leg3, _box(0.4, 0.14, 0.5), Vector3(s5 * 0.25, -0.85, -0.1), Color(0.2, 0.15, 0.12))
		return root
	if kind == "golem":
		# Golem de brea: gigante de pez negro con grietas incandescentes y goteras
		var tar: Color = Color(0.1, 0.09, 0.1)
		var tar2: Color = Color(0.2, 0.17, 0.16)
		var glow: Color = Color(1.0, 0.5, 0.1)
		var gb := Node3D.new()
		gb.name = "Beast"
		root.add_child(gb)
		_part(gb, _sph(1.0), Vector3(0, 1.9, 0), tar, Vector3(1.3, 1.45, 1.05))
		_part(gb, _sph(0.8), Vector3(0, 1.0, 0.1), tar2, Vector3(1.2, 1.0, 1.0))
		_part(gb, _sph(0.55), Vector3(0, 3.2, -0.15), tar2)
		_part(gb, _sph(0.1), Vector3(-0.2, 3.25, -0.62), glow)
		_part(gb, _sph(0.1), Vector3(0.2, 3.25, -0.62), glow)
		_part(gb, _box(0.45, 0.07, 0.1), Vector3(0, 3.0, -0.62), glow)
		for k in 5:
			_part(gb, _box(0.06, 0.5 + float(k % 2) * 0.35, 0.05), Vector3(-0.7 + float(k) * 0.35, 2.0 + float(k % 3) * 0.2, -0.95), glow, Vector3(0, 0, -20.0 + float(k) * 10.0))
		for sx6 in [-1.0, 1.0]:
			var s6: float = sx6
			_part(gb, _cap(0.38, 2.0), Vector3(s6 * 1.45, 1.9, -0.1), tar, Vector3(0, 0, s6 * 12.0))
			_part(gb, _sph(0.62), Vector3(s6 * 1.75, 0.85, -0.1), tar2)
			_part(gb, _cone(0.12, 0.8), Vector3(s6 * 1.75, 0.3, -0.1), tar, Vector3(180, 0, 0))
			_part(gb, _cone(0.16, 0.9), Vector3(s6 * 0.7, 0.35, 0.1), tar, Vector3(180, 0, 0))
			_part(gb, _sph(0.4), Vector3(s6 * 0.55, 0.3, 0.0), tar)
		return root
	if kind == "talos":
		# Talos: gigante de bronce, con un clavo en el tobillo y ojos de fragua
		var br: Color = Color(0.72, 0.46, 0.2)
		var br2: Color = Color(0.5, 0.3, 0.14)
		var gl: Color = Color(1.0, 0.55, 0.15)
		var tb := Node3D.new()
		tb.name = "Beast"
		root.add_child(tb)
		for sx7 in [-1.0, 1.0]:
			var s7: float = sx7
			_part(tb, _cap(0.34, 1.9), Vector3(s7 * 0.5, 1.0, 0), br2)
			_part(tb, _box(0.6, 0.25, 0.9), Vector3(s7 * 0.5, 0.12, -0.15), br)
			_part(tb, _cap(0.3, 1.8), Vector3(s7 * 1.35, 2.7, -0.05), br, Vector3(0, 0, s7 * 10.0))
			_part(tb, _sph(0.42), Vector3(s7 * 1.45, 1.55, -0.05), br2)
			_part(tb, _sph(0.3), Vector3(s7 * 1.05, 3.55, 0), br)
		_part(tb, _box(1.9, 1.8, 1.1), Vector3(0, 2.7, 0), br)
		_part(tb, _box(1.3, 0.7, 0.9), Vector3(0, 1.7, 0), br2)
		_part(tb, _sph(0.52), Vector3(0, 3.85, -0.05), br)
		_part(tb, _box(0.14, 0.5, 0.9), Vector3(0, 4.35, 0), gl.darkened(0.3))
		_part(tb, _sph(0.07), Vector3(-0.2, 3.9, -0.48), gl)
		_part(tb, _sph(0.07), Vector3(0.2, 3.9, -0.48), gl)
		_part(tb, _box(0.5, 0.35, 0.05), Vector3(0, 2.75, -0.56), gl)
		_part(tb, _cyl(0.07, 0.07, 0.5), Vector3(0.5, 0.35, 0.3), Color(0.25, 0.22, 0.2), Vector3(90, 0, 0))
		return root
	if kind == "nereo":
		# Nereo, el Viejo del Mar: gigante sereno de piel verdemar, barba blanca y baston de coral
		var nk: Color = col
		var nw: Color = Color(0.92, 0.95, 0.96)
		var nkl: Color = Color(0.2, 0.45, 0.38)
		var nco: Color = Color(0.95, 0.5, 0.4)
		var nb := Node3D.new()
		nb.name = "Beast"
		root.add_child(nb)
		for sxn in [-1.0, 1.0]:
			var sn: float = sxn
			_part(nb, _cap(0.32, 1.9), Vector3(sn * 0.5, 1.0, 0), nkl)
			_part(nb, _box(0.55, 0.22, 0.85), Vector3(sn * 0.5, 0.11, -0.15), nk.darkened(0.2))
			_part(nb, _cap(0.28, 1.8), Vector3(sn * 1.3, 2.7, -0.05), nk, Vector3(0, 0, sn * 10.0))
			_part(nb, _sph(0.34), Vector3(sn * 1.4, 1.65, -0.05), nk.darkened(0.1))
			_part(nb, _sph(0.5), Vector3(sn * 1.05, 3.55, 0), nco)
		_part(nb, _box(1.7, 1.9, 1.0), Vector3(0, 2.7, 0), nkl)
		_part(nb, _box(1.3, 0.8, 0.9), Vector3(0, 1.7, 0), nkl.darkened(0.2))
		_part(nb, _sph(0.5), Vector3(0, 3.8, -0.05), nk)
		_part(nb, _cap(0.4, 1.3), Vector3(0, 3.0, -0.55), nw, Vector3(0, 0, 0))
		_part(nb, _sph(0.07), Vector3(-0.18, 3.88, -0.46), Color(0.1, 0.15, 0.2))
		_part(nb, _sph(0.07), Vector3(0.18, 3.88, -0.46), Color(0.1, 0.15, 0.2))
		for kk in 5:
			_part(nb, _cone(0.1, 0.55), Vector3((float(kk) - 2.0) * 0.2, 4.4, -0.05), nco, Vector3(0, 0, (float(kk) - 2.0) * 10.0))
		_part(nb, _cyl(0.06, 0.08, 4.2), Vector3(-1.75, 2.1, -0.6), Color(0.85, 0.5, 0.4))
		_part(nb, _sph(0.3), Vector3(-1.75, 4.3, -0.6), Color(0.5, 0.95, 0.9))
		return root
	if kind == "cangrejo_rey":
		var kr: Color = col
		var kd: Color = col.darkened(0.35)
		var kb := Node3D.new()
		kb.name = "Beast"
		root.add_child(kb)
		_part(kb, _sph(0.65), Vector3(0, 0.6, 0), kr, Vector3(1.4, 0.75, 1.1))
		_part(kb, _sph(0.12), Vector3(-0.24, 1.05, -0.45), Color(0.1, 0.1, 0.1))
		_part(kb, _sph(0.12), Vector3(0.24, 1.05, -0.45), Color(0.1, 0.1, 0.1))
		for kc in 5:
			_part(kb, _cone(0.1, 0.4), Vector3((float(kc) - 2.0) * 0.2, 1.3, 0.0), Color(1.0, 0.85, 0.3), Vector3(0, 0, (float(kc) - 2.0) * 12.0))
		_part(kb, _box(1.0, 0.1, 0.25), Vector3(0, 1.12, 0.0), Color(1.0, 0.85, 0.3))
		for sxk in [-1.0, 1.0]:
			var sk2: float = sxk
			_part(kb, _cap(0.18, 0.8), Vector3(sk2 * 1.0, 0.65, -0.6), kd, Vector3(60, 0, sk2 * 40.0))
			_part(kb, _sph(0.42), Vector3(sk2 * 1.3, 0.8, -1.1), kr, Vector3(1.0, 0.8, 1.3))
			_part(kb, _cone(0.2, 0.55), Vector3(sk2 * 1.3, 0.8, -1.5), kd, Vector3(-90, 0, 0))
			for k in 3:
				_part(kb, _cap(0.06, 0.7), Vector3(sk2 * 0.8, 0.2, 0.2 - float(k) * 0.28), kd, Vector3(0, 0, sk2 * 60.0))
		return root
	if kind == "cangrejo":
		var cr: Color = col
		var cd: Color = col.darkened(0.35)
		var cb := Node3D.new()
		cb.name = "Beast"
		root.add_child(cb)
		_part(cb, _sph(0.6), Vector3(0, 0.55, 0), cr, Vector3(1.3, 0.7, 1.0))
		_part(cb, _sph(0.12), Vector3(-0.22, 0.95, -0.4), Color(0.1, 0.1, 0.1))
		_part(cb, _sph(0.12), Vector3(0.22, 0.95, -0.4), Color(0.1, 0.1, 0.1))
		for sx8 in [-1.0, 1.0]:
			var s8: float = sx8
			_part(cb, _cap(0.16, 0.7), Vector3(s8 * 0.9, 0.6, -0.55), cd, Vector3(60, 0, s8 * 40.0))
			_part(cb, _sph(0.3), Vector3(s8 * 1.15, 0.7, -0.95), cr, Vector3(1.0, 0.8, 1.3))
			_part(cb, _cone(0.14, 0.4), Vector3(s8 * 1.15, 0.7, -1.25), cd, Vector3(-90, 0, 0))
			for k in 3:
				_part(cb, _cap(0.05, 0.6), Vector3(s8 * 0.7, 0.2, 0.2 - float(k) * 0.25), cd, Vector3(0, 0, s8 * 60.0))
		return root
	if kind == "medusa":
		var md: Color = col
		var mb := Node3D.new()
		mb.name = "Beast"
		mb.position = Vector3(0, 0.6, 0)
		root.add_child(mb)
		_part(mb, _sph(0.7), Vector3(0, 1.0, 0), Color(md.r, md.g, md.b), Vector3(1.1, 0.75, 1.1))
		_part(mb, _sph(0.4), Vector3(0, 1.1, 0), md.lightened(0.5), Vector3(1.0, 0.8, 1.0))
		_part(mb, _sph(0.07), Vector3(-0.2, 0.9, -0.55), Color(0.1, 0.1, 0.25))
		_part(mb, _sph(0.07), Vector3(0.2, 0.9, -0.55), Color(0.1, 0.1, 0.25))
		for k in 6:
			var a: float = float(k) * TAU / 6.0
			_part(mb, _cyl(0.04, 0.07, 1.1), Vector3(cos(a) * 0.38, 0.35, sin(a) * 0.38), md.lightened(0.25), Vector3(cos(a) * 8.0, 0, sin(a) * 8.0))
		return root
	if kind == "satiro":
		var fur: Color = Color(0.45, 0.28, 0.17)
		var skin: Color = Color(0.82, 0.6, 0.42)
		for sx in [-1.0, 1.0]:
			var s: float = sx
			_part(root, _cyl(0.1, 0.15, 0.85), Vector3(s * 0.22, 0.5, 0.05), fur, Vector3(-8, 0, 0))
			_part(root, _box(0.2, 0.12, 0.3), Vector3(s * 0.22, 0.06, -0.02), Color(0.15, 0.1, 0.08))
			_part(root, _cap(0.11, 0.7), Vector3(s * 0.52, 1.35, -0.05), skin, Vector3(0, 0, s * 18.0))
		_part(root, _cap(0.38, 1.1), Vector3(0, 1.3, 0), skin)
		_part(root, _sph(0.4), Vector3(0, 0.95, 0.05), col)
		_part(root, _sph(0.3), Vector3(0, 2.05, 0), skin)
		_part(root, _cone(0.14, 0.4), Vector3(0, 1.78, -0.24), fur, Vector3(180, 0, 0))
		for sx2 in [-1.0, 1.0]:
			var s2: float = sx2
			_part(root, _cone(0.08, 0.5), Vector3(s2 * 0.2, 2.45, 0.02), Color(0.92, 0.88, 0.75), Vector3(0, 0, -s2 * 22.0))
			_part(root, _cone(0.07, 0.3), Vector3(s2 * 0.34, 2.08, 0.03), skin, Vector3(0, 0, -s2 * 80.0))
			_part(root, _sph(0.045), Vector3(s2 * 0.12, 2.1, -0.26), Color(1.0, 0.2, 0.1))
		_part(root, _cone(0.08, 0.3), Vector3(0, 0.9, 0.42), fur, Vector3(-60, 0, 0))
		return root
	# Arpia (y Aelo): cuerpo con plumas, alas y garras. Vuela un poco por encima del suelo.
	var fly := Node3D.new()
	fly.name = "Fly"
	fly.position = Vector3(0, 0.9, 0)
	root.add_child(fly)
	var dark: Color = col.darkened(0.3)
	var light: Color = col.lightened(0.3)
	_part(fly, _cap(0.32, 1.3), Vector3(0, 1.0, 0), col)
	_part(fly, _sph(0.34), Vector3(0, 0.75, -0.08), light)
	_part(fly, _sph(0.26), Vector3(0, 1.85, 0), Color(0.86, 0.66, 0.52))
	_part(fly, _cone(0.09, 0.3), Vector3(0, 1.8, -0.3), Color(0.95, 0.8, 0.3), Vector3(-90, 0, 0))
	for sx3 in [-1.0, 1.0]:
		var s3: float = sx3
		_part(fly, _sph(0.045), Vector3(s3 * 0.1, 1.9, -0.22), Color(1.0, 0.15, 0.1))
		_part(fly, _cone(0.1, 0.5), Vector3(s3 * 0.14, 2.2, 0.05), dark, Vector3(0, 0, -s3 * 25.0))
		_part(fly, _cone(0.06, 0.4), Vector3(s3 * 0.14, 0.35, -0.08), Color(0.9, 0.75, 0.3), Vector3(180, 0, 0))
		var wing := Node3D.new()
		wing.name = "Wing" + ("L" if s3 < 0.0 else "R")
		wing.position = Vector3(s3 * 0.3, 1.45, 0.05)
		fly.add_child(wing)
		_part(wing, _box(1.3, 0.05, 0.75), Vector3(s3 * 0.65, 0.0, 0.0), dark)
		for k in 4:
			_part(wing, _cone(0.09, 0.55), Vector3(s3 * (0.4 + float(k) * 0.3), -0.02, 0.5), light, Vector3(90, 0, 0))
	_part(fly, _cone(0.18, 0.7), Vector3(0, 0.35, 0.32), dark, Vector3(-150, 0, 0))
	return root
