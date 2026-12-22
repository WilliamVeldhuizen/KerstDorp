extends RefCounted
## Utrecht: het Domplein (Domtoren, Domkerk, Academiegebouw, Jan van Nassau) en de Neude (cafés, postkantoor, de haas).
## Naar foto's; hoogtes en afstanden zijn ingekort zodat alles in het beeld past.

const Bouwer := preload("res://bouwer.gd")
const Huis := preload("res://huis.gd")
const Gebouwen := preload("res://gebouwen.gd")
const Streken := preload("res://streken.gd")
const LEI := [Color(0.22, 0.24, 0.28), Bouwer.PANNEN, false]
const STEEN := [Color(0.62, 0.53, 0.41), Bouwer.EFFEN, false]
const LICHTSTEEN := [Color(0.72, 0.65, 0.53), Bouwer.EFFEN, true]
const DOMBAKSTEEN := [Color(0.50, 0.34, 0.25), Bouwer.BAKSTEEN, false]
const NIS := [Color(0.33, 0.22, 0.17), Bouwer.BAKSTEEN, false]
const BRONS := [Color(0.22, 0.38, 0.33), Bouwer.METAAL, false]
const WARM := Color(1.0, 0.76, 0.40)


## Schijnwerper op een gevel; watt is de sterkte bij het vooraf rekenen (render/scene.py slaat gewone gevellampen over).
static func _schijnwerper(n: Node3D, plek: Vector3, energie: float, bereik: float, watt: float) -> void:
	Huis.lamp(n, plek, Color(1.0, 0.72, 0.38), energie, bereik).set_meta("watt", watt)


static func _pinakel(b: Bouwer, voet: Vector3, h: float, r := 0.24) -> void:
	b.blok(Vector3(r * 1.5, h * 0.45, r * 1.5), voet + Vector3(0, h * 0.225, 0), STEEN)
	b.cil(r * 1.35, 0.0, h * 0.6, voet + Vector3(0, h * 0.43, 0), LICHTSTEEN, 4, Vector3(0, PI / 4, 0))
	b.bol(r * 0.55, voet + Vector3(0, h * 0.5, r * 0.8), Bouwer.VERS, Vector3(1.4, 0.6, 0.8))


static func _omloop(b: Bouwer, y: float, half: float) -> void:
	b.blok(Vector3(half * 2 + 0.3, 0.22, 0.3), Vector3(0, y, half), LICHTSTEEN)
	for i in 11:
		b.blok(Vector3(0.09, 0.5, 0.1), Vector3((i - 5) * half * 0.19, y + 0.34, half + 0.04), LICHTSTEEN)
	b.blok(Vector3(half * 2 + 0.2, 0.1, 0.2), Vector3(0, y + 0.62, half + 0.02), LICHTSTEEN)
	b.kussen(Vector3(half * 2 + 0.2, 0.13, 0.26), Vector3(0, y + 0.72, half + 0.02), Bouwer.VERS, Vector3.ZERO, 0.06)


