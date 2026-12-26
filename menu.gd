extends CanvasLayer

# Menu de personajes: Equipo, Habilidades, Estado (+ cuerno y dracmas).

signal closed
signal horn_pressed
signal tutorial_done

const State = preload("res://state.gd")
const Character = preload("res://character.gd")
const Fx = preload("res://fx.gd")

var ui: Control
var page: int = 0          # 0 estado, 1 equipo, 2 habilidades, 3 parametros
var who: int = 0           # indice del personaje
var sel_mode: bool = false # false = lista del grupo, true = ficha del personaje
var conf_id: String = ""   # confirmacion de quitar un objeto a otro personaje
var ov: Dictionary = {}    # cuadro de ayuda: {"title", "text", "pulse"}
var ov_key: String = ""
var bag_tab: int = 0
var quest_tab: int = 0
var quest_off: int = 0
var bag_sel: String = ""
var _tex: Dictionary = {}
var slot_sel: String = "weapon"
var horn_ok: bool = true
var horn_msg: String = ""
var note: String = ""
var note_t: float = 0.0
var tut: int = -1           # -1 sin tutorial, 0 equipo, 1 arma, 2 palo
var svp: SubViewport
var svc: SubViewportContainer
var model: Node3D
var spin: float = 0.0
const SLOTS := ["weapon", "helmet", "armor", "shield"]
const TABS := ["Estado", "Equipo", "Habilidades", "Parámetros", "Bolsa", "Misiones"]
const BAG_TABS := ["Equipo", "Consumibles", "Artefactos", "Clave"]
const INFO := {
	"0": ["ESTADO", "Aquí ves de un vistazo la vida (PV), los puntos de magia (PM) y la experiencia del personaje.\n\nAbajo aparece su punto fuerte: si equipas lo que le va, gana un plus extra en sus parámetros."],
	"1": ["EQUIPO", "Cada personaje tiene 4 huecos: ARMA, CASCO, ARMADURA y ESCUDO.\n\n1) Toca un hueco de la izquierda.\n2) A la derecha elige el objeto para equiparlo. «Quitar» lo desequipa.\n\nLo que llevas puesto se ve en combate y cambia tus parámetros (en verde)."],
	"2": ["HABILIDADES", "Las habilidades se usan en combate gastando PM.\n\nLos huecos con «?» están bloqueados: se desbloquean al subir de nivel, y cada personaje aprende las suyas."],
	"3": ["PARÁMETROS", "Al subir de nivel ganas puntos (5 por nivel, 10 cada 10 niveles). Pulsa «+» para gastarlos:\n\nVida: aguantas más golpes.  PM: más magia.\nAtaque: más daño.  Defensa: menos daño físico.\nAt. Especial: más poder mágico.  Def. Especial: menos daño mágico.\nVelocidad: actúas antes.  Crítico: más golpes críticos.\nEvasión: esquivas más ataques."],
	"4": ["BOLSA", "Aquí guardas todo lo que vas encontrando, ordenado en pestañas:\n\nEQUIPO: armas, cascos, armaduras y escudos (se equipan en la pestaña Equipo).\nCONSUMIBLES: pociones y éteres. Toca uno y luego toca a un personaje de la derecha para usarlo.\nARTEFACTOS: los objetos míticos especiales que irás consiguiendo.\nCLAVE: objetos importantes de la historia."],
	"5": ["MISIONES", "Aquí ves lo que tienes entre manos, paso a paso, con una pista de dónde seguir.\n\nLas misiones terminadas pasan a la pestaña COMPLETADAS."],
	"horn": ["EL CUERNO DE AMALTEA", "Aquí, en el MENÚ (el botón de arriba a la derecha de la pantalla), está el Cuerno de Amaltea, abajo a la izquierda.\n\nPúlsalo para viajar al campamento y volver después al mismo sitio.\n\nSolo funciona en lugares tranquilos: donde hay peligro, el cuerno se niega."],
}


func open(p_horn_ok: bool, p_horn_msg: String, tutorial: bool, horn_tut: bool = false) -> void:
	layer = 40
	horn_ok = p_horn_ok
	horn_msg = p_horn_msg
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw)
	add_child(ui)
	svc = SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(svc)
	svp = SubViewport.new()
	svp.own_world_3d = true
	svp.transparent_bg = true
	svp.size = Vector2i(300, 360)
	svc.add_child(svp)
	var cam := Camera3D.new()
	cam.fov = 38.0
	svp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.25, 4.6), Vector3(0, 1.0, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -25, 0)
	sun.light_energy = 1.1
	svp.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.82, 0.95)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	_layout()
	_build_model()
	if tutorial:
		tut = 0
		page = 0
		sel_mode = true
	elif horn_tut:
		_show_info("horn", true)


func _v() -> Vector2:
	return get_viewport().get_visible_rect().size


func _s() -> float:
	return _v().y / 720.0


func _layout() -> void:
	var s: float = _s()
	svc.position = Vector2(30.0 * s, 150.0 * s)
	svc.size = Vector2(250.0 * s, 300.0 * s)


func _build_model() -> void:
	if model != null:
		model.queue_free()
	var f = State.party[who]
	model = Character.preset(str(f.fname), f.color)
	Character.equip(model, f.equip)
	svp.add_child(model)
	model.rotation.y = PI


func _process(delta: float) -> void:
	spin += delta
	if model != null and is_instance_valid(model):
		model.rotation.y = PI + sin(spin * 0.8) * 0.7
	if note_t > 0.0:
		note_t -= delta
	if ui != null:
		ui.queue_redraw()


# ---------- Rectangulos ----------

func _tab_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2((300.0 + float(i) * 150.0) * s, 14.0 * s, 144.0 * s, 52.0 * s)


func _gfx_rect() -> Rect2:
	var s: float = _s()
	return Rect2(_v().x - 330.0 * s, 14.0 * s, 230.0 * s, 52.0 * s)


func _close_rect() -> Rect2:
	var s: float = _s()
	return Rect2(_v().x - 84.0 * s, 14.0 * s, 64.0 * s, 52.0 * s)


func _cr() -> float:
	return _v().x - 300.0 * _s()


