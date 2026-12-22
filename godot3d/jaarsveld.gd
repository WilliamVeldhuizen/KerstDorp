extends RefCounted
## De Kerkstraat in Jaarsveld, gezien vanaf de Lekdijk: lage dorpshuizen, het gele hoekhuis, de kerk met zijn bakstenen toren
## en witte schip, en de dijktrap. Vrij naar foto's; elk gebouw staat met de voorgevel op z = 0 en x van 0 tot de breedte.

const Bouwer := preload("res://bouwer.gd")
const Huis := preload("res://huis.gd")
const Gebouwen := preload("res://gebouwen.gd")
const Streken := preload("res://streken.gd")
const LEI := [Color(0.23, 0.25, 0.29), Bouwer.PANNEN, false]
const WITSEL := [Color(0.80, 0.77, 0.70), Bouwer.EFFEN, false]
const ROOD := Color(0.55, 0.20, 0.12)


## Dorpshuis met de topgevel naar de straat. plan: breedte, diep, hoogte, nok, muur, pleister, dak, deur, luik, zij
## (-1 of 1: aan die kant zitten ook ramen), boven (ramen in de top), sneeuw (welk deel van het dak wit is), zaad
static func dorpshuis(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("zaad", 1))
	var w: float = plan.get("breedte", 5.0)
	var diep: float = plan.get("diep", 7.0)
	var h: float = plan.get("hoogte", 2.9)
	var nok: float = plan.get("nok", h + w * 0.58)
	var muur := [plan.get("muur", WITSEL[0]), Bouwer.EFFEN if plan.get("pleister", false) else Bouwer.BAKSTEEN, false]
	b.plaat(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(w / 2, nok), Vector2(0, h)]), diep, Vector3.ZERO, muur)
	var hoek := atan2(nok - h, w / 2)
	var lengte := Vector2(w / 2, nok - h).length() + 0.32
	var ll: float = lengte * float(plan.get("sneeuw", 0.76))       # onderaan blijven de pannen in zicht
	for s: float in [-1.0, 1.0]:
		var langs := Vector3(cos(hoek) * s, -sin(hoek), 0)
		var op := Vector3(sin(hoek) * s, cos(hoek), 0)
		var top := Vector3(w / 2, nok, 0.12 - (diep + 0.24) / 2)
		b.blok(Vector3(lengte, 0.16, diep + 0.24), top + langs * lengte / 2, [plan.get("dak", ROOD), Bouwer.PANNEN, false], Vector3(0, 0, -hoek * s))
		b.sneeuwdek(Vector3(ll, 0.34, diep + 0.3), top + langs * (ll / 2 - 0.05) + op * 0.2, Vector3(0, 0, -hoek * s), 0.28)
	b.kussen(Vector3(0.6, 0.26, diep + 0.2), Vector3(w / 2, nok + 0.18, -diep / 2), Bouwer.VERS, Vector3.ZERO, 0.12)
	for s: float in [-1.0, 1.0]:                               # witte windveren
		b.balk(Vector3(w / 2, nok + 0.04, 0.16), Vector3(w / 2 + s * (w / 2 + 0.24), h - 0.26 * (nok - h) / (w / 2), 0.16), 0.075, Bouwer.WIT)
	Huis.schoorsteen(n, b, Vector3(w / 2, nok - 0.7, -diep * 0.62), uit)
	b.blok(Vector3(w, 0.34, 0.08), Vector3(w / 2, 0.17, 0.02), [Color(0.17, 0.17, 0.19), 0, false])
	var strek := [(muur[0] as Color).lerp(Color(0.62, 0.36, 0.24), 0.5), 0, false]
	Huis.strek = [] if muur[1] == Bouwer.EFFEN else strek
	var dx: float = plan.get("deur_x", w - 0.95)
	var luik: Color = plan.get("luik", Color(0, 0, 0, 0))
	var ramen: Array = [w * 0.19, w * 0.53] if dx > w / 2 else [w * 0.47, w * 0.81]
	if plan.get("zonder_deur", false):
		ramen = [w * 0.27, w * 0.73]
	else:
		Huis.deur(n, b, dx, plan.get("deur", Color(0.10, 0.22, 0.16)), uit, rng)
		Huis.deurlamp(n, b, dx + (-0.85 if dx > w / 2 else 0.85), uit)
	for x: float in ramen:
		Huis.raam(n, b, Vector3(x, 1.5, 0), Vector2(1.0, 1.55), Vector2(2, 3), uit, rng, true, 1 + rng.randi() % 3)
		if luik.a > 0.0:
			for s: float in [-1.0, 1.0]:
				b.blok(Vector3(0.3, 1.6, 0.06), Vector3(x + s * 0.72, 1.5, 0.05), [luik, Bouwer.PLANKEN, false])
	var ov := w * 0.19
	for x: float in [w / 2 - ov, w / 2 + ov] if plan.get("boven", 2) == 2 else [w / 2]:
		Huis.raam(n, b, Vector3(x, h + 0.85, 0), Vector2(0.82, 1.05), Vector2(2, 2), uit, rng)
	for x: float in [0.35, w / 2, w - 0.35]:                   # muurankers
		b.blok(Vector3(0.05, 0.4, 0.05), Vector3(x, h - 0.12, 0.05), Bouwer.ZWART)
	Huis.sneeuwwal(b, 0.0, w, -9.0 if plan.get("zonder_deur", false) else dx, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(ramen[0], 1.5, 1.1), w])
	var zij: int = plan.get("zij", 0)
	if zij != 0:
		var k := Node3D.new()                                   # een eigen gevelvlak aan de zijkant
		k.position = Vector3(0.0 if zij < 0 else w, 0, 0 if zij > 0 else -diep)
		k.rotation.y = zij * PI / 2
		n.add_child(k)
		var zb := Bouwer.new()
		for i in 3:
			Huis.raam(k, zb, Vector3(diep * (i + 0.6) / 3.2, 1.5, 0), Vector2(0.9, 1.35), Vector2(2, 3), uit, rng, true, 1 + rng.randi() % 3)
		zb.blok(Vector3(diep, 0.34, 0.08), Vector3(diep / 2, 0.17, 0.02), [Color(0.17, 0.17, 0.19), 0, false])
		Huis.sneeuwwal(zb, 0.0, diep, -9.0, rng)
		zb.klaar(k)
		uit["gevels"].append([k, Vector3(diep / 2, 1.5, 1.1), diep])
	Huis.strek = []