## De Domtoren: twee vierkante geledingen van baksteen, daarop de open achtkant van lichte steen. Midden op x 0, voorkant op z 0.
static func domtoren(n: Node3D, uit: Dictionary) -> Dictionary:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1321
	var m := Vector3(0, 0, -2.6)
	b.blok(Vector3(5.0, 7.0, 5.0), m + Vector3(0, 3.5, 0), DOMBAKSTEEN)
	b.blok(Vector3(4.0, 5.2, 4.0), m + Vector3(0, 9.6, 0), DOMBAKSTEEN)
	for kant in 4:
		b.basis_xf = Transform3D(Basis(Vector3.UP, kant * PI / 2), m)
		for s: float in [-1.0, 1.0]:                           # zware hoeken, met lichte blokken om en om
			b.blok(Vector3(0.8, 7.0, 0.45), Vector3(s * 2.2, 3.5, 2.55), DOMBAKSTEEN)
			b.blok(Vector3(0.6, 5.2, 0.3), Vector3(s * 1.75, 9.6, 2.05), DOMBAKSTEEN)
			for i in 11:
				b.blok(Vector3(0.36 if i % 2 else 0.24, 0.2, 0.05), Vector3(s * 2.42, 0.5 + i * 0.6, 2.78), STEEN)
			for i in 8:
				b.blok(Vector3(0.3 if i % 2 else 0.2, 0.18, 0.05), Vector3(s * 1.92, 7.6 + i * 0.6, 2.21), STEEN)
			_pinakel(b, Vector3(s * 2.35, 7.2, 2.35), 1.5)
			_pinakel(b, Vector3(s * 1.85, 12.3, 1.85), 1.7)
		b.blok(Vector3(4.9, 0.18, 0.5), Vector3(0, 3.75, 2.5), LICHTSTEEN)
		for x: float in [-1.2, 0.0, 1.2]:                      # hoge nissen met een lichte rand
			b.plaat(Huis.boog(0.98, 2.75), 0.06, Vector3(x - 0.49, 4.0, 2.56), STEEN)
			b.plaat(Huis.boog(0.76, 2.58), 0.06, Vector3(x - 0.38, 4.0, 2.59), NIS)
			b.blok(Vector3(0.07, 2.2, 0.06), Vector3(x, 5.1, 2.61), STEEN)
			b.plaat(Huis.boog(0.92, 4.2), 0.06, Vector3(x * 0.86 - 0.46, 7.7, 2.06), STEEN)
			b.plaat(Huis.boog(0.72, 4.0), 0.06, Vector3(x * 0.86 - 0.36, 7.75, 2.09), NIS)
			b.blok(Vector3(0.07, 3.5, 0.06), Vector3(x * 0.86, 9.5, 2.11), STEEN)
			for y: float in [8.3, 8.8, 9.3]:                    # galmborden
				b.blok(Vector3(0.62, 0.07, 0.1), Vector3(x * 0.86, y, 2.12), STEEN, Vector3(0.5, 0, 0))
		_omloop(b, 7.05, 2.5)
		_omloop(b, 12.2, 2.0)
	b.basis_xf = Transform3D.IDENTITY
	# de achtkant: open, zodat je er dwars doorheen kijkt
	b.cil(1.75, 1.7, 0.5, m + Vector3(0, 12.2, 0), STEEN, 8, Vector3(0, PI / 8, 0))
	for i in 8:
		var a := i * PI / 4 + PI / 8
		var p := m + Vector3(cos(a) * 1.5, 0, sin(a) * 1.5)
		var q := m + Vector3(cos(a + PI / 4) * 1.5, 0, sin(a + PI / 4) * 1.5)
		var draai := Vector3(0, PI / 2 - a - PI / 8, 0)
		b.cil(0.22, 0.17, 3.9, p + Vector3(0, 12.6, 0), STEEN, 6)
		b.balk(p + Vector3(cos(a) * 0.12, 12.6, sin(a) * 0.12), p + Vector3(cos(a) * 0.12, 16.3, sin(a) * 0.12), 0.09, LICHTSTEEN)
		b.balk((p + q) / 2 + Vector3(0, 12.6, 0), (p + q) / 2 + Vector3(0, 15.6, 0), 0.05, LICHTSTEEN)
		b.blok(Vector3(1.0, 0.1, 0.16), (p + q) / 2 + Vector3(0, 14.2, 0), STEEN, draai)
		for t: float in [0.0, 1.0]:                            # spitsboogjes
			b.balk(p.lerp(q, t) + Vector3(0, 15.3, 0), (p + q) / 2 + Vector3(0, 16.1, 0), 0.09, LICHTSTEEN)
		b.blok(Vector3(1.25, 0.45, 0.3), (p + q) / 2 + Vector3(0, 16.35, 0), STEEN, draai)
		b.plaat(PackedVector2Array([Vector2(-0.45, 0), Vector2(0.45, 0), Vector2(0, 0.8)]), 0.1, (p + q) / 2 * 1.0 + Vector3(0, 16.55, 0), LICHTSTEEN, draai)
		_pinakel(b, p + Vector3(0, 16.4, 0), 0.95, 0.13)
	b.draai(PackedVector2Array([Vector2(1.35, 0), Vector2(0.75, 0.75), Vector2(0.34, 1.2), Vector2(0.05, 1.95), Vector2(0, 2.0)]), m + Vector3(0, 16.5, 0), LEI, 8, true, Vector3(0, PI / 8, 0))
	b.draai(PackedVector2Array([Vector2(1.05, 0.52), Vector2(0.72, 0.86), Vector2(0.32, 1.28), Vector2(0, 1.7)]), m + Vector3(0, 16.5, 0), Bouwer.VERS, 8, true, Vector3(0, PI / 8, 0))
	b.balk(m + Vector3(0, 18.3, 0), m + Vector3(0, 19.0, 0), 0.035, Bouwer.GOUD)
	b.blok(Vector3(0.34, 0.06, 0.05), m + Vector3(0, 18.8, 0), Bouwer.GOUD)
	# de poort onder de toren door
	b.plaat(Huis.boog(2.7, 3.45), 0.1, Vector3(-1.35, 0, 0.0), LICHTSTEEN)
	b.plaat(Huis.boog(2.2, 3.15), 0.1, Vector3(-1.1, 0, 0.05), NIS)
	b.plaat(Huis.boog(1.7, 2.8), 0.1, Vector3(-0.85, 0, 0.1), [Color(0.10, 0.07, 0.06), Bouwer.EFFEN, false])
	b.cil(0.09, 0.14, 0.3, Vector3(0, 2.0, 0.24), [Color(1.0, 0.72, 0.34), Bouwer.LICHT, false], 6)
	uit["deuren"].append(n.to_global(Vector3(0, 0, 0.7)))
	Huis.boograam(n, b, Vector3(0, 5.0, 0.04), 0.5, 1.3, uit, rng)
	var wijzers := Gebouwen._wijzerplaat(n, b, m + Vector3(0, 10.5, 2.2), 0.58)
	Huis.sneeuwwal(b, -2.6, 2.6, 0.0, rng)
	b.klaar(n)
	# schijnwerpers langs de toren omhoog en licht in de achtkant
	for l: Array in [[Vector3(-2.4, 5.6, 3.6), 6.0, 8.0], [Vector3(2.6, 9.6, 3.6), 9.0, 9.0], [Vector3(-2.2, 14.0, 2.4), 9.0, 9.0], [Vector3(2.4, 15.0, 1.8), 6.0, 7.0], [m + Vector3(0, 14.0, 0), 7.0, 6.0]]:
		_schijnwerper(n, l[0], l[1], l[2], 85.0 * float(l[1]))
	return wijzers


