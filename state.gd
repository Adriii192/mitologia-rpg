extends RefCounted

const Fighter = preload("res://fighter.gd")
const HERO_NAME := "Aris"

static var party: Array = []
static var defeated: Dictionary = {}
static var defeat_t: Dictionary = {}
static var flags: Dictionary = {}
static var inventory: Array = []
static var cons: Dictionary = {}
static var dracmas: int = 0
static var last_zone: String = "beach"
static var last_pos: Vector3 = Vector3.ZERO
static var has_last: bool = false

# Puntos de habilidad: valor de cada punto
const PT_VALUE := {"hp": 4.0, "mp": 2.0, "atk": 1.0, "def": 1.0, "mag": 1.0, "sdef": 1.0, "spd": 1.0, "crit": 0.5, "eva": 0.5}
const STAT_KEYS := ["hp", "mp", "atk", "def", "mag", "sdef", "spd", "crit", "eva"]
const STAT_NAMES := {"hp": "Vida", "mp": "PM", "atk": "Ataque", "def": "Defensa", "mag": "At. Especial", "sdef": "Def. Especial", "spd": "Velocidad", "crit": "Crítico %", "eva": "Evasión %"}

const ITEMS := {
	"palo": {"name": "Palo", "slot": "weapon", "desc": "Una rama firme. Mejor que nada.", "atk": 3, "spd": 1},
	"escudo_tablas": {"name": "Escudo de tablas", "slot": "shield", "desc": "Tablas del naufragio claveteadas a toda prisa.", "def": 3, "sdef": 1, "spd": -1},
	"casco_bronce": {"name": "Casco de bronce", "slot": "helmet", "desc": "El casco de un Curete. Abolla, pero protege.", "def": 2, "sdef": 3, "hp": 6},
	"zamarra": {"name": "Zamarra de pastor", "slot": "armor", "desc": "Piel de cabra curtida. Huele a cabra, pero abriga.", "def": 3, "sdef": 1, "hp": 8},
	"arco": {"name": "Arco de cazadora", "slot": "weapon", "desc": "Un arco ligero de madera de fresno.", "atk": 4, "spd": 2, "crit": 3},
	"peto_bronce": {"name": "Peto de bronce", "slot": "armor", "desc": "Un peto antiguo hallado en la cueva. Pesa, pero aguanta.", "def": 5, "sdef": 2, "hp": 10, "spd": -1},
	"lanza_cretense": {"name": "Lanza cretense", "slot": "weapon", "desc": "Punta de bronce y asta de fresno. Alguien la dejó clavada en la roca.", "atk": 9, "crit": 2},
	"escudo_hoplita": {"name": "Escudo hoplita", "slot": "shield", "desc": "Redondo y pesado. Tiene plumas oscuras enganchadas.", "def": 5, "sdef": 3, "spd": -1},
	"yelmo_forja": {"name": "Yelmo de forja", "slot": "helmet", "desc": "Bronce recién martillado. Aún conserva el calor de la fragua.", "def": 4, "sdef": 3, "hp": 8},
	"espada_trueno": {"name": "Espada del trueno", "slot": "weapon", "desc": "Forjada por los cíclopes. El bronce zumba como antes de una tormenta.", "atk": 14, "crit": 4},
	"espada_bronce": {"name": "Espada de bronce", "slot": "weapon", "desc": "Una hoja antigua con aire de leyenda.", "atk": 7, "crit": 3},
}
const CONSUMABLES := {
	"pocion": {"name": "Poción", "hp": 30, "desc": "Un frasco de brebaje de hierbas. Recupera 30 PV."},
	"eter": {"name": "Éter", "mp": 10, "desc": "Un trago de néctar azul. Recupera 10 PM."},
}
const KEY_ITEMS := {
	"_libro": {"name": "Libro de mitología", "desc": "El libro que te trajo hasta aquí. Guarda tu viaje en el campamento."},
	"_cuerno": {"name": "Cuerno de Amaltea", "desc": "Te lleva al campamento desde los sitios tranquilos."},
	"_rayo": {"name": "Esquirla de rayo", "desc": "Un trozo de metal azulado que chispea. Los cíclopes dicen que es el comienzo de algo enorme."},
	"_pluma": {"name": "Pluma de Aelo", "desc": "Una pluma grande y oscura. Aún está tibia y huele a miel."},
	"_lino": {"name": "Lino de vela", "desc": "Rollos de lino azulado, tejido por la Tejedora de los campos. Resistirá cualquier viento. (Material del barco)"},
	"_brea": {"name": "Brea de pino", "desc": "Un bloque de brea negra del corazón del pantano, aún tibio. Sella cualquier casco contra el agua. (Material del barco)"},
	"_cedro": {"name": "Madera de cedro", "desc": "Una rama de cedro sagrado, recta, ligera y fragante. Cirbas dirá que no hay mejor madera para un casco. (Material del barco)"},
	"_pagina": {"name": "Página suelta", "desc": "Una hoja gastada que Nauplio guarda desde una tormenta. La letra no es de nadie conocido... pero el papel huele igual que tu libro."},
	"_lista_barco": {"name": "Lista del barco", "desc": "Para el barco de Cirbas: madera de cedro, brea de pino y lino de vela. Nauplio dice que las tres cosas se hallan lejos del valle."},
	"_sello": {"name": "Sello antiguo", "desc": "Un sello grabado que abre una puerta olvidada."},
}
const SLOT_NAMES := {"weapon": "Arma", "helmet": "Casco", "armor": "Armadura", "shield": "Escudo"}