## Huis van twee lagen met de goot aan de straat en een witte kroonlijst.
static func lijsthuis(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("zaad", 1))
	var w: float = plan.get("breedte", 6.0)
	var h := 4.9
	var muur := [plan.get("muur", WITSEL[0]), Bouwer.EFFEN if plan.get("pleister", false) else Bouwer.BAKSTEEN, false]
	b.blok(Vector3(w, h, 6.0), Vector3(w / 2, h / 2, -3.0), muur)
	Streken._zijgevels(b, w, h, 7.3, 6.0, muur)
	Streken.langdak(b, w - 0.4, h, 7.3, 6.0, [plan.get("dak", Color(0.33, 0.21, 0.17)), Bouwer.PANNEN, false], 0.3, 0.86, 0.2)
	b.blok(Vector3(w, 0.32, 0.3), Vector3(w / 2, h - 0.1, 0.1), Huis.LIJST)
	b.blok(Vector3(w, 0.34, 0.08), Vector3(w / 2, 0.17, 0.02), [Color(0.17, 0.17, 0.19), 0, false])
	Huis.schoorsteen(n, b, Vector3(0.6, 6.8, -3.0), uit)
	for i in 3:
		var x := w * (i + 0.5) / 3
		Huis.raam(n, b, Vector3(x, 3.75, 0), Vector2(0.85, 1.35), Vector2(2, 3), uit, rng)
		if i < 2:
			Huis.raam(n, b, Vector3(x, 1.55, 0), Vector2(0.95, 1.6), Vector2(2, 3), uit, rng, true, 1 + i)
	Huis.deur(n, b, w * 5 / 6, plan.get("deur", Color(0.10, 0.22, 0.16)), uit, rng)
	Huis.sneeuwwal(b, 0.0, w, w * 5 / 6, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w / 2, 1.5, 1.1), w])


