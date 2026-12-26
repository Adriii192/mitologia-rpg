extends RefCounted

const Companion = preload("res://companion.gd")
const Quality = preload("res://quality.gd")
const Campfx = preload("res://campfx.gd")
const Tex = preload("res://textures.gd")
const State = preload("res://state.gd")
const Nature = preload("res://nature.gd")
const Forest = preload("res://forest.gd")
const BeachFx = preload("res://beachfx.gd")
const Fx = preload("res://fx.gd")


static func mat(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


static func tbox(root: Node3D, pos: Vector3, size: Vector3, tex_name: String, tint: Color = Color(1, 1, 1), tile: float = 2.5) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Tex.mat(tex_name, tint, tile)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	root.add_child(body)


static func tdeco(root: Node3D, pos: Vector3, size: Vector3, tex_name: String, tint: Color = Color(1, 1, 1), tile: float = 2.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Tex.mat(tex_name, tint, tile)
	mi.position = pos
	root.add_child(mi)
	return mi


static func box(root: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(color)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	root.add_child(body)


static func cylinder(root: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = mat(color)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	body.add_child(cs)
	root.add_child(body)


static func tag(_root: Node3D, _pos: Vector3, _text: String) -> void:
	# Ya no se muestran nombres flotando sobre nada.
	pass


static func environment(root: Node3D, bg: Color, ambient: Color, ambient_energy: float, sun_energy: float, sun_color: Color) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = sun_energy
	sun.light_color = sun_color
	sun.shadow_enabled = true
	root.add_child(sun)
	Quality.apply(env, sun)
	return env


static func portal(root: Node3D, pos: Vector3, target: String, label: String, color: Color) -> void:
	var p := Node3D.new()
	p.position = pos
	p.add_to_group("portals")
	p.set_meta("target", target)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.6
	cm.bottom_radius = 1.6
	cm.height = 0.1
	mi.mesh = cm
	mi.material_override = mat(color, 2.0)
	mi.position = Vector3(0, 0.05, 0)
	p.add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.5
	light.omni_range = 6.0
	light.position = Vector3(0, 1.0, 0)
	p.add_child(light)
	tag(p, Vector3(0, 2.6, 0), label)
	root.add_child(p)


static func _place(root: Node3D, pts: Array, color: Color) -> void:
	for p in pts:
		var v: Vector3 = p
		tbox(root, v - Vector3(0, 0.3, 0), Vector3(3, 0.6, 3), "rock", Color(1, 1, 1), 2.0)


static func flame(root: Node3D) -> void:
	var outer := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.6
	cm.height = 1.4
	outer.mesh = cm
	outer.material_override = mat(Color(1.0, 0.45, 0.1), 3.0)
	outer.position = Vector3(0, 1.2, 0)
	root.add_child(outer)
	var inner := MeshInstance3D.new()
	var cm2 := CylinderMesh.new()
	cm2.top_radius = 0.0
	cm2.bottom_radius = 0.3
	cm2.height = 0.9
	inner.mesh = cm2
	inner.material_override = mat(Color(1.0, 0.85, 0.3), 4.0)
	inner.position = Vector3(0, 1.0, 0)
	root.add_child(inner)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 3.0
	light.omni_range = 18.0
	light.shadow_enabled = true
	light.position = Vector3(0, 1.8, 0)
	root.add_child(light)
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", 2.2, 0.18)
	tw.tween_property(light, "light_energy", 3.3, 0.22)


static func log_seat(root: Node3D, pos: Vector3, yaw_deg: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = Vector3(0, yaw_deg, 0)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.28
	cm.bottom_radius = 0.28
	cm.height = 2.2
	mi.mesh = cm
	mi.rotation_degrees = Vector3(0, 0, 90)
	mi.material_override = mat(Color(0.4, 0.27, 0.15))
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.28
	shape.height = 2.2
	cs.shape = shape
	cs.rotation_degrees = Vector3(0, 0, 90)
	body.add_child(cs)
	root.add_child(body)


static func Zones_interact_tent(root: Node3D) -> void:
	interact(root, Vector3(-8, 0, -2.0), "tent", "tent", "TIENDA", "")


# Tienda del campamento. lv 0 = rota; 1-4 = cada vez mejor.
static func camp_tent(root: Node3D, lv: int) -> void:
	var old: Node = root.get_node_or_null("Tent")
	if old != null:
		root.remove_child(old)
		old.queue_free()
	var t := Node3D.new()
	t.name = "Tent"
	t.position = Vector3(-8, 0, -6)
	root.add_child(t)
	var sizes: Array = [Vector3(3.4, 2.2, 4.2), Vector3(4.0, 3.0, 5.0), Vector3(4.6, 3.4, 5.6), Vector3(5.2, 3.8, 6.2), Vector3(5.8, 4.2, 6.8)]
	var cols: Array = [Color(0.45, 0.4, 0.33), Color(0.75, 0.6, 0.35), Color(0.8, 0.45, 0.35), Color(0.85, 0.3, 0.3), Color(0.9, 0.75, 0.3)]
	if lv >= 3:
		_camp_house(t, lv)
		return
	var sz: Vector3 = sizes[lv]
	var body := StaticBody3D.new()
	body.position = Vector3(0, sz.y * 0.5, 0)
	if lv == 0:
		body.rotation_degrees = Vector3(0, 0, 9)
	var pm := PrismMesh.new()
	pm.size = sz
	var tmi := MeshInstance3D.new()
	tmi.mesh = pm
	tmi.material_override = mat(cols[lv])
	body.add_child(tmi)
	var tcs := CollisionShape3D.new()
	tcs.shape = pm.create_convex_shape()
	body.add_child(tcs)
	t.add_child(body)
	var front: float = sz.z * 0.5
	if lv == 0:
		deco_box(t, Vector3(2.4, 0.15, 3.2), Vector3(0.12, 0.12, 3.0), Color(0.35, 0.24, 0.14), Vector3(0, 40, 4))
		deco_box(t, Vector3(-1.8, 0.1, 2.8), Vector3(1.1, 0.05, 0.8), Color(0.5, 0.45, 0.38), Vector3(0, 20, 0))
		tag(t, Vector3(0, sz.y + 1.4, 0), "Tienda rota")
		return
	deco_box(t, Vector3(0, sz.y * 0.36, front + 0.03), Vector3(sz.x * 0.32, sz.y * 0.7, 0.06), Color(0.12, 0.09, 0.07))
	deco_box(t, Vector3(-sz.x * 0.2, sz.y * 0.36, front + 0.06), Vector3(sz.x * 0.14, sz.y * 0.72, 0.05), cols[lv].darkened(0.2), Vector3(0, 0, 4))
	deco_box(t, Vector3(sz.x * 0.2, sz.y * 0.36, front + 0.06), Vector3(sz.x * 0.14, sz.y * 0.72, 0.05), cols[lv].darkened(0.2), Vector3(0, 0, -4))
	for sx in [-1.0, 1.0]:
		var s: float = sx
		deco_box(t, Vector3(s * (sz.x * 0.5 + 0.5), 0.15, front + 0.4), Vector3(0.12, 0.3, 0.12), Color(0.4, 0.28, 0.16))
	deco_box(t, Vector3(0.9, 0.5, front * 0.3), Vector3(0.7, 0.2, 0.3), Color(0.8, 0.7, 0.35), Vector3(0, 0, 0))
	if lv >= 2:
		deco_box(t, Vector3(0, sz.y + 0.9, 0), Vector3(0.1, 1.8, 0.1), Color(0.4, 0.28, 0.16))
		deco_box(t, Vector3(0.45, sz.y + 1.5, 0), Vector3(0.9, 0.5, 0.05), Color(0.85, 0.2, 0.2))
		deco_box(t, Vector3(0, 0.03, front + 1.1), Vector3(2.2, 0.05, 1.6), Color(0.7, 0.2, 0.2))
	if lv >= 3:
		for sx in [-1.0, 1.0]:
			var s2: float = sx
			deco_box(t, Vector3(s2 * (sz.x * 0.5 + 0.9), 0.9, front + 0.9), Vector3(0.1, 1.8, 0.1), Color(0.4, 0.28, 0.16))
			deco_box(t, Vector3(s2 * (sz.x * 0.5 + 0.9), 1.9, front + 0.9), Vector3(0.3, 0.3, 0.3), Color(1.0, 0.8, 0.4), Vector3.ZERO, 3.0)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.8, 0.5)
			l.light_energy = 0.9
			l.omni_range = 6.0
			l.position = Vector3(s2 * (sz.x * 0.5 + 0.9), 2.0, front + 0.9)
			t.add_child(l)
	if lv >= 4:
		deco_box(t, Vector3(0, 0.04, front + 1.1), Vector3(3.2, 0.07, 2.2), Color(0.9, 0.75, 0.25))
		for sx in [-1.0, 1.0]:
			var s3: float = sx
			deco_box(t, Vector3(s3 * (sz.x * 0.5 + 0.2), sz.y * 0.5, 0), Vector3(0.08, sz.y * 0.9, sz.z * 0.9), Color(0.95, 0.85, 0.4), Vector3.ZERO, 0.6)
	tag(t, Vector3(0, sz.y + 2.6, 0), "Tienda (nivel %d)" % lv)


# Niveles 3 y 4 de la tienda: casa de madera y posada de dos plantas
static func _camp_house(t: Node3D, lv: int) -> void:
	var inn: bool = lv >= 4
	var w: float = 9.0 if inn else 6.4
	var d: float = 7.0 if inn else 6.0
	var h1: float = 3.4 if inn else 3.2
	var front: float = d * 0.5
	tbox(t, Vector3(0, h1 * 0.5, 0), Vector3(w, h1, d), "wood", Color(0.9, 0.82, 0.7) if inn else Color(0.78, 0.6, 0.42), 2.0)
	var top: float = h1
	if inn:
		tbox(t, Vector3(0, h1 + 1.5, 0), Vector3(w - 0.8, 3.0, d - 0.8), "wood", Color(0.7, 0.5, 0.34), 2.0)
		top = h1 + 3.0
		# balcon con barandilla
		deco_box(t, Vector3(0, h1 + 0.1, front + 0.5), Vector3(w - 0.6, 0.2, 1.2), Color(0.4, 0.28, 0.16))
		deco_box(t, Vector3(0, h1 + 0.8, front + 1.05), Vector3(w - 0.6, 0.12, 0.1), Color(0.4, 0.28, 0.16))
		for k in 7:
			deco_box(t, Vector3(-w * 0.5 + 0.6 + float(k) * (w - 1.2) / 6.0, h1 + 0.5, front + 1.05), Vector3(0.1, 0.8, 0.1), Color(0.4, 0.28, 0.16))
		for sx in [-1.0, 1.0]:
			var cx: float = sx
			deco_box(t, Vector3(cx * (w * 0.5 - 0.3), h1 * 0.5, front + 0.55), Vector3(0.35, h1, 0.35), Color(0.9, 0.85, 0.75))
	var rm := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(w + 1.0, 2.6 if inn else 2.2, d + 1.0)
	rm.mesh = pr
	rm.material_override = mat(Color(0.7, 0.3, 0.2))
	rm.position = Vector3(0, top + pr.size.y * 0.5, 0)
	t.add_child(rm)
	# puerta, ventanas calidas, chimenea
	deco_box(t, Vector3(0, 1.2, front + 0.03), Vector3(1.4, 2.4, 0.08), Color(0.2, 0.12, 0.08))
	deco_box(t, Vector3(0, 0.08, front + 0.5), Vector3(2.2, 0.16, 1.0), Color(0.5, 0.45, 0.4))
	for wx in ([-2.8, -1.7, 1.7, 2.8] if inn else [-2.0, 2.0]):
		deco_box(t, Vector3(wx, 1.9, front + 0.03), Vector3(0.7, 0.8, 0.06), Color(1.0, 0.8, 0.45), Vector3.ZERO, 1.6)
		if inn:
			deco_box(t, Vector3(wx, h1 + 1.7, front - 0.4), Vector3(0.7, 0.8, 0.06), Color(1.0, 0.8, 0.45), Vector3.ZERO, 1.6)
	deco_box(t, Vector3(w * 0.3, top + 2.2, -d * 0.2), Vector3(0.7, 1.6, 0.7), Color(0.45, 0.42, 0.4))
	if inn:
		deco_box(t, Vector3(0, top + 3.6, 0), Vector3(0.1, 1.6, 0.1), Color(0.4, 0.28, 0.16))
		deco_box(t, Vector3(0.55, top + 4.0, 0), Vector3(1.0, 0.6, 0.05), Color(0.85, 0.2, 0.2))
	for sx in [-1.0, 1.0]:
		var s2: float = sx
		deco_box(t, Vector3(s2 * (w * 0.5 + 1.3), 0.9, front + 1.0), Vector3(0.1, 1.8, 0.1), Color(0.4, 0.28, 0.16))
		deco_box(t, Vector3(s2 * (w * 0.5 + 1.3), 1.9, front + 1.0), Vector3(0.3, 0.3, 0.3), Color(1.0, 0.8, 0.4), Vector3.ZERO, 3.0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.5)
	l.light_energy = 1.0
	l.omni_range = 8.0
	l.position = Vector3(0, 2.4, front + 1.5)
	t.add_child(l)


# Gran tienda de los cuatro: los tres cíclopes tras un mostrador
static func cyclops_hall(root: Node3D) -> void:
	var h := Node3D.new()
	h.name = "CyclopsHall"
	h.position = Vector3(13.5, 0, 2.0)
	root.add_child(h)
	deco_box(h, Vector3(0, 0.06, 0), Vector3(9.0, 0.12, 15.0), Color(0.45, 0.35, 0.26))
	deco_box(h, Vector3(0.6, 0.14, 0), Vector3(5.0, 0.03, 10.0), Color(0.62, 0.2, 0.16))
	tbox(h, Vector3(4.3, 2.7, 0), Vector3(0.4, 5.4, 15.0), "wood", Color(0.6, 0.45, 0.32), 2.0)
	for sz in [-7.4, 7.4]:
		tbox(h, Vector3(0, 3.3, sz), Vector3(9.0, 6.6, 0.4), "wood", Color(0.58, 0.43, 0.3), 2.0)
	# techo a dos aguas
	for sgn in [1.0, -1.0]:
		var sg: float = sgn
		var rs := deco_box(h, Vector3(-2.25 * sg, 6.75, 0), Vector3(5.3, 0.3, 15.6), Color(0.55, 0.28, 0.2), Vector3(0, 0, 29.0 * sg))
		rs.name = "Roof"
	for pz in [-7.0, -3.5, 3.5, 7.0]:
		var pzz: float = pz
		deco_box(h, Vector3(-4.4, 2.9, pzz), Vector3(0.5, 5.8, 0.5), Color(0.38, 0.26, 0.15))
		wall(h, Vector3(-4.4, 1.5, pzz), Vector3(0.6, 3.0, 0.6))
	# mostrador
	tbox(h, Vector3(-1.5, 0.55, 0), Vector3(1.4, 1.1, 11.0), "wood", Color(0.75, 0.55, 0.38), 1.5)
	deco_box(h, Vector3(-1.5, 1.14, 0), Vector3(1.7, 0.12, 11.4), Color(0.35, 0.22, 0.13))
	for k in 9:
		var cc: Color = [Color(0.8, 0.3, 0.3), Color(0.3, 0.6, 0.85), Color(0.9, 0.75, 0.3)][k % 3]
		deco_box(h, Vector3(-1.5, 1.4, -4.6 + float(k) * 1.15), Vector3(0.28, 0.4, 0.28), cc, Vector3.ZERO, 0.4)
	# yunque y fragua
	box(h, Vector3(3.2, 0.5, -5.6), Vector3(0.9, 1.0, 0.9), Color(0.3, 0.3, 0.34))
	deco_box(h, Vector3(3.2, 1.15, -5.6), Vector3(1.7, 0.35, 0.8), Color(0.18, 0.18, 0.22))
	cylinder(h, Vector3(3.2, 0.7, 5.6), 1.0, 1.4, Color(0.3, 0.28, 0.28))
	deco_box(h, Vector3(3.2, 1.45, 5.6), Vector3(1.3, 0.2, 1.3), Color(1.0, 0.45, 0.1), Vector3.ZERO, 3.0)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.55, 0.25)
	fl.light_energy = 1.6
	fl.omni_range = 9.0
	fl.position = Vector3(3.0, 2.2, 5.0)
	h.add_child(fl)
	# armas y escudos en la pared del fondo
	for k in 6:
		var kk: float = float(k)
		deco_box(h, Vector3(4.0, 3.3, -6.0 + kk * 2.4), Vector3(0.1, 2.2, 0.22), Color(0.7, 0.72, 0.78), Vector3(0, 0, 0))
		deco_box(h, Vector3(4.0, 2.3, -6.0 + kk * 2.4), Vector3(0.12, 0.2, 0.7), Color(0.55, 0.35, 0.15))
	for k2 in 3:
		deco_box(h, Vector3(4.0, 4.6, -4.0 + float(k2) * 4.0), Vector3(0.12, 1.1, 1.1), Color(0.8, 0.6, 0.25), Vector3(0, 0, 0), 0.3)
	# barriles, cajas y estandarte
	for bz in [-6.4, -5.0, 6.4]:
		var bb: float = bz
		cylinder(h, Vector3(1.0, 0.55, bb), 0.45, 1.1, Color(0.5, 0.35, 0.22))
	tbox(h, Vector3(1.0, 0.45, 4.8), Vector3(1.0, 0.9, 1.0), "wood", Color(0.8, 0.6, 0.42), 1.0)
	deco_box(h, Vector3(-4.7, 5.0, 0), Vector3(0.08, 2.4, 2.2), Color(0.75, 0.2, 0.15))
	deco_box(h, Vector3(-4.76, 5.3, 0), Vector3(0.06, 0.6, 0.6), Color(1.0, 0.8, 0.3), Vector3.ZERO, 1.5)
	for lz in [-5.0, 5.0]:
		var lzz: float = lz
		deco_box(h, Vector3(-3.4, 4.4, lzz), Vector3(0.1, 0.8, 0.1), Color(0.2, 0.15, 0.1))
		deco_box(h, Vector3(-3.4, 3.9, lzz), Vector3(0.4, 0.4, 0.4), Color(1.0, 0.75, 0.35), Vector3.ZERO, 3.0)


# Taller de Cirbas
static func camp_workshop(root: Node3D) -> void:
	var w := Node3D.new()
	w.name = "Workshop"
	w.position = Vector3(-14.5, 0, 1.5)
	root.add_child(w)
	deco_box(w, Vector3(0, 0.05, 0), Vector3(6.4, 0.1, 8.0), Color(0.5, 0.4, 0.3))
	tbox(w, Vector3(-3.0, 1.7, 0), Vector3(0.3, 3.4, 8.0), "wood", Color(0.6, 0.45, 0.32), 2.0)
	deco_box(w, Vector3(0, 3.75, 0), Vector3(7.0, 0.25, 8.6), Color(0.5, 0.3, 0.2), Vector3(0, 0, 12))
	for pz in [-3.9, 3.9]:
		var pp: float = pz
		deco_box(w, Vector3(3.0, 1.9, pp), Vector3(0.3, 3.8, 0.3), Color(0.38, 0.26, 0.15))
		wall(w, Vector3(3.0, 1.0, pp), Vector3(0.4, 2.0, 0.4))
	tbox(w, Vector3(1.0, 0.5, 0), Vector3(1.2, 1.0, 4.4), "wood", Color(0.8, 0.6, 0.42), 1.5)
	deco_box(w, Vector3(1.0, 1.04, 0), Vector3(1.5, 0.1, 4.7), Color(0.4, 0.28, 0.16))
	deco_box(w, Vector3(1.0, 1.16, -1.0), Vector3(0.9, 0.06, 0.2), Color(0.75, 0.75, 0.8))
	deco_box(w, Vector3(1.0, 1.2, 1.2), Vector3(0.7, 0.16, 0.5), Color(0.82, 0.68, 0.45))
	for k in 5:
		deco_box(w, Vector3(-2.2, 0.15 + float(k) * 0.14, -2.6 + float(k % 2) * 0.1), Vector3(1.8, 0.1, 0.5), Color(0.72, 0.56, 0.36))
	for k2 in 4:
		cylinder(w, Vector3(-1.2 + float(k2 % 2) * 0.6, 0.3, 2.6 + float(k2 / 2) * 0.6), 0.3, 0.6, Color(0.5, 0.36, 0.22))
	for k3 in 4:
		deco_box(w, Vector3(-2.9, 2.2, -2.8 + float(k3) * 1.8), Vector3(0.1, 0.9, 0.12), Color(0.7, 0.72, 0.78))
	deco_box(w, Vector3(2.4, 3.0, 0), Vector3(0.3, 0.3, 0.3), Color(1.0, 0.75, 0.35), Vector3.ZERO, 3.0)


static func camp_book(root: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "BookStand"
	n.position = Vector3(6.0, 0.0, -4.0)
	cylinder(n, Vector3(0, 0.12, 0), 0.9, 0.24, Color(0.4, 0.4, 0.38))
	cylinder(n, Vector3(0, 0.62, 0), 0.5, 1.0, Color(0.5, 0.5, 0.47))
	deco_box(n, Vector3(0, 1.2, 0), Vector3(1.3, 0.14, 1.0), Color(0.42, 0.42, 0.4), Vector3(-14, 0, 0))
	deco_box(n, Vector3(0, 1.33, 0), Vector3(1.25, 0.1, 0.9), Color(0.6, 0.15, 0.1), Vector3(-14, 0, 0), 0.6)
	deco_box(n, Vector3(0, 1.4, 0), Vector3(1.1, 0.06, 0.78), Color(1.0, 0.92, 0.55), Vector3(-14, 0, 0), 2.5)
	var bm := MeshInstance3D.new()
	var bcm := CylinderMesh.new()
	bcm.top_radius = 0.15
	bcm.bottom_radius = 0.5
	bcm.height = 7.0
	bcm.radial_segments = 8
	bcm.rings = 1
	bm.mesh = bcm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.88, 0.45, 0.22)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.material_override = bmat
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bm.position = Vector3(0, 4.8, 0)
	n.add_child(bm)
	var gl := OmniLight3D.new()
	gl.light_color = Color(1.0, 0.85, 0.45)
	gl.light_energy = 1.2
	gl.omni_range = 6.0
	gl.position = Vector3(0, 1.8, 0)
	n.add_child(gl)
	root.add_child(n)
	interact(root, n.position, "save", "book", "GUARDAR", "")
	return n


static func build_camp(root: Node3D) -> Dictionary:
	var cenv: Environment = environment(root, Color(0.04, 0.06, 0.14), Color(0.3, 0.35, 0.55), 0.5, 0.35, Color(0.6, 0.7, 1.0))
	var cfr := RandomNumberGenerator.new()
	cfr.seed = 5150
	Campfx.sky(root, cenv, cfr)
	Campfx.cycle(0.93)
	tbox(root, Vector3(0, -0.5, 0), Vector3(70, 1, 70), "grass", Color(0.45, 0.6, 0.4), 12.0)
	box(root, Vector3(0, -0.8, 0), Vector3(600, 1, 600), Color(0.1, 0.18, 0.1))
	Campfx.ground(root, cfr)
	box(root, Vector3(0, 0.25, 0), Vector3(1.8, 0.5, 1.8), Color(0.3, 0.3, 0.32))
	flame(root)
	log_seat(root, Vector3(-3.6, 0.28, 1.5), 50.0)
	log_seat(root, Vector3(3.6, 0.28, 1.5), -50.0)
	log_seat(root, Vector3(0, 0.28, -3.8), 0.0)

	# Tienda (cambia segun su nivel) y el Curete si ya vive aqui
	camp_tent(root, int(State.flags.get("tent_lv", 0)))
	Zones_interact_tent(root)
	if State.flags.has("camp_seen"):
		camp_book(root)
	var shop_up: bool = int(State.flags.get("tent_lv", 0)) >= 2
	Campfx.paths(root, int(State.flags.get("tent_lv", 0)), State.flags.has("ciclopes_joined"), shop_up)
	if shop_up:
		camp_workshop(root)
	if State.flags.has("tent_built"):
		var cur: Node3D = Companion.person(Color(0.62, 0.45, 0.22), "Cirbas")
		cur.name = "CureteCamp"
		cur.position = Vector3(-4.6, 0, -2.6) if not shop_up else Vector3(-14.0, 0, 1.5)
		cur.rotation.y = deg_to_rad(-40.0) if not shop_up else deg_to_rad(90.0)
		root.add_child(cur)
		interact(root, cur.position + (Vector3(2.4, 0, 0) if shop_up else Vector3.ZERO), "talk", "curete_camp", "HABLAR", "")

	if State.flags.has("ciclopes_joined"):
		cyclops_hall(root)
		for cc in [["brontes", Color(0.35, 0.42, 0.62), Vector3(14.7, 0, -1.6)], ["steropes", Color(0.72, 0.5, 0.3), Vector3(14.7, 0, 2.0)], ["arges", Color(0.72, 0.3, 0.25), Vector3(14.7, 0, 5.6)]]:
			var cy: Node3D = Companion.cyclops(cc[1], str(cc[0]).capitalize(), 2.0)
			cy.name = "Cyclops_" + str(cc[0])
			cy.position = cc[2]
			cy.rotation.y = deg_to_rad(-90.0)
			root.add_child(cy)
			interact(root, cy.position + Vector3(-4.2, 0, 0), "talk", str(cc[0]) + "_camp", "HABLAR", "")

	if State.flags.has("barco_listo"):
		var tej: Node3D = Companion.person(Color(0.55, 0.4, 0.62), "Tejedora")
		tej.name = "TejedoraCamp"
		tej.position = Vector3(-8.5, 0, 6.5)
		tej.rotation.y = deg_to_rad(60.0)
		root.add_child(tej)
		interact(root, tej.position + Vector3(1.6, 0, 0), "talk", "tejedora_camp", "HABLAR", "")
		box(root, Vector3(-9.8, 0.45, 7.8), Vector3(1.6, 0.9, 1.0), Color(0.5, 0.36, 0.22))
		deco_box(root, Vector3(-9.8, 1.0, 7.8), Vector3(2.0, 0.2, 1.3), Color(0.7, 0.35, 0.4))

	Campfx.forest(root, cfr)
	Campfx.props(root, cfr)
	Campfx.fireflies(root, cfr)
	Nature.flush(root)

	portal(root, Vector3(0, 0, 14), "return", "Volver", Color(1.0, 0.8, 0.3))
	return {"spawn": Vector3(0, 1.1, 8)}


# ---------- Playa del naufragio ----------

static func deco_box(root: Node3D, pos: Vector3, size: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(color, emission)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	root.add_child(mi)
	return mi


static func wall(root: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	root.add_child(body)


static func palm(root: Node3D, pos: Vector3, lean: float) -> void:
	var trunk := deco_box(root, pos + Vector3(0, 2.6, 0), Vector3(0.45, 5.2, 0.45), Color(0.5, 0.36, 0.2), Vector3(0, 0, lean))
	trunk.name = "Trunk"
	var top: Vector3 = pos + Vector3(-sin(deg_to_rad(lean)) * 2.6, 5.1, 0)
	for k in 5:
		var leaf := deco_box(root, top, Vector3(3.4, 0.08, 0.9), Color(0.15, 0.55, 0.22), Vector3(0, k * 72.0, 0))
		leaf.position = top + Vector3(0, -0.2, 0)
		leaf.rotation_degrees = Vector3(0, k * 72.0, -14)


static func build_beach(root: Node3D) -> Dictionary:
	var env: Environment = environment(root, Color(0.58, 0.8, 0.96), Color(0.7, 0.75, 0.85), 0.6, 0.85, Color(1.0, 0.96, 0.88))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.5, 0.85)
	sky_mat.sky_horizon_color = Color(0.75, 0.88, 0.97)
	sky_mat.ground_horizon_color = Color(0.7, 0.85, 0.95)
	sky_mat.ground_bottom_color = Color(0.3, 0.5, 0.7)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.87, 0.96)
	env.fog_density = 0.0013
	env.fog_sky_affect = 0.15
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	# Arena
	tbox(root, Vector3(0, -0.5, 26), Vector3(120, 1, 70), "sand", Color(1, 1, 1), 3.0)
	# Orilla en pendiente (arena mojada) y mar
	tdeco(root, Vector3(0, -0.32, -12.5), Vector3(120, 0.3, 7.6), "sand", Color(0.78, 0.68, 0.52), 3.0).rotation_degrees = Vector3(-5, 0, 0)
	if Fx.get_level() >= 1:
		# fondo del mar (oscuro) y superficie con olas, Fresnel y causticas en aguas someras
		deco_box(root, Vector3(0, -1.6, -500), Vector3(1800, 1, 1000), Color(0.05, 0.2, 0.32))
		Fx.ocean(root, Vector3(0, -0.8, -500), Vector2(1800, 1000), -9.0)
	else:
		var sea := deco_box(root, Vector3(0, -0.95, -500), Vector3(1800, 1, 1000), Color(0.1, 0.42, 0.68))
		(sea.material_override as StandardMaterial3D).roughness = 0.12
		(sea.material_override as StandardMaterial3D).metallic_specular = 0.9
		deco_box(root, Vector3(0, -0.88, -22), Vector3(400, 0.1, 26), Color(0.2, 0.72, 0.76))
		var stw := sea.create_tween().set_loops()
		stw.tween_property(sea, "position:y", -0.88, 3.0).set_trans(Tween.TRANS_SINE)
		stw.tween_property(sea, "position:y", -0.97, 3.0).set_trans(Tween.TRANS_SINE)
	# 3/4/9: suciedad procedural, oclusion y luz de borde en la arena; polvo/espuma flotando y rayos entre palmeras
	Fx.dress(Tex.mat("sand", Color(1, 1, 1), 3.0), 100.0, 0.1, 0.8, 0.0)
	Fx.dust(root, Vector3(0, 1.5, 4), Vector3(40, 3, 14), 40)
	# Espuma con encaje (dos olas desfasadas) y franja de arena mojada
	BeachFx.foam_strip(root, -6.0, 1.8, 0.9, 2.4, 0.0)
	BeachFx.foam_strip(root, -8.4, 1.2, 1.2, 3.0, 1.0)
	BeachFx.wet_sand(root)
	# Paredes invisibles
	wall(root, Vector3(0, 1.5, -7.6), Vector3(120, 3, 0.6))
	wall(root, Vector3(-59.5, 1.5, 26), Vector3(0.6, 3, 70))
	wall(root, Vector3(59.5, 1.5, 26), Vector3(0.6, 3, 70))
	wall(root, Vector3(0, 1.5, 60.5), Vector3(120, 3, 0.6))
	# Montanas laterales
	Nature.mountain(root, Vector3(-63, 0, 20), 30.0, 34.0, rng, 1.0)
	Nature.mountain(root, Vector3(66, 0, 30), 28.0, 28.0, rng, 1.0)
	# Cordillera lejana tras el bosque
	Nature.mountain(root, Vector3(-30, 0, 110), 44.0, 46.0, rng, 0.4, false)
	Nature.mountain(root, Vector3(40, 0, 120), 48.0, 52.0, rng, 0.4, false)
	Nature.mountain(root, Vector3(120, 0, 70), 36.0, 36.0, rng, 0.4, false)
	Nature.mountain(root, Vector3(-125, 0, 60), 36.0, 38.0, rng, 0.4, false)
	# Rocas grandes que cierran la playa (promontorios hacia el mar)
	for i in 7:
		var t: float = float(i) / 6.0
		Nature.boulders(root, Vector3(-34.0 - t * 12.0, 0, 2.0 - t * 30.0), 3, 2.5, 2.0, 4.6, rng)
		Nature.boulders(root, Vector3(36.0 + t * 12.0, 0, 6.0 - t * 34.0), 3, 2.5, 2.0, 4.6, rng)
	Nature.sea_stack(root, Vector3(-40, 0, -34), 4.0, 12.0, rng)
	Nature.sea_stack(root, Vector3(-52, 0, -24), 3.0, 8.0, rng)
	Nature.sea_stack(root, Vector3(46, 0, -36), 4.5, 14.0, rng)
	Nature.sea_stack(root, Vector3(58, 0, -22), 3.0, 9.0, rng)
	Nature.sea_stack(root, Vector3(-18, 0, -40), 2.2, 5.0, rng)
	Nature.sea_stack(root, Vector3(16, 0, -52), 2.6, 6.0, rng)
	# Rincon escondido DETRAS de las rocas del extremo derecho: cofre del palo
	Nature.boulders(root, Vector3(47.0, 0, 6.0), 2, 1.4, 1.8, 2.8, rng)
	Nature.boulders(root, Vector3(45.0, 0, -3.5), 2, 1.2, 1.6, 2.6, rng)
	chest(root, Vector3(43.0, 0.0, 1.8), "palo_chest", 160.0)
	for k in 6:
		Nature.add("slab", Vector3(43.0 + rng.randf_range(-2.2, 2.2), 0.06, 1.8 + rng.randf_range(-1.8, 1.8)), Vector3(rng.randf_range(0.6, 1.4), 0.1, 0.2), Vector3(0, rng.randf() * 180.0, 0), Color(0.5, 0.4, 0.3))
	for k2 in 8:
		Nature.add("blob", Vector3(43.0 + rng.randf_range(-2.5, 2.5), 0.03, 1.8 + rng.randf_range(-2.0, 2.0)), Vector3(0.16, 0.08, 0.12), Vector3(0, rng.randf() * 180.0, 0), Color(0.98, 0.9, 0.85))
	# El bosque esta cerrado hasta conseguir el palo
	if not State.flags.has("palo"):
		var blk := StaticBody3D.new()
		blk.name = "ForestBlock"
		blk.position = Vector3(0, 2.0, 47.0)
		var bcs := CollisionShape3D.new()
		var bbs := BoxShape3D.new()
		bbs.size = Vector3(40, 4, 0.6)
		bcs.shape = bbs
		blk.add_child(bcs)
		root.add_child(blk)
	# Rocas pequenas en el agua y la orilla
	for i in 14:
		var rx: float = rng.randf_range(-34.0, 34.0)
		var rz: float = rng.randf_range(-20.0, -9.0)
		var rs: float = rng.randf_range(0.6, 1.6)
		Nature.add("rock", Vector3(rx, -0.3, rz), Vector3(rs, rs * 0.7, rs), Vector3(0, rng.randf() * 360.0, 0), Color(0.8, 0.77, 0.72))
	# Islas del horizonte
	Nature.island(root, Vector3(-30, 0, -70), 10.0, 6.0, rng)
	Nature.island(root, Vector3(28, 0, -90), 14.0, 10.0, rng)
	Nature.island(root, Vector3(-80, 0, -120), 22.0, 16.0, rng)
	Nature.island(root, Vector3(75, 0, -150), 28.0, 22.0, rng)
	Nature.island(root, Vector3(0, 0, -200), 44.0, 34.0, rng)
	Nature.island(root, Vector3(-140, 0, -190), 34.0, 26.0, rng)
	Nature.island(root, Vector3(150, 0, -230), 40.0, 30.0, rng)
	Nature.clouds(rng, 16)
	# Palmeras
	var palms: Array = [Vector3(-16, 0, 4), Vector3(18, 0, 10), Vector3(-22, 0, 24), Vector3(25, 0, 28), Vector3(-9, 0, 40), Vector3(12, 0, 44), Vector3(-28, 0, 8), Vector3(30, 0, 14), Vector3(8, 0, 3), Vector3(-4, 0, 22), Vector3(14, 0, 30), Vector3(-30, 0, 38)]
	for pv in palms:
		var pp: Vector3 = pv
		BeachFx.palm(root, pp, rng.randf_range(-14.0, 14.0), rng.randf_range(5.5, 8.0), rng)
	# Restos del naufragio: casco escorado con costillas, palo partido y vela rota
	BeachFx.wreck(root, Vector3(-17.0, 0.0, 15.0), 62.0, 7.0, rng)
	box(root, Vector3(-6, 0.45, 9), Vector3(1.0, 0.9, 1.0), Color(0.5, 0.33, 0.18))
	box(root, Vector3(-7.1, 0.35, 10.2), Vector3(0.8, 0.7, 0.8), Color(0.45, 0.3, 0.17))
	box(root, Vector3(8, 0.3, 17), Vector3(2.0, 0.6, 1.4), Color(0.55, 0.52, 0.48))
	for i in 9:
		var wx: float = rng.randf_range(-24.0, 14.0)
		var wz: float = rng.randf_range(2.0, 22.0)
		Nature.add("slab", Vector3(wx, 0.08, wz), Vector3(rng.randf_range(1.5, 3.2), 0.12, 0.3), Vector3(0, rng.randf() * 180.0, rng.randf_range(-6, 6)), Color(0.45, 0.32, 0.2))
	Nature.add("cyl", Vector3(-4.2, 0.45, 12.0), Vector3(0.5, 0.9, 0.5), Vector3.ZERO, Color(0.55, 0.38, 0.22))
	Nature.add("cyl", Vector3(-9.5, 0.3, 6.5), Vector3(0.5, 0.9, 0.5), Vector3(0, 0, 80), Color(0.5, 0.35, 0.2))
	# Arena con detalle: dunas, guijarros, conchas, algas, troncos, carrizo
	BeachFx.sand_details(rng)
	for ci in 6:
		BeachFx.crab(root, Vector3(rng.randf_range(-30.0, 30.0), 0.0, rng.randf_range(-4.5, -1.0)), rng)
	for gi in 4:
		BeachFx.gull(root, Vector3(rng.randf_range(-20.0, 20.0), 14.0 + float(gi) * 2.0, rng.randf_range(-20.0, 0.0)), rng.randf_range(10.0, 22.0), rng.randf_range(14.0, 24.0), rng)
	# Hierba, arbustos y flores al pie de las montanas y hacia el bosque
	for i in 70:
		var gx: float = rng.randf_range(-44.0, 44.0)
		var gz: float = rng.randf_range(16.0, 56.0)
		if absf(gx) < 4.0 and gz > 30.0:
			continue
		if gz < 34.0 and absf(gx) < 22.0:
			continue
		Nature.grass_patch(Vector3(gx, 0.02, gz), rng, rng.randf_range(2.0, 4.5))
	for i in 60:
		var tx: float = rng.randf_range(-40.0, 40.0)
		var tz: float = rng.randf_range(8.0, 56.0)
		if absf(tx) < 3.0 and tz > 30.0:
			continue
		Nature.tuft(Vector3(tx, 0, tz), rng, rng.randf_range(0.8, 1.6))
	for i in 24:
		var fx: float = rng.randf_range(-42.0, 42.0)
		var fz: float = rng.randf_range(20.0, 56.0)
		if absf(fx) < 3.5 and fz > 30.0:
			continue
		Nature.flowers(Vector3(fx, 0, fz), rng)
	for i in 26:
		var bx: float = rng.randf_range(-46.0, 46.0)
		var bz: float = rng.randf_range(14.0, 50.0)
		if absf(bx) < 6.0 or (absf(bx) < 24.0 and bz < 32.0):
			continue
		Nature.bush(Vector3(bx, 0, bz), rng, rng.randf_range(0.9, 1.5))
	# Bosque frondoso que cierra el fondo, con camino central
	var gz2: float = 36.0
	while gz2 < 61.0:
		var gx2: float = -58.0
		while gx2 < 58.0:
			var px: float = gx2 + rng.randf_range(-1.2, 1.2)
			var pz: float = gz2 + rng.randf_range(-1.2, 1.2)
			var dens: float = clampf((pz - 34.0) / 10.0, 0.12, 1.0)
			if absf(px) > 38.0:
				dens *= 0.6
			var onpath: bool = absf(px) < 4.6 and pz > 30.0
			if not onpath and rng.randf() < dens:
				Nature.lush_tree(root, Vector3(px, 0, pz), rng, absf(px) < 40.0)
				if rng.randf() < 0.55:
					Nature.fern(Vector3(px + rng.randf_range(-1.5, 1.5), 0, pz + rng.randf_range(-1.5, 1.5)), rng, rng.randf_range(0.9, 1.5))
			gx2 += 3.4
		gz2 += 3.4
	# Sotobosque junto al camino
	for i in 60:
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var ex: float = side * rng.randf_range(4.6, 8.0)
		var ez: float = rng.randf_range(34.0, 60.0)
		if rng.randf() < 0.5:
			Nature.fern(Vector3(ex, 0, ez), rng, rng.randf_range(1.0, 1.7))
		else:
			Nature.bush(Vector3(ex, 0, ez), rng, rng.randf_range(0.8, 1.4))
	for i in 12:
		var side2: float = -1.0 if rng.randf() < 0.5 else 1.0
		Nature.flowers(Vector3(side2 * rng.randf_range(3.2, 5.0), 0, rng.randf_range(34.0, 58.0)), rng)
	# Puerta verde: dos arboles gigantes unidos por las copas, enredaderas y tronco caido
	for sd in [-1.0, 1.0]:
		var sdf: float = sd
		tdeco(root, Vector3(sdf * 5.6, 4.5, 51.0), Vector3(1.4, 9.0, 1.4), "bark", Color(1, 1, 1), 1.2)
		Nature.collider(root, Vector3(sdf * 5.6, 0, 51.0), 0.8, 4.0)
		for k in 6:
			Nature.add("blob", Vector3(sdf * (4.2 - float(k) * 1.2), 9.0 + rng.randf_range(0.0, 1.2), 51.0 + rng.randf_range(-1.5, 1.5)), Vector3(3.2, 2.2, 3.4), Vector3(0, rng.randf() * 360.0, 0), Nature.green(rng))
		Nature.add("blob", Vector3(sdf * 5.6, 8.2, 51.0), Vector3(3.6, 2.8, 3.6), Vector3.ZERO, Nature.green(rng, 0.05))
		for k2 in 7:
			var vh: float = rng.randf_range(2.0, 5.5)
			Nature.add("cyl", Vector3(sdf * rng.randf_range(0.5, 5.0), 8.6 - vh * 0.5, 51.0 + rng.randf_range(-1.2, 1.2)), Vector3(0.05, vh, 0.05), Vector3.ZERO, Color(0.25, 0.45, 0.2))
		Nature.boulders(root, Vector3(sdf * 5.0, 0, 48.0), 3, 1.8, 0.8, 1.6, rng)
	Nature.add("slab", Vector3(2.5, 0.35, 45.0), Vector3(4.0, 0.7, 0.7), Vector3(0, 70, 0), Color(0.4, 0.3, 0.2))
	tdeco(root, Vector3(0, 0.015, 52.0), Vector3(120, 0.03, 18.0), "grass", Color(0.8, 0.95, 0.7), 3.5)
	# Camino de tierra hacia el bosque
	tdeco(root, Vector3(0, 0.025, 46.0), Vector3(2.8, 0.04, 30.0), "dirt", Color(1, 1, 1), 2.0)
	var pz: float = 31.5
	while pz < 52.0:
		var pw: float = rng.randf_range(3.4, 4.8)
		var wob: float = sin(pz * 0.35) * 0.7
		var tone: float = rng.randf_range(0.85, 1.0)
		Nature.add("slab", Vector3(wob + rng.randf_range(-0.25, 0.25), 0.03, pz), Vector3(pw, 0.04, rng.randf_range(2.6, 3.6)), Vector3(0, rng.randf_range(-12.0, 12.0), 0), Color(0.52 * tone, 0.4 * tone, 0.27 * tone))
		for sd2 in [-1.0, 1.0]:
			var sdv: float = sd2
			Nature.add("rock", Vector3(wob + sdv * (pw * 0.5 + rng.randf_range(-0.1, 0.5)), 0.05, pz + rng.randf_range(-1.2, 1.2)), Vector3(0.28, 0.16, 0.24), Vector3(0, rng.randf() * 360.0, 0), Color(0.6, 0.57, 0.52))
			Nature.tuft(Vector3(wob + sdv * (pw * 0.5 + 0.9), 0, pz + rng.randf_range(-1.0, 1.0)), rng, rng.randf_range(0.8, 1.3))
		pz += 2.4
	# Luz calida bajo la puerta verde
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.9, 0.6)
	fl.light_energy = 0.9
	fl.omni_range = 9.0
	fl.position = Vector3(0, 4.0, 49.0)
	root.add_child(fl)
	# El libro
	deco_box(root, Vector3(1.6, 0.08, 6.6), Vector3(0.8, 0.12, 0.6), Color(0.5, 0.2, 0.12), Vector3(0, 20, 0))
	deco_box(root, Vector3(1.6, 0.15, 6.6), Vector3(0.7, 0.06, 0.5), Color(1.0, 0.9, 0.5), Vector3(0, 20, 0), 1.6)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.85, 0.4)
	glow.light_energy = 1.2
	glow.omni_range = 5.0
	glow.position = Vector3(1.6, 0.8, 6.6)
	root.add_child(glow)
	tag(root, Vector3(1.6, 1.5, 6.6), "El libro")
	tag(root, Vector3(0, 6.5, 14), "Playa de Creta")
	portal(root, Vector3(0, 0, 54), "cap1", "Adentrarse en el bosque", Color(0.3, 0.6, 1.0))
	Nature.flush(root)
	return {"spawn": Vector3(0, 1.1, 6)}


# ---------- Casa del inicio ----------

static func interact(root: Node3D, pos: Vector3, action: String, id: String, button: String, label_text: String) -> void:
	var p := Node3D.new()
	p.position = pos
	p.add_to_group("portals")
	p.set_meta("action", action)
	p.set_meta("id", id)
	p.set_meta("button", button)
	if label_text != "":
		tag(p, Vector3(0, 2.2, 0), label_text)
	root.add_child(p)


static func _lamp(root: Node3D, pos: Vector3, color: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.position = pos
	root.add_child(l)


# ---------- Capitulo 1: el bosque de Creta ----------

static func cap1_enemies() -> Array:
	return [
		["c1", Vector3(6, 0, 29), ["jabali"]],
		["c2", Vector3(14, 0, 17), ["lobo", "jabali"]],
		["c3", Vector3(-19, 0, -1), ["jabali", "jabali"]],
		["c4", Vector3(27, 0, 27), ["arpia", "arpia"]],
		["c5", Vector3(-6, 0, 1), ["lobo", "arpia"]],
		["c6", Vector3(-12, 0, -16), ["arpia", "lobo"]],
		["c7", Vector3(-2, 0, -26), ["jabali", "arpia"]],
	]


static func ground_y(x: float, z: float) -> float:
	return Forest.gy(x, z)


static func brazier(root: Node3D, pos: Vector3, id: String) -> void:
	var b := Node3D.new()
	b.name = "Brazier_" + id
	b.position = pos
	var iron: StandardMaterial3D = mat(Color(0.14, 0.14, 0.17))
	iron.metallic = 0.6
	iron.roughness = 0.45
	# Base de piedra escalonada
	cylinder(b, Vector3(0, 0.15, 0), 1.0, 0.3, Color(0.42, 0.44, 0.4))
	cylinder(b, Vector3(0, 0.75, 0), 0.6, 1.0, Color(0.5, 0.52, 0.47))
	cylinder(b, Vector3(0, 1.35, 0), 0.8, 0.2, Color(0.38, 0.4, 0.36))
	# Cuenco
	var bowl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.85
	cm.bottom_radius = 0.45
	cm.height = 0.45
	bowl.mesh = cm
	bowl.material_override = iron
	bowl.position = Vector3(0, 1.7, 0)
	b.add_child(bowl)
	# Rejilla de hierro: barras verticales y dos aros
	for i in 10:
		var a: float = float(i) * TAU / 10.0
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 1.5, 0.07)
		bar.mesh = bm
		bar.material_override = iron
		bar.position = Vector3(cos(a) * 0.78, 2.45, sin(a) * 0.78)
		bar.rotation = Vector3(-sin(a) * 0.18, 0, cos(a) * 0.18)
		b.add_child(bar)
	for ry in [1.9, 2.6, 3.15]:
		for i2 in 10:
			var a2: float = (float(i2) + 0.5) * TAU / 10.0
			var rr: float = 0.8 - (float(ry) - 1.9) * 0.18
			var seg := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.07, 0.07, 0.56 * rr)
			seg.mesh = sm
			seg.material_override = iron
			seg.position = Vector3(cos(a2) * rr, float(ry), sin(a2) * rr)
			seg.rotation = Vector3(0, -a2, 0)
			b.add_child(seg)
	# Brasas (apagado) con brillo rojizo
	var embers := Node3D.new()
	embers.name = "Embers"
	var em := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 0.5
	es.height = 0.6
	em.mesh = es
	em.material_override = mat(Color(0.95, 0.25, 0.1), 2.0)
	em.position = Vector3(0, 1.95, 0)
	embers.add_child(em)
	var eli := OmniLight3D.new()
	eli.light_color = Color(1.0, 0.4, 0.2)
	eli.light_energy = 0.7
	eli.omni_range = 5.0
	eli.position = Vector3(0, 2.2, 0)
	embers.add_child(eli)
	b.add_child(embers)
	# Columna de luz dorada visible entre los arboles mientras esta apagado
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	var bcm := CylinderMesh.new()
	bcm.top_radius = 0.22
	bcm.bottom_radius = 0.42
	bcm.height = 18.0
	bcm.radial_segments = 8
	bcm.rings = 1
	beam.mesh = bcm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.85, 0.4, 0.22)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = bmat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0, 10.0, 0)
	b.add_child(beam)
	# Fuego (encendido)
	var fire := Node3D.new()
	fire.name = "Fire"
	fire.visible = false
	b.add_child(fire)
	var f1 := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.0
	fm.bottom_radius = 0.55
	fm.height = 1.6
	f1.mesh = fm
	f1.material_override = mat(Color(1.0, 0.45, 0.1), 3.0)
	f1.position = Vector3(0, 2.7, 0)
	fire.add_child(f1)
	var f2 := MeshInstance3D.new()
	var fm2 := CylinderMesh.new()
	fm2.top_radius = 0.0
	fm2.bottom_radius = 0.3
	fm2.height = 1.0
	f2.mesh = fm2
	f2.material_override = mat(Color(1.0, 0.9, 0.35), 3.5)
	f2.position = Vector3(0, 2.4, 0)
	fire.add_child(f2)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.6, 0.25)
	li.light_energy = 2.8
	li.omni_range = 10.0
	li.position = Vector3(0, 3.0, 0)
	fire.add_child(li)
	root.add_child(b)
	if State.flags.has(id):
		fire.visible = true
		embers.visible = false
		beam.visible = false
	else:
		interact(root, pos, "brazier", id, "ENCENDER", "Fuego antiguo")
		b.set_meta("unlit", true)


