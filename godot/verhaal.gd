extends Node2D
## De regisseur in de show: speelt draaiboek.json af (geschreven door regisseur.py met Claude) of, als dat er
## niet is of op is, een zelfbedachte scène uit vaste bouwstenen. Zo gebeurt er altijd iets, en nooit twee keer
## hetzelfde. Toont tekstballonnen boven de sprekers en bovenin de lucht de verhaalregel en het nummer.
##
## Tempo: Engine.get_meta("tempo"): 1 = echte tijd (de show van een avond), hoger = versneld (voorbeeld).

const VLOER := 440.0

var poppen: Dictionary = {}           # rol -> Pop
var plekken: Dictionary = {}          # plek uit het draaiboek -> x op het plein
var wortel := ""                      # repo-map, voor draaiboek.json
var dorp: Node                        # het dorp, voor de ramen

var _gebeurtenissen: Array = []       # [{t: seconde in de periode, wie, doet, waar, tekst}]
var _klok := 0.0                      # seconden sinds het begin van de periode (versneld)
var _lengte := 600.0                  # lengte van de periode in seconden
var _draaiboek_tijd := 0              # wijzigingstijd van het laatst gelezen draaiboek.json
var _ballonnen: Array = []            # [PanelContainer, Pop, resterende tijd]
var _verhaal: Label
var _nummer: Label
var _verhaal_klok := 0.0
var _rust := 0.0
var _volgende_rust := 20.0

# Waar personages uit het draaiboek in de show heten.
const NAMEN := {"koor": "koorzanger", "kinderen": "kind", "schaatsers": "schaatser"}

const ZINNEN := {
	"bakker": ["Verse oliebollen, nog warm!", "Krentenbollen, wie wil er één?", "Ruik je die oliebollen?"],
	"marktkoopman": ["Pepernoten! Drie zakken voor een tientje!", "Kijken mag, kopen moet!", "Speciale aanbieding, alleen vandaag!", "Mijn oliebollen zijn de lekkerste!"],
	"smid": ["Even pauze van het hameren.", "Wie heeft mijn hamer gezien?", "Wat een gezelligheid hier!"],
	"herbergier": ["Kom binnen, de chocomel is warm!", "Nog een rondje glühwein?", "Er is nog plek bij de kachel!"],
	"koorzanger": ["Allemaal meezingen!", "Nog één keer, met gevoel!"],
	"draaiorgelman": ["Een muntje voor de muziek?", "Daar gaat ie weer!"],
	"kind": ["Kijk, het sneeuwt!", "Mag ik een oliebol?", "Sneeuwballen!"],
	"schaatser": ["Het ijs is prachtig vandaag!", "Wie gaat er mee schaatsen?"],
	"molenaar": ["Wat een wind vandaag!", "Het meel is bijna op."],
	"koster": ["Bijna tijd voor de klok!", "Fijne kerstdagen allemaal!"],
	"dorpeling_vrouw": ["Wat een gezellige markt!", "Nog even boodschappen doen."],
	"dorpeling_man": ["Brr, wat is het koud!", "Fijne feestdagen!"],
}

const VERHALEN := [
	"Vandaag is de smid jarig, en het hele dorp weet het al.",
	"De bakker en de marktkoopman strijden om de lekkerste oliebol.",
	"Het koor oefent voor het grote kerstconcert van vanavond.",
	"Er ligt verse sneeuw, en de kinderen kunnen niet wachten.",
	"De draaiorgelman heeft een nieuw kerstnummer geleerd.",
	"Iemand heeft de hamer van de smid verstopt.",
]

const NUMMERS := ["Jingle Bells", "Last Christmas", "Stille Nacht", "We Wish You a Merry Christmas",
	"Rockin' Around the Christmas Tree", "Let It Snow!", "Feliz Navidad", "Driving Home for Christmas"]


var thema := ""


func _ready() -> void:
	if wortel != "":
		var f := FileAccess.open(wortel.path_join("huidig_dorp.json"), FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify({"thema": thema, "personages": poppen.keys(), "plekken": plekken.keys()}))
	_verhaal = _maak_label(20, Vector2(140, 18), Vector2(1000, 0), HORIZONTAL_ALIGNMENT_CENTER)
	_nummer = _maak_label(15, Vector2(900, 50), Vector2(360, 0), HORIZONTAL_ALIGNMENT_RIGHT)
	_volgende_periode()


