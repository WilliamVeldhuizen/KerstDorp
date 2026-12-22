extends Node
## Kleine verhaaltjes in het 3D-dorp. Er speelt er altijd maar een tegelijk; daartussen is het rustig.
## Kiezen: --scene <naam uit TITELS>; anders bepaalt het draaiboek van de regisseur (regie.gd) de volgorde en de
## teksten, en zonder draaiboek wisselen ze af. Spatie begint meteen een ander verhaal.

const Bouwer := preload("res://bouwer.gd")
const Poppetje := preload("res://poppetje.gd")

const TITELS := {
	"sneeuwpop": "Een sneeuwpop bouwen", "sneeuwballen": "Sneeuwballengevecht", "slee": "Een rondje met de arrenslee",
	"koor": "Het koor zingt", "valpartij": "Glad ijs", "lantaarns": "De lantaarnopsteker", "hond": "De hond en de worst",
	"kat": "De kat in de kerstboom", "oliebollen": "In de rij voor oliebollen",
	"praatje": "Een praatje op het plein", "kampvuur": "Verhalen bij het vuur", "helling": "Van de sleehelling",
}

## Wat er in elk verhaal gezegd wordt: moment -> [wie en wanneer (voor de regisseur), eigen teksten].
const TEKSTEN := {
	"sneeuwpop": {
		"smelt": ["kind, als er al een sneeuwpop staat die eerst weg moet", ["Deze smelt, we maken een nieuwe!"]],
		"begin": ["kind, roept de anderen erbij", ["Kom, we maken een sneeuwpop!"]],
		"klaar": ["kind, als de pop met wortelneus, sjaal en hoge hoed klaar is; bijvoorbeeld zijn naam", ["Hij heet Sjaak!", "Wat een mooie neus!", "Hij lijkt op opa!", "Klaar! Mooi hè?"]],
	},
	"sneeuwballen": {
		"begin": ["kind, begint het gevecht", ["Sneeuwballengevecht!"]],
		"raak": ["kind dat geraakt wordt", ["Raak!"]],
		"hoed": ["meneer, als een sneeuwbal zijn hoge hoed van zijn hoofd gooit", ["Hé! Mijn hoed!"]],
		"meedoen": ["meneer, raapt zijn hoed op en gooit terug", ["Nou, dan doe ik mee!"]],
	},
	"slee": {"begin": ["voerman van de arrenslee tegen zijn paard Bles", ["Hop, Bles! Een rondje door het dorp!"]]},
	"koor": {"begin": ["dirigent, telt af", ["En... een, twee, drie!"]]},
	"valpartij": {"au": ["schaatser die net op zijn achterste valt", ["Oei, glad hier!", "Au, mijn achterste!", "Niemand heeft het gezien..."]]},
	"lantaarns": {
		"wind": ["meneer, als de wind de lantaarns uitblaast", ["Hoei, wat een wind!"]],
		"vlammetje": ["meneer, gaat ze een voor een weer aansteken", ["Geen zorgen, ik heb een vlammetje."]],
		"klaar": ["meneer, als alles weer brandt", ["Zo. Weer licht in de duisternis."]],
	},
	"hond": {
		"worst": ["meneer, blij met de worst in zijn hand", ["Mmm, een lekkere worst voor vanavond."]],
		"dief": ["meneer, als de hond de worst pakt en wegrent", ["Hé! Mijn worst! Kom terug!"]],
		"moe": ["meneer, buiten adem na een rondje om de boom", ["Pff... poeh..."]],
		"troost": ["kind, neemt het op voor de hond", ["Hij had gewoon honger, meneer."]],
		"goed": ["meneer, vergeeft het de hond", ["Vooruit dan. Het is kerst."]],
	},
	"kat": {
		"help": ["kind, wijst naar de kat Poekie hoog in de kerstboom", ["Poekie zit in de kerstboom!"]],
		"ladder": ["meneer, haalt een ladder", ["Rustig maar, ik haal hem wel."]],
		"dank": ["kind, krijgt Poekie terug", ["Poekie! Dank u wel, meneer!"]],
	},
	"oliebollen": {
		"roep": ["verkoper achter de kraam, prijst de oliebollen aan", ["Verse oliebollen! Warm uit de pan!"]],
		"bestel1": ["eerste klant", ["Twee met poedersuiker, graag!"]],
		"bestel2": ["tweede klant", ["Voor mij met krenten."]],
		"bestel3": ["derde klant", ["Een zak vol, het is koud!"]],
		"bestel4": ["vierde klant", ["Doe mij er ook maar een."]],
		"laatste": ["verkoper, heeft er nog maar een", ["Dit is de allerlaatste!"]],
		"net": ["laatste klant, krijgt die ene nog", ["Oef, net op tijd."]],
		"lekker": ["eerste klant, eet", ["Heerlijk!"]],
	},
	"kampvuur": {
		"begin": ["iemand bij het kampvuur, begint een verhaal over vroeger", ["Vroeger was de sneeuw zo hoog als het dak.", "Heb ik al verteld van die ene winter?"]],
		"vraag": ["kind bij het kampvuur, vraagt door", ["Hoe kwam u dan naar buiten?", "En toen?"]],
		"clou": ["de verteller, met een grapje", ["Door de schoorsteen. Net als de Kerstman.", "Toen raakte ik mijn want kwijt. Die zoek ik nog."]],
		"lach": ["een ander bij het vuur, gelooft er niets van", ["Elk jaar wordt die sneeuw hoger!", "Vorig jaar was het nog een sok."]],
	},
	"helling": {
		"boven": ["kind boven op de sleehelling, klaar om te gaan", ["Van onderen! Daar kom ik!", "Drie... twee... een!"]],
		"beneden": ["hetzelfde kind, beneden aangekomen", ["Nog een keer!", "Joehoe! Tot in het dal!"]],
	},
}