static func open_lid(lid: Node3D) -> void:
	lid.rotation_degrees = Vector3(105, 0, 0)


static func chest(root: Node3D, pos: Vector3, id: String, yaw_deg: float = 0.0) -> void:
	var c := Node3D.new()
	c.name = "Chest_" + id
	c.position = pos
	c.rotation_degrees = Vector3(0, yaw_deg, 0)
	var fancy: bool = true
	var band := Color(0.25, 0.25, 0.28)
	var body_tint := Color(0.75, 0.55, 0.38)
	var lid_tint := Color(0.7, 0.5, 0.34)
	if fancy:
		band = Color(0.95, 0.75, 0.15)
		body_tint = Color(0.9, 0.3, 0.25)
		lid_tint = Color(0.85, 0.25, 0.22)
	tbox(c, Vector3(0, 0.36, 0), Vector3(1.4, 0.72, 0.9), "wood", body_tint, 1.0)
	for bx in [-0.5, 0.5]:
		deco_box(c, Vector3(bx, 0.36, 0), Vector3(0.1, 0.74, 0.94), band)
	deco_box(c, Vector3(0, 0.05, 0), Vector3(1.46, 0.1, 0.96), band)
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0, 0.72, 0.45)
	c.add_child(lid)
	tdeco(lid, Vector3(0, 0.11, -0.45), Vector3(1.44, 0.22, 0.94), "wood", lid_tint, 1.0)
	var arch := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.45
	cm.height = 1.44
	arch.mesh = cm
	arch.material_override = Tex.mat("wood", lid_tint, 1.0)
	arch.rotation_degrees = Vector3(0, 0, 90)
	arch.scale = Vector3(1, 1, 0.6)
	arch.position = Vector3(0, 0.2, -0.45)
	lid.add_child(arch)
	for bx2 in [-0.5, 0.5]:
		deco_box(lid, Vector3(bx2, 0.2, -0.45), Vector3(0.1, 0.1, 0.6), band)
	deco_box(lid, Vector3(0, 0.1, -0.92), Vector3(0.16, 0.2, 0.05), Color(0.9, 0.75, 0.25), Vector3.ZERO, 0.6)
	if fancy:
		# Esquinas doradas, joyas y brillo para distinguirlo de la madera suelta
		for cx in [-0.7, 0.7]:
			for cz in [-0.45, 0.45]:
				deco_box(c, Vector3(cx, 0.36, cz), Vector3(0.14, 0.78, 0.14), Color(0.95, 0.75, 0.15), Vector3.ZERO, 0.4)
		deco_box(lid, Vector3(-0.3, 0.3, -0.92), Vector3(0.14, 0.14, 0.05), Color(0.2, 0.9, 0.5), Vector3.ZERO, 2.0)
		deco_box(lid, Vector3(0.3, 0.3, -0.92), Vector3(0.14, 0.14, 0.05), Color(0.3, 0.5, 1.0), Vector3.ZERO, 2.0)
		deco_box(lid, Vector3(0, 0.34, -0.92), Vector3(0.18, 0.18, 0.05), Color(1.0, 0.2, 0.3), Vector3.ZERO, 2.0)
		var cl := OmniLight3D.new()
		cl.light_color = Color(1.0, 0.85, 0.45)
		cl.light_energy = 1.2
		cl.omni_range = 5.5
		cl.position = Vector3(0, 1.4, -0.5)
		c.add_child(cl)
	root.add_child(c)
	if State.flags.has(id):
		open_lid(lid)
	else:
		interact(root, pos, "chest", id, "ABRIR", "Cofre")


