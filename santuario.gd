extends RefCounted

# Santuario de reliquias del campamento: tres pedestales donde se dejan los artefactos
# (Pluma de Aelo, Esquirla de rayo, Diente del Tridente) para darle poder al grupo.

const Zones = preload("res://zones.gd")
const State = preload("res://state.gd")

const POS := Vector3(14.0, 0.0, -14.0)
const PEDESTALS := {"rel_pluma": Vector3(-2.2, 0, 0), "rel_rayo": Vector3(0, 0, -0.6), "rel_diente": Vector3(2.2, 0, 0)}
const COLORS := {"rel_pluma": Color(0.9, 0.35, 0.5), "rel_rayo": Color(0.4, 0.7, 1.0), "rel_diente": Color(0.4, 0.9, 0.85)}


static func available() -> bool:
	for r in State.RELICS.keys():
		if State.flags.has(str(State.RELICS[r]["flag"])) or State.flags.has(r):
			return true
	return false


static func build(root: Node3D) -> void:
	var old: Node = root.get_node_or_null("Santuario")
	if old != null:
		old.queue_free()
	var g := Node3D.new()
	g.name = "Santuario"
	g.position = POS
	g.rotation_degrees = Vector3(0, -30, 0)
	root.add_child(g)
	Zones.deco_box(g, Vector3(0, 0.1, 0), Vector3(8.0, 0.2, 6.0), Color(0.62, 0.6, 0.62))
	Zones.deco_box(g, Vector3(0, 0.3, 0), Vector3(7.2, 0.2, 5.2), Color(0.7, 0.68, 0.7))
	for sx in [-3.2, 3.2]:
		for sz in [-2.2, 2.2]:
			Zones.deco_box(g, Vector3(sx, 2.0, sz), Vector3(0.55, 3.6, 0.55), Color(0.78, 0.76, 0.78))
	Zones.deco_box(g, Vector3(0, 4.0, 0), Vector3(8.2, 0.5, 5.6), Color(0.66, 0.4, 0.3))
	Zones.deco_box(g, Vector3(0, 4.5, 0), Vector3(6.0, 0.5, 4.2), Color(0.72, 0.45, 0.33))
	for r in PEDESTALS.keys():
		var p: Vector3 = PEDESTALS[r]
		Zones.deco_box(g, p + Vector3(0, 0.8, 0), Vector3(1.0, 1.0, 1.0), Color(0.55, 0.53, 0.56))
		var lit: bool = State.flags.has(r)
		var gem := Zones.deco_box(g, p + Vector3(0, 1.6, 0), Vector3(0.45, 0.45, 0.45), COLORS[r] if lit else Color(0.25, 0.25, 0.28), Vector3(30, 40, 20), 2.5 if lit else 0.0)
		gem.name = "Gem_" + str(r)
		if lit:
			var l := OmniLight3D.new()
			l.light_color = COLORS[r]
			l.light_energy = 1.0
			l.omni_range = 6.0
			l.position = p + Vector3(0, 1.8, 0)
			g.add_child(l)
	var body := StaticBody3D.new()
	body.position = Vector3(0, 1.0, 0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(7.0, 2.0, 4.6)
	cs.shape = bs
	body.add_child(cs)
	g.add_child(body)
	Zones.interact(root, POS + Vector3(-2.2, 0, 4.2).rotated(Vector3.UP, deg_to_rad(-30.0)), "talk", "santuario", "EXAMINAR", "")
