extends RefCounted

# Forja de los Ciclopes: antesala, lago de lava con puente roto, galeria de hornos
# y la camara donde Brontes, Steropes y Arges estan encadenados bajo la guardia de Campe.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")
const Forest = preload("res://forest.gd")
const Fx = preload("res://cavefx.gd")
const Companion = preload("res://companion.gd")
const Valley = preload("res://valley.gd")
const Vfx = preload("res://vfx.gd")

const CYCLOPS := [
	["brontes", "Brontes", Color(0.35, 0.42, 0.62), 2.9, Vector3(-15, 0, -101)],
	["steropes", "Steropes", Color(0.72, 0.5, 0.3), 2.6, Vector3(0, 0, -105)],
	["arges", "Arges", Color(0.72, 0.3, 0.25), 2.7, Vector3(15, 0, -101)],
]


static func enemies() -> Array:
	return [
		["f1", Vector3(-14, 0, -4), ["jabali", "lobo"]],
		["f2", Vector3(14, 0, -16), ["arpia", "arpia", "jabali"]],
		["f3", Vector3(-12, 0, -30), ["lobo", "lobo", "arpia"]],
		["f4", Vector3(13, 0, -42), ["jabali", "jabali", "arpia"]],
		["campe", Vector3(0, 0, -78), ["campe"]],
	]