## De Domkerk vanaf het plein: het transept met zijn blinde bakstenen westmuur (waar het schip aan vastzat) en rechts het koor.
static func domkerk(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1254
	var w := 5.2
	b.blok(Vector3(w, 9.0, 10.0), Vector3(w / 2, 4.5, -5.0), DOMBAKSTEEN)
	b.plaat(PackedVector2Array([Vector2(0.2, 9.0), Vector2(w - 0.2, 9.0), Vector2(w / 2, 12.6)]), 0.5, Vector3(0, 0, 0.02), STEEN)
	b.plaat(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, 9.0), Vector2(0, 9.0)]), 0.2, Vector3(0, 0, 0.12), STEEN)
	Gebouwen._dak(b, w, 9.0, 12.4, -0.4, 9.6, 0.25, 0.18, LEI, rng, 0.95)
	for s: float in [-1.0, 1.0]:
		var x := w / 2 + s * (w / 2 - 0.1)
		b.blok(Vector3(0.9, 9.4, 0.8), Vector3(x, 4.7, 0.3), STEEN)
		for y: float in [3.2, 6.4, 9.4]:
			b.blok(Vector3(1.05, 0.16, 0.95), Vector3(x, y, 0.3), LICHTSTEEN)
			b.kussen(Vector3(1.0, 0.13, 0.3), Vector3(x, y + 0.12, 0.7), Bouwer.VERS, Vector3.ZERO, 0.06)
		_pinakel(b, Vector3(x, 9.5, 0.3), 3.0, 0.34)
		b.balk(Vector3(w / 2 + s * w * 0.46, 9.05, 0.1), Vector3(w / 2, 12.7, 0.1), 0.15, LICHTSTEEN)
		b.balk(Vector3(w / 2 + s * w * 0.46, 9.18, 0.12), Vector3(w / 2, 12.85, 0.12), 0.1, Bouwer.VERS)
		for i in 4:                                            # hogels op de geveltop
			b.bol(0.13, Vector3(w / 2 + s * w * 0.46, 9.1, 0.15).lerp(Vector3(w / 2, 12.8, 0.15), 0.2 + i * 0.2), LICHTSTEEN)
	b.cil(0.12, 0.02, 1.0, Vector3(w / 2, 12.6, 0.05), LICHTSTEEN, 6)
	b.plaat(Huis.boog(3.5, 5.9), 0.1, Vector3(w / 2 - 1.75, 3.2, 0.2), LICHTSTEEN)
	Huis.boograam(n, b, Vector3(w / 2, 3.5, 0.22), 2.9, 5.2, uit, rng)
	for x: float in [-0.95, -0.48, 0.0, 0.48, 0.95]:           # maaswerk
		b.balk(Vector3(w / 2 + x, 3.5, 0.36), Vector3(w / 2 + x, 7.0 - absf(x) * 0.5, 0.36), 0.045, LICHTSTEEN)
	for q: Array in [[-0.62, 6.75, 0.42], [0.62, 6.75, 0.42], [0.0, 7.6, 0.46]]:
		for i in 12:
			var a := i * TAU / 12
			b.balk(Vector3(w / 2 + q[0] + cos(a) * q[2], q[1] + sin(a) * q[2], 0.36), Vector3(w / 2 + q[0] + cos(a + TAU / 12) * q[2], q[1] + sin(a + TAU / 12) * q[2], 0.36), 0.04, LICHTSTEEN)
	for i in 3:
		var br := 2.3 - i * 0.3
		b.plaat(Huis.boog(br, 2.9 - i * 0.2), 0.16, Vector3(w / 2 - br / 2, 0, 0.3 + i * 0.06), LICHTSTEEN if i % 2 == 0 else STEEN)
	b.plaat(Huis.boog(1.35, 2.25), 0.08, Vector3(w / 2 - 0.675, 0, 0.5), [Color(0.24, 0.13, 0.07), Bouwer.PLANKEN, false])
	uit["deuren"].append(n.to_global(Vector3(w / 2, 0, 1.0)))
	for i in 2:                                                # dichtgemetselde bogen van het verdwenen schip
		b.plaat(Huis.boog(2.6, 6.2), 0.05, Vector3(-0.04, 0.3, -5.4 + i * 3.6), NIS, Vector3(0, -PI / 2, 0))
	# het koor met kapellen, luchtbogen en pinakels
	var x0 := w
	var kw := 8.4
	b.blok(Vector3(kw, 8.6, 5.0), Vector3(x0 + kw / 2, 4.3, -5.6), STEEN)
	Streken.langdak(b, kw - 0.4, 8.6, 11.9, 5.0, LEI, 0.3, 0.92, x0, -3.1)
	b.blok(Vector3(kw, 3.8, 2.4), Vector3(x0 + kw / 2, 1.9, -2.2), DOMBAKSTEEN)
	b.blok(Vector3(kw + 0.1, 0.2, 2.7), Vector3(x0 + kw / 2, 3.9, -2.2), LICHTSTEEN)
	b.kussen(Vector3(kw, 0.34, 2.5), Vector3(x0 + kw / 2, 4.1, -2.2), Bouwer.VERS, Vector3.ZERO, 0.14)
	for i in 4:
		var x := x0 + 1.05 + i * 2.1
		Huis.boograam(n, b, Vector3(x, 4.9, -3.08), 1.15, 3.2, uit, rng)
		Huis.boograam(n, b, Vector3(x, 1.0, -0.98), 1.1, 2.3, uit, rng)
		b.blok(Vector3(0.42, 6.6, 0.7), Vector3(x + 1.05, 3.3, -0.9), STEEN)
		_pinakel(b, Vector3(x + 1.05, 6.6, -0.9), 2.2, 0.24)
		_pinakel(b, Vector3(x + 1.05, 8.6, -3.0), 1.6, 0.18)
		b.balk(Vector3(x + 1.05, 6.4, -1.0), Vector3(x + 1.05, 8.2, -3.1), 0.16, STEEN)
		b.balk(Vector3(x + 1.05, 6.58, -1.0), Vector3(x + 1.05, 8.38, -3.1), 0.1, Bouwer.VERS)
	Huis.sneeuwwal(b, 0.0, w, w / 2, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w / 2, 1.8, 2.2), 5.0])
	_schijnwerper(n, Vector3(w / 2, 5.6, 3.2), 5.0, 8.0, 420.0)
	_schijnwerper(n, Vector3(x0 + 3.0, 5.4, 0.6), 5.0, 7.0, 320.0)


## Vleugel van het Academiegebouw: rode baksteen met witte banden, kruisramen en dakkapellen.
static func _vleugel(n: Node3D, w: float, kop: float, uit: Dictionary, rng: RandomNumberGenerator) -> void:
	var b := Bouwer.new()
	var rood := [Color(0.45, 0.17, 0.12), Bouwer.BAKSTEEN, false]
	var h := 5.7
	var diep := 5.4
	b.blok(Vector3(w, h, diep), Vector3(w / 2, h / 2, -diep / 2), rood)
	b.blok(Vector3(w + 0.12, 0.6, diep + 0.12), Vector3(w / 2, 0.3, -diep / 2), STEEN)
	for i in 8:
		b.blok(Vector3(w + 0.05, 0.13, diep + 0.05), Vector3(w / 2, 1.0 + i * 0.56, -diep / 2), LICHTSTEEN)
	for q: Array in [[3.0, 0.22, 0.24], [h, 0.34, 0.44]]:
		b.blok(Vector3(w + q[2], q[1], diep + q[2]), Vector3(w / 2, q[0], -diep / 2), LICHTSTEEN)
	for i in int(w / 0.4):
		b.blok(Vector3(0.14, 0.22, 0.14), Vector3(0.2 + i * 0.4, h - 0.26, 0.14), LICHTSTEEN)
	b.kussen(Vector3(w + 0.2, 0.14, 0.3), Vector3(w / 2, h + 0.23, 0.12), Bouwer.VERS, Vector3.ZERO, 0.06)
	Streken._zijgevels(b, w, h, 8.7, diep, rood)
	Streken.langdak(b, w - 0.5, h + 0.15, 8.6, diep, LEI, 0.15, 0.9)
	for i in 3:
		var x := w * (i + 0.5) / 3
		Huis.raam(n, b, Vector3(x, 1.85, 0.03), Vector2(1.15, 1.75), Vector2(2, 3), uit, rng, true, 1 + i % 3)
		Huis.raam(n, b, Vector3(x, 4.3, 0.03), Vector2(1.15, 1.8), Vector2(2, 3), uit, rng, i == 1)
		if i < 2:
			Streken._kapel(n, b, Vector3(w * (i + 1) / 3, h + 1.0, -0.75), LICHTSTEEN, LEI, uit, rng)
	var kx := 0.35 if kop < 0 else w - 0.35                    # schoorsteen met een kroontje op de kopgevel
	b.blok(Vector3(0.7, 1.6, 1.0), Vector3(kx, 9.0, -diep / 2), rood)
	b.blok(Vector3(0.9, 0.2, 1.2), Vector3(kx, 9.8, -diep / 2), LICHTSTEEN)
	b.kussen(Vector3(0.86, 0.24, 1.15), Vector3(kx, 9.98, -diep / 2), Bouwer.VERS, Vector3.ZERO, 0.1)
	uit["schoorstenen"].append(n.to_global(Vector3(kx, 10.1, -diep / 2)))
	Streken._guirlande(n, b, Vector3(0.1, 3.0, 0.2), Vector3(w - 0.1, 3.0, 0.2), 0.0, uit)
	Huis.sneeuwwal(b, 0.0, w, -9.0, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w / 2, 1.8, 1.3), w])
	if kop < 0:
		var k := Node3D.new()                                  # ramen in de kopgevel aan de kant van de kerk
		k.rotation.y = -PI / 2
		n.add_child(k)
		var kb := Bouwer.new()
		for z: float in [-diep * 0.72, -diep * 0.28]:
			Huis.raam(k, kb, Vector3(z, 1.85, 0.03), Vector2(1.1, 1.75), Vector2(2, 3), uit, rng, true, 1)
			Huis.raam(k, kb, Vector3(z, 4.3, 0.03), Vector2(1.1, 1.8), Vector2(2, 3), uit, rng)
		kb.klaar(k)