func _card_rect(i: int) -> Rect2:
	var s: float = _s()
	var n: int = maxi(State.party.size(), 1)
	var h: float = minf(120.0, (720.0 - 110.0) / float(n) - 10.0)
	return Rect2(_v().x - 280.0 * s, (92.0 + float(i) * (h + 10.0)) * s, 260.0 * s, h * s)


func _list_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2(320.0 * s, (132.0 + float(i) * 166.0) * s, _v().x - 420.0 * s, 154.0 * s)


func _sub_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2((320.0 + float(i) * 176.0) * s, 84.0 * s, 166.0 * s, 44.0 * s)


func _bag_row(i: int) -> Rect2:
	var s: float = _s()
	return Rect2(320.0 * s, (140.0 + float(i) * 72.0) * s, _cr() - 320.0 * s, 64.0 * s)


func _bag_items() -> Array:
	var out: Array = []
	if bag_tab == 0:
		for id in State.inventory:
			out.append(str(id))
	elif bag_tab == 1:
		for id in State.cons.keys():
			if int(State.cons[id]) > 0:
				out.append(str(id))
	elif bag_tab == 2:
		if State.flags.has("pluma"):
			out.append("_pluma")
		if State.flags.has("rayo"):
			out.append("_rayo")
		if State.flags.has("diente"):
			out.append("_diente")
		if State.flags.has("diente2"):
			out.append("_diente2")
	elif bag_tab == 3:
		if State.flags.has("intro_done"):
			out.append("_libro")
			out.append("_cuerno")
		if State.flags.has("sello"):
			out.append("_sello")
		if State.flags.has("lino"):
			out.append("_lino")
		if State.flags.has("brea"):
			out.append("_brea")
		if State.flags.has("cedro"):
			out.append("_cedro")
		if State.flags.has("pagina"):
			out.append("_pagina")
		if State.flags.has("barco_quest"):
			out.append("_lista_barco")
	return out


func _back_rect() -> Rect2:
	var s: float = _s()
	return Rect2(30.0 * s, 84.0 * s, 250.0 * s, 54.0 * s)


func _horn_rect() -> Rect2:
	var s: float = _s()
	return Rect2(30.0 * s, _v().y - 76.0 * s, 250.0 * s, 56.0 * s)


func _slot_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2(320.0 * s, (90.0 + float(i) * 84.0) * s, 330.0 * s, 74.0 * s)


func _item_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2(670.0 * s, (90.0 + float(i) * 66.0) * s, _cr() - 670.0 * s, 58.0 * s)


func _plus_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2(_cr() - 120.0 * s, (118.0 + float(i) * 52.0) * s, 110.0 * s, 44.0 * s)


func _minus_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2(_cr() - 240.0 * s, (118.0 + float(i) * 52.0) * s, 110.0 * s, 44.0 * s)


func _accept_rect() -> Rect2:
	var s: float = _s()
	return Rect2(320.0 * s, (118.0 + float(State.STAT_KEYS.size()) * 52.0 + 8.0) * s, 420.0 * s, 54.0 * s)


func _pend_total(f) -> int:
	var t: int = 0
	for k in f.pend.keys():
		t += int(f.pend[k])
	return t


func _ov_panel() -> Rect2:
	var s: float = _s()
	var w: float = minf(900.0 * s, _v().x - 360.0 * s)
	var x0: float = 300.0 * s + (_v().x - 300.0 * s - w) * 0.5
	return Rect2(x0, 100.0 * s, w, _v().y - 200.0 * s)


func _ov_button() -> Rect2:
	var p: Rect2 = _ov_panel()
	var s: float = _s()
	return Rect2(p.position.x + p.size.x * 0.5 - 130.0 * s, p.position.y + p.size.y - 76.0 * s, 260.0 * s, 56.0 * s)


func _show_info(key: String, force: bool = false) -> void:
	if not INFO.has(key):
		return
	if not force and State.flags.has("mt_" + key):
		return
	ov = {"title": str((INFO[key] as Array)[0]), "text": str((INFO[key] as Array)[1])}
	ov_key = key


func _enter_page(i: int) -> void:
	page = i
	sel_mode = true
	if tut < 0:
		_show_info(str(i))


func _portrait(n: String) -> Texture2D:
	if _tex.has(n):
		return _tex[n] as Texture2D
	var t: Texture2D = null
	for ext in [".png", ".jpg", ".jpeg"]:
		var p: String = "res://portraits/" + n.to_lower() + str(ext)
		if ResourceLoader.exists(p):
			t = load(p) as Texture2D
			break
	_tex[n] = t
	return t


func _candidates() -> Array:
	var out: Array = []
	for id in State.inventory:
		if str((State.ITEMS[id] as Dictionary)["slot"]) == slot_sel and State.can_equip(State.party[who], str(id)):
			out.append(id)
	return out


# ---------- Entrada ----------

func _conf_yes() -> Rect2:
	var p: Rect2 = _ov_panel()
	var s: float = _s()
	return Rect2(p.position.x + p.size.x * 0.5 - 280.0 * s, p.position.y + p.size.y - 76.0 * s, 250.0 * s, 56.0 * s)


func _conf_no() -> Rect2:
	var y: Rect2 = _conf_yes()
	return Rect2(y.position.x + _s() * 310.0, y.position.y, y.size.x, y.size.y)


