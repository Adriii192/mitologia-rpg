extends RefCounted

# Personaje humano low-poly con detalle. Mira hacia -Z. Pies en y=0, altura ~1.8.
# build(): cuerpo base; opts permite variar ropa y rasgos. equip(): equipo visible.


static func _mat(c: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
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


# opts: tunic(Color, falda hasta la rodilla), sash(Color), cloak(Color), belt(Color), beard(Color),
#       patch(Color), bare_arms(bool), sandals(bool), bald(bool), armor(Color bronce), plume(Color),
#       eye(Color), quiver(bool), bandolier(Color), scarf(Color), mustache(bool), brow(Color)
static func build(shirt: Color, pants: Color, skin: Color, hair: Color, hair_style: String = "short", hood: bool = false, shoes: Color = Color(0.93, 0.93, 0.95), opts: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "Char"
	var body := Node3D.new()
	body.name = "Body"
	body.scale = Vector3(0.88, 0.88, 0.88)
	root.add_child(body)
	var sandals: bool = bool(opts.get("sandals", false))
	var eye_col: Color = opts.get("eye", Color(0.08, 0.06, 0.05))
	# Piernas (pivote en la cadera)
	for sx in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.name = "LegL" if sx < 0.0 else "LegR"
		leg.position = Vector3(sx * 0.16, 0.84, 0)
		body.add_child(leg)
		_box(leg, Vector3(0, -0.4, 0), Vector3(0.23, 0.8, 0.26), pants)
		if sandals:
			_box(leg, Vector3(0, -0.8, -0.06), Vector3(0.25, 0.06, 0.42), shoes)
			_box(leg, Vector3(0, -0.7, -0.14), Vector3(0.26, 0.03, 0.05), shoes.darkened(0.2))
			_box(leg, Vector3(0, -0.6, -0.1), Vector3(0.26, 0.03, 0.05), shoes.darkened(0.2))
			_box(leg, Vector3(0, -0.5, -0.1), Vector3(0.26, 0.03, 0.05), shoes.darkened(0.2))
		else:
			_box(leg, Vector3(0, -0.76, -0.07), Vector3(0.26, 0.16, 0.42), shoes)
			_box(leg, Vector3(0, -0.855, -0.07), Vector3(0.275, 0.04, 0.45), Color(0.82, 0.82, 0.85) if shoes.v > 0.7 else shoes.darkened(0.4))
			_box(leg, Vector3(0, -0.74, -0.265), Vector3(0.2, 0.08, 0.04), shoes.darkened(0.12))
			if shoes.v > 0.7:
				_box(leg, Vector3(0.135 * sx, -0.76, -0.07), Vector3(0.012, 0.05, 0.3), Color(0.2, 0.35, 0.8))
		if opts.has("armor"):
			_box(leg, Vector3(0, -0.6, -0.03), Vector3(0.27, 0.34, 0.3), opts["armor"], Vector3.ZERO, 0.4, 0.6)
	# Torso y cinturon
	_box(body, Vector3(0, 1.22, 0), Vector3(0.64, 0.76, 0.36), shirt)
	_box(body, Vector3(0, 0.88, 0), Vector3(0.66, 0.08, 0.38), pants.darkened(0.35))
	if opts.has("tunic"):
		var tc: Color = opts["tunic"]
		_box(body, Vector3(0, 0.62, 0), Vector3(0.7, 0.55, 0.42), tc)
		_box(body, Vector3(0, 0.34, 0), Vector3(0.74, 0.06, 0.46), tc.darkened(0.25))
		_box(body, Vector3(0, 0.55, -0.22), Vector3(0.12, 0.34, 0.02), tc.lightened(0.15))
	if opts.has("belt"):
		_box(body, Vector3(0, 0.92, 0), Vector3(0.68, 0.07, 0.4), opts["belt"])
		_box(body, Vector3(0, 0.92, -0.21), Vector3(0.1, 0.09, 0.03), Color(0.85, 0.7, 0.3), Vector3.ZERO, 0.4, 0.7)
	if opts.has("sash"):
		_box(body, Vector3(0, 1.25, -0.185), Vector3(0.13, 0.95, 0.02), opts["sash"], Vector3(0, 0, 32))
	if opts.has("bandolier"):
		_box(body, Vector3(0, 1.25, -0.19), Vector3(0.1, 0.95, 0.02), opts["bandolier"], Vector3(0, 0, -32))
		_box(body, Vector3(0.18, 1.0, -0.2), Vector3(0.1, 0.12, 0.05), opts["bandolier"].darkened(0.2))
	if opts.has("patch"):
		_box(body, Vector3(-0.16, 1.1, -0.185), Vector3(0.16, 0.14, 0.015), opts["patch"])
		_box(body, Vector3(0.18, 1.4, -0.185), Vector3(0.12, 0.12, 0.015), (opts["patch"] as Color).darkened(0.2))
	if opts.has("armor"):
		var ac: Color = opts["armor"]
		_box(body, Vector3(0, 1.22, -0.01), Vector3(0.7, 0.72, 0.4), ac, Vector3.ZERO, 0.35, 0.65)
		_box(body, Vector3(-0.15, 1.3, -0.215), Vector3(0.24, 0.2, 0.03), ac.lightened(0.15), Vector3.ZERO, 0.35, 0.65)
		_box(body, Vector3(0.15, 1.3, -0.215), Vector3(0.24, 0.2, 0.03), ac.lightened(0.15), Vector3.ZERO, 0.35, 0.65)
		_box(body, Vector3(0, 1.05, -0.215), Vector3(0.4, 0.04, 0.03), ac.darkened(0.3))
		_box(body, Vector3(0, 0.98, -0.2), Vector3(0.66, 0.2, 0.42), Color(0.55, 0.2, 0.15))
	if hood:
		# Capucha y detalles de sudadera
		_box(body, Vector3(0, 1.0, -0.19), Vector3(0.44, 0.22, 0.04), shirt.darkened(0.18))
		_box(body, Vector3(-0.065, 1.42, -0.19), Vector3(0.02, 0.22, 0.02), Color(0.95, 0.95, 0.95))
		_box(body, Vector3(0.065, 1.42, -0.19), Vector3(0.02, 0.2, 0.02), Color(0.95, 0.95, 0.95))
		_box(body, Vector3(0, 0.84, 0), Vector3(0.68, 0.07, 0.4), shirt.darkened(0.25))
		_box(body, Vector3(0, 1.5, -0.12), Vector3(0.36, 0.06, 0.18), shirt.darkened(0.12))
		_box(body, Vector3(0.0, 1.2, -0.185), Vector3(0.14, 0.14, 0.01), Color(0.95, 0.85, 0.35))
	if opts.has("scarf"):
		_box(body, Vector3(0, 1.55, 0), Vector3(0.42, 0.12, 0.34), opts["scarf"])
		_box(body, Vector3(0.1, 1.3, -0.2), Vector3(0.12, 0.4, 0.03), opts["scarf"])
	if opts.has("cloak"):
		var cc: Color = opts["cloak"]
		_box(body, Vector3(0, 1.05, 0.22), Vector3(0.76, 1.15, 0.06), cc, Vector3(4, 0, 0))
		_sph(body, Vector3(-0.3, 1.55, -0.08), 0.06, Color(0.85, 0.7, 0.3), Vector3.ONE, 0.4, 0.7)
	if bool(opts.get("quiver", false)):
		_cyl(body, Vector3(0.14, 1.25, 0.26), 0.09, 0.09, 0.6, Color(0.4, 0.26, 0.14), Vector3(0, 0, 18))
		for k in 3:
			_cyl(body, Vector3(0.2 + 0.02 * k, 1.6, 0.26), 0.012, 0.012, 0.25, Color(0.75, 0.7, 0.55), Vector3(0, 0, 18))
			_box(body, Vector3(0.21 + 0.02 * k, 1.73, 0.26), Vector3(0.05, 0.05, 0.015), Color(0.8, 0.2, 0.2), Vector3(0, 0, 18))
	# Brazos (pivote en el hombro)
	for sx2 in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "ArmL" if sx2 < 0.0 else "ArmR"
		arm.position = Vector3(sx2 * 0.42, 1.52, 0)
		body.add_child(arm)
		if bool(opts.get("bare_arms", false)):
			_box(arm, Vector3(0, -0.14, 0), Vector3(0.2, 0.3, 0.24), shirt)
			_box(arm, Vector3(0, -0.42, 0), Vector3(0.16, 0.34, 0.2), skin)
		else:
			_box(arm, Vector3(0, -0.3, 0), Vector3(0.18, 0.62, 0.22), shirt)
			_box(arm, Vector3(0, -0.6, 0), Vector3(0.2, 0.07, 0.24), shirt.darkened(0.2))
		_sph(arm, Vector3(0, -0.68, 0), 0.1, skin)
		if opts.has("armor"):
			_sph(arm, Vector3(0, 0.02, 0), 0.17, opts["armor"], Vector3(1, 0.7, 1.1), 0.35, 0.65)
	# Cuello y cabeza
	_box(body, Vector3(0, 1.64, 0), Vector3(0.14, 0.12, 0.14), skin)
	_sph(body, Vector3(0, 1.8, 0), 0.27, skin, Vector3(1, 1.05, 1))
	_sph(body, Vector3(-0.27, 1.78, 0.0), 0.06, skin, Vector3(0.5, 1.0, 0.8))
	_sph(body, Vector3(0.27, 1.78, 0.0), 0.06, skin, Vector3(0.5, 1.0, 0.8))
	_box(body, Vector3(0, 1.755, -0.27), Vector3(0.06, 0.08, 0.06), skin.darkened(0.08))
	for ex in [-0.1, 0.1]:
		_sph(body, Vector3(ex, 1.82, -0.235), 0.058, Color(0.97, 0.97, 0.97), Vector3(1, 1.1, 0.5))
		_sph(body, Vector3(ex, 1.82, -0.255), 0.036, eye_col, Vector3(1, 1.1, 0.5))
		_sph(body, Vector3(ex + 0.012, 1.835, -0.262), 0.012, Color(1, 1, 1))
	var brow: Color = opts.get("brow", hair.darkened(0.2))
	_box(body, Vector3(-0.1, 1.9, -0.255), Vector3(0.12, 0.028, 0.03), brow, Vector3(0, 0, -6))
	_box(body, Vector3(0.1, 1.9, -0.255), Vector3(0.12, 0.028, 0.03), brow, Vector3(0, 0, 6))
	_box(body, Vector3(0, 1.69, -0.262), Vector3(0.1, 0.02, 0.02), Color(0.65, 0.3, 0.3))
	if bool(opts.get("mustache", false)):
		_box(body, Vector3(0, 1.72, -0.272), Vector3(0.18, 0.03, 0.03), hair.lightened(0.05))
	if opts.has("beard"):
		var bc: Color = opts["beard"]
		_sph(body, Vector3(0, 1.6, -0.14), 0.18, bc, Vector3(1.0, 1.2, 0.8))
		_box(body, Vector3(0, 1.45, -0.18), Vector3(0.16, 0.2, 0.08), bc)
	# Pelo
	if hair_style != "bald":
		_sph(body, Vector3(0, 1.9, 0.04), 0.29, hair, Vector3(1.0, 0.82, 1.0))
		_box(body, Vector3(0, 2.0, -0.2), Vector3(0.52, 0.1, 0.14), hair)
	if hair_style == "messy":
		for k in 5:
			var tuft := _box(body, Vector3(-0.2 + 0.1 * float(k), 2.12, -0.02 + 0.03 * float(k % 2)), Vector3(0.1, 0.17, 0.1), hair)
			tuft.rotation_degrees = Vector3(0, 0, -22.0 + 11.0 * float(k))
		for k2 in 4:
			_box(body, Vector3(-0.17 + 0.115 * float(k2), 1.99, -0.27), Vector3(0.1, 0.09, 0.05), hair, Vector3(14, 0, -10.0 + 7.0 * float(k2)))
		_box(body, Vector3(-0.26, 1.88, -0.12), Vector3(0.06, 0.2, 0.12), hair)
		_box(body, Vector3(0.26, 1.88, -0.12), Vector3(0.06, 0.2, 0.12), hair)
	elif hair_style == "long":
		_box(body, Vector3(0, 1.55, 0.2), Vector3(0.56, 0.75, 0.14), hair)
		_box(body, Vector3(-0.29, 1.75, 0.02), Vector3(0.08, 0.4, 0.3), hair)
		_box(body, Vector3(0.29, 1.75, 0.02), Vector3(0.08, 0.4, 0.3), hair)
	elif hair_style == "bun":
		_sph(body, Vector3(0, 2.15, 0.1), 0.13, hair)
		_sph(body, Vector3(0, 2.05, 0.2), 0.1, hair)
		_box(body, Vector3(0, 1.75, 0.27), Vector3(0.14, 0.7, 0.1), hair, Vector3(0, 0, 0))   # trenza
		_box(body, Vector3(0, 1.36, 0.28), Vector3(0.09, 0.06, 0.09), Color(0.85, 0.3, 0.25))
	elif hair_style == "short":
		_box(body, Vector3(-0.27, 1.88, -0.05), Vector3(0.05, 0.16, 0.2), hair)
		_box(body, Vector3(0.27, 1.88, -0.05), Vector3(0.05, 0.16, 0.2), hair)
	elif hair_style == "bald":
		_box(body, Vector3(-0.27, 1.82, 0.1), Vector3(0.05, 0.14, 0.2), hair)
		_box(body, Vector3(0.27, 1.82, 0.1), Vector3(0.05, 0.14, 0.2), hair)
		_box(body, Vector3(0, 1.8, 0.27), Vector3(0.38, 0.14, 0.05), hair)
	if hood:
		_sph(body, Vector3(0, 1.62, 0.2), 0.24, shirt, Vector3(1.2, 0.8, 0.8))
	# Casco de bronce (Curete)
	if opts.has("armor"):
		var hc: Color = opts["armor"]
		_sph(body, Vector3(0, 1.93, 0.0), 0.3, hc, Vector3(1.0, 0.85, 1.05), 0.3, 0.7)
		_box(body, Vector3(0, 1.84, -0.3), Vector3(0.05, 0.2, 0.03), hc, Vector3.ZERO, 0.3, 0.7)
		_box(body, Vector3(-0.285, 1.78, -0.04), Vector3(0.05, 0.28, 0.2), hc, Vector3.ZERO, 0.3, 0.7)
		_box(body, Vector3(0.285, 1.78, -0.04), Vector3(0.05, 0.28, 0.2), hc, Vector3.ZERO, 0.3, 0.7)
		var pl: Color = opts.get("plume", Color(0.7, 0.15, 0.12))
		_box(body, Vector3(0, 2.2, 0.0), Vector3(0.07, 0.2, 0.46), pl)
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
		return build(Color(0.15, 0.3, 0.72), Color(0.2, 0.28, 0.5), Color(0.95, 0.76, 0.6), Color(0.33, 0.2, 0.1), "messy", true, Color(0.95, 0.95, 0.97), {"eye": Color(0.25, 0.15, 0.08)})
	if label == "Nika":
		return build(Color(0.2, 0.55, 0.33), Color(0.45, 0.3, 0.2), Color(0.9, 0.7, 0.55), Color(0.2, 0.11, 0.06), "bun", false, Color(0.3, 0.2, 0.12), {"tunic": Color(0.2, 0.55, 0.33), "belt": Color(0.4, 0.26, 0.14), "bandolier": Color(0.45, 0.3, 0.18), "quiver": true, "bare_arms": true, "sandals": true, "eye": Color(0.1, 0.3, 0.2)})
	if label == "Curete":
		return build(Color(0.62, 0.45, 0.22), Color(0.82, 0.62, 0.48), Color(0.85, 0.65, 0.5), Color(0.12, 0.08, 0.06), "short", false, Color(0.35, 0.24, 0.14), {"armor": Color(0.72, 0.5, 0.22), "sandals": true, "beard": Color(0.14, 0.1, 0.08), "bare_arms": true})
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
	var hm: String = str(eq.get("helmet", ""))
	if hm != "":
		var ho := Node3D.new()
		ho.name = "EQ_helmet"
		body.add_child(ho)
		var bc := Color(0.75, 0.52, 0.22)
		_sph(ho, Vector3(0, 1.93, 0.0), 0.3, bc, Vector3(1.0, 0.85, 1.05), 0.3, 0.8)
		_box(ho, Vector3(0, 1.84, -0.3), Vector3(0.05, 0.2, 0.03), bc, Vector3.ZERO, 0.3, 0.8)
		_box(ho, Vector3(-0.285, 1.78, -0.04), Vector3(0.05, 0.28, 0.2), bc, Vector3.ZERO, 0.3, 0.8)
		_box(ho, Vector3(0.285, 1.78, -0.04), Vector3(0.05, 0.28, 0.2), bc, Vector3.ZERO, 0.3, 0.8)
		_box(ho, Vector3(0, 2.18, 0.0), Vector3(0.06, 0.16, 0.4), Color(0.65, 0.15, 0.12))
	var ar: String = str(eq.get("armor", ""))
	if ar != "":
		var ao := Node3D.new()
		ao.name = "EQ_armor"
		body.add_child(ao)
		var fur := Color(0.62, 0.46, 0.3)
		_box(ao, Vector3(0, 1.22, -0.01), Vector3(0.7, 0.62, 0.41), fur)
		_box(ao, Vector3(0, 1.5, 0), Vector3(0.74, 0.1, 0.44), Color(0.9, 0.86, 0.78))
		for k in 5:
			_box(ao, Vector3(-0.26 + 0.13 * float(k), 0.9, -0.0), Vector3(0.1, 0.12, 0.43), Color(0.85, 0.8, 0.7))
		_box(ao, Vector3(0, 1.0, -0.215), Vector3(0.5, 0.05, 0.02), Color(0.3, 0.2, 0.1))