## Het Academiegebouw (1892): twee vleugels in een open hoek, met in de knik de ingang, een topgevel en een klokkentorentje.
static func academiegebouw(n: Node3D, uit: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1892
	var hoek := deg_to_rad(33)
	var l := 5.8
	var links := Node3D.new()
	links.position = Vector3(-1.2 - cos(hoek) * l, 0, sin(hoek) * l)
	links.rotation.y = hoek
	n.add_child(links)
	_vleugel(links, l, -1.0, uit, rng)
	var rechts := Node3D.new()
	rechts.position = Vector3(1.2, 0, 0)
	rechts.rotation.y = -hoek
	n.add_child(rechts)
	_vleugel(rechts, l, 1.0, uit, rng)
	var b := Bouwer.new()
	b.blok(Vector3(3.0, 6.7, 3.4), Vector3(0, 3.35, -1.1), LICHTSTEEN)
	b.blok(Vector3(5.4, 6.4, 4.0), Vector3(0, 3.2, -3.6), [Color(0.45, 0.17, 0.12), Bouwer.BAKSTEEN, false])
	for y: float in [3.05, 6.7]:
		b.blok(Vector3(3.3, 0.24, 3.8), Vector3(0, y, -1.1), STEEN)
		b.kussen(Vector3(3.2, 0.14, 0.34), Vector3(0, y + 0.18, 0.72), Bouwer.VERS, Vector3.ZERO, 0.06)
	for x: float in [-1.25, 1.25]:
		for y: float in [0.3, 3.4]:
			b.cil(0.17, 0.14, 2.5, Vector3(x, y, 0.72), STEEN, 10)
	Huis.raam(n, b, Vector3(0, 4.75, 0.62), Vector2(1.5, 2.1), Vector2(3, 4), uit, rng, true, 3)
	Huis.boograam(n, b, Vector3(0, 0.3, 0.6), 1.5, 2.4, uit, rng)
	b.plaat(Huis.boog(1.1, 2.0), 0.08, Vector3(-0.55, 0.2, 0.78), [Color(0.26, 0.13, 0.07), Bouwer.PLANKEN, false])
	for i in 3:
		b.blok(Vector3(2.6 - i * 0.35, 0.12, 1.3 - i * 0.3), Vector3(0, 0.06 + i * 0.12, 1.1), [Color(0.6, 0.6, 0.62), 0, true])
	uit["deuren"].append(n.to_global(Vector3(0, 0, 1.9)))
	# topgevel met krullen en een ronde medaillon
	b.plaat(PackedVector2Array([Vector2(-1.45, 6.8), Vector2(1.45, 6.8), Vector2(1.3, 7.2), Vector2(0.95, 7.5), Vector2(0.9, 8.4), Vector2(1.05, 8.5), Vector2(0, 9.4), Vector2(-1.05, 8.5), Vector2(-0.9, 8.4), Vector2(-0.95, 7.5), Vector2(-1.3, 7.2)]), 0.4, Vector3(0, 0, 0.55), LICHTSTEEN)
	b.cil(0.5, 0.5, 0.1, Vector3(0, 7.75, 0.56), STEEN, 20, Vector3(PI / 2, 0, 0))
	b.cil(0.38, 0.38, 0.12, Vector3(0, 7.75, 0.6), [Color(0.45, 0.17, 0.12), 0, false], 20, Vector3(PI / 2, 0, 0))
	for s: float in [-1.0, 1.0]:
		b.balk(Vector3(s * 1.08, 8.6, 0.35), Vector3(0, 9.52, 0.35), 0.13, Bouwer.VERS)
		_pinakel(b, Vector3(s * 1.4, 6.8, 0.4), 1.3, 0.16)
	# klokkentorentje
	var t := Vector3(0, 0, -2.6)
	b.cil(1.0, 0.75, 2.4, t + Vector3(0, 7.2, 0), LEI, 8)
	b.cil(0.95, 0.95, 0.18, t + Vector3(0, 9.55, 0), LICHTSTEEN, 8)
	for i in 8:
		var a := i * PI / 4
		b.balk(t + Vector3(cos(a) * 0.68, 9.7, sin(a) * 0.68), t + Vector3(cos(a) * 0.62, 11.1, sin(a) * 0.62), 0.08, LICHTSTEEN)
	b.cil(0.12, 0.3, 0.45, t + Vector3(0, 10.1, 0), Bouwer.GOUD, 10, Vector3(PI, 0, 0))
	b.draai(PackedVector2Array([Vector2(0.95, 0), Vector2(0.72, 0.3), Vector2(0.4, 0.6), Vector2(0.46, 0.95), Vector2(0.3, 1.3), Vector2(0.06, 1.7), Vector2(0.03, 2.6), Vector2(0, 2.62)]), t + Vector3(0, 11.05, 0), LEI, 10)
	b.draai(PackedVector2Array([Vector2(0.88, 0.12), Vector2(0.68, 0.38), Vector2(0.36, 0.68), Vector2(0, 0.8)]), t + Vector3(0, 11.05, 0), Bouwer.VERS, 10)
	b.bol(0.12, t + Vector3(0, 13.6, 0), Bouwer.GOUD)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(0, 2.2, 2.4), 3.0])
	_schijnwerper(n, Vector3(0, 6.6, 2.6), 4.0, 6.0, 220.0)