static func build(root: Node3D) -> Dictionary:
	Forest.built = false
	var env: Environment = Zones.environment(root, Color(0.05, 0.025, 0.025), Color(0.62, 0.38, 0.3), 1.1, 0.0, Color(1.0, 0.6, 0.4))
	env.fog_enabled = true
	env.fog_light_color = Color(0.45, 0.2, 0.12)
	env.fog_density = 0.0075
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var dark := Color(0.5, 0.4, 0.38)
	# Suelos: antesala y galeria/camara (el lago queda entre medias)
	Zones.tbox(root, Vector3(0, -0.5, 92), Vector3(100, 1, 40), "rock", dark, 6.0)
	Zones.tbox(root, Vector3(0, -0.5, -53), Vector3(100, 1, 118), "rock", dark, 6.0)
	# Muros, techo y paredes de roca
	Zones.wall(root, Vector3(0, 10, 113), Vector3(100, 20, 1))
	Zones.wall(root, Vector3(0, 10, -113), Vector3(100, 20, 1))
	Zones.wall(root, Vector3(-50, 10, 0), Vector3(1, 20, 230))
	Zones.wall(root, Vector3(50, 10, 0), Vector3(1, 20, 230))
	var rk := Color(0.42, 0.3, 0.27)
	Zones.tbox(root, Vector3(0, 15, -114), Vector3(104, 30, 2), "rock", rk, 6.0)
	Zones.tbox(root, Vector3(0, 15, 114), Vector3(104, 30, 2), "rock", rk, 6.0)
	Zones.tbox(root, Vector3(-52, 15, 0), Vector3(2, 30, 232), "rock", rk, 6.0)
	Zones.tbox(root, Vector3(52, 15, 0), Vector3(2, 30, 232), "rock", rk, 6.0)
	# Relieve del muro del fondo: estatua-ojo gigante y cascadas de metal fundido
	Zones.deco_box(root, Vector3(0, 13, -112.8), Vector3(14, 8, 0.3), Color(0.1, 0.08, 0.1))
	Zones.deco_box(root, Vector3(0, 13, -112.6), Vector3(5, 5, 0.3), Color(1.0, 0.5, 0.12), Vector3.ZERO, 2.4)
	Zones.deco_box(root, Vector3(0, 13, -112.4), Vector3(0.9, 4.0, 0.2), Color(0.05, 0.03, 0.03))
	for k in 7:
		Zones.deco_box(root, Vector3(-36.0 + float(k) * 12.0, 8.0, -112.7), Vector3(1.1, 16.0, 0.2), Color(1.0, 0.5, 0.12), Vector3.ZERO, 1.6)
	var ceil := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(104, 2, 232)
	ceil.mesh = cb
	ceil.material_override = Zones.mat(Color(0.08, 0.06, 0.07))
	ceil.position = Vector3(0, 30, 0)
	root.add_child(ceil)
	for sx in [-1.0, 1.0]:
		var s: float = sx
		for k in 16:
			var z: float = 108.0 - float(k) * 14.5
			var h: float = rng.randf_range(16.0, 30.0)
			Zones.tbox(root, Vector3(s * (49.0 + rng.randf() * 2.0), h * 0.5, z), Vector3(rng.randf_range(6.0, 10.0), h, rng.randf_range(10.0, 16.0)), "rock", Color(0.45, 0.33, 0.3).lerp(Color(0.3, 0.24, 0.26), rng.randf()), 3.0)
	# Estalactitas oscuras del techo
	for k in 70:
		var h2: float = rng.randf_range(3.0, 9.0)
		Nature.add("cone", Vector3(rng.randf_range(-48.0, 48.0), 29.0 - h2 * 0.5, rng.randf_range(-110.0, 110.0)), Vector3(rng.randf_range(1.0, 2.4), h2, rng.randf_range(1.0, 2.4)), Vector3(180, 0, 0), Color(0.2, 0.15, 0.17))
	# ---------- Antesala ----------
	Zones.portal(root, Vector3(0, 0, 106.0), "cap2", "Volver al valle", Color(0.9, 0.8, 0.4))
	for sx2 in [-1.0, 1.0]:
		var s2: float = sx2
		Fx.brazier(root, Vector3(s2 * 10.0, 0, 96.0), Color(1.0, 0.5, 0.15), true, 2.0)
		Fx.brazier(root, Vector3(s2 * 10.0, 0, 76.0), Color(1.0, 0.5, 0.15), false, 1.6)
		_bellows(root, Vector3(s2 * 38.0, 0, 92.0), s2)
		_bellows(root, Vector3(s2 * 38.0, 0, 76.0), s2)
	for k in 5:
		_anvil(root, Vector3(rng.randf_range(-30.0, 30.0), 0, rng.randf_range(80.0, 104.0)), rng)
	# ---------- Lago de lava con puente roto ----------
	var lava := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(100, 0.2, 64)
	lava.mesh = lb
	lava.material_override = _lava_mat()
	lava.position = Vector3(0, -6.0, 38.0)
	root.add_child(lava)
	# paredes del foso
	Zones.tbox(root, Vector3(0, -3.2, 69.0), Vector3(100, 6, 2), "rock", Color(0.3, 0.22, 0.2), 4.0)
	Zones.tbox(root, Vector3(0, -3.2, 7.0), Vector3(100, 6, 2), "rock", Color(0.3, 0.22, 0.2), 4.0)
	Zones.wall(root, Vector3(-50, -3, 38), Vector3(1, 8, 64))
	Zones.wall(root, Vector3(50, -3, 38), Vector3(1, 8, 64))
	var segs: Array = [[70.0, 52.0], [49.0, 33.0], [30.0, 18.0], [15.0, 6.0]]
	for sg in segs:
		var a: Array = sg
		var za: float = float(a[0])
		var zb: float = float(a[1])
		var zc: float = (za + zb) * 0.5
		var ln: float = absf(za - zb)
		Zones.tbox(root, Vector3(0, -0.45, zc), Vector3(8.0, 0.9, ln), "rock", Color(0.55, 0.47, 0.42), 2.0)
		Zones.deco_box(root, Vector3(0, 0.04, zc), Vector3(1.2, 0.04, ln), Color(0.35, 0.3, 0.3))
		# barandillas rotas
		for sx3 in [-1.0, 1.0]:
			var s3: float = sx3
			for k in int(ln / 3.0):
				if rng.randf() < 0.25:
					continue
				Nature.add("cube", Vector3(s3 * 3.8, 0.7, za - 1.5 - float(k) * 3.0 * (1.0 if za > zb else -1.0)), Vector3(0.25, 1.4, 0.25), Vector3.ZERO, Color(0.3, 0.26, 0.26))
		Fx.glow("cube", Vector3(0, 0.05, za), Vector3(8.0, 0.04, 0.12), Vector3.ZERO, Color(1.0, 0.5, 0.15))
		Fx.glow("cube", Vector3(0, 0.05, zb), Vector3(8.0, 0.04, 0.12), Vector3.ZERO, Color(1.0, 0.5, 0.15))
		if ln > 11.0:
			for sx4 in [-1.0, 1.0]:
				Nature.add("cyl", Vector3(sx4 * 3.0, -3.5, zc), Vector3(2.0, 6.0, 2.0), Vector3.ZERO, Color(0.28, 0.23, 0.22))
	# tablones colgando en los huecos y pilares de obsidiana
	for gz in [51.0, 31.5, 16.5]:
		for k in 3:
			Nature.add("plank", Vector3(rng.randf_range(-3.0, 3.0), -1.2 - float(k) * 0.9, gz + rng.randf_range(-0.8, 0.8)), Vector3(1.4, 0.12, 0.4), Vector3(rng.randf_range(-40, 40), rng.randf() * 90.0, rng.randf_range(-30, 30)), Color(0.35, 0.25, 0.16))
	for k in 18:
		var ox: float = rng.randf_range(-45.0, 45.0)
		var oz: float = rng.randf_range(10.0, 66.0)
		if absf(ox) < 6.0:
			continue
		var oh: float = rng.randf_range(2.0, 8.0)
		Nature.add("cone", Vector3(ox, -6.0 + oh * 0.5, oz), Vector3(rng.randf_range(0.8, 1.6), oh, rng.randf_range(0.8, 1.6)), Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), Color(0.12, 0.1, 0.13))
		Fx.glow("cone", Vector3(ox, -5.9 + oh * 0.2, oz), Vector3(0.9, oh * 0.4, 0.9), Vector3.ZERO, Color(1.0, 0.45, 0.1))
	for k in 28:
		Fx.glow("cube", Vector3(rng.randf_range(-48.0, 48.0), -5.88, rng.randf_range(8.0, 68.0)), Vector3(rng.randf_range(1.0, 3.5), 0.02, 0.15), Vector3(0, rng.randf() * 180.0, 0), Color(1.0, 0.85, 0.35))
	for k in 12:
		var qx: float = rng.randf_range(-45.0, 45.0)
		var qz: float = rng.randf_range(10.0, 66.0)
		Nature.add("rock", Vector3(qx, -5.85, qz), Vector3(rng.randf_range(1.5, 4.0), 0.12, rng.randf_range(1.5, 4.0)), Vector3(0, rng.randf() * 360.0, 0), Color(0.14, 0.11, 0.12))
	# ---------- Galeria de hornos ----------
	for k in 4:
		var fz: float = -2.0 - float(k) * 17.0
		for sx5 in [-1.0, 1.0]:
			_furnace(root, Vector3(sx5 * 41.0, 0, fz), sx5)
	for k in 3:
		var pz: float = -8.0 - float(k) * 17.0
		for sx6 in [-1.0, 1.0]:
			var s6: float = sx6
			Zones.tbox(root, Vector3(s6 * 20.0, 12.0, pz), Vector3(3.0, 24.0, 3.0), "rock", Color(0.5, 0.42, 0.4), 3.0)
			Zones.tbox(root, Vector3(s6 * 20.0, 0.6, pz), Vector3(4.6, 1.2, 4.6), "rock", Color(0.4, 0.33, 0.32), 3.0)
			for j in 3:
				Fx.glow("cube", Vector3(s6 * 20.0, 4.0 + float(j) * 6.0, pz), Vector3(3.2, 0.2, 3.2), Vector3.ZERO, Color(1.0, 0.55, 0.15))
		# cadena entre columnas
		for j in 14:
			Nature.add("cyl", Vector3(-17.0 + float(j) * 2.6, 20.0 - sin(float(j) / 13.0 * PI) * 3.0, pz), Vector3(0.18, 0.7, 0.18), Vector3(0, float(j % 2) * 90.0, 90), Color(0.22, 0.2, 0.2))
	for k in 6:
		_anvil(root, Vector3(rng.randf_range(-33.0, 33.0), 0, rng.randf_range(-48.0, 0.0)), rng)
	for sx7 in [-1.0, 1.0]:
		_hammer(root, Vector3(sx7 * 28.0, 0, -12.0 if sx7 < 0.0 else -28.0), sx7)
	# ---------- Camara de los ciclopes ----------
	Zones.tbox(root, Vector3(0, 0.25, -90), Vector3(50, 0.5, 40), "rock", Color(0.46, 0.38, 0.36), 4.0)
	Zones.tbox(root, Vector3(0, 0.5, -96), Vector3(40, 1.0, 26), "rock", Color(0.5, 0.42, 0.4), 4.0)
	Zones.tbox(root, Vector3(0, 0.75, -102), Vector3(36, 1.5, 12), "rock", Color(0.52, 0.44, 0.42), 4.0)
	for k in 12:
		var ra: float = float(k) * TAU / 12.0
		Fx.glow("cube", Vector3(cos(ra) * 11.0, 1.55, -102.0 + sin(ra) * 6.0), Vector3(0.9, 0.04, 0.3), Vector3(0, -rad_to_deg(ra), 0), Color(1.0, 0.7, 0.3))
	if not Vfx.State_flag("ciclopes_joined"):
		for c in CYCLOPS:
			var cd: Array = c
			var cp: Vector3 = cd[4]
			var cy: Node3D = Companion.cyclops(cd[2], str(cd[1]), float(cd[3]))
			cy.name = "Cyclops_" + str(cd[0])
			cy.position = cp + Vector3(0, 1.5, 0)
			root.add_child(cy)
			Zones.interact(root, cp + Vector3(0, 1.5, 3.4), "talk", str(cd[0]), "HABLAR", "")
			# grilletes y cadenas al muro y a las vigas (nodos propios para poder soltarlos)
			var chain := Node3D.new()
			chain.name = "Chain_" + str(cd[0])
			root.add_child(chain)
			for sd in [-1.0, 1.0]:
				var sdv: float = sd
				for j in 10:
					var t: float = float(j) / 9.0
					var p: Vector3 = Vector3(cp.x + sdv * 1.8, 4.3 - t * 1.0, cp.z).lerp(Vector3(cp.x + sdv * 9.0, 9.5, -111.0), t)
					Zones.deco_box(chain, p, Vector3(0.3, 0.3, 0.3), Color(0.75, 0.5, 0.25) if j % 2 == 0 else Color(1.0, 0.6, 0.2), Vector3(rng.randf() * 90.0, rng.randf() * 90.0, 0), 0.5)
				Zones.deco_box(chain, Vector3(cp.x + sdv * 1.8, 4.3, cp.z), Vector3(0.8, 0.6, 0.8), Color(0.9, 0.55, 0.2), Vector3.ZERO, 0.8)
			var cl := OmniLight3D.new()
			cl.light_color = Color(1.0, 0.65, 0.35)
			cl.light_energy = 1.2
			cl.omni_range = 16.0
			cl.position = cp + Vector3(0, 8.0, 3.0)
			root.add_child(cl)
	for sx8 in [-1.0, 1.0]:
		var s8: float = sx8
		Fx.brazier(root, Vector3(s8 * 22.0, 0, -80.0), Color(1.0, 0.45, 0.15), true, 2.4)
		Fx.brazier(root, Vector3(s8 * 22.0, 0, -66.0), Color(1.0, 0.45, 0.15), false, 2.0)
	# Cofre escondido en un nicho (yelmo de forja)
	Zones.chest(root, Vector3(-44, 0, -24), "forja_c1", 90.0)
	for k in 8:
		if k == 4 or k == 5:
			continue
		var a3: float = float(k) * TAU / 8.0
		var rs3: float = rng.randf_range(1.6, 2.3)
		Nature.add("rock", Vector3(-44 + cos(a3) * 4.2, rs3 * 0.5, -24 + sin(a3) * 4.2), Vector3(rs3, rs3 * 1.1, rs3), Vector3(0, rng.randf() * 180.0, 0), Color(0.4, 0.3, 0.28))
		Nature.collider(root, Vector3(-44 + cos(a3) * 4.2, 0, -24 + sin(a3) * 4.2), rs3 * 0.85, 2.5)
	# Luces y chispas
	for lp in [Vector3(0, 10, 38), Vector3(0, 8, 90), Vector3(0, 12, -14), Vector3(0, 12, -44), Vector3(0, 10, -88), Vector3(-14, 8, -96), Vector3(14, 8, -96)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.3)
		l.light_energy = 1.4
		l.omni_range = 46.0
		l.position = lp
		root.add_child(l)
	Fx.particles(root, Vector3(0, 6, 0), Vector3(90, 6, 200), Color(1.0, 0.55, 0.2), 120, 0.6, 0.05, 8.0)
	Nature.flush(root)
	Fx.flush_glow(root)
	return {"spawn": Vector3(0, 1.1, 100.0)}