## De zaal achter het verenigingsgebouw: laag, geel metselwerk, hoge witte ramen en een lang leien dak.
static func zaal(n: Node3D, w: float, muur_kleur: Color, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1962
	var muur := [muur_kleur, Bouwer.BAKSTEEN, false]
	b.blok(Vector3(w, 2.9, 5.4), Vector3(w / 2, 1.45, -2.7), muur)
	Streken._zijgevels(b, w, 2.9, 4.9, 5.4, muur)
	Streken.langdak(b, w - 0.3, 2.9, 4.9, 5.4, LEI, 0.35, 0.88, 0.15)
	b.blok(Vector3(w, 0.18, 0.22), Vector3(w / 2, 2.82, 0.1), Huis.LIJST)
	b.blok(Vector3(w, 0.3, 0.08), Vector3(w / 2, 0.15, 0.02), [Color(0.17, 0.17, 0.19), 0, false])
	for i in 3:
		Huis.raam(n, b, Vector3(0.95 + i * 1.3, 1.6, 0), Vector2(0.95, 1.7), Vector2(1, 2), uit, rng, true, 1 + i)
	Huis.deur(n, b, w - 0.85, Color(0.12, 0.22, 0.30), uit, rng)
	Streken._guirlande(n, b, Vector3(0.2, 2.72, 0.24), Vector3(w - 0.2, 2.72, 0.24), 0.1, uit)
	Huis.sneeuwwal(b, 0.0, w, w - 0.85, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w * 0.4, 1.5, 1.2), w])