## Jan van Nassau, oprichter van de Unie van Utrecht, in groen brons op een hoge sokkel.
static func jan_van_nassau(n: Node3D) -> void:
	var b := Bouwer.new()
	for q: Array in [[2.3, 0.3, 0.0], [1.8, 0.3, 0.3], [1.25, 1.7, 0.6], [1.5, 0.2, 2.3]]:
		b.blok(Vector3(q[0], q[1], q[0]), Vector3(0, float(q[2]) + float(q[1]) / 2, 0), LICHTSTEEN)
	for s: float in [-0.95, 0.95]:
		b.kussen(Vector3(2.2, 0.16, 0.3), Vector3(0, 0.36, s), Bouwer.VERS, Vector3.ZERO, 0.07)
	b.blok(Vector3(0.8, 0.5, 0.05), Vector3(0, 1.5, 0.64), [Color(0.30, 0.27, 0.22), 0, false])
	for s: float in [-0.14, 0.14]:
		b.balk(Vector3(s, 2.5, 0.05 * signf(s)), Vector3(s * 0.9, 3.35, 0), 0.1, BRONS, 0.13, 8)
		b.bol(0.13, Vector3(s, 2.54, 0.1), BRONS, Vector3(0.8, 0.6, 1.4))
	b.cil(0.33, 0.24, 0.35, Vector3(0, 3.15, 0), BRONS, 10)
	b.cil(0.23, 0.31, 0.75, Vector3(0, 3.45, 0), BRONS, 10)
	b.cil(0.44, 0.24, 1.35, Vector3(0, 2.85, -0.14), BRONS, 10)
	b.cil(0.22, 0.17, 0.08, Vector3(0, 4.2, 0), BRONS, 12)
	b.bol(0.18, Vector3(0, 4.42, 0.02), BRONS, Vector3(0.9, 1.15, 1.0))
	b.cil(0.21, 0.15, 0.18, Vector3(0, 4.54, -0.01), BRONS, 10)
	b.kussen(Vector3(0.36, 0.12, 0.36), Vector3(0, 4.76, -0.01), Bouwer.VERS, Vector3.ZERO, 0.05)
	b.kussen(Vector3(0.62, 0.12, 0.3), Vector3(0, 4.2, -0.12), Bouwer.VERS, Vector3.ZERO, 0.05)
	b.balk(Vector3(-0.32, 4.05, 0), Vector3(-0.46, 3.55, 0.12), 0.09, BRONS, 0.08, 8)
	b.balk(Vector3(-0.46, 3.55, 0.12), Vector3(-0.2, 3.4, 0.34), 0.08, BRONS, 0.06, 8)
	b.balk(Vector3(0.32, 4.05, 0), Vector3(0.5, 3.6, 0.1), 0.09, BRONS, 0.08, 8)
	b.balk(Vector3(0.5, 3.6, 0.1), Vector3(0.42, 3.3, 0.36), 0.08, BRONS, 0.06, 8)
	b.balk(Vector3(0.42, 3.4, 0.3), Vector3(0.62, 2.55, -0.3), 0.025, BRONS)
	b.klaar(n)


## De kopie van de runensteen uit Jelling, met zijn rood geschilderde slingers.
static func runensteen(n: Node3D) -> void:
	var b := Bouwer.new()
	b.bol(1.0, Vector3(0, 0.75, 0), [Color(0.44, 0.42, 0.40), Bouwer.ROTS, false], Vector3(1.0, 1.15, 0.62))
	b.kussen(Vector3(1.1, 0.28, 0.7), Vector3(0, 1.84, 0), Bouwer.VERS, Vector3.ZERO, 0.13)
	var rood := [Color(0.62, 0.12, 0.08), 0, false]
	for r: float in [0.36, 0.56]:
		for i in 14:
			var p: Array[Vector3] = []
			for a: float in [i * TAU / 14, (i + 1) * TAU / 14]:
				var x := cos(a) * r
				var y := sin(a) * r * 1.1
				p.append(Vector3(x, 0.8 + y, 0.64 * sqrt(maxf(0.0, 1.0 - x * x - y * y / 1.32))))
			b.balk(p[0], p[1], 0.035, rood)
	b.klaar(n)


# --- de Neude --------------------------------------------------------------------------------------------

## Cafégevel met lichtjes langs alle randen. plan: breedte, hoogte, soort ("lijst" of "punt"), muur, pui, zeil, deur, zaad
static func cafe(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.get("zaad", 1)
	var w: float = plan.get("breedte", 4.4)
	var h: float = plan.get("hoogte", 7.0)
	var punt: bool = plan.get("soort", "lijst") == "punt"
	var top := h + w * 0.82
	var muur := [plan.get("muur", Color(0.52, 0.10, 0.08)), Bouwer.BAKSTEEN, false]
	var pui := [plan.get("pui", Color(0.10, 0.18, 0.14)), Bouwer.PLANKEN, false]
	b.blok(Vector3(w, h, 6.5), Vector3(w / 2, h / 2, -3.25), muur)
	var rand := PackedVector2Array()
	if punt:
		b.plaat(PackedVector2Array([Vector2(0, h - 0.05), Vector2(w, h - 0.05), Vector2(w / 2 + 0.22, top), Vector2(w / 2 - 0.22, top)]), 0.4, Vector3.ZERO, muur)
		Huis.zadeldak(b, w, h, w * 0.74, -0.4, 6.0)
		for s: float in [-1.0, 1.0]:
			b.balk(Vector3(w / 2 + s * w / 2, h, 0.0), Vector3(w / 2 + s * 0.22, top, 0.0), 0.12, muur)
			b.balk(Vector3(w / 2 + s * w / 2, h + 0.14, -0.05), Vector3(w / 2 + s * 0.22, top + 0.14, -0.05), 0.12, Bouwer.VERS)
		b.cil(0.14, 0.1, 0.35, Vector3(w / 2, top, -0.1), Huis.LIJST, 8)
		b.bol(0.2, Vector3(w / 2, top + 0.5, -0.1), Huis.LIJST)
		b.cil(0.08, 0.0, 0.4, Vector3(w / 2, top + 0.62, -0.1), Huis.LIJST, 8)
		Huis.boograam(n, b, Vector3(w / 2, h - 1.7, 0), 0.95, 2.5, uit, rng)
		for x: float in [w * 0.2, w * 0.8]:
			Huis.boograam(n, b, Vector3(x, h - 1.7, 0), 0.6, 1.3, uit, rng)
		rand = PackedVector2Array([Vector2(0.08, 3.0), Vector2(0.08, h), Vector2(w / 2 - 0.2, top), Vector2(w / 2 + 0.2, top), Vector2(w - 0.08, h), Vector2(w - 0.08, 3.0)])
	else:
		b.blok(Vector3(w, 0.4, 0.36), Vector3(w / 2, h, 0.1), Huis.LIJST)
		b.blok(Vector3(w + 0.1, 0.12, 0.56), Vector3(w / 2, h + 0.24, 0.16), Bouwer.WIT)
		for i in int(w / 0.55):
			b.blok(Vector3(0.12, 0.26, 0.2), Vector3(0.3 + i * 0.55, h - 0.28, 0.2), Huis.LIJST)
		Streken.langdak(b, w - 0.6, h + 0.2, h + 2.5, 6.0, LEI, 0.1, 0.92)
		Streken._kapel(n, b, Vector3(w / 2, h + 1.0, -0.6), Huis.LIJST, LEI, uit, rng)
		rand = PackedVector2Array([Vector2(0.08, 3.0), Vector2(0.08, h + 0.1), Vector2(w - 0.08, h + 0.1), Vector2(w - 0.08, 3.0)])
	for i in rand.size() - 1:
		var lengte := rand[i].distance_to(rand[i + 1])
		var aantal := maxi(1, int(lengte / 0.3))
		for k in aantal:
			var p := rand[i].lerp(rand[i + 1], float(k) / aantal)
			uit["lampjes"].append([n.to_global(Vector3(p.x, p.y, 0.36 if not punt else 0.14)), WARM, null])
	Huis.strek = [(muur[0] as Color).lightened(0.12), 0, false]
	var hoogste := h - 1.9 if punt else h - 0.2
	var y := 4.25
	while y + 0.7 < hoogste:
		for i in 3:
			Huis.raam(n, b, Vector3(w * (i + 0.5) / 3, y, 0), Vector2(0.86, 1.4), Vector2(2, 3), uit, rng)
		y += 2.2
	Huis.strek = []
	Huis.schoorsteen(n, b, Vector3(w * 0.8, h + 1.0, -3.4), uit)
	# de pui: hoge ramen, een deur en een zonnescherm vol sneeuw
	b.blok(Vector3(w, 0.5, 0.2), Vector3(w / 2, 2.95, 0.06), pui)
	b.blok(Vector3(w, 0.1, 0.34), Vector3(w / 2, 3.24, 0.12), Huis.LIJST)
	b.blok(Vector3(w * 0.5, 0.2, 0.03), Vector3(w / 2, 2.96, 0.18), Bouwer.GOUD)
	b.blok(Vector3(w, 0.5, 0.16), Vector3(w / 2, 0.25, 0.04), pui)
	Huis.deur(n, b, w / 2, plan.get("deur", Color(0.10, 0.16, 0.13)), uit, rng)
	for s: float in [-1.0, 1.0]:
		var br := w / 2 - 1.0
		var x := w / 2 + s * (0.78 + br / 2)
		Huis.raam(n, b, Vector3(x, 1.5, 0.03), Vector2(br, 1.75), Vector2(2, 2), uit, rng, true, 1 + rng.randi() % 3)
		Huis.luifel(b, x, br + 0.2, 2.62, plan.get("zeil", Color(0.16, 0.24, 0.42)))
	Huis.deurlamp(n, b, w / 2 + 0.78, uit)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w / 2, 1.6, 1.4), w])


