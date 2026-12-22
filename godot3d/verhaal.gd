extends Node
## Kleine verhaaltjes in het 3D-dorp. Er speelt er altijd maar een tegelijk; daartussen is het rustig.
## Kiezen: --scene sneeuwpop, sneeuwballen, slee, koor, valpartij (anders wisselen ze af).

const Bouwer := preload("res://bouwer.gd")
const Poppetje := preload("res://poppetje.gd")

signal zegt(wie: Node3D, tekst: String, seconden: float)

var dorp: Node3D
var kinderen: Array = []
var meneer: Node3D
var schaatsers: Array = []
var koor: Array = []
var poppenplek := Vector3.INF
var gevecht := Vector3.INF                 # midden van het sneeuwballengevecht
var eerst := ""
var _rng := RandomNumberGenerator.new()
var _pop: Node3D                           # de sneeuwpop die er nu staat
var _laatste := ""


func begin() -> void:
	_rng.randomize()
	if gevecht != Vector3.INF:
		_maak_walletjes()
	_draai()


func _draai() -> void:
	await _wacht(2.0 if eerst != "" else 6.0)
	while true:
		var keus: Array = []
		if poppenplek != Vector3.INF:
			keus.append("sneeuwpop")
		if gevecht != Vector3.INF:
			keus.append("sneeuwballen")
		if dorp.heeft_slee():
			keus.append("slee")
		if not koor.is_empty():
			keus.append("koor")
		if not schaatsers.is_empty():
			keus.append("valpartij")
		if keus.is_empty():
			return
		var wat: String = eerst if eerst in keus else ""
		eerst = ""
		if wat == "":
			keus.erase(_laatste)
			wat = keus.pick_random() if not keus.is_empty() else _laatste
		_laatste = wat
		print("scene: ", wat)
		match wat:
			"sneeuwpop":
				await _scene_sneeuwpop()
			"sneeuwballen":
				await _scene_sneeuwballen()
			"slee":
				await _scene_slee()
			"koor":
				await _scene_koor()
			"valpartij":
				await _scene_valpartij()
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
		zegt.emit(k[0], "Deze smelt, we maken een nieuwe!", 3.0)
		k[0].gebaar = "duw"
		var oud := _pop
		_pop = null
		var t := _tween()
		t.tween_property(oud, "scale", Vector3(1.35, 0.12, 1.35), 2.4).set_ease(Tween.EASE_IN)
		await _wacht(2.6)
		oud.queue_free()
	var pop := Node3D.new()
	pop.position = poppenplek
	dorp.add_child(pop)
	_pop = pop
	zegt.emit(k[0], "Kom, we maken een sneeuwpop!", 3.0)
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
		var bal := Node3D.new()
		dorp.add_child(bal)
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
	zegt.emit(k[1], ["Hij heet Sjaak!", "Wat een mooie neus!", "Hij lijkt op opa!", "Klaar! Mooi hè?"].pick_random(), 3.5)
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
	zegt.emit(k[1], "Sneeuwballengevecht!", 3.0)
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
				zegt.emit(doelwit, "Raak!", 2.0)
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
	var gewoon := hoed.transform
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
	zegt.emit(meneer, "Hé! Mijn hoed!", 3.0)
	await _wacht(3.2)
	meneer.stuur(landing + Vector3(0.55, 0, 0), landing, 1.0)
	await _allemaal_er([meneer], 6.0)
	meneer.gebaar = "buk"
	await _wacht(1.2)
	hoed.reparent(thuis)
	hoed.transform = gewoon
	meneer.gebaar = ""
	meneer.kijk(raak.position)
	await _wacht(1.0)
	zegt.emit(meneer, "Nou, dan doe ik mee!", 3.0)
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
	var bal := Node3D.new()
	dorp.add_child(bal)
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
	zegt.emit(dorp.voerman, "Hop, Bles! Een rondje om de boom!", 3.5)
	await _wacht(38.0)
	dorp.slee_rijdt(false)
	await _wacht(4.0)


func _scene_koor() -> void:
	var dirigent: Node3D = koor[0]
	zegt.emit(dirigent, "En... een, twee, drie!", 3.0)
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
	zegt.emit(p, ["Oei, glad hier!", "Au, mijn achterste!", "Niemand heeft het gezien..."].pick_random(), 3.2)
	await _wacht(4.5)
	t = _tween()
	t.tween_property(p, "gevallen", 0.0, 1.4)
	await _wacht(1.6)
