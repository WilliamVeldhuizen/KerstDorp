extends Node
## De lijn met de AI-regisseur (regisseur.py). Vertelt in huidig_dorp.json welk dorp er speelt, welke verhalen
## daar kunnen en wat er net gebeurd is; leest draaiboek3d/<thema>.json en geeft de verhalen daaruit een voor een
## aan verhaal.gd. Is er geen draaiboek, is het op, te oud of kapot, dan geeft volgende() niets terug en kiest
## het dorp zelf. De show wacht dus nooit op de regisseur.

const VERS := 1800.0                       # een ouder draaiboek (seconden) telt niet meer
const HARTSLAG := 20.0                     # zo vaak laat de show weten dat hij nog draait
const LANGSTE := 70                        # langere teksten passen niet in een ballon

signal nummer(titel: String)

var wortel := ""
var meldt := true                          # huidig_dorp.json bijhouden (niet bij schermafdrukken)
var _dorp := {}
var _rij := {}                             # thema -> verhalen die nog moeten
var _gelezen := {}                         # thema -> wijzigingstijd van het draaiboek
var _gespeeld: Array = []
var _klok := 0.0


func _process(delta: float) -> void:
	_klok += delta
	if _klok > HARTSLAG:
		_meld()
		_lees()


## De show laat een ander dorp zien.
func ander_dorp(thema: String, naam: String, kan: Dictionary) -> void:
	_dorp = {"show": "3d", "id": OS.get_process_id(), "thema": thema, "naam": naam}
	_dorp.merge(kan)
	_meld()
	_lees()


## Het volgende verhaal uit het draaiboek dat nu kan, of {}.
func volgende(kan: Array) -> Dictionary:
	_lees()
	var rij: Array = _rij.get(_dorp.get("thema", ""), [])
	while not rij.is_empty():
		var v: Dictionary = rij.pop_front()
		if v["verhaal"] in kan:
			return v
	return {}


func gespeeld(titel: String) -> void:
	_gespeeld.append("%s %s: %s" % [Time.get_time_string_from_system().left(5), _dorp.get("naam", ""), titel])
	_gespeeld = _gespeeld.slice(-8)
	_meld()


## regisseur.py --loop op de achtergrond; die stopt vanzelf als deze show weg is.
func start_regisseur() -> void:
	var python := wortel.path_join(".venv/Scripts/python.exe")
	if not FileAccess.file_exists(python):
		python = "python"
	if OS.create_process(python, [wortel.path_join("regisseur.py"), "--loop", "--show", str(OS.get_process_id())]) < 0:
		push_warning("De regisseur start niet: python niet gevonden")


func _meld() -> void:
	_klok = 0.0
	if not meldt or _dorp.is_empty():
		return
	_dorp["gespeeld"] = _gespeeld
	var f := FileAccess.open(wortel.path_join("huidig_dorp.json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_dorp))


func _lees() -> void:
	var thema: String = _dorp.get("thema", "")
	var pad := wortel.path_join("draaiboek3d/%s.json" % thema)
	if not FileAccess.file_exists(pad):
		return
	var tijd := FileAccess.get_modified_time(pad)
	if Time.get_unix_time_from_system() - tijd > VERS:
		_rij.erase(thema)
		return
	if _gelezen.get(thema, 0) == tijd:
		return
	_gelezen[thema] = tijd
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(pad)) != OK or not json.data is Dictionary:
		push_warning("Draaiboek niet te lezen: " + pad)
		return
	var boek: Dictionary = json.data
	var rij: Array = []
	var lijst = boek.get("verhalen")
	if lijst is Array:
		for v in lijst:
			if v is Dictionary and v.get("verhaal") is String:
				rij.append(_schoon(v))
	_rij[thema] = rij
	print("draaiboek: ", rij.size(), " verhalen voor ", thema)
	if boek.get("nummer") is String and boek["nummer"] != "":
		nummer.emit(boek["nummer"])


## Alleen wat klopt blijft over; de rest vult verhaal.gd aan met zijn eigen teksten.
func _schoon(v: Dictionary) -> Dictionary:
	var uit := {"verhaal": v["verhaal"], "titel": _tekst(v.get("titel")), "teksten": {}, "gesprek": []}
	if v.get("teksten") is Array:
		for t in v["teksten"]:
			if t is Dictionary and _tekst(t.get("tekst")) != "":
				uit["teksten"][str(t.get("moment"))] = _tekst(t["tekst"])
	if v.get("gesprek") is Array:
		for r in v["gesprek"]:
			if r is Dictionary and _tekst(r.get("tekst")) != "":
				uit["gesprek"].append({"wie": str(r.get("wie")), "tekst": _tekst(r["tekst"]), "gebaar": str(r.get("gebaar", ""))})
	return uit


func _tekst(t) -> String:
	if not t is String:
		return ""
	var s := (t as String).replace("\n", " ").strip_edges()
	return s if s.length() <= LANGSTE else ""