func handle_touch(pos: Vector2) -> void:
	if conf_id != "":
		if _conf_yes().has_point(pos):
			var f0 = State.party[who]
			var own = State.equipped_by(conf_id)
			if own != null and own != f0:
				State.unequip(own, str(State.ITEMS[conf_id]["slot"]))
			State.equip_item(f0, conf_id)
			conf_id = ""
			_build_model()
		elif _conf_no().has_point(pos):
			conf_id = ""
		return
	if not ov.is_empty():
		if _ov_button().has_point(pos):
			State.flags["mt_" + ov_key] = true
			ov = {}
			if ov_key == "horn":
				tutorial_done.emit()
		return
	if _gfx_rect().has_point(pos) and tut < 0:
		Fx.set_level((Fx.get_level() + 1) % 3)
		_note("Gráficos: %s (se aplica al cambiar de zona)" % Fx.level_name())
		return
	if _close_rect().has_point(pos):
		if tut >= 0:
			_note("Primero completa el tutorial.")
			return
		closed.emit()
		return
	for i in 6:
		if _tab_rect(i).has_point(pos):
			if tut >= 0 and i != 1:
				return
			if tut == 0 and i == 1:
				page = 1
				tut = 1
				return
			_enter_page(i)
			return
	if tut >= 0:
		if tut == 1:
			if _slot_rect(0).has_point(pos):
				slot_sel = "weapon"
				tut = 2
			return
		if tut == 2:
			var cand0: Array = _candidates()
			for i in cand0.size():
				if _item_rect(i + 1).has_point(pos) and str(cand0[i]) == "palo":
					State.equip_item(State.party[who], "palo")
					_build_model()
					tut = -1
					State.flags["mt_1"] = true
					_note("¡Listo! Ahora Aris lleva el palo, y se verá en combate.")
					tutorial_done.emit()
			return
		return
	if not sel_mode:
		for i in State.party.size():
			if _list_rect(i).has_point(pos):
				who = i
				_build_model()
				_enter_page(0)
				return
	else:
		for i in State.party.size():
			if _card_rect(i).has_point(pos):
				if page == 4 and bag_tab == 1 and bag_sel != "":
					_use_cons(bag_sel, State.party[i])
					return
				who = i
				_build_model()
				return
	if _horn_rect().has_point(pos):
		if horn_ok:
			horn_pressed.emit()
		else:
			_note(horn_msg)
		return
	if sel_mode and _back_rect().has_point(pos):
		sel_mode = false
		return
	if not sel_mode:
		return
	var f = State.party[who]
	if page == 1:
		for i in 4:
			if _slot_rect(i).has_point(pos):
				slot_sel = SLOTS[i]
				return
		var cand: Array = _candidates()
		if _item_rect(0).has_point(pos):
			State.unequip(f, slot_sel)
			_build_model()
			return
		for i in cand.size():
			if _item_rect(i + 1).has_point(pos):
				var id: String = str(cand[i])
				var owner = State.equipped_by(id)
				if owner != null and owner != f:
					conf_id = id
					return
				State.equip_item(f, id)
				_build_model()
				return
	elif page == 4:
		for i in 4:
			if _sub_rect(i).has_point(pos):
				bag_tab = i
				bag_sel = ""
				return
		if bag_tab == 1:
			var its: Array = _bag_items()
			for i in its.size():
				if _bag_row(i).has_point(pos):
					bag_sel = "" if bag_sel == str(its[i]) else str(its[i])
					if bag_sel != "":
						_note("Toca a quién quieres darle el objeto (personajes de la derecha).")
					return
	elif page == 5:
		for i in 2:
			if _sub_rect(i).has_point(pos):
				quest_tab = i
				quest_off = 0
				return
		if _sub_rect(2).has_point(pos):
			quest_off = maxi(0, quest_off - 1)
			return
		if _sub_rect(3).has_point(pos):
			quest_off += 1
			return
	elif page == 3:
		if _pend_total(f) > 0 and _accept_rect().has_point(pos):
			f.pend = {}
			_note("Puntos fijados. Ya no se pueden quitar.")
			return
		for i in State.STAT_KEYS.size():
			var km: String = State.STAT_KEYS[i]
			if _minus_rect(i).has_point(pos) and int(f.pend.get(km, 0)) > 0:
				f.pend[km] = int(f.pend[km]) - 1
				f.pts[km] = int(f.pts[km]) - 1
				f.free_pts += 1
				var oldhp2: int = f.max_hp
				State.refresh(f)
				if km == "hp":
					f.hp = maxi(1, mini(f.hp, f.max_hp))
				if km == "mp":
					f.mp = mini(f.mp, f.max_mp)
				return
			if _plus_rect(i).has_point(pos) and f.free_pts > 0:
				var k: String = State.STAT_KEYS[i]
				f.pend[k] = int(f.pend.get(k, 0)) + 1
				f.pts[k] = int(f.pts[k]) + 1
				f.free_pts -= 1
				var oldhp: int = f.max_hp
				State.refresh(f)
				if k == "hp":
					f.hp += f.max_hp - oldhp
				if k == "mp":
					f.mp = mini(f.max_mp, f.mp + 2)
				return


func _use_cons(id: String, f) -> void:
	var d: Dictionary = State.CONSUMABLES[id]
	var healed: bool = false
	if d.has("hp") and f.hp < f.max_hp:
		f.hp = mini(f.max_hp, f.hp + int(d["hp"]))
		healed = true
	if d.has("mp") and f.mp < f.max_mp:
		f.mp = mini(f.max_mp, f.mp + int(d["mp"]))
		healed = true
	if not healed:
		_note("%s ya está al máximo." % f.fname)
		return
	State.cons[id] = int(State.cons[id]) - 1
	if int(State.cons[id]) <= 0:
		State.cons.erase(id)
		bag_sel = ""
	_note("%s usa %s." % [f.fname, str(d["name"])])


func _note(t: String) -> void:
	note = t
	note_t = 3.0


# ---------- Dibujo ----------

func _panel(r: Rect2, fill: Color, border: Color, bw: int = 3) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(int(12.0 * _s()))
	ui.draw_style_box(sb, r)


func _txt(t: String, pos: Vector2, size: float, col: Color = Color(1, 1, 1), w: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	ui.draw_string(ThemeDB.fallback_font, pos, t, align, w, int(size * _s()), col)


func _ctr(t: String, r: Rect2, size: float, col: Color = Color(1, 1, 1)) -> void:
	var sz: float = size * _s()
	ui.draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + sz * 0.35), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(sz), col)


func _bar(r: Rect2, frac: float, col: Color) -> void:
	ui.draw_rect(r, Color(0, 0, 0, 0.6))
	ui.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), col)


func _bonus_text(id: String) -> String:
	var it: Dictionary = State.ITEMS[id]
	var parts: Array = []
	var names := {"atk": "Atq", "def": "Def", "mag": "AtE", "sdef": "DfE", "spd": "Vel", "crit": "Crít", "eva": "Eva", "hp": "Vida", "mp": "PM"}
	for k in ["atk", "def", "mag", "sdef", "spd", "crit", "eva", "hp", "mp"]:
		if it.has(k):
			var v: int = int(it[k])
			parts.append("%s %s%d" % [names[k], "+" if v >= 0 else "", v])
	return "  ".join(parts)


