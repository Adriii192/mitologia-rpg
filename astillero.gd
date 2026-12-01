extends RefCounted

# Astillero del campamento: esqueleto de madera cuando se busca el material,
# barco completo cuando Cirbas termina de construirlo.

const Zones = preload("res://zones.gd")
const Puerto = preload("res://puerto.gd")

const POS := Vector3(-17.0, 0.0, -15.0)
const YAW := 35.0


static func build(root: Node3D, built: bool) -> void:
	var old: Node = root.get_node_or_null("Shipyard")
	if old != null:
		old.queue_free()
	var g := Node3D.new()
	g.name = "Shipyard"
	g.position = POS
	g.rotation_degrees = Vector3(0, YAW, 0)
	root.add_child(g)
	# Rampa y calzos
	Zones.deco_box(g, Vector3(0, 0.12, 0), Vector3(6.0, 0.24, 15.0), Color(0.5, 0.38, 0.26))
	for k in 6:
		Zones.deco_box(g, Vector3(0, 0.3, -6.0 + float(k) * 2.4), Vector3(5.2, 0.12, 0.35), Color(0.35, 0.25, 0.16))
	# Montones de tablas y caballetes
	for k in 4:
		Zones.deco_box(g, Vector3(4.2, 0.2 + float(k) * 0.12, -2.0 + float(k % 2) * 0.1), Vector3(2.4, 0.1, 0.5), Color(0.62, 0.48, 0.3), Vector3(0, float(k) * 5.0, 0))
	for sz in [-3.0, 3.0]:
		Zones.deco_box(g, Vector3(-4.2, 0.5, sz), Vector3(1.6, 0.14, 0.4), Color(0.45, 0.33, 0.2))
		for sx in [-0.6, 0.6]:
			Zones.deco_box(g, Vector3(-4.2 + sx, 0.25, sz), Vector3(0.12, 0.5, 0.12), Color(0.4, 0.3, 0.18))
	for lz in [-5.0, 5.0]:
		Zones.deco_box(g, Vector3(3.6, 1.0, lz), Vector3(0.14, 2.0, 0.14), Color(0.3, 0.22, 0.14))
		Zones.deco_box(g, Vector3(3.6, 2.1, lz), Vector3(0.35, 0.4, 0.35), Color(1.0, 0.8, 0.4), Vector3.ZERO, 2.0)
		var lt := OmniLight3D.new()
		lt.light_color = Color(1.0, 0.8, 0.5)
		lt.light_energy = 1.1
		lt.omni_range = 11.0
		lt.position = Vector3(3.6, 2.2, lz)
		g.add_child(lt)
	if not built:
		# Esqueleto: quilla y cuadernas
		Zones.deco_box(g, Vector3(0, 0.6, 0), Vector3(0.3, 0.3, 12.0), Color(0.58, 0.44, 0.28))
		for k in 5:
			var zz: float = -4.4 + float(k) * 2.2
			var w: float = 2.4 - absf(float(k) - 2.0) * 0.45
			Zones.deco_box(g, Vector3(-w * 0.5, 1.5, zz), Vector3(0.16, 2.2, 0.16), Color(0.58, 0.44, 0.28), Vector3(0, 0, 25))
			Zones.deco_box(g, Vector3(w * 0.5, 1.5, zz), Vector3(0.16, 2.2, 0.16), Color(0.58, 0.44, 0.28), Vector3(0, 0, -25))
		Zones.wall(g, Vector3(0, 1.2, 0), Vector3(3.0, 2.4, 11.0))
		return
	Puerto._boat(g, Vector3(0, 0.55, 0), 0.0, 12.0, 4.0, null, false)
	Zones.wall(g, Vector3(0, 1.5, 0), Vector3(4.2, 3.0, 12.0))
	# Cuerdas y punales al lado
	for k in 3:
		Zones.deco_box(g, Vector3(-3.0, 0.9 + float(k) * 0.1, -3.0 + float(k) * 3.0), Vector3(0.12, 0.12, 1.4), Color(0.7, 0.6, 0.4), Vector3(0, 0, 30))