const GEBAREN := ["", "zwaai", "klap", "wijs", "juich", "schrik", "hand_op_hoofd"]

## Praatjes voor als er geen draaiboek is.
const PRAATJES := [
	[["buurvrouw", "Ruik je dat? Appeltaart!", ""], ["buurman", "Die is van mij. Ik laat hem afkoelen.", ""], ["buurvrouw", "Op de vensterbank? Met die hond?", "wijs"], ["buurman", "O nee, de hond!", "hand_op_hoofd"]],
	[["kind", "Meneer, bestaat de Kerstman echt?", ""], ["meneer", "Ik heb hem mijn hoed geleend.", ""], ["vriendje", "Wauw!", "juich"], ["meneer", "Hij stond hem beter dan mij.", ""]],
	[["meneer", "Het gaat vannacht vriezen.", "wijs"], ["buurvrouw", "Dat zei je gisteren ook.", ""], ["meneer", "En had ik gelijk?", ""], ["buurvrouw", "Mijn neus zegt van wel.", ""]],
]

signal begint(naam: String)
signal zegt(wie: Node3D, tekst: String, seconden: float)

var dorp: Node3D
var regie: Node                           # geeft de verhalen uit het draaiboek, zie regie.gd
var kinderen: Array = []
var meneer: Node3D
var schaatsers: Array = []
var koor: Array = []
var wandelaars: Array = []
var kraam: Node3D                          # waar de rij voor oliebollen staat
var koopman: Node3D
var kampvuur: Array = []                   # wie er om het vuur zit
var poppenplek := Vector3.INF
var praatplek := Vector3.INF               # waar mensen een praatje maken
var gevecht := Vector3.INF                 # midden van het sneeuwballengevecht
var eerst := ""
var _rng := RandomNumberGenerator.new()
var _pop: Node3D                           # de sneeuwpop die er nu staat
var _pop_klaar := false
var _gehad: Array = []
var _boek := {}                            # dit verhaal volgens het draaiboek: titel, teksten, gesprek
var _spullen: Array = []
var _hoed_van: Node3D                      # waar de hoed van meneer hoort, zolang hij los is
var _hoed_stand := Transform3D.IDENTITY


func begin(meteen := false) -> void:
	_rng.randomize()
	if gevecht != Vector3.INF and not meteen:
		_maak_walletjes()
	_draai(meteen)


## Neemt mensen, plekken en de sneeuwpop over van het vorige verhaal (na spatie).
func neem_over(oud: Node) -> void:
	_pop_klaar = oud.get("_pop") != null
	for wat: String in ["dorp", "regie", "kinderen", "meneer", "schaatsers", "koor", "wandelaars", "kraam", "koopman", "kampvuur", "poppenplek", "gevecht", "praatplek", "_pop", "_gehad"]:
		set(wat, oud.get(wat))


## Midden in een verhaal ophouden: spullen weg, hoed terug, iedereen weer gewoon aan de wandel.
func stop() -> void:
	for n in _spullen:
		if is_instance_valid(n):
			n.queue_free()
	if _pop and not _pop_klaar:
		_pop.queue_free()
		_pop = null
	if _hoed_van:
		meneer.hoed.reparent(_hoed_van)
		meneer.hoed.transform = _hoed_stand
		_hoed_van = null
	for p in kinderen + wandelaars + [meneer]:
		if p.rol == "speel":
			p.laat_los()
	for p in schaatsers:
		p.gevallen = 0.0
	for p in koor:
		p.rol = "stil"
	for l in dorp.lantaarns:
		_lantaarn(l, 1.0)
	dorp.hond_los = false
	if dorp.heeft_slee():
		dorp.slee_rijdt(false)