func _pulse(r: Rect2) -> void:
	var a: float = 0.5 + 0.5 * sin(spin * 6.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.9, 0.3, 0.12 * a)
	sb.border_color = Color(1, 0.9, 0.3, 0.6 + 0.4 * a)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(14)
	ui.draw_style_box(sb, r.grow(6.0))


func _dot(c: Vector2) -> void:
	var s: float = _s()
	ui.draw_circle(c, 13.0 * s, Color(1, 1, 1))
	ui.draw_circle(c, 10.0 * s, Color(1.0, 0.25, 0.22))


func _draw() -> void:
	var v: Vector2 = _v()
	var s: float = _s()
	var gold := Color(0.85, 0.7, 0.3)
	ui.draw_rect(Rect2(Vector2.ZERO, v), Color(0.05, 0.06, 0.13, 0.97))
	ui.draw_rect(Rect2(0, 0, v.x, 80.0 * s), Color(0.1, 0.12, 0.25, 1.0))
	_txt("MENÚ", Vector2(30.0 * s, 52.0 * s), 38.0, Color(0.95, 0.8, 0.35))
	var f = State.party[who]
	for i in 6:
		var r: Rect2 = _tab_rect(i)
		var sel: bool = sel_mode and i == page
		_panel(r, Color(0.3, 0.38, 0.65, 1.0) if sel else Color(0.13, 0.16, 0.3, 1.0), gold if sel else Color(0.4, 0.45, 0.6))
		_ctr(TABS[i], r, 22.0, Color(1, 1, 1) if (tut < 0 or i == 1) else Color(0.5, 0.5, 0.55))
		if i == 3 and f.free_pts > 0:
			_dot(r.position + Vector2(r.size.x - 8.0 * s, 8.0 * s))
	if tut < 0:
		_panel(_gfx_rect(), Color(0.13, 0.16, 0.3, 1.0), Color(0.4, 0.45, 0.6))
		_ctr("Gráficos: " + Fx.level_name(), _gfx_rect(), 20.0)
	_panel(_close_rect(), Color(0.4, 0.15, 0.15, 1.0), Color(0.9, 0.5, 0.4))
	_ctr("X", _close_rect(), 28.0)
	_txt("Dracmas: %d" % State.dracmas, Vector2(34.0 * s, 622.0 * s), 20.0, Color(1.0, 0.88, 0.4))
	# Panel izquierdo
	_panel(Rect2(20.0 * s, 78.0 * s, 270.0 * s, v.y - 98.0 * s), Color(0.09, 0.1, 0.2, 1.0), Color(0.3, 0.35, 0.55))
	if sel_mode:
		var br: Rect2 = _back_rect()
		_panel(br, Color(0.13, 0.16, 0.3, 1.0), Color(0.4, 0.45, 0.6))
		_ctr("◄ Grupo", br, 24.0)
	else:
		_txt("Grupo", Vector2(34.0 * s, 124.0 * s), 30.0, Color(0.95, 0.8, 0.35))
	_txt("%s  Nv %d" % [f.fname, f.level], Vector2(34.0 * s, 480.0 * s), 28.0)
	_txt("PV %d/%d" % [f.hp, f.max_hp], Vector2(34.0 * s, 508.0 * s), 20.0, Color(0.9, 0.9, 0.9))
	_bar(Rect2(34.0 * s, 514.0 * s, 240.0 * s, 12.0 * s), float(f.hp) / float(f.max_hp), Color(0.3, 0.85, 0.35))
	_txt("PM %d/%d" % [f.mp, f.max_mp], Vector2(34.0 * s, 548.0 * s), 20.0, Color(0.9, 0.9, 0.9))
	_bar(Rect2(34.0 * s, 554.0 * s, 240.0 * s, 12.0 * s), float(f.mp) / float(maxi(f.max_mp, 1)), Color(0.3, 0.55, 0.95))
	_txt("EXP %d/%d" % [f.xp, f.xp_needed()], Vector2(34.0 * s, 588.0 * s), 18.0, Color(0.85, 0.8, 0.5))
	_bar(Rect2(34.0 * s, 594.0 * s, 240.0 * s, 8.0 * s), float(f.xp) / float(f.xp_needed()), Color(0.8, 0.7, 0.3))
	var hr: Rect2 = _horn_rect()
	_panel(hr, Color(0.55, 0.42, 0.12, 1.0) if horn_ok else Color(0.2, 0.2, 0.24, 1.0), gold if horn_ok else Color(0.4, 0.4, 0.45))
	_ctr("Cuerno de Amaltea", hr, 22.0, Color(1, 1, 1) if horn_ok else Color(0.6, 0.6, 0.65))
	# Columna derecha: grupo con retrato y nombre (solo en las fichas)
	for i in (State.party.size() if sel_mode else 0):
		var cr: Rect2 = _card_rect(i)
		var p = State.party[i]
		var on: bool = i == who
		_panel(cr, Color(0.3, 0.38, 0.65, 1.0) if on else Color(0.13, 0.16, 0.3, 1.0), gold if on else Color(0.4, 0.45, 0.6))
		var ph: float = cr.size.y - 16.0 * s
		var pr := Rect2(cr.position + Vector2(8.0 * s, 8.0 * s), Vector2(ph, ph))
		var tex: Texture2D = _portrait(str(p.fname))
		if tex != null:
			ui.draw_texture_rect(tex, pr, false)
		else:
			ui.draw_rect(pr, Color(0.2, 0.22, 0.35))
		ui.draw_rect(pr, gold, false, 2.0)
		_txt(str(p.fname), Vector2(pr.end.x + 12.0 * s, cr.position.y + 44.0 * s), 28.0)
		_txt("Nv %d" % p.level, Vector2(pr.end.x + 12.0 * s, cr.position.y + 74.0 * s), 20.0, Color(0.85, 0.85, 0.9))
		_bar(Rect2(pr.end.x + 12.0 * s, cr.position.y + 86.0 * s, cr.size.x - ph - 36.0 * s, 8.0 * s), float(p.hp) / float(maxi(p.max_hp, 1)), Color(0.3, 0.85, 0.35))
		if p.free_pts > 0:
			_dot(cr.position + Vector2(cr.size.x - 6.0 * s, 6.0 * s))
	# Contenido
	if not sel_mode:
		_draw_list()
	elif page == 0:
		_draw_state(f)
	elif page == 1:
		_draw_equip(f)
	elif page == 2:
		_draw_skills(f)
	elif page == 4:
		_draw_bag()
	elif page == 5:
		_draw_quests()
	else:
		_draw_stats(f)
	if note_t > 0.0:
		var nr := Rect2(v.x * 0.5 - 420.0 * s, v.y - 90.0 * s, 840.0 * s, 64.0 * s)
		_panel(nr, Color(0.08, 0.1, 0.2, 0.97), gold)
		_ctr(note, nr, 22.0)
	if tut >= 0:
		var msgs := ["Toca la pestaña EQUIPO.", "Toca el hueco de ARMA.", "Toca el PALO para equiparlo."]
		var tr := Rect2(v.x * 0.5 - 420.0 * s, v.y - 90.0 * s, 840.0 * s, 64.0 * s)
		_panel(tr, Color(0.1, 0.14, 0.3, 0.98), Color(1, 0.9, 0.3), 4)
		_ctr("Tutorial: " + msgs[tut], tr, 24.0, Color(1, 0.95, 0.6))
		if tut == 0:
			_pulse(_tab_rect(1))
		elif tut == 1:
			_pulse(_slot_rect(0))
		elif tut == 2:
			var cand: Array = _candidates()
			for i in cand.size():
				if str(cand[i]) == "palo":
					_pulse(_item_rect(i + 1))
	if not ov.is_empty():
		_draw_overlay()
	if conf_id != "":
		_draw_conf()