const SKILLS := {
	"golpe": {"name": "Golpe heroico", "cost": 4, "kind": "single", "power": 1.8, "stat": "atk", "desc": "Un golpe potente a un enemigo."},
	"embestida": {"name": "Embestida de escudo", "cost": 5, "kind": "single", "power": 1.6, "stat": "def", "desc": "Daño según tu Defensa."},
	"lluvia": {"name": "Lluvia de flechas", "cost": 6, "kind": "all", "power": 0.8, "stat": "atk", "desc": "Flechas a todos los enemigos."},
	"certero": {"name": "Tiro certero", "cost": 5, "kind": "single", "power": 2.2, "stat": "atk", "desc": "Un disparo muy preciso."},
}

# Datos base y crecimiento por personaje
const CHARS := {
	"Aris": {
		"base": {"hp": 56.0, "mp": 10.0, "atk": 8.0, "def": 8.0, "mag": 4.0, "sdef": 5.0, "spd": 5.0, "crit": 4.0, "eva": 2.0},
		"gain": {"hp": 6.0, "mp": 1.0, "atk": 0.8, "def": 1.4, "mag": 0.5, "sdef": 0.9, "spd": 0.5, "crit": 0.0, "eva": 0.0},
		"skills": [["golpe", 5], ["embestida", 9], ["", 99]],
		"color": Color(0.2, 0.4, 0.9),
		"role": "Guardián",
		"strong": "Su fuerte es la defensa y la vida: aguanta los golpes del grupo.",
		"aff": {"slots": ["shield", "armor"], "bonus": {"def": 3, "sdef": 2}, "text": "Por cada escudo o armadura equipados: +3 Defensa y +2 Def. Especial."},
	},
	"Nika": {
		"base": {"hp": 40.0, "mp": 14.0, "atk": 8.0, "def": 3.0, "mag": 7.0, "sdef": 5.0, "spd": 9.0, "crit": 8.0, "eva": 6.0},
		"gain": {"hp": 4.0, "mp": 1.6, "atk": 1.0, "def": 0.5, "mag": 1.1, "sdef": 0.7, "spd": 1.0, "crit": 0.0, "eva": 0.0},
		"skills": [["lluvia", 1], ["certero", 6], ["", 99]],
		"color": Color(0.2, 0.7, 0.4),
		"role": "Arquera",
		"strong": "Rápida y precisa: destaca en velocidad, crítico y ataque a distancia.",
		"aff": {"weapons": ["arco"], "bonus": {"atk": 3, "crit": 5}, "text": "Con un arco equipado: +3 Ataque y +5% Crítico."},
	},
}


static func _mk_hero(n: String):
	var f = Fighter.new()
	var c: Dictionary = CHARS[n]
	f.fname = n
	f.kind = n
	f.color = c["color"]
	f.base = (c["base"] as Dictionary).duplicate()
	f.gain = (c["gain"] as Dictionary).duplicate()
	f.skill_defs = (c["skills"] as Array).duplicate(true)
	for k in STAT_KEYS:
		f.pts[k] = 0
	if n == "Nika":
		f.equip["weapon"] = "arco"
		give_item("arco")
	refresh(f)
	f.hp = f.max_hp
	f.mp = f.max_mp
	return f


static func item_bonus(f, key: String) -> float:
	var total: float = 0.0
	for slot in f.equip.keys():
		var id: String = str(f.equip[slot])
		if id != "" and ITEMS.has(id):
			total += float((ITEMS[id] as Dictionary).get(key, 0))
	return total