## De School met den Bijbel (1919): een rij hoge ramen, rechts de topgevel met sierlijk windveer en een balkonnetje.
static func school(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1919
	var muur := [Color(0.47, 0.30, 0.24), Bouwer.BAKSTEEN, false]
	var geel := [Color(0.70, 0.56, 0.34), 0, false]
	var w := 11.0
	b.blok(Vector3(w, 3.3, 5.6), Vector3(w / 2, 1.65, -2.8), muur)
	Streken._zijgevels(b, w, 3.3, 5.7, 5.6, muur)
	Streken.langdak(b, w - 0.3, 3.3, 5.7, 5.6, LEI, 0.4, 0.88, 0.15)
	b.blok(Vector3(7.2, 0.2, 0.26), Vector3(3.6, 3.2, 0.12), Huis.LIJST)
	for y: float in [0.62, 2.72]:                              # gele speklagen
		b.blok(Vector3(w, 0.08, 0.04), Vector3(w / 2, y, 0.015), geel)
	Huis.strek = geel
	for i in 5:
		Huis.raam(n, b, Vector3(0.75 + i * 1.12, 1.72, 0), Vector2(0.84, 1.85), Vector2(2, 4), uit, rng, true, 2 if i % 2 else 1)
	Huis.strek = []
	Huis.deur(n, b, 6.55, Color(0.12, 0.24, 0.17), uit, rng)
	Huis.deurlamp(n, b, 5.75, uit)
	Streken._kapel(n, b, Vector3(4.6, 4.5, -0.75), Huis.LIJST, LEI, uit, rng)
	# de onderwijzerswoning: dwars, iets naar voren
	var x0 := 7.3
	var bw := 3.7
	var zv := 0.7
	b.plaat(PackedVector2Array([Vector2(0, 0), Vector2(bw, 0), Vector2(bw, 3.7), Vector2(bw / 2, 6.3), Vector2(0, 3.7)]), 4.0, Vector3(x0, 0, zv), muur)
	var hoek := atan2(2.6, bw / 2)
	var l := Vector2(bw / 2, 2.6).length() + 0.5
	for s: float in [-1.0, 1.0]:
		var langs := Vector3(cos(hoek) * s, -sin(hoek), 0)
		var op := Vector3(sin(hoek) * s, cos(hoek), 0)
		var top := Vector3(x0 + bw / 2, 6.35, zv - 1.6)
		b.blok(Vector3(l, 0.14, 4.3), top + langs * l / 2, LEI, Vector3(0, 0, -hoek * s))
		b.sneeuwdek(Vector3(l * 0.86, 0.32, 4.3), top + langs * (l * 0.43 - 0.05) + op * 0.18, Vector3(0, 0, -hoek * s), 0.25)
		b.blok(Vector3(l, 0.24, 0.09), top + langs * l / 2 + Vector3(0, -0.1, 2.18), Huis.LIJST, Vector3(0, 0, -hoek * s))
		b.balk(Vector3(x0 + bw / 2, 5.35, zv + 0.5), Vector3(x0 + bw / 2 + s * 0.85, 5.1, zv + 0.5), 0.05, Huis.LIJST)
	b.balk(Vector3(x0 + bw / 2, 5.1, zv + 0.5), Vector3(x0 + bw / 2, 7.1, zv + 0.5), 0.05, Huis.LIJST)
	for y: float in [0.62, 2.72, 3.5]:
		b.blok(Vector3(bw, 0.08, 0.04), Vector3(x0 + bw / 2, y, zv + 0.015), geel)
	Huis.strek = geel
	for x: float in [0.95, 2.75]:
		Huis.raam(n, b, Vector3(x0 + x, 1.65, zv), Vector2(0.95, 1.8), Vector2(2, 3), uit, rng, true, 3)
	Huis.strek = []
	Huis.raam(n, b, Vector3(x0 + bw / 2, 4.35, zv), Vector2(1.0, 1.35), Vector2(2, 3), uit, rng)
	b.blok(Vector3(2.1, 0.12, 0.75), Vector3(x0 + bw / 2, 3.45, zv + 0.38), Huis.LIJST)     # balkon
	b.kussen(Vector3(2.0, 0.12, 0.6), Vector3(x0 + bw / 2, 3.56, zv + 0.36), Bouwer.VERS, Vector3.ZERO, 0.05)
	b.blok(Vector3(2.1, 0.07, 0.07), Vector3(x0 + bw / 2, 4.15, zv + 0.72), Huis.LIJST)
	for i in 9:
		b.balk(Vector3(x0 + bw / 2 - 1.0 + i * 0.25, 3.5, zv + 0.72), Vector3(x0 + bw / 2 - 1.0 + i * 0.25, 4.13, zv + 0.72), 0.025, Huis.LIJST)
	for i in 6:
		uit["lampjes"].append([n.to_global(Vector3(x0 + bw / 2 - 0.95 + i * 0.38, 4.08, zv + 0.82)), Color(1.0, 0.76, 0.40), null])
	Huis.schoorsteen(n, b, Vector3(7.0, 5.2, -2.6), uit)
	Huis.schoorsteen(n, b, Vector3(2.2, 5.2, -2.9), uit)
	Streken._guirlande(n, b, Vector3(0.2, 3.02, 0.26), Vector3(7.0, 3.02, 0.26), 0.12, uit)
	b.balk(Vector3(-0.6, 0, 1.6), Vector3(-0.6, 5.6, 1.6), 0.05, Bouwer.WIT, 0.03, 8)          # vlaggenmast
	b.bol(0.08, Vector3(-0.6, 5.65, 1.6), Bouwer.GOUD)
	for q: Array in [[0.0, Color(0.60, 0.08, 0.07)], [-0.24, Color(0.82, 0.80, 0.75)], [-0.48, Color(0.10, 0.17, 0.42)]]:
		b.blok(Vector3(1.15, 0.24, 0.03), Vector3(-0.02, 5.3 + float(q[0]), 1.6), [q[1], Bouwer.STOF, false], Vector3(0, 0.25, 0))
	Huis.sneeuwwal(b, 0.0, 7.0, 6.55, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(2.6, 1.6, 1.4), w])
	uit["gevels"].append([n, Vector3(x0 + bw / 2, 1.6, zv + 1.3), w])