func _draw_conf() -> void:
	var s: float = _s()
	var v: Vector2 = _v()
	ui.draw_rect(Rect2(300.0 * s, 78.0 * s, v.x - 300.0 * s, v.y - 78.0 * s), Color(0, 0, 0, 0.7))
	var p: Rect2 = _ov_panel()
	_panel(p, Color(0.1, 0.14, 0.3, 1.0), Color(1, 0.9, 0.3), 4)
	var own = State.equipped_by(conf_id)
	var nm: String = str(State.ITEMS[conf_id]["name"])
	_txt("¿Cambiar de dueño?", Vector2(p.position.x + 30.0 * s, p.position.y + 54.0 * s), 34.0, Color(1, 0.9, 0.45))
	var t: String = "«%s» lo lleva %s. Si continúas, se lo quitarás y lo llevará %s." % [nm, str(own.fname) if own != null else "otro", str(State.party[who].fname)]
	ui.draw_multiline_string(ThemeDB.fallback_font, Vector2(p.position.x + 30.0 * s, p.position.y + 100.0 * s), t, HORIZONTAL_ALIGNMENT_LEFT, p.size.x - 60.0 * s, int(23.0 * s), -1, Color(1, 1, 1))
	var y: Rect2 = _conf_yes()
	_panel(y, Color(0.2, 0.5, 0.25, 1.0), Color(0.5, 0.9, 0.5))
	_ctr("SÍ, CAMBIAR", y, 22.0)
	var n: Rect2 = _conf_no()
	_panel(n, Color(0.45, 0.2, 0.2, 1.0), Color(0.9, 0.5, 0.5))
	_ctr("NO", n, 22.0)


func _draw_overlay() -> void:
	var s: float = _s()
	var v: Vector2 = _v()
	ui.draw_rect(Rect2(300.0 * s, 78.0 * s, v.x - 300.0 * s, v.y - 78.0 * s), Color(0, 0, 0, 0.7))
	var p: Rect2 = _ov_panel()
	_panel(p, Color(0.1, 0.14, 0.3, 1.0), Color(1, 0.9, 0.3), 4)
	_txt(str(ov["title"]), Vector2(p.position.x + 30.0 * s, p.position.y + 54.0 * s), 34.0, Color(1, 0.9, 0.45))
	ui.draw_multiline_string(ThemeDB.fallback_font, Vector2(p.position.x + 30.0 * s, p.position.y + 100.0 * s), str(ov["text"]), HORIZONTAL_ALIGNMENT_LEFT, p.size.x - 60.0 * s, int(23.0 * s), -1, Color(1, 1, 1))
	var b: Rect2 = _ov_button()
	_panel(b, Color(0.2, 0.5, 0.25, 1.0), Color(0.5, 0.9, 0.5))
	_ctr("ENTENDIDO", b, 24.0)
	if ov_key == "horn":
		_pulse(_horn_rect())


func _draw_list() -> void:
	var s: float = _s()
	var gold := Color(0.85, 0.7, 0.3)
	_txt("Grupo — toca un personaje", Vector2(320.0 * s, 112.0 * s), 28.0, Color(0.95, 0.8, 0.35))
	for i in State.party.size():
		var p = State.party[i]
		var r: Rect2 = _list_rect(i)
		_panel(r, Color(0.3, 0.38, 0.65, 1.0) if i == who else Color(0.11, 0.13, 0.26, 1.0), gold if i == who else Color(0.3, 0.35, 0.55), 3)
		var ph: float = r.size.y - 20.0 * s
		var pr := Rect2(r.position + Vector2(10.0 * s, 10.0 * s), Vector2(ph, ph))
		var tex: Texture2D = _portrait(str(p.fname))
		if tex != null:
			ui.draw_texture_rect(tex, pr, false)
		else:
			ui.draw_rect(pr, Color(0.2, 0.22, 0.35))
		ui.draw_rect(pr, gold, false, 2.0)
		var x0: float = pr.end.x + 24.0 * s
		_txt("%s  —  %s" % [p.fname, str((State.CHARS[p.fname] as Dictionary).get("role", ""))], Vector2(x0, r.position.y + 48.0 * s), 30.0)
		_txt("Nivel %d" % p.level, Vector2(x0, r.position.y + 82.0 * s), 22.0, Color(0.85, 0.85, 0.9))
		_txt("PV %d/%d" % [p.hp, p.max_hp], Vector2(x0, r.position.y + 114.0 * s), 20.0, Color(0.9, 0.9, 0.9))
		_bar(Rect2(x0 + 150.0 * s, r.position.y + 100.0 * s, 300.0 * s, 12.0 * s), float(p.hp) / float(maxi(p.max_hp, 1)), Color(0.3, 0.85, 0.35))
		_bar(Rect2(x0 + 150.0 * s, r.position.y + 122.0 * s, 300.0 * s, 12.0 * s), float(p.mp) / float(maxi(p.max_mp, 1)), Color(0.3, 0.55, 0.95))
		if p.free_pts > 0:
			_txt("%d puntos sin gastar" % p.free_pts, Vector2(x0 + 480.0 * s, r.position.y + 112.0 * s), 20.0, Color(1.0, 0.88, 0.4))
			_dot(r.position + Vector2(r.size.x - 14.0 * s, 14.0 * s))


