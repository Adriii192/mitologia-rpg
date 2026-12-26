extends RefCounted

# La gran concha de Nereo (capítulo 5, parte 2): vestíbulo, prueba del canto (4 conchas),
# prueba de las mareas (piedras sobre el abismo), prueba del cangrejo rey y el trono de Nereo.

const Zones = preload("res://zones.gd")
const State = preload("res://state.gd")
const Brea = preload("res://brea.gd")
const Cedro = preload("res://cedro.gd")
const Monster = preload("res://monster.gd")

const SEQ := [2, 0, 3, 1]
const SHELL_X := [-7.5, -2.5, 2.5, 7.5]
const SHELL_Z := 44.0
const SHELL_COLS := [Color(1.0, 0.45, 0.55), Color(1.0, 0.85, 0.35), Color(0.4, 0.95, 0.7), Color(0.5, 0.6, 1.0)]
const SONG_Z := 58.0
const ARENA_Z := 127.0
const GATE_Z := 142.0
const THRONE_Z := 172.0
const PEARL := Color(0.86, 0.78, 0.84)


static func build(root: Node3D) -> Dictionary:
	var env: Environment = Zones.environment(root, Color(0.04, 0.16, 0.24), Color(0.6, 0.78, 0.88), 0.95, 0.6, Color(0.8, 0.95, 1.0))
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.35, 0.45)
	env.fog_density = 0.008
	# Paredes de nacar a ambos lados y al fondo
	Zones.tbox(root, Vector3(-13.5, 7, 90), Vector3(1, 14, 200), "sand", PEARL, 3.0)
	Zones.tbox(root, Vector3(13.5, 7, 90), Vector3(1, 14, 200), "sand", PEARL, 3.0)
	Zones.tbox(root, Vector3(0, 7, 188), Vector3(28, 14, 1), "sand", PEARL, 3.0)
	Zones.tbox(root, Vector3(0, 7, -6), Vector3(28, 14, 1), "sand", PEARL, 3.0)
	# Costillas de la concha, techo y brillo suave
	for k in 17:
		var z: float = float(k) * 11.5
		for sx in [-1.0, 1.0]:
			var s: float = sx
			Zones.deco_box(root, Vector3(s * 12.8, 7.0, z), Vector3(0.7, 14.0, 1.0), Color(0.95, 0.7, 0.8), Vector3(0, 0, s * 4.0), 0.25)
		Zones.deco_box(root, Vector3(0, 14.2, z), Vector3(28, 0.6, 1.0), Color(0.9, 0.72, 0.82), Vector3.ZERO, 0.2)
	Zones.deco_box(root, Vector3(0, 14.6, 90), Vector3(28, 0.4, 200), Color(0.15, 0.3, 0.45))
	for lz in [10.0, 40.0, 92.0, 126.0, 168.0]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.7, 0.9, 1.0)
		l.light_energy = 1.2
		l.omni_range = 22.0
		l.position = Vector3(0, 9.0, lz)
		root.add_child(l)
	# A: vestibulo
	Zones.tbox(root, Vector3(0, -0.5, 9), Vector3(26, 1, 28), "sand", Color(0.85, 0.8, 0.88), 3.0)
	Zones.portal(root, Vector3(0, 0, 0.5), "arrecife", "Salir de la concha", Color(0.35, 0.7, 1.0))
	Zones.deco_box(root, Vector3(-4.5, 0.7, 10), Vector3(1.2, 1.4, 0.35), Color(0.75, 0.7, 0.75))
	Zones.interact(root, Vector3(-4.5, 0, 10), "talk", "tablilla_concha", "LEER", "")
	# B: prueba del canto
	Zones.tbox(root, Vector3(0, -0.5, 40), Vector3(26, 1, 36), "sand", Color(0.82, 0.8, 0.9), 3.0)
	_mother(root, Vector3(0, 0, 31.0))
	Zones.interact(root, Vector3(0, 0, 29.0), "talk", "concha_madre", "ESCUCHAR", "")
	for i in 4:
		_shell(root, i)
	if not State.flags.has("prueba_canto"):
		var g := Node3D.new()
		g.name = "SongWall"
		Zones.wall(g, Vector3(0, 3, SONG_Z), Vector3(26, 6, 1.2))
		Zones.deco_box(g, Vector3(0, 3, SONG_Z), Vector3(26, 6, 0.6), Color(0.45, 0.55, 0.8), Vector3.ZERO, 0.5)
		for k in 4:
			Zones.deco_box(g, Vector3(-7.5 + float(k) * 5.0, 3.0, SONG_Z - 0.4), Vector3(1.0, 1.0, 0.1), SHELL_COLS[SEQ[k]], Vector3(0, 0, 45), 2.0)
		root.add_child(g)
	# C: prueba de las mareas
	var abyss := Zones.deco_box(root, Vector3(0, -9, 86), Vector3(26, 0.4, 58), Color(0.01, 0.07, 0.13))
	Zones.tbox(root, Vector3(0, -0.5, 62), Vector3(14, 1, 8), "sand", Color(0.8, 0.78, 0.9), 2.0)
	Cedro._cp(root, Vector3(0, 0, 60.5))
	var ax: Array = [0.0, -3.0, 2.5, -2.0, 3.0]
	for i in ax.size():
		Brea._slab(root, Vector3(float(ax[i]), 0.0, 69.5 + 4.2 * float(i)), i % 2 == 1)
	Zones.tbox(root, Vector3(0, -0.5, 93), Vector3(14, 1, 8), "sand", Color(0.8, 0.78, 0.9), 2.0)
	Cedro._cp(root, Vector3(0, 0, 91.5))
	var bx: Array = [-2.5, 2.0, 0.0]
	for i in bx.size():
		Brea._slab(root, Vector3(float(bx[i]), 0.0, 100.5 + 4.2 * float(i)), i % 2 == 0)
	# D: arena del cangrejo rey
	Zones.tbox(root, Vector3(0, -0.5, 126.5), Vector3(26, 1, 29), "sand", Color(0.9, 0.8, 0.84), 3.0)
	Cedro._cp(root, Vector3(0, 0, 114.0))
	if not State.flags.has("prueba_rey"):
		var king: Node3D = Monster.build("cangrejo_rey", Color(0.95, 0.5, 0.4))
		king.name = "ReyDormido"
		king.position = Vector3(0, 0, ARENA_Z)
		king.scale = Vector3.ONE * 2.4
		root.add_child(king)
		Zones.interact(root, Vector3(0, 0, ARENA_Z - 8.0), "talk", "rey_cangrejo", "EXAMINAR", "")
		var tg := Node3D.new()
		tg.name = "ThroneWall"
		Zones.wall(tg, Vector3(0, 3, GATE_Z), Vector3(26, 6, 1.2))
		Zones.deco_box(tg, Vector3(0, 3, GATE_Z), Vector3(26, 6, 0.6), Color(0.85, 0.55, 0.6), Vector3.ZERO, 0.5)
		Zones.deco_box(tg, Vector3(0, 3, GATE_Z - 0.4), Vector3(3.0, 3.0, 0.1), Color(1.0, 0.9, 0.7), Vector3(0, 0, 45), 2.0)
		root.add_child(tg)
	# E: el trono
	Zones.tbox(root, Vector3(0, -0.5, 164), Vector3(26, 1, 44), "sand", Color(0.92, 0.84, 0.9), 3.0)
	Zones.deco_box(root, Vector3(0, 0.3, THRONE_Z), Vector3(12, 0.6, 9), Color(0.9, 0.7, 0.78))
	Zones.deco_box(root, Vector3(0, 0.9, THRONE_Z + 1.0), Vector3(8, 0.6, 6), Color(0.95, 0.78, 0.84))
	Zones.deco_box(root, Vector3(0, 3.0, THRONE_Z + 3.6), Vector3(5, 6, 0.6), Color(0.95, 0.55, 0.45), Vector3.ZERO, 0.3)
	Zones.deco_box(root, Vector3(0, 6.4, THRONE_Z + 3.4), Vector3(6.2, 0.6, 0.8), Color(1.0, 0.85, 0.55), Vector3.ZERO, 0.6)
	if not State.flags.has("nereo_done"):
		var nr: Node3D = Monster.build("nereo", Color(0.45, 0.7, 0.65))
		nr.name = "NereoTrono"
		nr.position = Vector3(0, 1.2, THRONE_Z + 1.5)
		nr.scale = Vector3.ONE * 1.5
		root.add_child(nr)
		Zones.interact(root, Vector3(0, 0, THRONE_Z - 6.0), "talk", "nereo_trono", "HABLAR", "")
	else:
		Zones.deco_box(root, Vector3(0, 1.5, THRONE_Z + 1.5), Vector3(1.2, 0.2, 1.2), Color(0.6, 0.9, 0.9), Vector3.ZERO, 0.6)
	Cedro._cp(root, Vector3(0, 0, 146.0))
	return {"spawn": Vector3(0, 1.1, 6.0)}