func _maak_label(grootte: int, plek: Vector2, maat: Vector2, uitlijning) -> Label:
	var l := Label.new()
	l.position = plek
	l.size = maat
	l.horizontal_alignment = uitlijning
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", grootte)
	l.add_theme_color_override("font_color", Color(1.0, 0.93, 0.75))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.0))
	l.add_theme_constant_override("outline_size", 6)
	l.modulate.a = 0.0
	l.z_index = 100
	add_child(l)
	return l


func _process(delta: float) -> void:
	var tempo: float = Engine.get_meta("tempo", 1.0)
	_klok += delta * tempo
	while not _gebeurtenissen.is_empty() and _gebeurtenissen[0]["t"] <= _klok:
		_voer_uit(_gebeurtenissen.pop_front())
	if _klok >= _lengte:
		_volgende_periode()
	# Tussendoortjes: af en toe zegt iemand iets of zwaait, als er even niets gebeurt.
	_rust += delta
	if _rust > _volgende_rust and _ballonnen.is_empty():
		_rust = 0.0
		_volgende_rust = randf_range(40.0, 80.0)
		var rollen := poppen.keys().filter(func(r): return poppen[r].visible and not poppen[r].is_bezig())
		if not rollen.is_empty():
			var r: String = rollen.pick_random()
			_voer_uit({"wie": r, "doet": ["roept", "zwaait", "roept"].pick_random(), "tekst": _zin(r)})
	# verhaalregel en nummer: zacht in- en uitfaden
	_verhaal_klok += delta
	var a := clampf(_verhaal_klok / 1.5, 0.0, 1.0) * clampf((12.0 - _verhaal_klok) / 2.0, 0.0, 1.0)
	_verhaal.modulate.a = a
	_nummer.modulate.a = maxf(a, 0.55 if _nummer.text != "" else 0.0)
	# ballonnen volgen hun spreker
	for b in _ballonnen.duplicate():
		b[2] -= delta
		var ballon: PanelContainer = b[0]
		var pop: Node2D = b[1]
		var kruin: Vector2 = pop.kruin()
		ballon.position = Vector2(clampf(kruin.x - ballon.size.x / 2.0, 4.0, 1276.0 - ballon.size.x), kruin.y - ballon.size.y - 6.0)
		ballon.modulate.a = clampf(b[2] / 0.6, 0.0, 1.0)
		if b[2] <= 0.0 or not pop.visible:
			ballon.queue_free()
			_ballonnen.erase(b)


# --- draaiboek ------------------------------------------------------------------------------------------

func _volgende_periode() -> void:
	_klok = 0.0
	var pad := wortel.path_join("draaiboek.json")
	var tijd := FileAccess.get_modified_time(pad) if FileAccess.file_exists(pad) else 0
	if tijd != 0 and tijd != _draaiboek_tijd:
		_draaiboek_tijd = tijd
		var boek = JSON.parse_string(FileAccess.get_file_as_string(pad))
		if boek is Dictionary and _lees(boek):
			return
	_lees(_bedenk())


## Een draaiboek omzetten naar gebeurtenissen in seconden vanaf het begin van de periode.
func _lees(boek: Dictionary) -> bool:
	var periode: PackedStringArray = str(boek.get("periode", "00:00-00:10")).split("-")
	var begin := _minuten(periode[0])
	var eind := _minuten(periode[1]) if periode.size() > 1 else begin + 10
	if eind <= begin:
		eind = begin + 10
	_lengte = (eind - begin) * 60.0
	_gebeurtenissen.clear()
	var per_minuut := {}
	for g in boek.get("gebeurtenissen", []):
		var m := _minuten(str(g.get("tijd", periode[0]))) - begin
		var nr: int = per_minuut.get(m, 0)
		per_minuut[m] = nr + 1
		var e: Dictionary = g.duplicate()
		e["t"] = clampf(m * 60.0 + nr * 20.0 + 2.0, 0.0, _lengte - 5.0)
		_gebeurtenissen.append(e)
	_gebeurtenissen.sort_custom(func(a, b): return a["t"] < b["t"])
	_verhaal.text = str(boek.get("verhaal", ""))
	var geluid := get_tree().get_first_node_in_group("geluid")
	var klinkt: String = geluid.speel(str(boek.get("nummer", ""))) if geluid else str(boek.get("nummer", ""))
	_nummer.text = ("♪ " + klinkt) if klinkt != "" else ""
	_verhaal_klok = 0.0
	return not _gebeurtenissen.is_empty()