func _draw_bag() -> void:
	var s: float = _s()
	var gold := Color(0.85, 0.7, 0.3)
	for i in 4:
		var sr: Rect2 = _sub_rect(i)
		_panel(sr, Color(0.3, 0.38, 0.65, 1.0) if i == bag_tab else Color(0.13, 0.16, 0.3, 1.0), gold if i == bag_tab else Color(0.4, 0.45, 0.6))
		_ctr(BAG_TABS[i], sr, 21.0)
	var its: Array = _bag_items()
	if bag_tab == 2:
		var pr := Rect2(320.0 * s, 150.0 * s, _cr() - 320.0 * s, 200.0 * s)
		_panel(pr, Color(0.11, 0.13, 0.26, 1.0), Color(0.3, 0.35, 0.55), 2)
		ui.draw_multiline_string(ThemeDB.fallback_font, Vector2(pr.position.x + 24.0 * s, pr.position.y + 50.0 * s), "Aún no tienes ningún artefacto especial.\nAquí se guardarán los objetos míticos que encuentres en tu viaje: reliquias de dioses y titanes que potencian al grupo.", HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 48.0 * s, int(22.0 * s), -1, Color(0.85, 0.88, 1.0))
		return
	if its.is_empty():
		var er := Rect2(320.0 * s, 150.0 * s, _cr() - 320.0 * s, 90.0 * s)
		_panel(er, Color(0.11, 0.13, 0.26, 1.0), Color(0.3, 0.35, 0.55), 2)
		_ctr("Vacío por ahora.", er, 24.0, Color(0.7, 0.72, 0.8))
		return
	for i in its.size():
		var id: String = str(its[i])
		var r: Rect2 = _bag_row(i)
		var sel: bool = id == bag_sel
		_panel(r, Color(0.3, 0.38, 0.65, 1.0) if sel else Color(0.11, 0.13, 0.26, 1.0), gold if sel else Color(0.3, 0.35, 0.55), 2)
		var nm: String = id
		var ds: String = ""
		var right: String = ""
		if bag_tab == 0 and State.ITEMS.has(id):
			var it: Dictionary = State.ITEMS[id]
			nm = str(it["name"])
			ds = str(it.get("desc", ""))
			var owner = State.equipped_by(id)
			right = ("Equipado: %s" % owner.fname) if owner != null else "Libre"
			right += "  (%s)" % str(State.SLOT_NAMES.get(str(it["slot"]), ""))
		elif bag_tab == 1 and State.CONSUMABLES.has(id):
			var cd: Dictionary = State.CONSUMABLES[id]
			nm = str(cd["name"])
			ds = str(cd["desc"])
			right = "x%d" % int(State.cons[id])
		elif (bag_tab == 3 or bag_tab == 2) and State.KEY_ITEMS.has(id):
			nm = str((State.KEY_ITEMS[id] as Dictionary)["name"])
			ds = str((State.KEY_ITEMS[id] as Dictionary)["desc"])
		_txt(nm, Vector2(r.position.x + 18.0 * s, r.position.y + 28.0 * s), 24.0)
		_txt(ds, Vector2(r.position.x + 18.0 * s, r.position.y + 54.0 * s), 17.0, Color(0.75, 0.78, 0.88))
		if right != "":
			_txt(right, Vector2(r.end.x - 260.0 * s, r.position.y + 38.0 * s), 20.0, Color(1.0, 0.9, 0.5))


func _draw_quests() -> void:
	var s: float = _s()
	var gold := Color(0.85, 0.7, 0.3)
	var names := ["Activas", "Completadas"]
	for i in 2:
		var sr: Rect2 = _sub_rect(i)
		_panel(sr, Color(0.3, 0.38, 0.65, 1.0) if i == quest_tab else Color(0.13, 0.16, 0.3, 1.0), gold if i == quest_tab else Color(0.4, 0.45, 0.6))
		_ctr(names[i], sr, 21.0)
	for j in 2:
		var ar: Rect2 = _sub_rect(2 + j)
		_panel(ar, Color(0.13, 0.16, 0.3, 1.0), Color(0.4, 0.45, 0.6))
		_ctr("▲ Subir" if j == 0 else "▼ Bajar", ar, 19.0)
	var shown: Array = []
	for q in State.quest_log():
		var qa: Array = q
		var steps: Array = qa[1]
		var all_done: bool = true
		for st in steps:
			if not bool((st as Array)[1]):
				all_done = false
		if (quest_tab == 1) == all_done:
			shown.push_front(qa)
	quest_off = clampi(quest_off, 0, maxi(shown.size() - 1, 0))
	shown = shown.slice(quest_off)
	var w: float = _cr() - 320.0 * s
	if shown.is_empty():
		var er := Rect2(320.0 * s, 150.0 * s, w, 90.0 * s)
		_panel(er, Color(0.11, 0.13, 0.26, 1.0), Color(0.3, 0.35, 0.55), 2)
		_ctr("Nada por aquí de momento." if quest_tab == 0 else "Aún no has completado ninguna misión.", er, 24.0, Color(0.7, 0.72, 0.8))
		return
	var y: float = 142.0 * s
	for qa in shown:
		var steps2: Array = (qa as Array)[1]
		var h: float = (64.0 + float(steps2.size()) * 32.0) * s
		var hint_given: bool = false
		for st2 in steps2:
			if not bool((st2 as Array)[1]):
				h += 62.0 * s
				break
		if y + h > _v().y - 10.0 * s:
			_txt("▼ Hay más misiones: pulsa «Bajar»", Vector2(330.0 * s, _v().y - 24.0 * s), 20.0, Color(0.85, 0.85, 0.5))
			break
		var r := Rect2(320.0 * s, y, w, h)
		_panel(r, Color(0.11, 0.13, 0.26, 1.0), Color(0.3, 0.35, 0.55), 2)
		_txt(str((qa as Array)[0]), Vector2(r.position.x + 18.0 * s, r.position.y + 34.0 * s), 26.0, Color(1.0, 0.9, 0.5))
		var ty: float = r.position.y + 68.0 * s
		for st3 in steps2:
			var sa: Array = st3
			var dn: bool = bool(sa[1])
			_txt(("✔ " if dn else "• ") + str(sa[0]), Vector2(r.position.x + 24.0 * s, ty), 21.0, Color(0.55, 0.85, 0.55) if dn else Color(1, 1, 1))
			ty += 32.0 * s
			if not dn and not hint_given:
				hint_given = true
				ui.draw_multiline_string(ThemeDB.fallback_font, Vector2(r.position.x + 48.0 * s, ty - 4.0 * s), "Pista: " + str(sa[2]), HORIZONTAL_ALIGNMENT_LEFT, w - 72.0 * s, int(18.0 * s), -1, Color(0.95, 0.8, 0.5))
				ty += 62.0 * s
		y += h + 12.0 * s


