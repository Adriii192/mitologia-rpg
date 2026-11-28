extends CanvasLayer

# Menu de personajes: Equipo, Habilidades, Estado (+ cuerno y dracmas).

signal closed
signal horn_pressed
signal tutorial_done

const State = preload("res://state.gd")
const Character = preload("res://character.gd")

var ui: Control
var page: int = 0          # 0 equipo, 1 habilidades, 2 estado
var who: int = 0           # indice del personaje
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
const TABS := ["Equipo", "Habilidades", "Estado"]


func open(p_horn_ok: bool, p_horn_msg: String, tutorial: bool) -> void:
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
	return Rect2((320.0 + float(i) * 190.0) * s, 14.0 * s, 180.0 * s, 52.0 * s)


func _close_rect() -> Rect2:
	var s: float = _s()
	return Rect2(_v().x - 84.0 * s, 14.0 * s, 64.0 * s, 52.0 * s)


func _who_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2((30.0 + float(i) * 128.0) * s, 84.0 * s, 120.0 * s, 54.0 * s)


func _horn_rect() -> Rect2:
	var s: float = _s()
	return Rect2(30.0 * s, _v().y - 76.0 * s, 250.0 * s, 56.0 * s)


func _slot_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2(320.0 * s, (90.0 + float(i) * 84.0) * s, 330.0 * s, 74.0 * s)


func _item_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2(670.0 * s, (90.0 + float(i) * 66.0) * s, _v().x - 700.0 * s, 58.0 * s)


func _plus_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2(_v().x - 150.0 * s, (118.0 + float(i) * 52.0) * s, 110.0 * s, 44.0 * s)


func _candidates() -> Array:
	var out: Array = []
	for id in State.inventory:
		if str((State.ITEMS[id] as Dictionary)["slot"]) == slot_sel:
			out.append(id)
	return out


# ---------- Entrada ----------

func handle_touch(pos: Vector2) -> void:
	if _close_rect().has_point(pos):
		if tut >= 0:
			_note("Primero completa el tutorial.")
			return
		closed.emit()
		return
	for i in 3:
		if _tab_rect(i).has_point(pos):
			if tut >= 0 and i != 0:
				return
			page = i
			if tut == 0 and i == 0:
				tut = 1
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
					_note("¡Listo! Ahora Aris lleva el palo, y se verá en combate.")
					tutorial_done.emit()
			return
		return
	for i in 2:
		if i < State.party.size() and _who_rect(i).has_point(pos):
			who = i
			_build_model()
			return
	if _horn_rect().has_point(pos):
		if horn_ok:
			horn_pressed.emit()
		else:
			_note(horn_msg)
		return
	var f = State.party[who]
	if page == 0:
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
					State.unequip(owner, slot_sel)
				State.equip_item(f, id)
				_build_model()
				return
	elif page == 2:
		for i in State.STAT_KEYS.size():
			if _plus_rect(i).has_point(pos) and f.free_pts > 0:
				var k: String = State.STAT_KEYS[i]
				f.pts[k] = int(f.pts[k]) + 1
				f.free_pts -= 1
				var oldhp: int = f.max_hp
				State.refresh(f)
				if k == "hp":
					f.hp += f.max_hp - oldhp
				if k == "mp":
					f.mp = mini(f.max_mp, f.mp + 2)
				return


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