## Winters terras: tafeltjes met stoelen, een vuurkorf en dichtgevouwen parasols.
static func terras(n: Node3D, aantal: int, zeil: Color, uit: Dictionary, rng: RandomNumberGenerator) -> void:
	var b := Bouwer.new()
	var riet := [Color(0.50, 0.34, 0.18), Bouwer.RIET, false]
	for i in aantal:
		var m := Vector3(i * 2.3, 0, rng.randf_range(-0.15, 0.15))
		b.cil(0.05, 0.05, 0.72, m, Bouwer.ZWART, 8)
		b.cil(0.42, 0.42, 0.05, m + Vector3(0, 0.72, 0), Bouwer.HOUT, 16)
		b.cil(0.06, 0.05, 0.14, m + Vector3(0.08, 0.77, 0.05), [Color(1.0, 0.66, 0.28), Bouwer.LICHT, false], 8)
		for s: float in [-1.0, 1.0]:
			var p := m + Vector3(s * 0.72, 0, 0)
			b.blok(Vector3(0.42, 0.42, 0.44), p + Vector3(0, 0.22, 0), riet)
			b.blok(Vector3(0.08, 0.5, 0.46), p + Vector3(s * 0.2, 0.66, 0), riet, Vector3(0, 0, -s * 0.12))
			b.kussen(Vector3(0.36, 0.1, 0.4), p + Vector3(-s * 0.02, 0.47, 0), Bouwer.VERS if i % 2 else [Color(0.50, 0.12, 0.10), Bouwer.STOF, false], Vector3.ZERO, 0.045)
			b.kussen(Vector3(0.12, 0.08, 0.46), p + Vector3(s * 0.23, 0.93, 0), Bouwer.VERS, Vector3.ZERO, 0.035)
		if i % 2 == 1:
			var q := m + Vector3(1.15, 0, -0.1)
			b.cil(0.3, 0.3, 0.1, q, Bouwer.ZWART, 12)
			b.cil(0.035, 0.035, 2.7, q, Bouwer.HOUT, 8)
			b.cil(0.24, 0.05, 1.7, q + Vector3(0, 1.0, 0), [zeil, Bouwer.STOF, false], 9)
			b.bol(0.11, q + Vector3(0, 2.68, 0), Bouwer.VERS)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(aantal * 1.1, 1.4, 0.9), 2.0])


## Dik pak sneeuw op een trapeziumvormig dakvlak, als fijn rooster zodat het bij het rekenen zijn vorm houdt.
static func _sneeuwvlak(b: Bouwer, half: float, smal: float, l: float) -> void:
	var nx := maxi(6, int(half * 2 / 0.45))
	var ny := maxi(5, int(l / 0.45))
	var v := PackedVector3Array()
	var norm := PackedVector3Array()
	for j in ny + 1:
		for i in nx + 1:
			var ty := float(j) / ny
			var tx := float(i) / nx * 2.0 - 1.0
			var rand := i == 0 or i == nx or j == 0
			var rafel := 0.16 + 0.10 * sin(i * 1.7 + j * 0.9) + 0.06 * sin(i * 4.1)
			var y := l * ty + (rafel + 0.14 if j == 0 else 0.0)
			v.append(Vector3(tx * lerpf(half, smal, y / l), y, 0.01 if rand else 0.24 + 0.05 * sin(i * 0.9 + j * 1.3)))
			norm.append(Vector3.BACK)
	var idx := PackedInt32Array()
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			Bouwer._drie(v, idx, a, a + 1, a + nx + 2, Vector3.BACK)
			Bouwer._drie(v, idx, a, a + nx + 2, a + nx + 1, Vector3.BACK)
	b.voeg([v, norm, idx], Transform3D.IDENTITY, Bouwer.VERS)