func _draw_state(f) -> void:
	var s: float = _s()
	var gold := Color(0.85, 0.7, 0.3)
	var w: float = _cr() - 320.0 * s
	var cdef: Dictionary = State.CHARS[f.fname]
	_txt("Estado — %s, Nivel %d" % [f.fname, f.level], Vector2(320.0 * s, 112.0 * s), 28.0, Color(0.95, 0.8, 0.35))
	var rows: Array = [["Vida (PV)", "%d / %d" % [f.hp, f.max_hp], float(f.hp) / float(maxi(f.max_hp, 1)), Color(0.3, 0.85, 0.35)], ["Magia (PM)", "%d / %d" % [f.mp, f.max_mp], float(f.mp) / float(maxi(f.max_mp, 1)), Color(0.3, 0.55, 0.95)], ["Experiencia", "%d / %d" % [f.xp, f.xp_needed()], float(f.xp) / float(f.xp_needed()), Color(0.85, 0.72, 0.3)]]
	for i in 3:
		var y: float = (130.0 + float(i) * 68.0) * s
		var row: Array = rows[i]
		_txt(str(row[0]), Vector2(320.0 * s, y + 30.0 * s), 24.0, Color(0.8, 0.85, 1.0))
		_txt(str(row[1]), Vector2(320.0 * s + w - 190.0 * s, y + 30.0 * s), 24.0)
		_bar(Rect2(320.0 * s, y + 38.0 * s, w, 14.0 * s), float(row[2]), row[3])
	var pr := Rect2(320.0 * s, 340.0 * s, w, 250.0 * s)
	_panel(pr, Color(0.11, 0.13, 0.26, 1.0), gold)
	_txt("Rol: %s" % str(cdef.get("role", "")), Vector2(pr.position.x + 20.0 * s, pr.position.y + 40.0 * s), 30.0, Color(1, 0.9, 0.45))
	ui.draw_multiline_string(ThemeDB.fallback_font, Vector2(pr.position.x + 20.0 * s, pr.position.y + 80.0 * s), str(cdef.get("strong", "")), HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 40.0 * s, int(22.0 * s), -1, Color(0.9, 0.9, 0.95))
	var aff: Dictionary = cdef.get("aff", {})
	var on: bool = State.aff_count(f) > 0
	ui.draw_multiline_string(ThemeDB.fallback_font, Vector2(pr.position.x + 20.0 * s, pr.position.y + 150.0 * s), str(aff.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 40.0 * s, int(22.0 * s), -1, Color(0.6, 0.95, 0.6) if on else Color(0.75, 0.75, 0.8))
	_txt("Plus activo ahora" if on else "Plus sin activar: equipa lo adecuado en la pestaña Equipo", Vector2(pr.position.x + 20.0 * s, pr.position.y + 220.0 * s), 22.0, Color(0.6, 0.95, 0.6) if on else Color(1.0, 0.75, 0.4))
	if f.free_pts > 0:
		_txt("Tienes %d puntos sin gastar → pestaña Parámetros" % f.free_pts, Vector2(320.0 * s, 628.0 * s), 24.0, Color(1.0, 0.88, 0.4))


func _draw_equip(f) -> void:
	var s: float = _s()
	var gold := Color(0.85, 0.7, 0.3)
	_txt("Equipamiento", Vector2(320.0 * s, 84.0 * s), 22.0, Color(0.7, 0.75, 0.9))
	for i in 4:
		var r: Rect2 = _slot_rect(i)
		var sel: bool = SLOTS[i] == slot_sel
		_panel(r, Color(0.2, 0.26, 0.5, 1.0) if sel else Color(0.11, 0.13, 0.26, 1.0), gold if sel else Color(0.35, 0.4, 0.6))
		_txt(str(State.SLOT_NAMES[SLOTS[i]]), Vector2(r.position.x + 14.0 * s, r.position.y + 28.0 * s), 18.0, Color(0.7, 0.75, 0.9))
		var id: String = str(f.equip[SLOTS[i]])
		_txt(str((State.ITEMS[id] as Dictionary)["name"]) if id != "" else "— vacío —", Vector2(r.position.x + 14.0 * s, r.position.y + 58.0 * s), 24.0, Color(1, 1, 1) if id != "" else Color(0.5, 0.52, 0.6))
	_txt("Objetos: %s" % str(State.SLOT_NAMES[slot_sel]), Vector2(670.0 * s, 84.0 * s), 22.0, Color(0.7, 0.75, 0.9))
	var r0: Rect2 = _item_rect(0)
	_panel(r0, Color(0.2, 0.12, 0.12, 1.0), Color(0.6, 0.4, 0.4))
	_ctr("Quitar", r0, 22.0)
	var cand: Array = _candidates()
	for i in cand.size():
		var id2: String = str(cand[i])
		var r1: Rect2 = _item_rect(i + 1)
		var on: bool = str(f.equip[slot_sel]) == id2
		_panel(r1, Color(0.2, 0.3, 0.2, 1.0) if on else Color(0.11, 0.13, 0.26, 1.0), Color(0.5, 0.8, 0.5) if on else Color(0.35, 0.4, 0.6))
		_txt(str((State.ITEMS[id2] as Dictionary)["name"]), Vector2(r1.position.x + 14.0 * s, r1.position.y + 25.0 * s), 22.0)
		_txt(_bonus_text(id2), Vector2(r1.position.x + 14.0 * s, r1.position.y + 48.0 * s), 17.0, Color(0.6, 0.95, 0.6))
		var ow = State.equipped_by(id2)
		if ow != null:
			var br := Rect2(r1.end.x - 44.0 * s, r1.position.y + 8.0 * s, 34.0 * s, 34.0 * s)
			_panel(br, Color(0.75, 0.6, 0.15, 1.0) if ow == f else Color(0.45, 0.2, 0.2, 1.0), Color(1, 0.9, 0.5), 2)
			_ctr("E", br, 22.0)
			if ow != f:
				_txt(str(ow.fname), Vector2(r1.end.x - 130.0 * s, r1.position.y + 52.0 * s), 15.0, Color(1, 0.7, 0.6))
	if cand.is_empty():
		_txt("No tienes objetos para este hueco.", Vector2(670.0 * s, 190.0 * s), 20.0, Color(0.6, 0.62, 0.7))
	var eid: String = str(f.equip[slot_sel])
	if eid != "":
		_txt(str((State.ITEMS[eid] as Dictionary)["desc"]), Vector2(320.0 * s, 460.0 * s), 20.0, Color(0.85, 0.85, 0.7))
		_txt(_bonus_text(eid), Vector2(320.0 * s, 490.0 * s), 20.0, Color(0.6, 0.95, 0.6))


func _draw_skills(f) -> void:
	var s: float = _s()
	_txt("Habilidades", Vector2(320.0 * s, 84.0 * s), 22.0, Color(0.7, 0.75, 0.9))
	for i in 3:
		var r := Rect2(320.0 * s, (100.0 + float(i) * 110.0) * s, _cr() - 320.0 * s, 98.0 * s)
		var d: Array = f.skill_defs[i]
		var sid: String = str(d[0])
		var open_: bool = sid != "" and f.level >= int(d[1])
		_panel(r, Color(0.11, 0.13, 0.26, 1.0) if open_ else Color(0.08, 0.08, 0.14, 1.0), Color(0.85, 0.7, 0.3) if open_ else Color(0.3, 0.3, 0.4))
		if open_:
			var sk: Dictionary = State.SKILLS[sid]
			_txt(str(sk["name"]), Vector2(r.position.x + 20.0 * s, r.position.y + 38.0 * s), 28.0)
			_txt("Coste: %d PM" % int(sk["cost"]), Vector2(r.position.x + 20.0 * s, r.position.y + 70.0 * s), 20.0, Color(0.5, 0.75, 1.0))
			_txt(str(sk["desc"]), Vector2(r.position.x + 260.0 * s, r.position.y + 70.0 * s), 20.0, Color(0.85, 0.85, 0.7))
		else:
			_txt("?", Vector2(r.position.x + 24.0 * s, r.position.y + 66.0 * s), 52.0, Color(0.45, 0.45, 0.55))
			_txt("Aún no has desbloqueado esta habilidad.", Vector2(r.position.x + 110.0 * s, r.position.y + 60.0 * s), 20.0, Color(0.5, 0.5, 0.6))


func _draw_stats(f) -> void:
	var s: float = _s()
	_txt("Parámetros", Vector2(320.0 * s, 108.0 * s), 22.0, Color(0.7, 0.75, 0.9))
	_txt("Puntos disponibles: %d" % f.free_pts, Vector2(_cr() - 380.0 * s, 108.0 * s), 24.0, Color(1.0, 0.88, 0.4) if f.free_pts > 0 else Color(0.6, 0.6, 0.7))
	for i in State.STAT_KEYS.size():
		var k: String = State.STAT_KEYS[i]
		var y: float = (118.0 + float(i) * 52.0) * s
		var r := Rect2(320.0 * s, y, _cr() - 320.0 * s, 44.0 * s)
		_panel(r, Color(0.11, 0.13, 0.26, 1.0), Color(0.3, 0.35, 0.55), 2)
		_txt(str(State.STAT_NAMES[k]), Vector2(r.position.x + 16.0 * s, y + 31.0 * s), 24.0)
		var total: float = State.stat_value(f, k)
		var tv: String = str(roundi(total)) if (k != "crit" and k != "eva") else ("%.1f" % total)
		_txt(tv, Vector2(r.position.x + 270.0 * s, y + 31.0 * s), 26.0, Color(1, 1, 1))
		var ib: float = State.item_bonus(f, k) + State.aff_bonus(f, k)
		if ib != 0.0:
			_txt("(equipo %s%d)" % ["+" if ib > 0.0 else "", int(ib)], Vector2(r.position.x + 350.0 * s, y + 30.0 * s), 18.0, Color(0.6, 0.95, 0.6))
		var pk: int = int(f.pts[k])
		if pk > 0:
			_txt("puntos: %d" % pk, Vector2(r.position.x + 500.0 * s, y + 30.0 * s), 18.0, Color(1.0, 0.88, 0.4))
		if int(f.pend.get(k, 0)) > 0:
			var mr: Rect2 = _minus_rect(i)
			_panel(mr, Color(0.55, 0.2, 0.2, 1.0), Color(0.95, 0.5, 0.5))
			_ctr("−", mr, 30.0)
		if f.free_pts > 0:
			var pr: Rect2 = _plus_rect(i)
			_panel(pr, Color(0.2, 0.5, 0.25, 1.0), Color(0.5, 0.9, 0.5))
			_ctr("+", pr, 30.0)
	if _pend_total(f) > 0:
		var ar: Rect2 = _accept_rect()
		_pulse(ar)
		_panel(ar, Color(0.2, 0.5, 0.25, 1.0), Color(0.6, 1.0, 0.6), 3)
		_ctr("ACEPTAR (fijar %d puntos)" % _pend_total(f), ar, 24.0)
		_txt("Mientras no aceptes, puedes quitar puntos con −", Vector2(ar.position.x, ar.end.y + 26.0 * s), 18.0, Color(0.75, 0.8, 0.9))