func _draw() -> void:
	var v: Vector2 = _v()
	var s: float = _s()
	var gold := Color(0.85, 0.7, 0.3)
	ui.draw_rect(Rect2(Vector2.ZERO, v), Color(0.05, 0.06, 0.13, 0.97))
	ui.draw_rect(Rect2(0, 0, v.x, 80.0 * s), Color(0.1, 0.12, 0.25, 1.0))
	_txt("MENÚ", Vector2(30.0 * s, 52.0 * s), 38.0, Color(0.95, 0.8, 0.35))
	for i in 3:
		var r: Rect2 = _tab_rect(i)
		var sel: bool = i == page
		_panel(r, Color(0.3, 0.38, 0.65, 1.0) if sel else Color(0.13, 0.16, 0.3, 1.0), gold if sel else Color(0.4, 0.45, 0.6))
		_ctr(TABS[i], r, 26.0, Color(1, 1, 1) if (tut < 0 or i == 0) else Color(0.5, 0.5, 0.55))
	_panel(_close_rect(), Color(0.4, 0.15, 0.15, 1.0), Color(0.9, 0.5, 0.4))
	_ctr("X", _close_rect(), 28.0)
	_txt("Dracmas: %d" % State.dracmas, Vector2(v.x - 360.0 * s, 52.0 * s), 28.0, Color(1.0, 0.88, 0.4))
	# Panel izquierdo
	var f = State.party[who]
	_panel(Rect2(20.0 * s, 78.0 * s, 270.0 * s, v.y - 98.0 * s), Color(0.09, 0.1, 0.2, 1.0), Color(0.3, 0.35, 0.55))
	for i in State.party.size():
		var rr: Rect2 = _who_rect(i)
		_panel(rr, Color(0.3, 0.38, 0.65, 1.0) if i == who else Color(0.13, 0.16, 0.3, 1.0), gold if i == who else Color(0.4, 0.45, 0.6))
		_ctr(str(State.party[i].fname), rr, 24.0)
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
	# Contenido
	if page == 0:
		_draw_equip(f)
	elif page == 1:
		_draw_skills(f)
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
			_pulse(_tab_rect(0))
		elif tut == 1:
			_pulse(_slot_rect(0))
		elif tut == 2:
			var cand: Array = _candidates()
			for i in cand.size():
				if str(cand[i]) == "palo":
					_pulse(_item_rect(i + 1))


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
		var r := Rect2(320.0 * s, (100.0 + float(i) * 110.0) * s, _v().x - 350.0 * s, 98.0 * s)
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
	_txt("Estado", Vector2(320.0 * s, 84.0 * s), 22.0, Color(0.7, 0.75, 0.9))
	_txt("Puntos de habilidad: %d" % f.free_pts, Vector2(_v().x - 460.0 * s, 84.0 * s), 24.0, Color(1.0, 0.88, 0.4) if f.free_pts > 0 else Color(0.6, 0.6, 0.7))
	for i in State.STAT_KEYS.size():
		var k: String = State.STAT_KEYS[i]
		var y: float = (118.0 + float(i) * 52.0) * s
		var r := Rect2(320.0 * s, y, _v().x - 350.0 * s, 44.0 * s)
		_panel(r, Color(0.11, 0.13, 0.26, 1.0), Color(0.3, 0.35, 0.55), 2)
		_txt(str(State.STAT_NAMES[k]), Vector2(r.position.x + 16.0 * s, y + 31.0 * s), 24.0)
		var total: float = State.stat_value(f, k)
		var tv: String = str(roundi(total)) if (k != "crit" and k != "eva") else ("%.1f" % total)
		_txt(tv, Vector2(r.position.x + 270.0 * s, y + 31.0 * s), 26.0, Color(1, 1, 1))
		var ib: float = State.item_bonus(f, k)
		if ib != 0.0:
			_txt("(equipo %s%d)" % ["+" if ib > 0.0 else "", int(ib)], Vector2(r.position.x + 350.0 * s, y + 30.0 * s), 18.0, Color(0.6, 0.95, 0.6))
		var pk: int = int(f.pts[k])
		if pk > 0:
			_txt("puntos: %d" % pk, Vector2(r.position.x + 520.0 * s, y + 30.0 * s), 18.0, Color(1.0, 0.88, 0.4))
		if f.free_pts > 0:
			var pr: Rect2 = _plus_rect(i)
			_panel(pr, Color(0.2, 0.5, 0.25, 1.0), Color(0.5, 0.9, 0.5))
			_ctr("+", pr, 30.0)