## Schilddak: naar voren en opzij schuin, met een dik pak sneeuw. x0 en w langs de gevel, h is de goot.
static func _schilddak(b: Bouwer, x0: float, w: float, h: float, hoog: float, diep: float, z0 := 0.0) -> void:
	var oud := b.basis_xf
	var hoek := atan2(hoog, diep / 2)
	var l := Vector2(diep / 2, hoog).length()
	var pannen := [Color(0.26, 0.17, 0.15), Bouwer.PANNEN, false]
	for q: Array in [[0.0, w, Vector3(x0 + w / 2, h, z0)], [PI / 2, diep, Vector3(x0 + w, h, z0 - diep / 2)], [-PI / 2, diep, Vector3(x0, h, z0 - diep / 2)]]:
		var half := float(q[1]) / 2
		b.basis_xf = Transform3D(Basis(Vector3.UP, q[0]) * Basis(Vector3.RIGHT, -(PI / 2 - hoek)), q[2])
		var smal := maxf(0.02, half - l * cos(hoek))
		b.plaat(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(smal, l), Vector2(-smal, l)]), 0.16, Vector3.ZERO, pannen)
		_sneeuwvlak(b, half, smal, l)
	b.basis_xf = oud
	b.kussen(Vector3(w - diep + 0.7, 0.34, 0.7), Vector3(x0 + w / 2, h + hoog + 0.14, z0 - diep / 2), Bouwer.VERS, Vector3.ZERO, 0.16)
	for s: float in [-1.0, 1.0]:
		var p := Vector3(x0 + w / 2 + s * (w - diep) / 2, h + hoog + 0.2, z0 - diep / 2)
		b.balk(p, p + Vector3(0, 0.9, 0), 0.05, Bouwer.GOUD, 0.01)


## Het hoofdpostkantoor aan de Neude (1924, nu de bibliotheek): bruine baksteen, ronde torens met banden en een reusachtig dak.
static func postkantoor(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1924
	var w := 16.0
	var h := 7.6
	var muur := [Color(0.44, 0.27, 0.19), Bouwer.BAKSTEEN, false]
	b.blok(Vector3(w, h, 8.0), Vector3(w / 2, h / 2, -4.3), muur)
	b.blok(Vector3(7.2, h + 0.7, 8.0), Vector3(w / 2, (h + 0.7) / 2, -4.0), muur)
	b.blok(Vector3(w + 0.1, 0.5, 8.1), Vector3(w / 2, 0.25, -4.3), [Color(0.42, 0.40, 0.38), 0, true])
	_schilddak(b, -0.2, w + 0.4, h + 0.1, 3.4, 8.4, -0.1)
	_schilddak(b, w / 2 - 4.4, 8.8, h + 0.75, 4.1, 8.0, 0.15)
	b.blok(Vector3(7.4, 0.24, 0.4), Vector3(w / 2, h + 0.66, 0.05), LICHTSTEEN)
	for s: float in [-1.0, 1.0]:
		b.blok(Vector3(3.3, 0.22, 0.4), Vector3(w / 2 + s * 6.4, h, -0.25), LICHTSTEEN)
		var tx := w / 2 + s * 4.3
		b.cil(0.98, 0.98, h + 0.3, Vector3(tx, 0, -0.25), muur, 20)
		for i in 6:                                            # gestreepte kop
			b.cil(1.02, 1.02, 0.12, Vector3(tx, 6.5 + i * 0.32, -0.25), LICHTSTEEN, 20)
		b.cil(0.98, 0.98, 1.3, Vector3(tx, h + 0.2, -0.25), muur, 20)
		b.cil(1.1, 1.1, 0.16, Vector3(tx, h + 1.4, -0.25), LICHTSTEEN, 20)
		b.bol(1.0, Vector3(tx, h + 1.55, -0.25), Bouwer.VERS, Vector3(1.0, 0.26, 1.0))
		b.blok(Vector3(0.34, 4.6, 0.12), Vector3(tx, 5.2, 0.72), LICHTSTEEN)
		for k: float in [-0.09, 0.09]:
			b.blok(Vector3(0.05, 4.4, 0.06), Vector3(tx + k, 5.2, 0.79), Bouwer.ZWART)
		var zx := w / 2 + s * 6.55
		Huis.raam(n, b, Vector3(zx, 1.95, -0.3), Vector2(2.0, 1.9), Vector2(6, 4), uit, rng, true, 1)
		Huis.raam(n, b, Vector3(zx, 4.5, -0.3), Vector2(2.0, 1.7), Vector2(6, 3), uit, rng, true, 3)
		Huis.raam(n, b, Vector3(zx, 6.5, -0.3), Vector2(2.0, 0.85), Vector2(6, 2), uit, rng)
		Huis.raam(n, b, Vector3(w / 2 + s * 2.35, 1.95, 0), Vector2(1.7, 1.9), Vector2(5, 4), uit, rng, true, 2)
		# de leeuwen naast de ingang
		var lp := Vector3(w / 2 + s * 1.75, 0, 1.0)
		b.blok(Vector3(0.6, 0.7, 0.8), lp + Vector3(0, 0.35, 0), LICHTSTEEN)
		b.bol(0.3, lp + Vector3(0, 0.95, -0.08), STEEN, Vector3(0.8, 1.1, 1.0))
		b.bol(0.26, lp + Vector3(0, 1.3, 0.12), STEEN)
		b.bol(0.14, lp + Vector3(0, 1.24, 0.34), STEEN)
		b.kussen(Vector3(0.4, 0.12, 0.4), lp + Vector3(0, 1.55, 0.08), Bouwer.VERS, Vector3.ZERO, 0.05)
	for i in 3:
		var x := w / 2 + (i - 1) * 2.2
		Huis.raam(n, b, Vector3(x, 4.75, 0), Vector2(1.8, 1.8), Vector2(6, 3), uit, rng, true, 1 + i)
		Huis.raam(n, b, Vector3(x, 6.95, 0), Vector2(1.8, 1.0), Vector2(6, 2), uit, rng, i == 1)
	# ingang: halfronde boog boven een luifel
	var halfrond := PackedVector2Array()
	for i in 13:
		halfrond.append(Vector2(cos(i * PI / 12), sin(i * PI / 12)))
	for q: Array in [[1.4, LICHTSTEEN, 0.08], [1.22, [Color(1.0, 0.66, 0.30), Bouwer.LICHT, false], 0.11]]:
		var p := PackedVector2Array()
		for v in halfrond:
			p.append(v * float(q[0]))
		b.plaat(p, 0.1, Vector3(w / 2, 2.1, q[2]), q[1])
	for i in 7:
		var a := (i + 1) * PI / 8
		b.balk(Vector3(w / 2, 2.1, 0.14), Vector3(w / 2 + cos(a) * 1.22, 2.1 + sin(a) * 1.22, 0.14), 0.03, Bouwer.ZWART)
	b.blok(Vector3(3.2, 0.2, 1.3), Vector3(w / 2, 2.05, 0.6), LICHTSTEEN)
	b.kussen(Vector3(3.2, 0.2, 1.3), Vector3(w / 2, 2.22, 0.6), Bouwer.VERS, Vector3.ZERO, 0.08)
	Huis.raam(n, b, Vector3(w / 2, 1.0, 0.02), Vector2(2.3, 1.75), Vector2(6, 3), uit, rng, true, 1)
	uit["deuren"].append(n.to_global(Vector3(w / 2, 0, 1.4)))
	for i in 13:                                               # lichtjes langs de luifel
		uit["lampjes"].append([n.to_global(Vector3(w / 2 - 1.56 + i * 0.26, 1.93, 1.28)), WARM, null])
	Streken._guirlande(n, b, Vector3(w / 2 - 3.3, 3.5, 0.14), Vector3(w / 2 + 3.3, 3.5, 0.14), 0.0, uit)
	Huis.sneeuwwal(b, 0.0, w, w / 2, rng)
	b.klaar(n)
	for x: float in [2.0, 6.0, 10.0, 14.0]:
		uit["gevels"].append([n, Vector3(x, 2.2, 1.8), 4.0])
	_schijnwerper(n, Vector3(w / 2, 6.0, 3.0), 5.0, 8.0, 420.0)


## Het lichte jugendstilpand op de hoek, met twee grote bogen boven elkaar.
static func boogpand(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1903
	var w := 5.4
	var h := 8.2
	var muur := [Color(0.74, 0.68, 0.55), Bouwer.EFFEN, false]
	b.blok(Vector3(w, h, 6.5), Vector3(w / 2, h / 2, -3.25), muur)
	b.plaat(PackedVector2Array([Vector2(0.9, h), Vector2(w - 0.9, h), Vector2(w - 1.1, h + 1.3), Vector2(w / 2, h + 2.3), Vector2(1.1, h + 1.3)]), 0.5, Vector3(0, 0, 0.05), muur)
	Streken.langdak(b, w - 0.6, h + 0.1, h + 2.0, 6.2, LEI, 0.1, 0.92)
	for s: float in [-1.0, 1.0]:
		b.balk(Vector3(w / 2 + s * 1.65, h + 1.4, -0.1), Vector3(w / 2, h + 2.45, -0.1), 0.13, Bouwer.VERS)
		b.blok(Vector3(0.9, 0.24, 0.4), Vector3(w / 2 + s * 2.2, h, 0.08), LICHTSTEEN)
	b.plaat(Huis.boog(3.7, 4.3), 0.08, Vector3(w / 2 - 1.85, 4.0, 0.06), [Color(0.60, 0.45, 0.22), Bouwer.EFFEN, false])
	Huis.boograam(n, b, Vector3(w / 2, 4.15, 0.02), 3.0, 3.8, uit, rng)
	uit["ramen"][-1]["groot"] = true                           # altijd aan
	b.blok(Vector3(3.4, 0.14, 0.6), Vector3(w / 2, 3.95, 0.3), LICHTSTEEN)
	for i in 12:
		b.balk(Vector3(w / 2 - 1.6 + i * 0.29, 4.0, 0.56), Vector3(w / 2 - 1.6 + i * 0.29, 4.65, 0.56), 0.025, Bouwer.ZWART)
	b.balk(Vector3(w / 2 - 1.65, 4.68, 0.56), Vector3(w / 2 + 1.65, 4.68, 0.56), 0.05, Bouwer.VERS)
	b.plaat(Huis.boog(3.4, 3.4), 0.08, Vector3(w / 2 - 1.7, 0, 0.06), [Color(0.40, 0.22, 0.12), Bouwer.PLANKEN, false])
	Huis.boograam(n, b, Vector3(w / 2, 0.45, 0.04), 2.7, 2.6, uit, rng)
	uit["deuren"].append(n.to_global(Vector3(w / 2, 0, 0.8)))
	for x: float in [0.5, w - 0.5]:
		Huis.raam(n, b, Vector3(x, 5.6, 0), Vector2(0.55, 1.4), Vector2(1, 3), uit, rng)
	Huis.sneeuwwal(b, 0.0, w, w / 2, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w / 2, 1.8, 1.4), w])