func _minuten(hhmm: String) -> int:
	var d := hhmm.strip_edges().split(":")
	return int(d[0]) * 60 + (int(d[1]) if d.size() > 1 else 0)


# --- uitvoeren ------------------------------------------------------------------------------------------

func _voer_uit(g: Dictionary) -> void:
	if str(g.get("wie", "")) == "arrenslee" or str(g.get("doet", "")) == "rijdt_over_plein":
		if dorp and dorp.slee:
			dorp.slee.rijd()
		if str(g.get("wie", "")) == "arrenslee":
			return
	var rol: String = NAMEN.get(str(g.get("wie", "")), str(g.get("wie", "")))
	var pop: Node2D = poppen.get(rol)
	if pop == null:
		return
	if not pop.visible:                     # was naar huis: eerst terugkomen
		pop.visible = true
		pop.position.x = -40.0 if pop.position.x < 640.0 else 1320.0
	var doet := str(g.get("doet", ""))
	var tekst := str(g.get("tekst", ""))
	if g.get("waar") and doet in ["loopt_naar", "zingt", "speelt", "zwaait", "roept", "prijst_aan", "danst", "klapt", "zingt_mee"]:
		if doet == "loopt_naar" or absf(pop.position.x - _plek(str(g["waar"]))) > 120.0:
			pop.loop_naar(_plek(str(g["waar"])) + randf_range(-35.0, 35.0))
	match doet:
		"roept", "prijst_aan":
			pop.doe("roepen", 4.0)
		"zingt", "zingt_mee":
			pop.doe("zingen", 8.0)
			if tekst == "":
				tekst = "♪ ♫ ♪"
		"zwaait":
			pop.doe("zwaaien", 4.0)
		"danst":
			pop.doe("dansen", 8.0)
		"klapt":
			pop.doe("klappen", 5.0)
		"zucht":
			pop.doe("roepen", 2.0)
		"gaat_naar_huis":
			pop.ga_naar_huis()
			if dorp:
				dorp.get_tree().create_timer(6.0).timeout.connect(dorp.iemand_thuis)
		"klok_luiden":
			var geluid := get_tree().get_first_node_in_group("geluid")
			if geluid:
				geluid.luid(3)
	if tekst != "":
		_ballon(pop, tekst)


func _plek(waar: String) -> float:
	if not plekken.has(waar):
		plekken[waar] = randf_range(120.0, 1160.0)    # een plek die dit dorp niet kent: vast voor deze avond
	return plekken[waar]


func _ballon(pop: Node2D, tekst: String) -> void:
	var paneel := PanelContainer.new()
	var stijl := StyleBoxFlat.new()
	stijl.bg_color = Color(1.0, 0.98, 0.92)
	stijl.border_color = Color(0.35, 0.22, 0.12)
	stijl.set_border_width_all(2)
	stijl.set_corner_radius_all(10)
	stijl.content_margin_left = 8
	stijl.content_margin_right = 8
	stijl.content_margin_top = 4
	stijl.content_margin_bottom = 4
	paneel.add_theme_stylebox_override("panel", stijl)
	var l := Label.new()
	l.text = tekst
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.2, 0.12, 0.06))
	paneel.add_child(l)
	paneel.z_index = 90
	add_child(paneel)
	_ballonnen.append([paneel, pop, clampf(3.5 + tekst.length() * 0.1, 5.0, 9.0)])


# --- zelf een scène bedenken (als er geen draaiboek is) -----------------------------------------------------