## De kerk: toren met steunberen, omloop en ingesnoerde leien spits, wit schip en een veelhoekig koor. Geeft de wijzers terug.
static func kerk(n: Node3D, uit: Dictionary) -> Dictionary:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1606
	var steen := [Color(0.50, 0.29, 0.21), Bouwer.BAKSTEEN, false]
	var band := [Color(0.60, 0.44, 0.34), Bouwer.EFFEN, true]
	var nis := [Color(0.41, 0.24, 0.18), Bouwer.BAKSTEEN, false]
	var m := Vector3(2.1, 0, -2.1)
	for d: Array in [[0.0, 4.0, 4.5], [4.0, 3.6, 4.2], [7.6, 2.9, 3.9]]:      # drie geledingen, elk iets smaller
		b.blok(Vector3(d[2], d[1], d[2]), m + Vector3(0, d[0] + d[1] / 2, 0), steen)
		b.blok(Vector3(float(d[2]) + 0.22, 0.16, float(d[2]) + 0.22), m + Vector3(0, float(d[0]) + float(d[1]), 0), band)
	for sx: float in [-1.0, 1.0]:                              # haakse steunberen
		for q: Array in [[3.6, 0.85], [6.7, 0.55], [9.1, 0.3]]:
			var hs: float = q[0]
			var uitsteek: float = q[1]
			b.blok(Vector3(0.62, hs, uitsteek), m + Vector3(sx * 1.85, hs / 2, 2.0 + uitsteek / 2), steen)
			b.kussen(Vector3(0.68, 0.18, uitsteek + 0.05), m + Vector3(sx * 1.85, hs + 0.05, 2.0 + uitsteek / 2), Bouwer.VERS, Vector3(0.45, 0, 0), 0.08)
			b.blok(Vector3(uitsteek, hs, 0.62), m + Vector3(sx * (2.0 + uitsteek / 2), hs / 2, 1.85), steen)
			b.kussen(Vector3(uitsteek + 0.05, 0.18, 0.68), m + Vector3(sx * (2.0 + uitsteek / 2), hs + 0.05, 1.85), Bouwer.VERS, Vector3(0, 0, -sx * 0.45), 0.08)
	# omloop met boogjes en hoektorentjes
	b.blok(Vector3(4.3, 0.3, 4.3), m + Vector3(0, 10.6, 0), steen)
	for kant in 4:
		b.basis_xf = Transform3D(Basis(Vector3.UP, kant * PI / 2), m)
		for i in 7:
			b.blok(Vector3(0.2, 0.62, 0.22), Vector3(-1.62 + i * 0.54, 11.05, 2.05), steen)
		b.blok(Vector3(4.3, 0.26, 0.3), Vector3(0, 11.47, 2.05), steen)
		b.kussen(Vector3(4.3, 0.16, 0.36), Vector3(0, 11.66, 2.05), Bouwer.VERS, Vector3.ZERO, 0.07)
		b.cil(0.12, 0.42, 0.75, Vector3(2.05, 10.0, 2.05), steen, 8)
		b.cil(0.42, 0.42, 0.95, Vector3(2.05, 10.75, 2.05), steen, 8)
		b.kussen(Vector3(0.8, 0.2, 0.8), Vector3(2.05, 11.78, 2.05), Bouwer.VERS, Vector3.ZERO, 0.09)
	b.basis_xf = Transform3D.IDENTITY
	# spits, met sneeuw op de windkant
	b.draai(PackedVector2Array([Vector2(1.62, 0), Vector2(1.30, 0.9), Vector2(0.05, 7.4), Vector2(0, 7.45)]), m + Vector3(0, 10.75, 0), LEI, 8, true, Vector3(0, PI / 8, 0))
	for i in 3:
		var a := PI * 0.62 + i * PI / 4
		b.balk(m + Vector3(cos(a) * 1.30, 11.7, sin(a) * 1.30), m + Vector3(0, 17.9, 0), 0.07, Bouwer.VERS, 0.03)
	b.balk(m + Vector3(0, 18.1, 0), m + Vector3(0, 19.0, 0), 0.04, Bouwer.GOUD)
	b.bol(0.14, m + Vector3(0, 18.3, 0), Bouwer.GOUD)
	b.blok(Vector3(0.5, 0.3, 0.05), m + Vector3(0.1, 19.05, 0), Bouwer.GOUD)
	# het portaal zit aan de straatkant (links); de zuidkant heeft nissen en galmgaten
	b.basis_xf = Transform3D(Basis(Vector3.UP, -PI / 2), m)
	b.plaat(Huis.boog(1.95, 2.9), 0.12, Vector3(-0.975, 0, 2.27), band)
	b.plaat(Huis.boog(1.55, 2.6), 0.1, Vector3(-0.775, 0, 2.36), [Color(0.13, 0.17, 0.15), Bouwer.PLANKEN, false])
	b.basis_xf = Transform3D.IDENTITY
	uit["deuren"].append(n.to_global(m + Vector3(-2.8, 0, 0)))
	b.plaat(Huis.boog(1.3, 2.4), 0.05, m + Vector3(-0.65, 0.7, 2.25), nis)
	for s: float in [-0.68, 0.68]:
		b.plaat(Huis.boog(0.85, 2.7), 0.05, m + Vector3(s - 0.425, 4.55, 2.10), nis)
	for s: float in [-0.5, 0.5]:
		Huis.boograam(n, b, m + Vector3(s, 7.75, 1.96), 0.68, 1.35, uit, rng)
	var wijzers := Gebouwen._wijzerplaat(n, b, m + Vector3(0, 9.88, 2.02), 0.62)
	# schip en koor
	var x0 := 4.3
	var w := 9.0
	b.blok(Vector3(w, 4.3, 5.4), Vector3(x0 + w / 2, 2.15, -2.9), WITSEL)
	b.plaat(PackedVector2Array([Vector2(0, 4.3), Vector2(5.4, 4.3), Vector2(2.7, 7.9)]), 0.3, Vector3(x0 + w - 0.3, 0, -0.2), WITSEL, Vector3(0, PI / 2, 0))
	Streken.langdak(b, w - 0.4, 4.3, 7.9, 5.4, LEI, 0.35, 0.86, x0 + 0.1, -0.2)
	var km := Vector3(x0 + w + 0.2, 0, -2.9)
	b.draai(PackedVector2Array([Vector2(2.6, 0), Vector2(2.6, 4.0)]), km, WITSEL, 8, true, Vector3(0, PI / 8, 0))
	b.draai(PackedVector2Array([Vector2(2.95, 3.95), Vector2(0, 7.3)]), km, LEI, 8, true, Vector3(0, PI / 8, 0))
	b.draai(PackedVector2Array([Vector2(2.5, 4.62), Vector2(0, 7.5)]), km, Bouwer.VERS, 8, true, Vector3(0, PI / 8, 0))
	for i in 4:
		var x := x0 + 1.2 + i * 2.2
		Huis.boograam(n, b, Vector3(x, 1.35, -0.2), 0.85, 2.3, uit, rng)
		if i > 0:
			b.blok(Vector3(0.36, 3.2, 0.6), Vector3(x - 1.1, 1.6, 0.0), WITSEL)
			b.kussen(Vector3(0.44, 0.18, 0.7), Vector3(x - 1.1, 3.25, 0.02), Bouwer.VERS, Vector3(0.35, 0, 0), 0.08)
	Huis.boograam(n, b, km + Vector3(0, 1.35, 2.42), 0.8, 2.1, uit, rng)
	b.blok(Vector3(w, 0.4, 0.1), Vector3(x0 + w / 2, 0.2, -0.17), [Color(0.17, 0.17, 0.19), 0, false])
	Huis.sneeuwwal(b, x0, x0 + w, -9, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(x0 + 3.0, 2.0, 1.6), w])
	uit["gevels"].append([n, m + Vector3(0, 7.4, 4.4), 4.0])
	return wijzers