## Een los voorwerp dat verdwijnt als het verhaal wordt afgebroken.
func _ding(ouder: Node3D, plek: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = plek
	ouder.add_child(n)
	_spullen.append(n)
	return n


func _keuzes() -> Array:
	var k: Array = []
	if poppenplek != Vector3.INF:
		k.append("sneeuwpop")
	if gevecht != Vector3.INF:
		k.append("sneeuwballen")
	if dorp.heeft_slee():
		k.append("slee")
	if not koor.is_empty():
		k.append("koor")
	if not schaatsers.is_empty():
		k.append("valpartij")
	if dorp.lantaarns.size() >= 3:
		k.append("lantaarns")
	if dorp.hond:
		k.append("hond")
	if dorp.boom != Vector3.INF:
		k.append("kat")
	if kampvuur.size() >= 3:
		k.append("kampvuur")
	if not dorp._glijders.is_empty():
		k.append("helling")
	if kraam and wandelaars.size() >= 3:
		k.append("oliebollen")
	if praatplek != Vector3.INF and _rollen().size() >= 2:
		k.append("praatje")
	return k


## Wie er mee kan doen aan een praatje: naam -> poppetje.
func _rollen() -> Dictionary:
	var r := {}
	if meneer:
		r["meneer"] = meneer
	if kinderen.size() >= 2:
		r["kind"] = kinderen[0]
		r["vriendje"] = kinderen[1]
	for p: Node3D in wandelaars:
		var naam := "buurvrouw" if p._rok else "buurman"
		if not r.has(naam):
			r[naam] = p
	if kraam and koopman:
		r["koopvrouw" if koopman._rok else "koopman"] = koopman
	return r


## Wat de regisseur over dit dorp moet weten.
func kan() -> Dictionary:
	var v := {}
	for naam in _keuzes():
		var momenten := {}
		for m: String in TEKSTEN.get(naam, {}):
			momenten[m] = {"wie": TEKSTEN[naam][m][0], "voorbeeld": TEKSTEN[naam][m][1][0]}
		v[naam] = {"gaat_over": TITELS[naam], "momenten": momenten}
	return {"verhalen": v, "rollen": _rollen().keys(), "gebaren": GEBAREN.slice(1)}


## Laat iemand de tekst van dit moment zeggen: die van de regisseur, of anders een eigen tekst.
func _zeg(wie: Node3D, verhaal: String, moment: String, seconden: float) -> void:
	var tekst: String = _boek.get("teksten", {}).get(moment, "")
	if tekst == "":
		tekst = (TEKSTEN[verhaal][moment][1] as Array).pick_random()
	zegt.emit(wie, tekst, maxf(seconden, 1.4 + tekst.length() * 0.05))


func _draai(meteen: bool) -> void:
	await _wacht(0.2 if meteen else (2.0 if eerst != "" else 6.0))
	while true:
		var keus := _keuzes()
		if keus.is_empty():
			return
		var wat: String = eerst if eerst in keus else ""
		eerst = ""
		_boek = {}
		if wat == "" and regie:
			_boek = regie.volgende(keus)
			wat = _boek.get("verhaal", "")
		if wat == "":                            # eerst alles een keer, dan pas herhalen
			var nog := keus.filter(func(k: String) -> bool: return k not in _gehad)
			if nog.is_empty():
				nog = keus.filter(func(k: String) -> bool: return k != _gehad.back())
				_gehad = [_gehad.back()]
			wat = nog.pick_random()
		_gehad.append(wat)
		var titel: String = _boek.get("titel", "")
		if titel == "":
			titel = TITELS[wat]
		print("scene: ", wat, "" if _boek.is_empty() else "  (regisseur: %s)" % titel)
		begint.emit(titel)
		if regie:
			regie.gespeeld("%s (%s)" % [titel, wat])
		await call("_scene_" + wat)
		_spullen = _spullen.filter(func(n) -> bool: return is_instance_valid(n))
		await _wacht(_rng.randf_range(12.0, 25.0))


## Wacht in showtijd (gaat sneller bij --demo).
func _wacht(s: float) -> void:
	while s > 0.0:
		await get_tree().process_frame
		s -= minf(get_process_delta_time(), 0.1) * float(Engine.get_meta("tempo", 1.0))


func _tween() -> Tween:
	return create_tween().set_speed_scale(float(Engine.get_meta("tempo", 1.0)))


func _allemaal_er(wie: Array, uiterlijk := 25.0) -> void:
	while uiterlijk > 0.0 and wie.any(func(p) -> bool: return not p.aangekomen()):
		await _wacht(0.2)
		uiterlijk -= 0.2


# --- sneeuwpop bouwen --------------------------------------------------------------------------

func _scene_sneeuwpop() -> void:
	var k := kinderen.slice(0, 3)
	if _pop:                                    # de oude is wat scheefgezakt: eerst opruimen
		k[0].stuur(poppenplek + Vector3(0.9, 0, 1.0), poppenplek, 1.3)
		await _allemaal_er([k[0]])
		_zeg(k[0], "sneeuwpop", "smelt", 3.0)
		k[0].gebaar = "duw"
		var oud := _pop
		_pop = null
		_spullen.append(oud)
		var t := _tween()
		t.tween_property(oud, "scale", Vector3(1.35, 0.12, 1.35), 2.4).set_ease(Tween.EASE_IN)
		await _wacht(2.6)
		oud.queue_free()
	var pop := Node3D.new()
	pop.position = poppenplek
	dorp.add_child(pop)
	_pop = pop
	_pop_klaar = false
	_zeg(k[0], "sneeuwpop", "begin", 3.0)
	var stralen := [0.72, 0.52, 0.36]
	var hoogtes := [0.6, 1.5, 2.16]
	var richting := [Vector3(1, 0, 0.12), Vector3(-0.75, 0, 0.55), Vector3(0.7, 0, 0.6)]
	for i in 3:
		var kind: Node3D = k[i]
		var d: Vector3 = (richting[i] as Vector3).normalized()
		var start := poppenplek + d * 4.6
		kind.stuur(start + d * 0.75, poppenplek, 1.2)
		for j in 3:                              # de anderen kijken toe
			if j > i:
				k[j].stuur(poppenplek + Vector3(-1.0 + j * 1.0, 0, 1.9), poppenplek, 1.0)
		await _allemaal_er([kind])
		kind.gebaar = "buk"
		var bal := _ding(dorp, Vector3.ZERO)
		var b := Bouwer.new()
		b.bol(1.0, Vector3.ZERO, Bouwer.VERS)
		for q in 7:                              # bobbels, zodat je de bal ziet rollen
			b.bol(0.32, Vector3(sin(q * 2.1), cos(q * 1.7), sin(q * 3.3 + 1.0)).normalized() * 0.78, Bouwer.VERS)
		b.klaar(bal)
		bal.scale = Vector3.ONE * 0.12
		bal.position = start + Vector3(0, 0.12, 0)
		await _wacht(1.6)
		# rollen: de bal groeit terwijl hij naar de plek toe gaat
		var weg := 0.0
		var totaal := 4.6 - (0.0 if i == 0 else 0.95)
		while weg < totaal:
			await get_tree().process_frame
			var dt := minf(get_process_delta_time(), 0.1) * float(Engine.get_meta("tempo", 1.0))
			weg += dt * 0.62
			var straal: float = lerpf(0.14, stralen[i], sqrt(minf(1.0, weg / totaal)))
			bal.scale = Vector3.ONE * straal
			bal.position = start - d * weg + Vector3(0, straal * 0.9, 0)
			bal.rotate(Vector3.UP.cross(-d).normalized(), dt * 0.62 / straal)
			kind.stuur(start - d * (weg - straal - 0.42), poppenplek, 1.0)
			kind.gebaar = "duw"
		if i > 0:                                # samen optillen
			k[(i + 1) % 3].stuur(poppenplek - d * 0.9 + Vector3(0, 0, 0.5), poppenplek, 1.4)
			await _wacht(0.8)
			var t := _tween()
			t.tween_property(bal, "position", poppenplek + d * 0.55 + Vector3(0, float(hoogtes[i]) + 0.25, 0), 1.1).set_trans(Tween.TRANS_SINE)
			t.tween_property(bal, "position", poppenplek + Vector3(0, hoogtes[i], 0), 0.5).set_trans(Tween.TRANS_SINE)
			await _wacht(1.8)
		bal.reparent(pop)
		_spullen.erase(bal)
		kind.gebaar = ""
		kind.stuur(poppenplek + Vector3(-1.5 + i * 1.5, 0, 1.75), poppenplek, 1.0)
	await _allemaal_er(k)
	# aankleden: stukje voor stukje
	var stap := 0
	for deel: Node3D in _aankleding(pop):
		k[stap % 3].gebaar = "wijs"
		deel.scale = Vector3.ONE * 0.01
		_tween().tween_property(deel, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await _wacht(1.3)
		k[stap % 3].gebaar = ""
		stap += 1
	_pop_klaar = true
	_zeg(k[1], "sneeuwpop", "klaar", 3.5)
	for p in k:
		p.gebaar = "juich"
	await _wacht(3.0)
	for p in k:
		p.laat_los()


func _aankleding(pop: Node3D) -> Array:
	var rood := [Color(0.58, 0.10, 0.08), 0, false]
	var delen := []
	for i in 5:
		var n := Node3D.new()
		pop.add_child(n)
		var b := Bouwer.new()
		match i:
			0:
				n.position = Vector3(0, 2.2, 0.3)
				for x: float in [-0.13, 0.13]:
					b.bol(0.045, Vector3(x, 0.1, 0.02), Bouwer.ZWART)
				for q in 5:
					b.bol(0.024, Vector3(-0.12 + q * 0.06, -0.15 + absf(q - 2) * 0.02, 0.03), Bouwer.ZWART)
			1:
				n.position = Vector3(0, 2.18, 0.32)
				b.cil(0.065, 0.0, 0.42, Vector3.ZERO, [Color(0.80, 0.38, 0.12), 0, false], 8, Vector3(PI / 2, 0, 0))
			2:
				n.position = Vector3(0, 1.85, 0)
				b.cil(0.35, 0.33, 0.15, Vector3.ZERO, rood, 12)
				b.blok(Vector3(0.16, 0.58, 0.06), Vector3(0.2, -0.24, 0.45), rood, Vector3(-0.1, 0, 0.1))
				for y: float in [-0.12, -0.35, -0.58]:
					b.bol(0.05, Vector3(0, y, 0.5), Bouwer.ZWART)
			3:
				n.position = Vector3(0, 1.6, 0)
				for s: float in [-1.0, 1.0]:
					b.balk(Vector3(s * 0.42, 0, 0), Vector3(s * 1.15, 0.42, 0.1), 0.035, Bouwer.HOUT)
					b.balk(Vector3(s * 0.95, 0.3, 0.07), Vector3(s * 1.05, 0.58, 0.1), 0.022, Bouwer.HOUT)
			4:
				n.position = Vector3(0, 2.44, 0)
				b.cil(0.42, 0.42, 0.05, Vector3.ZERO, Bouwer.ZWART, 14)
				b.cil(0.27, 0.3, 0.48, Vector3(0, 0.03, 0), Bouwer.ZWART, 14)
				b.cil(0.29, 0.285, 0.1, Vector3(0, 0.07, 0), rood, 14)
		b.klaar(n)
		delen.append(n)
	return delen


# --- sneeuwballengevecht -----------------------------------------------------------------------

func _maak_walletjes() -> void:
	var b := Bouwer.new()
	for kant: float in [-1.0, 1.0]:
		for i in 5:
			for rij in 2 if i in [1, 2, 3] else 1:
				b.bol(1.0, gevecht + Vector3(kant * 2.9, 0.16 + rij * 0.34, (i - 2) * 0.52 + rij * 0.12), Bouwer.VERS, Vector3(0.3, 0.27, 0.36))
	b.klaar(dorp)


func _scene_sneeuwballen() -> void:
	var k := kinderen.slice(0, 6)
	for i in k.size():
		var kant := -1.0 if i % 2 == 0 else 1.0
		k[i].stuur(gevecht + Vector3(kant * 3.6, 0, (int(i / 2.0) - 1) * 0.9), gevecht, 1.3)
	_zeg(k[1], "sneeuwballen", "begin", 3.0)
	await _allemaal_er(k)
	for p in k:
		p.gebaar = "schuil"
	await _wacht(1.0)
	for beurt in 9:
		var werper: Node3D = k[(beurt * 3 + _rng.randi() % 2) % k.size()]
		var team := k.find(werper) % 2
		var doelwit: Node3D = k[(1 - team) + 2 * (_rng.randi() % 3)]
		doelwit.gebaar = ""
		await _gooi(werper, doelwit.global_position + Vector3(0, 1.0, 0))
		if _rng.randf() < 0.6:
			doelwit.gebaar = "schrik"
			if beurt == 4:
				_zeg(doelwit, "sneeuwballen", "raak", 2.0)
		await _wacht(0.7)
		werper.gebaar = "schuil"
		await _wacht(_rng.randf_range(0.3, 1.0))
		doelwit.gebaar = "schuil"
	# een deftige meneer wandelt er net tussendoor...
	meneer.stuur(gevecht + Vector3(0.2, 0, -2.4), Vector3.INF, 1.2)
	await _allemaal_er([meneer])
	meneer.stuur(gevecht + Vector3(0.2, 0, 0.5), Vector3.INF, 0.8)
	await _allemaal_er([meneer], 8.0)
	var raak: Node3D = k[1]
	var hoed: Node3D = meneer.hoed
	await _gooi(raak, hoed.global_position + Vector3(0, 0.45, 0))
	var thuis := hoed.get_parent()
	_hoed_van = thuis
	_hoed_stand = hoed.transform
	hoed.reparent(dorp)
	var landing := meneer.position + Vector3(-1.5, 0.08, 0.7)
	var t := _tween()
	t.tween_property(hoed, "position", meneer.position + Vector3(-0.8, 3.1, 0.35), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(hoed, "position", landing, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tween().tween_property(hoed, "rotation", Vector3(0.3, 2.0, 5.9), 0.85)
	meneer.gebaar = "hand_op_hoofd"
	for p in k:
		p.gebaar = ""
		p.kijk(meneer.position)
	await _wacht(1.2)
	_zeg(meneer, "sneeuwballen", "hoed", 3.0)
	await _wacht(3.2)
	meneer.stuur(landing + Vector3(0.55, 0, 0), landing, 1.0)
	await _allemaal_er([meneer], 6.0)
	meneer.gebaar = "buk"
	await _wacht(1.2)
	hoed.reparent(thuis)
	hoed.transform = _hoed_stand
	_hoed_van = null
	meneer.gebaar = ""
	meneer.kijk(raak.position)
	await _wacht(1.0)
	_zeg(meneer, "sneeuwballen", "meedoen", 3.0)
	await _wacht(1.2)
	await _gooi(meneer, raak.global_position + Vector3(0, 1.1, 0))
	raak.gebaar = "schrik"
	await _wacht(0.7)
	for p in k:
		p.gebaar = "juich"
	await _wacht(3.0)
	for p in k:
		p.laat_los()
	meneer.laat_los()


func _gooi(wie: Node3D, naar: Vector3) -> void:
	wie.kijk(naar)
	wie.gebaar = "haal"
	await _wacht(0.75)
	wie.gebaar = "gooi"
	await _wacht(0.1)
	var bal := _ding(dorp, Vector3.ZERO)
	var b := Bouwer.new()
	b.bol(0.13, Vector3.ZERO, Bouwer.VERS)
	b.klaar(bal)
	var van: Vector3 = wie.hand()
	var duur := 0.35 + van.distance_to(naar) * 0.075
	var t := 0.0
	while t < 1.0:
		bal.position = van.lerp(naar, t) + Vector3(0, 1.1 * 4.0 * t * (1.0 - t), 0)
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05) * float(Engine.get_meta("tempo", 1.0)) / duur
	bal.queue_free()
	_plof(naar)


func _plof(plek: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 22
	p.lifetime = 0.7
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -6, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var m := SphereMesh.new()
	m.radius = 0.05
	m.height = 0.1
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.94, 0.98)
	m.material = mat
	p.mesh = m
	p.position = plek
	dorp.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


# --- de rest -----------------------------------------------------------------------------------

func _scene_slee() -> void:
	dorp.slee_rijdt(true)
	await _wacht(3.0)
	_zeg(dorp.voerman, "slee", "begin", 3.5)
	await _wacht(38.0)
	dorp.slee_rijdt(false)
	await _wacht(4.0)


func _scene_kampvuur() -> void:
	var kind: Node3D = kampvuur[1]
	_zeg(kampvuur[0], "kampvuur", "begin", 3.6)
	await _wacht(4.6)
	_zeg(kind, "kampvuur", "vraag", 2.6)
	await _wacht(3.4)
	_zeg(kampvuur[0], "kampvuur", "clou", 3.6)
	await _wacht(4.4)
	_zeg(kampvuur[2], "kampvuur", "lach", 3.2)
	await _wacht(4.0)


func _scene_helling() -> void:
	while true:                                 # wacht tot er iemand klaarzit
		await _wacht(0.1)
		if dorp._glijders.any(func(g: Dictionary) -> bool: return float(g["t"]) > 0.6 and float(g["t"]) < 1.0):
			break
	var kind: Node3D = dorp.glijder()
	_zeg(kind, "helling", "boven", 2.4)
	await _wacht(9.6)
	_zeg(kind, "helling", "beneden", 2.4)
	await _wacht(3.0)


func _scene_koor() -> void:
	var dirigent: Node3D = koor[0]
	_zeg(dirigent, "koor", "begin", 3.0)
	await _wacht(2.0)
	dirigent.rol = "dirigeer"
	for i in range(1, koor.size()):
		koor[i].rol = "zing"
	for i in 6:
		zegt.emit(koor[1 + _rng.randi() % (koor.size() - 1)], ["♪", "♫", "♪ ♫"].pick_random(), 3.2)
		await _wacht(4.0)
	dirigent.rol = "stil"
	for i in range(1, koor.size()):
		koor[i].rol = "stil"


func _scene_valpartij() -> void:
	var p: Node3D = schaatsers.pick_random()
	var t := _tween()
	t.tween_property(p, "gevallen", 1.0, 0.45).set_ease(Tween.EASE_IN)
	await _wacht(0.7)
	_zeg(p, "valpartij", "au", 3.2)
	await _wacht(4.5)
	t = _tween()
	t.tween_property(p, "gevallen", 0.0, 1.4)
	await _wacht(1.6)


# --- lantaarnopsteker --------------------------------------------------------------------------

func _lantaarn(paal: Node3D, aan: float) -> void:
	var lamp: OmniLight3D = paal.get_meta("lamp")
	lamp.light_energy = float(lamp.get_meta("energie")) * aan
	(paal.get_meta("glas") as Node3D).visible = aan > 0.25


func _scene_lantaarns() -> void:
	_zeg(meneer, "lantaarns", "wind", 2.5)
	await _wacht(1.2)
	for l in dorp.lantaarns:                    # een voor een uitgewaaid
		_tween().tween_method(func(v: float) -> void: _lantaarn(l, v), 1.0, 0.0, 0.7)
		await _wacht(0.35)
	await _wacht(1.0)
	_zeg(meneer, "lantaarns", "vlammetje", 3.2)
	var stok: Node3D = meneer.in_hand()
	_spullen.append(stok)
	var b := Bouwer.new()
	b.balk(Vector3(0, -0.9, 0), Vector3(0, 0.95, 0), 0.02, Bouwer.HOUT)
	b.bol(0.05, Vector3(0, -0.95, 0), [Color(1.0, 0.72, 0.3), Bouwer.LICHT, false])
	b.klaar(stok)
	var nog: Array = dorp.lantaarns.duplicate()
	while not nog.is_empty():                   # steeds naar de dichtstbijzijnde
		nog.sort_custom(func(a, c) -> bool: return a.position.distance_to(meneer.position) < c.position.distance_to(meneer.position))
		var l: Node3D = nog.pop_front()
		var kant: Vector3 = (meneer.position - l.position).normalized() * 1.05
		meneer.stuur(l.position + Vector3(kant.x, 0, kant.z), l.position, 1.9)
		await _allemaal_er([meneer], 14.0)
		meneer.gebaar = "steek"
		await _wacht(1.1)
		_tween().tween_method(func(v: float) -> void: _lantaarn(l, v), 0.0, 1.0, 0.9)
		await _wacht(0.9)
		meneer.gebaar = ""
	_zeg(meneer, "lantaarns", "klaar", 3.0)
	await _wacht(3.0)
	stok.queue_free()
	meneer.laat_los()


# --- hond en worst -----------------------------------------------------------------------------

func _worst(n: Node3D) -> void:
	var b := Bouwer.new()
	for i in 5:
		b.bol(0.085, Vector3(0, -0.07 - i * 0.2, 0), [Color(0.55, 0.20, 0.13), 0, false], Vector3(0.85, 1.35, 0.85))
	b.klaar(n)


## De hond draaft in een rechte lijn naar een plek.
func _hond_naar(doel: Vector3, tempo: float) -> void:
	var h: Node3D = dorp.hond
	var weg := 0.0
	while Vector2(h.position.x - doel.x, h.position.z - doel.z).length() > 0.15:
		await get_tree().process_frame
		var dt := minf(get_process_delta_time(), 0.1) * float(Engine.get_meta("tempo", 1.0))
		var d := doel - h.position
		d.y = 0
		h.position += d.normalized() * minf(tempo * dt, d.length())
		weg += tempo * dt
		h.position.y = absf(sin(weg * 3.2)) * 0.13
		h.rotation.y = lerp_angle(h.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 9.0))
	h.position.y = 0.0


func _rond_boom(hoek: float) -> Vector3:
	var s := minf(1.0, float(dorp.boom_hoogte) / 9.0)
	return dorp.boom + Vector3(cos(hoek) * 5.0 * s, 0, sin(hoek) * 3.7 * s)


func _scene_hond() -> void:
	var h: Node3D = dorp.hond
	meneer.stuur(_rond_boom(1.0), dorp.boom + Vector3(0, 0, 12), 1.4)
	await _allemaal_er([meneer])
	var worst: Node3D = meneer.in_hand()
	_spullen.append(worst)
	_worst(worst)
	_zeg(meneer, "hond", "worst", 3.2)
	await _wacht(2.6)
	dorp.hond_los = true
	h.visible = true
	await _hond_naar(_rond_boom(0.62), 3.0)
	await _hond_naar(meneer.position + Vector3(0.5, 0, 0.35), 2.4)
	worst.queue_free()
	var buit := _ding(h, Vector3(0, 0.66, 0.72))
	_worst(buit)
	buit.rotation = Vector3(-1.1, 0, 0.5)
	meneer.gebaar = "schrik"
	_zeg(meneer, "hond", "dief", 3.0)
	# een rondje om de boom, meneer erachteraan
	for i in range(1, 17):
		var hoek := 1.0 + i * TAU / 15.0
		meneer.stuur(_rond_boom(hoek - 0.75), h.position, 2.7)
		await _hond_naar(_rond_boom(hoek), 2.9)
	var bij: Node3D = kinderen[0]
	var rust := _rond_boom(1.7) + Vector3(0, 0, 1.4)
	rust.z = minf(rust.z, meneer._kaderand(rust))
	await _hond_naar(rust, 2.6)
	bij.stuur(h.position + Vector3(-1.1, 0, 0.4), h.position, 1.5)
	meneer.stuur(h.position + Vector3(1.5, 0, 0.3), h.position, 1.0)
	await _allemaal_er([bij, meneer], 12.0)
	_zeg(meneer, "hond", "moe", 2.0)
	await _wacht(2.2)
	_zeg(bij, "hond", "troost", 2.8)
	for i in 5:                                 # de worst wordt steeds kleiner
		buit.scale = Vector3.ONE * (1.0 - i * 0.2)
		await _wacht(0.6)
	buit.queue_free()
	_zeg(meneer, "hond", "goed", 3.0)
	await _wacht(3.2)
	dorp.hond_los = false
	bij.laat_los()
	meneer.laat_los()


# --- kat in de kerstboom -----------------------------------------------------------------------

func _maak_kat(n: Node3D) -> void:
	var b := Bouwer.new()
	var vacht := [Color(0.72, 0.40, 0.16), 0, false]
	b.kussen(Vector3(0.22, 0.24, 0.46), Vector3(0, 0.3, 0), vacht, Vector3.ZERO, 0.1)
	b.bol(0.15, Vector3(0, 0.5, 0.24), vacht)
	b.bol(0.09, Vector3(0, 0.45, 0.34), [Color(0.85, 0.78, 0.66), 0, false])
	for s: float in [-1.0, 1.0]:
		b.cil(0.06, 0.0, 0.13, Vector3(s * 0.085, 0.6, 0.23), vacht, 5)
		b.bol(0.024, Vector3(s * 0.06, 0.53, 0.375), [Color(0.45, 0.75, 0.25), Bouwer.LICHT, false])
		for z: float in [-0.15, 0.15]:
			b.cil(0.04, 0.045, 0.22, Vector3(s * 0.07, 0, z), vacht, 6)
	b.balk(Vector3(0, 0.36, -0.2), Vector3(0.05, 0.72, -0.36), 0.035, vacht)
	b.klaar(n)


func _maak_ladder(voet: Vector3, top: Vector3) -> Node3D:
	var n := _ding(dorp, Vector3.ZERO)
	var b := Bouwer.new()
	var hout := [Color(0.50, 0.35, 0.21), Bouwer.PLANKEN, false]
	for x: float in [-0.3, 0.3]:
		b.balk(voet + Vector3(x, 0, 0), top + Vector3(x * 0.85, 0.35, 0), 0.05, hout)
	var sporten := int(voet.distance_to(top) / 0.32)
	for i in range(1, sporten + 1):
		var p := voet.lerp(top, i / float(sporten))
		b.balk(p - Vector3(0.28, 0, 0), p + Vector3(0.28, 0, 0), 0.032, hout)
	b.klaar(n)
	return n


## Klimt langs de ladder; de kat gaat mee als hij die al vast heeft.
func _klim(van: Vector3, naar: Vector3, kat: Node3D) -> void:
	var t := 0.0
	var duur := van.distance_to(naar) / 0.75
	meneer.gebaar = "klim"
	while t < 1.0:
		await get_tree().process_frame
		t = minf(1.0, t + minf(get_process_delta_time(), 0.1) * float(Engine.get_meta("tempo", 1.0)) / duur)
		meneer.position = van.lerp(naar, t)
		meneer._doel = meneer.position
		if kat:
			kat.position = meneer.position + Vector3(0.42, 1.35, 0.1)


func _scene_kat() -> void:
	var s: float = dorp.boom_hoogte / 8.5
	var boom: Vector3 = dorp.boom
	var hoog: float = dorp.boom_hoogte * 0.4
	var straal := lerpf(2.95, 0.3, clampf((hoog / s - 0.95) / 6.7, 0.0, 1.0)) * s
	var tak := boom + Vector3(0.5, hoog, straal + 0.05)
	var kat := _ding(dorp, tak)
	_maak_kat(kat)
	var kind: Node3D = kinderen[1]
	var vriend: Node3D = kinderen[2]
	var voor := boom + Vector3(0, 0, 2.95 * s + 1.5)
	kind.stuur(voor + Vector3(-1.5, 0, 0.5), tak, 1.5)
	vriend.stuur(voor + Vector3(-2.4, 0, 0.1), tak, 1.5)
	await _allemaal_er([kind, vriend])
	zegt.emit(kat, "Miauw!", 2.2)
	await _wacht(1.6)
	kind.gebaar = "wijs"
	_zeg(kind, "kat", "help", 3.0)
	var voet := boom + Vector3(0.05, 0, 2.95 * s + 0.75)
	meneer.stuur(voet + Vector3(0, 0, 0.35), tak, 1.7)
	await _allemaal_er([meneer], 25.0)
	_zeg(meneer, "kat", "ladder", 2.8)
	var top := Vector3(voet.x, hoog, boom.z + straal + 0.3)
	var ladder := _maak_ladder(voet, top)
	ladder.scale = Vector3(1, 0.02, 1)
	_tween().tween_property(ladder, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wacht(1.6)
	kind.gebaar = ""
	var onder := voet + Vector3(0, 0, 0.35)
	var boven := voet.lerp(top, 0.62) + Vector3(0, 0, 0.4)
	await _klim(onder, boven, null)
	zegt.emit(kat, "Mrrr...", 2.0)
	await _wacht(1.4)
	_tween().tween_property(kat, "position", boven + Vector3(0.42, 1.35, 0.1), 0.6)
	await _wacht(0.8)
	await _klim(boven, onder, kat)
	meneer.position.y = 0.0
	meneer.gebaar = ""
	var grond := kind.position + Vector3(0.75, 0, 0.2)
	_tween().tween_property(kat, "position", grond, 0.7).set_trans(Tween.TRANS_SINE)
	await _wacht(0.9)
	kat.rotation.y = -PI / 2
	kind.gebaar = "juich"
	vriend.gebaar = "juich"
	_zeg(kind, "kat", "dank", 3.0)
	await _wacht(3.0)
	ladder.queue_free()
	meneer.laat_los()
	vriend.laat_los()
	# samen naar huis, de kat achter het kind aan
	var huizen: Array = kind.deuren.filter(kind._in_gebied)
	if not huizen.is_empty():
		huizen.sort_custom(func(a: Vector3, c: Vector3) -> bool: return a.distance_to(kind.position) < c.distance_to(kind.position))
		kind.stuur(huizen[0], Vector3.INF, 1.3)
		var over := 25.0
		while over > 0.0 and not kind.aangekomen():
			await get_tree().process_frame
			over -= minf(get_process_delta_time(), 0.1) * float(Engine.get_meta("tempo", 1.0))
			dorp._volg(kat, kind, 0.9, 0.0)
	kat.queue_free()
	kind.laat_los()


# --- in de rij voor oliebollen -----------------------------------------------------------------

func _rijplek(i: int) -> Vector3:
	return kraam.to_global(Vector3(0.1 - i * 0.85, 0, 2.25))


func _scene_oliebollen() -> void:
	var voor := kraam.global_position
	var rij := wandelaars.duplicate()
	rij.sort_custom(func(a, c) -> bool: return a.position.distance_to(voor) < c.position.distance_to(voor))
	rij = rij.slice(0, 5)
	_zeg(koopman, "oliebollen", "roep", 3.2)
	for i in rij.size():
		rij[i].stuur(_rijplek(i), _rijplek(i - 1) if i > 0 else voor, 1.5)
		await _wacht(0.8)
	await _allemaal_er(rij, 25.0)
	var klaar: Array = []
	while not rij.is_empty():
		var p: Node3D = rij.pop_front()
		if rij.is_empty():
			_zeg(koopman, "oliebollen", "laatste", 2.6)
			await _wacht(2.8)
			_zeg(p, "oliebollen", "net", 2.4)
		else:
			_zeg(p, "oliebollen", "bestel%d" % (klaar.size() % 4 + 1), 2.6)
		await _wacht(2.4)
		var bol: Node3D = p.in_hand()
		_spullen.append(bol)
		var b := Bouwer.new()
		b.bol(0.1, Vector3(0, -0.08, 0.05), [Color(0.58, 0.35, 0.15), 0, false])
		b.bol(0.075, Vector3(0, -0.03, 0.08), [Color(0.93, 0.92, 0.90), 0, false])
		b.klaar(bol)
		# opzij om te eten, en de rij schuift op
		p.stuur(kraam.to_global(Vector3(1.3 + klaar.size() * 0.75, 0, 2.6 + 0.35 * (klaar.size() % 2))), _rijplek(1), 1.0)
		klaar.append(p)
		for i in rij.size():
			rij[i].stuur(_rijplek(i), _rijplek(i - 1) if i > 0 else voor, 1.0)
		await _wacht(1.8)
		p.gebaar = "eet"
	_zeg(klaar[0], "oliebollen", "lekker", 2.2)
	await _wacht(3.5)
	for p: Node3D in klaar:
		p.laat_los()
	for n in _spullen:
		if is_instance_valid(n):
			n.queue_free()


# --- praatje: het gesprek komt van de regisseur --------------------------------------------------

func _scene_praatje() -> void:
	var rollen := _rollen()
	var kan_mee := func(r: Dictionary) -> bool: return rollen.has(r["wie"])
	var gesprek: Array = (_boek.get("gesprek", []) as Array).filter(kan_mee)
	if gesprek.size() < 2:
		var eigen: Array = PRAATJES.map(func(g: Array) -> Array:
			return g.map(func(r: Array) -> Dictionary: return {"wie": r[0], "tekst": r[1], "gebaar": r[2]}))
		eigen = eigen.filter(func(g: Array) -> bool: return g.all(kan_mee))
		if eigen.is_empty():
			return
		gesprek = eigen.pick_random()
	var groep: Array = []
	for r: Dictionary in gesprek:
		if rollen[r["wie"]] not in groep:
			groep.append(rollen[r["wie"]])
	var bij_kraam := koopman in groep           # die blijft achter de kraam staan
	var lopers := groep.filter(func(p: Node3D) -> bool: return p != koopman)
	for i in lopers.size():                      # in een boog, open naar de kijker
		var x := (i - (lopers.size() - 1) / 2.0) * 1.35
		var plek := kraam.to_global(Vector3(x, 0, 2.2)) if bij_kraam else praatplek + Vector3(x, 0, absf(x) * 0.35)
		lopers[i].stuur(plek, kraam.global_position if bij_kraam else praatplek + Vector3(0, 0, 2.2), 1.3)
	await _allemaal_er(lopers)
	var vorige: Node3D = null
	for r: Dictionary in gesprek:
		var p: Node3D = rollen[r["wie"]]
		for q: Node3D in lopers:                    # iedereen kijkt naar wie er praat
			if q != p:
				q.gebaar = ""
				q.kijk(p.global_position + Vector3(0, 0, 0.7))
		if p != koopman:
			if vorige and vorige != p:
				p.kijk(vorige.global_position + Vector3(0, 0, 0.7))
			p.gebaar = r["gebaar"] if r["gebaar"] in GEBAREN else ""
		var tekst: String = r["tekst"]
		var duur := 2.2 + tekst.length() * 0.055
		await _wacht(0.4)
		zegt.emit(p, tekst, duur)
		await _wacht(duur + 0.2)
		if vorige != p:
			vorige = p
	await _wacht(0.8)
	for p: Node3D in lopers:
		p.laat_los()