# Jarra de barro que se rompe y suelta dracmas
static func jar(root: Node3D, pos: Vector3, id: String) -> void:
	if State.flags.has(id):
		return
	var j := Node3D.new()
	j.name = "Jar_" + id
	j.position = pos
	var body := cylinder_vis(j, Vector3(0, 0.45, 0), 0.38, 0.9, Color(0.78, 0.42, 0.22))
	deco_box(j, Vector3(0, 0.93, 0), Vector3(0.32, 0.22, 0.32), Color(0.72, 0.38, 0.2))
	deco_box(j, Vector3(0, 0.55, 0), Vector3(0.82, 0.1, 0.82), Color(0.25, 0.15, 0.1), Vector3(0, 45, 0))
	deco_box(j, Vector3(0.36, 0.7, 0), Vector3(0.08, 0.35, 0.16), Color(0.7, 0.36, 0.18))
	deco_box(j, Vector3(-0.36, 0.7, 0), Vector3(0.08, 0.35, 0.16), Color(0.7, 0.36, 0.18))
	root.add_child(j)
	body.name = "Body"
	interact(root, pos, "jar", id, "ROMPER", "")


static func cylinder_vis(root: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.8
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat(color)
	mi.position = pos
	root.add_child(mi)
	return mi


static func refresh_cap1(root: Node3D) -> void:
	for i in 3:
		var id: String = "b" + str(i + 1)
		var b: Node = root.get_node_or_null("Brazier_" + id)
		if b != null:
			var lit: bool = State.flags.has(id)
			b.get_node("Fire").visible = lit
			b.get_node("Embers").visible = not lit
			b.get_node("Beam").visible = not lit
		var s: Node = root.get_node_or_null("Gate/Sock" + str(i + 1))
		if s != null:
			(s as MeshInstance3D).material_override = mat(Color(1.0, 0.8, 0.25), 2.5) if State.flags.has(id) else mat(Color(0.2, 0.2, 0.22))
	var s4: Node = root.get_node_or_null("Gate/Sock4")
	if s4 != null:
		(s4 as MeshInstance3D).material_override = mat(Color(0.3, 0.7, 1.0), 2.5) if State.flags.has("sello") else mat(Color(0.2, 0.2, 0.22))
	var ch: Node = root.get_node_or_null("Chest_chest1/Lid")
	if ch != null and State.flags.has("chest1"):
		open_lid(ch as Node3D)
	var gate: Node = root.get_node_or_null("Gate")
	if gate != null and State.flags.has("gate_open"):
		(gate.get_node("Col") as CollisionShape3D).disabled = true
		var g := gate as Node3D
		var tw := g.create_tween()
		tw.tween_property(g, "position:y", g.position.y - 8.0, 2.0)
		tw.tween_callback(g.queue_free)


static func _step_rocks(root: Node3D, start: Vector3, goal: Vector3, top_y: float) -> void:
	var base: float = Forest.gy(start.x, start.z)
	var n: int = int(ceil((top_y - base) / 1.1))
	for i in range(1, n + 1):
		var t: float = float(i) / float(n + 1)
		var p: Vector3 = start.lerp(goal, t)
		var top: float = base + (top_y - base) * t
		tbox(root, Vector3(p.x, top - 1.5, p.z), Vector3(3.0, 3.0, 3.0), "rock", Color(1, 1, 1), 2.0)


static func build_cap1(root: Node3D) -> Dictionary:
	var env: Environment = environment(root, Color(0.55, 0.78, 0.95), Color(0.7, 0.78, 0.8), 0.7, 0.85, Color(1.0, 0.95, 0.82))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.52, 0.85)
	sky_mat.sky_horizon_color = Color(0.78, 0.9, 0.9)
	sky_mat.ground_horizon_color = Color(0.6, 0.78, 0.7)
	sky_mat.ground_bottom_color = Color(0.25, 0.4, 0.3)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.82, 0.78)
	env.fog_density = 0.011
	env.fog_sky_affect = 0.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	Forest.build_grid()
	Forest.terrain(root)
	# 10: rayos de sol entre las copas (niebla volumetrica barata) y polvo/polen; 4/9: roca con oclusion y borde
	var fsd: Vector3 = -Basis.from_euler(Vector3(deg_to_rad(-50.0), deg_to_rad(-30.0), 0.0)).z
	for sp in [[6.0, 36.0], [-8.0, 24.0], [10.0, 10.0], [-5.0, -2.0], [8.0, -16.0], [-10.0, -24.0]]:
		var gp := Vector3(sp[0], Forest.gy(sp[0], sp[1]), sp[1])
		Fx.shaft(root, gp - fsd * 16.0, fsd, 3.0, 15.0, Color(1.0, 0.92, 0.65), 0.28)
		Fx.dust(root, gp + Vector3(0, 2.0, 0), Vector3(8, 4, 8), 16)
	Fx.dress(Tex.mat("rock", Color(1, 1, 1), 3.0), 100.0, 0.12, 1.0, 0.0)
	# Limites invisibles
	wall(root, Vector3(0, 6, 49.5), Vector3(100, 12, 1))
	wall(root, Vector3(-49.5, 6, 0), Vector3(1, 12, 100))
	wall(root, Vector3(49.5, 6, 0), Vector3(1, 12, 100))
	wall(root, Vector3(0, 6, -49.5), Vector3(100, 12, 1))
	# Acantilado de la cueva (con puerta central)
	var rockc := Color(0.5, 0.47, 0.44)
	tbox(root, Vector3(-27.5, 5, -34), Vector3(43, 10, 3), "rock", Color(1, 1, 1), 3.0)
	tbox(root, Vector3(27.5, 5, -34), Vector3(43, 10, 3), "rock", Color(1, 1, 1), 3.0)
	tbox(root, Vector3(0, 8.5, -34), Vector3(12, 3, 3), "rock", Color(1, 1, 1), 3.0)
	# Boca de la cueva: pasillo estrecho, oscuro y con techo de roca
	var dark := Color(0.34, 0.32, 0.34)
	tbox(root, Vector3(-5.8, 4, -42.5), Vector3(1.6, 8, 14), "rock", dark, 2.5)
	tbox(root, Vector3(5.8, 4, -42.5), Vector3(1.6, 8, 14), "rock", dark, 2.5)
	tbox(root, Vector3(0, 4, -49.6), Vector3(14, 8, 1.2), "rock", dark, 2.5)
	tbox(root, Vector3(0, 8.6, -42.5), Vector3(14, 1.6, 14), "rock", Color(0.28, 0.27, 0.3), 2.5)
	deco_box(root, Vector3(0, 0.03, -42.5), Vector3(10, 0.04, 13), Color(0.22, 0.2, 0.19))
	for i in 7:
		var sx := -4.0 + float(i % 3) * 4.0 + float(i) * 0.3
		var sz := -37.5 - float(i) * 1.7
		deco_box(root, Vector3(sx, 7.2, sz), Vector3(0.5, 1.4, 0.5), Color(0.3, 0.29, 0.31))
		deco_box(root, Vector3(-sx * 0.8, 0.5, sz + 0.8), Vector3(0.9, 1.0, 0.8), Color(0.3, 0.29, 0.3))
	portal(root, Vector3(0, Forest.gy(0.0, -46.5), -47.0), "cave", "Entrar en la cueva", Color(0.9, 0.6, 0.3))
	var cave_light := OmniLight3D.new()
	cave_light.light_color = Color(1.0, 0.6, 0.3)
	cave_light.light_energy = 0.9
	cave_light.omni_range = 11.0
	cave_light.position = Vector3(0, 4, -43)
	root.add_child(cave_light)
	# Puerta de piedra
	var gate := StaticBody3D.new()
	gate.name = "Gate"
	gate.position = Vector3(0, 3.5, -34)
	var gm := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(12, 7, 3)
	gm.mesh = gb
	gm.material_override = Tex.mat("rock", Color(0.62, 0.62, 0.68), 2.0)
	gate.add_child(gm)
	var gcs := CollisionShape3D.new()
	gcs.name = "Col"
	var gbs := BoxShape3D.new()
	gbs.size = Vector3(12, 7, 3)
	gcs.shape = gbs
	gate.add_child(gcs)
	for i in 4:
		var s := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(1.0, 1.0, 0.2)
		s.mesh = sb
		s.name = "Sock" + str(i + 1)
		s.position = Vector3(-4.5 + 3.0 * i, 1.2, 1.6)
		s.material_override = mat(Color(0.2, 0.2, 0.22))
		gate.add_child(s)
	root.add_child(gate)
	# Calidad: marco de piedra, musgo, lianas, rocas y vegetacion en el acantilado
	var crng := RandomNumberGenerator.new()
	crng.seed = 909
	for sx4 in [-1.0, 1.0]:
		var sxf: float = sx4
		tbox(root, Vector3(sxf * 7.2, 4.2, -32.2), Vector3(1.6, 8.4, 1.4), "rock", Color(0.8, 0.78, 0.76), 2.0)
		Nature.add("blob", Vector3(sxf * 7.2, 8.6, -32.0), Vector3(1.3, 0.7, 1.1), Vector3.ZERO, Color(0.12, 0.3, 0.1))
	tbox(root, Vector3(0, 8.2, -32.2), Vector3(16.0, 1.2, 1.5), "rock", Color(0.78, 0.76, 0.74), 2.0)
	for k in 22:
		var mx: float = crng.randf_range(-44.0, 44.0)
		if absf(mx) < 9.0:
			mx += signf(mx + 0.01) * 9.0
		var my: float = crng.randf_range(0.8, 9.0)
		Nature.add("blob", Vector3(mx, my, -32.4), Vector3(crng.randf_range(1.2, 3.0), crng.randf_range(0.5, 1.4), 0.35), Vector3(0, 0, crng.randf_range(-20.0, 20.0)), Color(0.1, 0.26, 0.09).lerp(Color(0.2, 0.4, 0.12), crng.randf()))
	for k2 in 26:
		var vx: float = crng.randf_range(-45.0, 45.0)
		var vl: float = crng.randf_range(3.0, 9.0)
		Nature.add("cyl", Vector3(vx, 10.0 - vl * 0.5, -32.3), Vector3(0.06, vl, 0.06), Vector3.ZERO, Color(0.15, 0.32, 0.1))
		Nature.add("blob", Vector3(vx, 10.0 - vl + 0.2, -32.3), Vector3(0.28, 0.16, 0.28), Vector3.ZERO, Color(0.25, 0.5, 0.15))
	for k3 in 14:
		var bxp: float = crng.randf_range(-46.0, 46.0)
		if absf(bxp) < 9.5:
			continue
		Nature.bush(Vector3(bxp, 9.6, -33.6), crng, 1.2)
		Nature.fern(Vector3(bxp + 1.2, 0.0, -31.2), crng, 1.2)
	for k4 in 9:
		var rx2: float = crng.randf_range(-44.0, 44.0)
		if absf(rx2) < 10.0:
			continue
		Nature.rock(root, Vector3(rx2, 0.0, -31.2), Vector3(crng.randf_range(1.5, 3.2), crng.randf_range(1.0, 2.0), crng.randf_range(1.5, 2.6)), crng, false)
	tag(root, Vector3(0, 8.5, -31), "Cueva del monte")
	# Fuegos antiguos: oeste (sendero), este (sendero) y alto (colina con rocas)
	var b1y: float = Forest.gy(-27, -4)
	brazier(root, Vector3(-27, b1y, -4), "b1")
	var b2y: float = Forest.gy(34, 25)
	brazier(root, Vector3(34, b2y, 25), "b2")
	_step_rocks(root, Vector3(-19, 0, -13), Vector3(-28, 0, -18), 6.5)
	brazier(root, Vector3(-31, 6.5, -19), "b3")
	_step_rocks(root, Vector3(22, 0, -7), Vector3(28.5, 0, -12), 5.5)
	chest(root, Vector3(31, 5.5, -14), "chest1")
	# Sendero a la izquierda: lleva a la aldea
	portal(root, Vector3(-44.0, Forest.gy(-44.0, -27), -27), "village", "Sendero a la aldea", Color(0.9, 0.8, 0.4))
	# Salida para volver a la playa
	portal(root, Vector3(0, Forest.gy(0, 47.5), 47.5), "beach", "Volver a la playa", Color(0.4, 0.8, 1.0))
	# Curete
	var cur: Node3D = Companion.person(Color(0.72, 0.55, 0.2), "Curete")
	cur.name = "Curete"
	cur.position = Vector3(5.5, Forest.gy(5.5, 36), 36)
	cur.rotation.y = deg_to_rad(40)
	root.add_child(cur)
	interact(root, cur.position, "talk", "curete", "HABLAR", "")
	# Bosque frondoso sobre el terreno
	var keep: Array = [Vector3(-27, 0, -4), Vector3(34, 0, 25), Vector3(-31, 0, -19), Vector3(31, 0, -14), Vector3(5.5, 0, 36), Vector3(1.6, 0, 40.2), Vector3(-1.4, 0, 44.6), Vector3(2.0, 0, 38.0)]
	var zz: float = -46.0
	while zz < 47.0:
		var xx: float = -46.0
		while xx < 47.0:
			var px: float = xx + rng.randf_range(-1.4, 1.4)
			var pz: float = zz + rng.randf_range(-1.4, 1.4)
			xx += 4.0
			var dist: float = Forest.gd(px, pz)
			if dist < 2.0 or rng.randf() > 0.8:
				continue
			if pz < -30.0 and absf(px) < 26.0:
				continue
			var near_keep: bool = false
			for k in keep:
				var kv: Vector3 = k
				if Vector2(px - kv.x, pz - kv.z).length() < 2.2:
					near_keep = true
			if near_keep or Forest.slope(px, pz) > 1.1:
				continue
			Nature.jungle_tree(root, Vector3(px, Forest.gy(px, pz) - 0.15, pz), rng, dist < 14.0)
		zz += 4.0
	# Sotobosque: helechos, arbustos, hierba, flores y rocas
	for i in 620:
		var fx: float = rng.randf_range(-46.0, 46.0)
		var fz: float = rng.randf_range(-30.0, 48.0)
		var fd: float = Forest.gd(fx, fz)
		if fd < 0.8:
			continue
		var in_cine: bool = false
		for t in 7:
			var sp: Vector2 = Vector2(-1.4, 44.6).lerp(Vector2(5.5, 36.0), float(t) / 6.0)
			if Vector2(fx, fz).distance_to(sp) < 2.4:
				in_cine = true
		if in_cine:
			continue
		var fy: float = Forest.gy(fx, fz)
		var r: float = rng.randf()
		if r < 0.28:
			Nature.fern(Vector3(fx, fy, fz), rng, rng.randf_range(0.9, 1.7))
		elif r < 0.5:
			Nature.broadleaf(Vector3(fx, fy, fz), rng, rng.randf_range(0.8, 1.5))
		elif r < 0.64:
			Nature.bush(Vector3(fx, fy, fz), rng, rng.randf_range(0.8, 1.5))
		elif r < 0.8:
			Nature.tuft(Vector3(fx, fy, fz), rng, rng.randf_range(0.9, 1.7))
		elif r < 0.9:
			Nature.big_flower(Vector3(fx, fy, fz), rng)
		elif r < 0.96:
			Nature.flowers(Vector3(fx, fy, fz), rng)
		else:
			Nature.root_arch(Vector3(fx, fy, fz), rng)
	# Desgaste discreto del suelo: manchas de tierra pisada muy sueltas, sin camino
	var all_routes: Array = [Forest.main_pts, Forest.br_pts[0], Forest.br_pts[1], Forest.br_pts[2]]
	for arr in all_routes:
		var ai: int = 0
		for q in arr:
			ai += 1
			if ai % 3 != 0 or rng.randf() < 0.45:
				continue
			var qv: Vector3 = q
			var wx: float = qv.x + rng.randf_range(-1.2, 1.2)
			var wz: float = qv.z + rng.randf_range(-1.2, 1.2)
			var wr: float = rng.randf_range(0.5, 1.1)
			Nature.add("blob", Vector3(wx, Forest.gy(wx, wz) + 0.0, wz), Vector3(wr, 0.05, wr * rng.randf_range(0.6, 1.0)), Vector3(0, rng.randf() * 180.0, 0), Color(0.5, 0.42, 0.3).lerp(Color(0.38, 0.5, 0.26), rng.randf() * 0.5))
	# Hojarasca, troncos caidos, setas y raices
	for i in 160:
		var lx: float = rng.randf_range(-46.0, 46.0)
		var lz: float = rng.randf_range(-30.0, 48.0)
		var ly: float = Forest.gy(lx, lz)
		var lr: float = rng.randf()
		if lr < 0.5:
			Nature.add("blob", Vector3(lx, ly, lz), Vector3(rng.randf_range(0.5, 1.4), 0.04, rng.randf_range(0.4, 1.0)), Vector3(0, rng.randf() * 180.0, 0), Color(0.45, 0.33, 0.14).lerp(Color(0.6, 0.45, 0.15), rng.randf()))
		elif lr < 0.7:
			var lg: float = rng.randf_range(1.6, 3.2)
			Nature.add("cyl", Vector3(lx, ly + 0.3, lz), Vector3(0.28, lg, 0.28), Vector3(90, rng.randf() * 180.0, 0), Color(0.7, 0.62, 0.52))
			Nature.add("blob", Vector3(lx, ly + 0.4, lz), Vector3(0.5, 0.18, 0.45), Vector3(0, rng.randf() * 180.0, 0), Color(0.25, 0.5, 0.2))
		else:
			for m in 3:
				var mx: float = lx + rng.randf_range(-0.3, 0.3)
				var mz: float = lz + rng.randf_range(-0.3, 0.3)
				Nature.add("cone", Vector3(mx, ly + 0.08, mz), Vector3(0.03, 0.16, 0.03), Vector3.ZERO, Color(0.9, 0.88, 0.8))
				Nature.add("blob", Vector3(mx, ly + 0.17, mz), Vector3(0.11, 0.06, 0.11), Vector3.ZERO, Color(0.75, 0.3, 0.25) if rng.randf() < 0.5 else Color(0.6, 0.45, 0.3))
	# Un poco de maleza junto a cada fuego (no tapa el brasero)
	for bp in [Vector3(-27, 0, -4), Vector3(34, 0, 25), Vector3(-31, 0, -19)]:
		for k in 5:
			var an: float = float(k) * TAU / 5.0 + 0.5
			var rr: float = rng.randf_range(2.4, 3.4)
			var hx: float = bp.x + cos(an) * rr
			var hz: float = bp.z + sin(an) * rr
			if k % 2 == 0:
				Nature.fern(Vector3(hx, Forest.gy(hx, hz), hz), rng, rng.randf_range(1.0, 1.5))
			else:
				Nature.broadleaf(Vector3(hx, Forest.gy(hx, hz), hz), rng, 1.1)
	for i in 55:
		var rx: float = rng.randf_range(-44.0, 44.0)
		var rz: float = rng.randf_range(-28.0, 46.0)
		if Forest.gd(rx, rz) < 3.2:
			continue
		var rs: float = rng.randf_range(0.7, 2.2)
		Nature.rock(root, Vector3(rx, Forest.gy(rx, rz) - 0.2, rz), Vector3(rs, rs * 0.8, rs), rng, rs > 1.4)
	# Montanas lejanas que rodean el bosque
	Nature.mountain(root, Vector3(-95, -4, 20), 40.0, 44.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(100, -4, -10), 40.0, 48.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(10, -4, 105), 44.0, 46.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(-75, -4, -85), 40.0, 44.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(75, -4, -90), 40.0, 44.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(0, -4, -110), 50.0, 56.0, rng, 0.35, false)
	tag(root, Vector3(0, 6.0, 44), "Bosque de Creta")
	Nature.flush(root)
	refresh_cap1(root)
	return {"spawn": Vector3(0, 1.1, 44)}