const STAT_DESC := {
	"hp": "Vida: los golpes que aguantas antes de caer.",
	"mp": "PM: puntos de magia; se gastan al usar habilidades.",
	"atk": "Ataque: el daño de tus golpes y flechas.",
	"def": "Defensa: reduce el daño físico que recibes.",
	"mag": "At. Especial: el poder de las habilidades mágicas.",
	"sdef": "Def. Especial: reduce el daño mágico que recibes.",
	"spd": "Velocidad: quien tiene más actúa antes en el combate.",
	"crit": "Crítico %: probabilidad de hacer un golpe crítico (más daño).",
	"eva": "Evasión %: probabilidad de esquivar un ataque.",
}


# Plus por afinidad: el fuerte de cada personaje (n = piezas adecuadas equipadas)
static func aff_count(f) -> int:
	if f.is_enemy or not CHARS.has(f.kind):
		return 0
	var a: Dictionary = (CHARS[f.kind] as Dictionary).get("aff", {})
	if a.is_empty():
		return 0
	var n: int = 0
	if a.has("slots"):
		for sl in a["slots"]:
			if str(f.equip.get(str(sl), "")) != "":
				n += 1
	if a.has("weapons"):
		if (a["weapons"] as Array).has(str(f.equip.get("weapon", ""))):
			n += 1
	return n


static func aff_bonus(f, key: String) -> float:
	var n: int = aff_count(f)
	if n == 0:
		return 0.0
	var a: Dictionary = (CHARS[f.kind] as Dictionary)["aff"]
	return float((a["bonus"] as Dictionary).get(key, 0)) * float(n)


static func stat_value(f, key: String) -> float:
	var lv: float = float(f.level - 1)
	return float(f.base.get(key, 0.0)) + float(f.gain.get(key, 0.0)) * lv + float(f.pts.get(key, 0)) * float(PT_VALUE[key]) + item_bonus(f, key) + aff_bonus(f, key)


# Recalcula los valores efectivos de un heroe
static func refresh(f) -> void:
	if f.is_enemy:
		return
	f.max_hp = roundi(stat_value(f, "hp"))
	f.max_mp = roundi(stat_value(f, "mp"))
	f.atk = roundi(stat_value(f, "atk"))
	f.defense = roundi(stat_value(f, "def"))
	f.mag = roundi(stat_value(f, "mag"))
	f.sdef = roundi(stat_value(f, "sdef"))
	f.spd = roundi(stat_value(f, "spd"))
	f.crit = stat_value(f, "crit")
	f.eva = stat_value(f, "eva")
	f.hp = mini(f.hp, f.max_hp)
	f.mp = mini(f.mp, f.max_mp)


static func ensure_party() -> void:
	if party.size() > 0:
		return
	party.append(_mk_hero(HERO_NAME))


static func add_nika() -> void:
	for p in party:
		if p.fname == "Nika":
			return
	var n = _mk_hero("Nika")
	for i in range(1, party[0].level):
		n.level_up()
	refresh(n)
	n.hp = n.max_hp
	n.mp = n.max_mp
	party.append(n)


static func add_cons(id: String, n: int) -> void:
	cons[id] = int(cons.get(id, 0)) + n


static func give_item(id: String) -> void:
	if not inventory.has(id):
		inventory.append(id)


static func equip_item(f, id: String) -> void:
	var slot: String = str((ITEMS[id] as Dictionary)["slot"])
	f.equip[slot] = id
	refresh(f)


static func unequip(f, slot: String) -> void:
	f.equip[slot] = ""
	refresh(f)


# ¿Alguien del grupo lleva ya este objeto?
static func equipped_by(id: String):
	for p in party:
		for s in p.equip.keys():
			if str(p.equip[s]) == id:
				return p
	return null


static func enemy_info(kind: String) -> Dictionary:
	if kind == "arpia":
		return {"name": "Arpía", "color": Color(0.55, 0.25, 0.65), "scale": 1.0, "hp": 24, "atk": 9, "def": 2, "sdef": 2, "spd": 7, "xp": 16, "dr": 8, "crit": 4.0, "eva": 6.0}
	if kind == "aelo":
		return {"name": "Arpía Aelo", "color": Color(0.8, 0.2, 0.35), "scale": 1.9, "hp": 150, "atk": 14, "def": 5, "sdef": 4, "spd": 6, "xp": 100, "dr": 60, "crit": 6.0, "eva": 3.0}
	if kind == "golem":
		return {"name": "Golem de brea", "color": Color(0.12, 0.1, 0.12), "scale": 1.5, "hp": 340, "atk": 20, "def": 8, "sdef": 6, "spd": 6, "xp": 260, "dr": 150, "crit": 6.0, "eva": 2.0}
	if kind == "campe":
		return {"name": "Campe", "color": Color(0.25, 0.4, 0.3), "scale": 1.5, "hp": 260, "atk": 18, "def": 7, "sdef": 6, "spd": 7, "xp": 220, "dr": 120, "crit": 6.0, "eva": 3.0}
	if kind == "lobo":
		return {"name": "Lobo", "color": Color(0.5, 0.5, 0.55), "scale": 1.0, "hp": 24, "atk": 9, "def": 2, "sdef": 1, "spd": 8, "xp": 15, "dr": 6, "crit": 8.0, "eva": 4.0}
	return {"name": "Jabalí", "color": Color(0.38, 0.27, 0.2), "scale": 1.0, "hp": 30, "atk": 9, "def": 4, "sdef": 1, "spd": 4, "xp": 15, "dr": 6, "crit": 3.0, "eva": 1.0}