static func _lava_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = TIME * 0.35;
	float a = sin(wp.x * 0.45 + t) + sin(wp.z * 0.38 - t * 0.8) + sin((wp.x + wp.z) * 0.22 + t * 0.6) + sin(length(wp.xz - vec2(10.0, 40.0)) * 0.5 - t);
	float b = sin(wp.x * 1.3 - t * 1.4) * sin(wp.z * 1.1 + t) ;
	float v = clamp(a * 0.25 + 0.5 + b * 0.12, 0.0, 1.0);
	float crust = smoothstep(0.55, 0.8, v);
	vec3 hot = vec3(1.6, 0.75, 0.15);
	vec3 mid = vec3(1.0, 0.3, 0.05);
	vec3 dark = vec3(0.16, 0.04, 0.03);
	vec3 c = mix(hot, mid, smoothstep(0.2, 0.55, v));
	c = mix(c, dark, crust);
	ALBEDO = c;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func free_cyclopes(root: Node3D) -> void:
	for c in CYCLOPS:
		var ch: Node = root.get_node_or_null("Chain_" + str(c[0]))
		if ch != null:
			ch.queue_free()


static func _bellows(root: Node3D, pos: Vector3, side: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees = Vector3(0, -90.0 * side, 0)
	root.add_child(g)
	Zones.box(g, Vector3(0, 1.5, 0), Vector3(7.0, 3.0, 3.0), Color(0.35, 0.22, 0.14))
	Zones.deco_box(g, Vector3(0, 3.2, 0), Vector3(6.4, 0.6, 2.6), Color(0.5, 0.3, 0.18))
	Zones.deco_box(g, Vector3(0, 1.5, 1.55), Vector3(7.2, 0.3, 0.1), Color(0.18, 0.18, 0.22))
	Zones.deco_box(g, Vector3(0, 0.8, 1.55), Vector3(7.2, 0.3, 0.1), Color(0.18, 0.18, 0.22))
	Zones.deco_box(g, Vector3(0, 2.4, 1.55), Vector3(7.2, 0.3, 0.1), Color(0.18, 0.18, 0.22))
	Zones.deco_box(g, Vector3(0, 1.2, -2.8), Vector3(0.9, 0.9, 2.6), Color(0.15, 0.15, 0.18))
	Fx.glow("cube", pos + Vector3(-side * 3.5, 1.2, 0), Vector3(0.4, 0.7, 0.7), Vector3.ZERO, Color(1.0, 0.5, 0.15))


static func _furnace(root: Node3D, pos: Vector3, side: float) -> void:
	var g := Node3D.new()
	g.position = pos
	root.add_child(g)
	Zones.tbox(g, Vector3(0, 5, 0), Vector3(14, 10, 12), "rock", Color(0.4, 0.32, 0.3), 3.0)
	Zones.tbox(g, Vector3(0, 15, 0), Vector3(8, 10, 8), "rock", Color(0.34, 0.27, 0.26), 3.0)
	Zones.deco_box(g, Vector3(-side * 7.05, 3.2, 0), Vector3(0.2, 5.0, 6.0), Color(0.05, 0.03, 0.03))
	Zones.deco_box(g, Vector3(-side * 7.15, 3.0, 0), Vector3(0.2, 4.2, 5.0), Color(1.0, 0.45, 0.1), Vector3.ZERO, 2.2)
	Zones.deco_box(g, Vector3(-side * 7.2, 3.0, 0), Vector3(0.2, 2.4, 3.0), Color(1.0, 0.85, 0.4), Vector3.ZERO, 2.8)
	for k in 3:
		Zones.deco_box(g, Vector3(-side * 7.3, 0.9 + float(k) * 2.2, -3.4), Vector3(0.3, 0.5, 0.5), Color(0.18, 0.18, 0.22))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 1.6
	l.omni_range = 18.0
	l.position = Vector3(-side * 10.0, 3.5, 0)
	g.add_child(l)


static func _hammer(root: Node3D, pos: Vector3, side: float) -> void:
	var g := Node3D.new()
	g.position = pos
	root.add_child(g)
	Zones.box(g, Vector3(0, 1.4, 0), Vector3(3.2, 2.8, 3.2), Color(0.3, 0.24, 0.2))
	Zones.deco_box(g, Vector3(0, 3.0, 0), Vector3(3.6, 0.5, 2.0), Color(0.2, 0.2, 0.24))
	var piv := Node3D.new()
	piv.position = Vector3(side * 9.0, 14.0, 0)
	g.add_child(piv)
	Zones.deco_box(piv, Vector3(-side * 4.5, 0, 0), Vector3(9.0, 0.6, 0.6), Color(0.4, 0.28, 0.16))
	Zones.deco_box(piv, Vector3(-side * 9.0, -0.6, 0), Vector3(2.6, 2.0, 2.0), Color(0.22, 0.22, 0.26))
	var tw := piv.create_tween().set_loops()
	tw.tween_property(piv, "rotation:z", deg_to_rad(18.0 * side), 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(piv, "rotation:z", deg_to_rad(-6.0 * side), 0.35).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.4)


static func _anvil(root: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	Valley._anvil(root, pos, rng)