## De denkende haas op zijn rots, het beeld op de Neude, met een kerstsjaal om.
static func haas(n: Node3D) -> void:
	var b := Bouwer.new()
	var brons := [Color(0.20, 0.17, 0.15), Bouwer.METAAL, false]
	b.cil(0.8, 0.8, 1.3, Vector3.ZERO, brons, 24)
	b.kussen(Vector3(1.5, 0.12, 1.5), Vector3(0, 1.34, 0), Bouwer.VERS, Vector3.ZERO, 0.05)
	b.bol(0.85, Vector3(0, 1.85, 0), [Color(0.18, 0.17, 0.17), Bouwer.ROTS, false], Vector3(1.05, 0.75, 0.9))
	b.bol(0.4, Vector3(0.1, 2.55, 0.35), Bouwer.VERS, Vector3(0.9, 0.2, 0.6))
	b.balk(Vector3(0.12, 2.6, 0), Vector3(-0.05, 3.5, 0), 0.24, brons, 0.17, 9)              # rug
	for s: float in [-0.14, 0.14]:
		b.balk(Vector3(0.12, 2.6, s), Vector3(-0.6, 2.95, s * 1.3), 0.12, brons, 0.09, 8)      # dijen
		b.balk(Vector3(-0.6, 2.95, s * 1.3), Vector3(-0.5, 2.2, s * 1.3), 0.08, brons, 0.06, 8)
		b.balk(Vector3(-0.5, 2.2, s * 1.3), Vector3(-0.85, 2.15, s * 1.3), 0.07, brons, 0.05, 8)
		b.balk(Vector3(-0.2, 3.95, s * 0.6), Vector3(0.12 + s, 4.95, s * 1.6), 0.09, brons, 0.05, 8)     # oren
	b.balk(Vector3(-0.08, 3.4, 0.16), Vector3(-0.55, 3.05, 0.16), 0.07, brons, 0.06, 8)          # elleboog op de knie
	b.balk(Vector3(-0.55, 3.05, 0.16), Vector3(-0.45, 3.6, 0.08), 0.06, brons, 0.06, 8)
	b.balk(Vector3(-0.08, 3.4, -0.16), Vector3(-0.45, 2.98, -0.14), 0.07, brons, 0.05, 8)
	b.bol(0.24, Vector3(-0.22, 3.78, 0), brons, Vector3(1.0, 0.95, 0.8))
	b.bol(0.16, Vector3(-0.45, 3.7, 0), brons, Vector3(1.2, 0.85, 0.8))
	b.kussen(Vector3(0.3, 0.1, 0.24), Vector3(-0.24, 4.02, 0), Bouwer.VERS, Vector3.ZERO, 0.045)
	var sjaal := [Color(0.62, 0.09, 0.07), Bouwer.STOF, false]
	b.cil(0.25, 0.24, 0.17, Vector3(-0.08, 3.42, 0), sjaal, 12)
	b.blok(Vector3(0.16, 0.6, 0.06), Vector3(-0.1, 3.15, 0.25), sjaal, Vector3(0, 0, 0.12))
	b.klaar(n)