static func make_enemy(kind: String):
	var i: Dictionary = enemy_info(kind)
	var f = Fighter.new()
	f.is_enemy = true
	f.kind = kind
	f.fname = str(i["name"])
	f.color = i["color"]
	f.max_hp = int(i["hp"])
	f.hp = f.max_hp
	f.atk = int(i["atk"])
	f.defense = int(i["def"])
	f.sdef = int(i["sdef"])
	f.spd = int(i["spd"])
	f.crit = float(i["crit"])
	f.eva = float(i["eva"])
	f.xp_reward = int(i["xp"])
	f.gold_reward = int(i["dr"])
	return f


static func reset() -> void:
	party = []
	defeated = {}
	defeat_t = {}
	flags = {}
	inventory = []
	cons = {}
	dracmas = 0
	last_zone = "beach"
	last_pos = Vector3.ZERO
	has_last = false


static func heal_all() -> void:
	for p in party:
		p.hp = p.max_hp
		p.mp = p.max_mp
		p.defending = false


const SAVE_PATH := "user://partida.cfg"


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func save_game(zone: String, pos: Vector3) -> void:
	var cf := ConfigFile.new()
	var arr: Array = []
	for p in party:
		arr.append({"lv": p.level, "xp": p.xp, "hp": p.hp, "mp": p.mp, "pts": p.pts, "free": p.free_pts, "equip": p.equip})
	cf.set_value("s", "party", arr)
	cf.set_value("s", "defeated", defeated)
	cf.set_value("s", "flags", flags)
	cf.set_value("s", "inventory", inventory)
	cf.set_value("s", "dracmas", dracmas)
	cf.set_value("s", "cons", cons)
	cf.set_value("s", "zone", zone)
	cf.set_value("s", "pos", pos)
	cf.set_value("s", "last_zone", last_zone)
	cf.set_value("s", "last_pos", last_pos)
	cf.set_value("s", "has_last", has_last)
	cf.save(SAVE_PATH)


# Devuelve {"zone": String, "pos": Vector3} o un diccionario vacio si falla.
static func load_game() -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return {}
	party = []
	flags = cf.get_value("s", "flags", {})
	ensure_party()
	if flags.has("nika"):
		var n = _mk_hero("Nika")
		party.append(n)
	var arr: Array = cf.get_value("s", "party", [])
	for i in mini(arr.size(), party.size()):
		var d: Dictionary = arr[i]
		var p = party[i]
		p.level = int(d.get("lv", 1))
		p.xp = int(d.get("xp", 0))
		p.free_pts = int(d.get("free", 0))
		var sp: Dictionary = d.get("pts", {})
		for k in STAT_KEYS:
			p.pts[k] = int(sp.get(k, 0))
		var se: Dictionary = d.get("equip", {})
		for s in p.equip.keys():
			var id: String = str(se.get(s, ""))
			p.equip[s] = id if ITEMS.has(id) else ""
		refresh(p)
		p.hp = int(d.get("hp", p.max_hp))
		p.mp = int(d.get("mp", p.max_mp))
		p.hp = clampi(p.hp, 1, p.max_hp)
		p.mp = clampi(p.mp, 0, p.max_mp)
	defeated = cf.get_value("s", "defeated", {})
	flags = cf.get_value("s", "flags", {})
	inventory = cf.get_value("s", "inventory", [])
	dracmas = int(cf.get_value("s", "dracmas", 0))
	cons = cf.get_value("s", "cons", {})
	last_zone = str(cf.get_value("s", "last_zone", "beach"))
	if last_zone == "cap1":
		last_zone = "beach"
	last_pos = cf.get_value("s", "last_pos", Vector3.ZERO)
	has_last = bool(cf.get_value("s", "has_last", false))
	return {"zone": str(cf.get_value("s", "zone", "beach")), "pos": cf.get_value("s", "pos", Vector3.ZERO)}