## De Lekdijk op de voorgrond, met een stenen trap tussen smeedijzeren leuningen. trap_x is het midden van de trap.
static func dijk(n: Node3D, trap_x: float, voet: float, uit: Dictionary, rng: RandomNumberGenerator) -> void:
	var b := Bouwer.new()
	var half := 1.5
	for d: Array in [[-30.0, trap_x - half], [trap_x + half, 30.0]]:
		var l: float = float(d[1]) - float(d[0])
		b.plaat(PackedVector2Array([Vector2(0, -0.4), Vector2(7, -0.4), Vector2(7, 0.0), Vector2(5.6, 0.42), Vector2(4.2, 1.15), Vector2(3.0, 1.5), Vector2(0, 1.6)]), l, Vector3(d[0], 0, voet + 7.0), Bouwer.VERS, Vector3(0, PI / 2, 0))
		for i in int(l / 0.8):                                 # ongelijke voet
			b.bol(1.0, Vector3(float(d[0]) + 0.6 + i * 0.8, 0.0, voet + rng.randf_range(0.1, 0.7)), Bouwer.VERS, Vector3(rng.randf_range(0.7, 1.2), rng.randf_range(0.10, 0.22), 0.6))
	for i in 7:
		var y := 0.2 * (i + 1)
		b.blok(Vector3(half * 2, y + 0.3, 0.42), Vector3(trap_x, y / 2 - 0.15, voet + 0.3 + i * 0.4), [Color(0.44, 0.25, 0.19), Bouwer.BAKSTEEN, false])
		b.kussen(Vector3(half * 1.95, 0.08, 0.36), Vector3(trap_x, y + 0.03, voet + 0.32 + i * 0.4), Bouwer.VERS, Vector3.ZERO, 0.035)
	for s: float in [-1.0, 1.0]:
		var x := trap_x + s * half
		b.blok(Vector3(0.62, 0.75, 0.62), Vector3(x, 0.3, voet), [Color(0.44, 0.25, 0.19), Bouwer.BAKSTEEN, false])
		b.blok(Vector3(0.74, 0.14, 0.74), Vector3(x, 0.72, voet), [Color(0.60, 0.57, 0.52), 0, true])
		var vorige := Vector3.ZERO
		for i in 4:
			var p := Vector3(x, 0.75 + i * 0.44 if i > 0 else 0.78, voet + i * 0.9)
			var top := p + Vector3(0, 1.0, 0)
			b.balk(p - Vector3(0, 0.6 if i > 0 else 0.0, 0), top, 0.05, Bouwer.ZWART, 0.04, 8)
			b.bol(0.09, top + Vector3(0, 0.07, 0), Bouwer.ZWART)
			b.bol(0.07, top + Vector3(0, 0.15, 0), Bouwer.VERS)
			if i > 0:
				b.balk(vorige, top - Vector3(0, 0.1, 0), 0.03, Bouwer.ZWART)
				b.balk(vorige - Vector3(0, 0.45, 0), top - Vector3(0, 0.55, 0), 0.022, Bouwer.ZWART)
				for k in 4:
					uit["lampjes"].append([n.to_global(vorige.lerp(top, (k + 0.5) / 4.0) + Vector3(0, 0.02 - 0.05 * sin((k + 0.5) / 4.0 * PI), 0)), Color(1.0, 0.76, 0.40), null])
			vorige = top - Vector3(0, 0.1, 0)
	for i in 14:                                               # weidepaaltjes met draad op de dijk
		var x := -21.0 + i * 3.1
		if absf(x - trap_x) > 2.4:
			b.balk(Vector3(x, 0.2, voet + 1.5), Vector3(x + rng.randf_range(-0.06, 0.06), 1.35, voet + 1.5), 0.07, Bouwer.HOUT, 0.06, 7)
			b.bol(0.09, Vector3(x, 1.38, voet + 1.5), Bouwer.VERS, Vector3(1, 0.6, 1))
	b.klaar(n)