static func _mother(root: Node3D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	root.add_child(g)
	Zones.deco_box(g, Vector3(0, 0.5, 0), Vector3(3.0, 1.0, 2.0), Color(0.7, 0.66, 0.72))
	for k in 5:
		var a: float = (float(k) - 2.0) * 22.0
		Zones.deco_box(g, Vector3(sin(deg_to_rad(a)) * 1.2, 2.0, -0.2), Vector3(0.9, 2.6, 0.35), Color(0.95, 0.75, 0.85), Vector3(0, a * -0.4, a * 0.5), 0.5)


static func _shell(root: Node3D, i: int) -> void:
	var g := Node3D.new()
	g.name = "Shell_%d" % i
	g.position = Vector3(SHELL_X[i], 0, SHELL_Z)
	root.add_child(g)
	Zones.deco_box(g, Vector3(0, 0.5, 0), Vector3(1.6, 1.0, 1.6), Color(0.65, 0.62, 0.68))
	var gem := Zones.deco_box(g, Vector3(0, 1.7, 0), Vector3(1.1, 1.1, 0.5), SHELL_COLS[i], Vector3(0, 0, 45), 0.2)
	gem.name = "Gem"
	Zones.interact(root, Vector3(SHELL_X[i], 0, SHELL_Z - 2.0), "talk", "shell_%d" % i, "TOCAR", "")


static func set_shell(root: Node3D, i: int, lit: bool) -> void:
	var g: Node = root.get_node_or_null("Shell_%d" % i)
	if g == null:
		return
	(g.get_node("Gem") as MeshInstance3D).material_override = Zones.mat(SHELL_COLS[i], 3.5 if lit else 0.2)


static func open_song(root: Node3D) -> void:
	var w: Node = root.get_node_or_null("SongWall")
	if w != null:
		w.queue_free()


static func open_throne(root: Node3D) -> void:
	var w: Node = root.get_node_or_null("ThroneWall")
	if w != null:
		w.queue_free()
	var k: Node = root.get_node_or_null("ReyDormido")
	if k != null:
		k.queue_free()