func _bedenk() -> Dictionary:
	var g: Array = []
	var t := 0
	var scenes := [_scene_slee, _scene_markt, _scene_koor, _scene_liedje, _scene_groet, _scene_naar_huis, _scene_kinderen]
	scenes.shuffle()
	for scene in scenes.slice(0, 3):
		for e in scene.call():
			e["tijd"] = "00:%02d" % mini(t + int(e.get("na", 0)), 9)
			g.append(e)
		t += 3
	var geluid := get_tree().get_first_node_in_group("geluid")
	var lijst: Array = geluid.beschikbaar() if geluid and not geluid.beschikbaar().is_empty() else NUMMERS
	var nummer: String = lijst.pick_random()
	return {"periode": "00:00-00:10", "verhaal": VERHALEN.pick_random(), "nummer": nummer, "gebeurtenissen": g}


func _zin(rol: String) -> String:
	return ZINNEN.get(rol, ["Fijne kerst!"]).pick_random()


func _scene_markt() -> Array:
	return [
		{"wie": "marktkoopman", "doet": "prijst_aan", "waar": "marktkraam", "tekst": _zin("marktkoopman")},
		{"wie": "kind", "doet": "loopt_naar", "waar": "marktkraam", "na": 1},
		{"wie": "kind", "doet": "roept", "tekst": "Mag ik een oliebol?", "na": 1},
		{"wie": "bakker", "doet": "roept", "waar": "marktkraam", "tekst": "Die van mij zijn lekkerder!", "na": 2},
	]


func _scene_koor() -> Array:
	return [
		{"wie": "koorzanger", "doet": "loopt_naar", "waar": "kerstboom"},
		{"wie": "koorzanger", "doet": "zingt", "waar": "kerstboom", "na": 1},
		{"wie": ["dorpeling_vrouw", "dorpeling_man", "herbergier"].pick_random(), "doet": "zingt_mee", "waar": "kerstboom", "na": 1},
		{"wie": "kind", "doet": "danst", "waar": "kerstboom", "na": 2},
	]


func _scene_liedje() -> Array:
	var geluid := get_tree().get_first_node_in_group("geluid")
	var nummer: String = (geluid.beschikbaar() if geluid and not geluid.beschikbaar().is_empty() else NUMMERS).pick_random()
	return [
		{"wie": "draaiorgelman", "doet": "speelt", "waar": "plein", "tekst": "Daar komt " + nummer + "!"},
		{"wie": ["smid", "molenaar"].pick_random(), "doet": "zucht", "tekst": "Alweer " + nummer + "?", "na": 1},
		{"wie": ["bakker", "herbergier", "dorpeling_vrouw"].pick_random(), "doet": "danst", "tekst": "Ik vind het prachtig!", "na": 1},
	]


func _scene_groet() -> Array:
	var a: String = ZINNEN.keys().pick_random()
	return [
		{"wie": "koster", "doet": "klok_luiden", "tekst": "Hoor de klok!"},
		{"wie": a, "doet": "zwaait", "tekst": _zin(a), "na": 1},
		{"wie": "koster", "doet": "zwaait", "tekst": "Fijne kerstdagen!", "na": 1},
	]


func _scene_naar_huis() -> Array:
	var wie: String = ["molenaar", "schaatser", "dorpeling_man"].pick_random()
	return [
		{"wie": wie, "doet": "roept", "tekst": "Ik ga lekker naar huis, het is koud!"},
		{"wie": wie, "doet": "gaat_naar_huis", "na": 0},
	]


func _scene_kinderen() -> Array:
	return [
		{"wie": "kind", "doet": "roept", "tekst": "Kijk, het sneeuwt!"},
		{"wie": "schaatser", "doet": "klapt", "tekst": "Het ijs is prachtig!", "na": 1},
		{"wie": "herbergier", "doet": "roept", "tekst": "Kom binnen, de chocomel is warm!", "na": 2},
	]


func _scene_slee() -> Array:
	return [
		{"wie": "arrenslee", "doet": "rijdt_over_plein"},
		{"wie": "kind", "doet": "zwaait", "tekst": "Daar komt de arrenslee!", "na": 0},
		{"wie": ["dorpeling_vrouw", "bakker", "koster"].pick_random(), "doet": "zwaait", "tekst": "Goede reis!", "na": 1},
	]
