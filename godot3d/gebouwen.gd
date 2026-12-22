extends RefCounted
## Gebouwen en dingen voor de andere dorpen: Giethoorn, de Alpen en de Breestraat in Beverwijk.
## Zelfde afspraak als huis.gd: voorgevel op z = 0, x van 0 tot de breedte.

const Bouwer := preload("res://bouwer.gd")
const Huis := preload("res://huis.gd")


## Twee schuine dakvlakken met de nok naar achteren.
static func _dak(b: Bouwer, w: float, h: float, nok: float, z0: float, diep: float, over: float, dik: float, verf: Array, rng: RandomNumberGenerator, sneeuw: float) -> void:
	var hoek := atan2(nok - h, w / 2)
	var lengte := Vector2(w / 2, nok - h).length() + over
	for kant: float in [-1.0, 1.0]:
		var langs := Vector3(cos(hoek) * kant, -sin(hoek), 0)
		var op := Vector3(sin(hoek) * kant, cos(hoek), 0)
		b.blok(Vector3(lengte, dik, diep), Vector3(w / 2, nok, z0 - diep / 2) + langs * lengte / 2, verf, Vector3(0, 0, -hoek * kant))
		var banen := 6
		for i in banen:
			var ll := lengte * (sneeuw - rng.randf_range(0.0, 0.16))
			b.kussen(Vector3(ll, 0.26, diep / banen + 0.35), Vector3(w / 2, nok, z0 - diep * (i + 0.5) / banen) + langs * (ll / 2 - 0.05) + op * (dik / 2 + 0.08), Bouwer.VERS, Vector3(0, 0, -hoek * kant), 0.13)


## Giethoornse boerderij: steil rieten dak, topgevel naar voren met afgeknotte punt, groene luiken.
static func boerderij(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("zaad", 1))
	var w: float = plan.get("breedte", 7.0)
	var diep: float = plan.get("diep", 9.0)
	var h := 2.35
	var nok := h + w * 0.68
	var muur := [plan.get("muur", Color(0.52, 0.36, 0.25)), Bouwer.BAKSTEEN, false]
	var riet := [Color(0.50, 0.41, 0.26), Bouwer.RIET, true]
	var groen: Color = plan.get("luik", Color(0.13, 0.29, 0.19))
	var top := nok - 1.5
	var tx := w / 2 * (1.0 - (top - h) / (nok - h))
	b.plaat(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(w / 2 + tx, top), Vector2(w / 2 - tx, top), Vector2(0, h)]), 0.3, Vector3.ZERO, muur)
	b.blok(Vector3(w, h, diep), Vector3(w / 2, h / 2, -diep / 2 - 0.05), muur)
	_dak(b, w, h, nok, 0.0, diep, 0.85, 0.42, riet, rng, 0.6)
	# wolfseind: het schuine stukje riet boven de gevel
	var p := [Vector3(w / 2 - tx - 0.3, top - 0.25, 0.4), Vector3(w / 2 + tx + 0.3, top - 0.25, 0.4), Vector3(w / 2, nok + 0.2, -1.0)]
	for laag in 2:
		var norm: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
		if norm.z < 0:
			norm = -norm
		var v := PackedVector3Array(p)
		var idx := PackedInt32Array()
		Bouwer._drie(v, idx, 0, 1, 2, norm)
		b.voeg([v, PackedVector3Array([norm, norm, norm]), idx], Transform3D(Basis(), norm * 0.03 * laag), riet)
	b.blok(Vector3(tx * 2 + 0.7, 0.3, 0.45), Vector3(w / 2, top - 0.3, 0.2), riet)
	for s: float in [-1.0, 1.0]:                               # windveren
		b.balk(Vector3(w / 2 + s * tx, top, 0.12), Vector3(w / 2 + s * (w / 2 + 0.55), h - 0.75, 0.12), 0.09, [Color(0.70, 0.66, 0.55), 0, true])
	b.kussen(Vector3(0.75, 0.3, diep - 1.0), Vector3(w / 2, nok + 0.27, -diep / 2 - 0.5), Bouwer.VERS, Vector3.ZERO, 0.14)
	Huis.schoorsteen(n, b, Vector3(w / 2, nok - 0.6, -diep * 0.42), uit)
	Huis.strek = [(muur[0] as Color).lerp(Color(0.62, 0.36, 0.22), 0.5), 0, false]
	Huis.deur(n, b, w * 0.78, groen, uit, rng)
	Huis.raam(n, b, Vector3(w * 0.17, 1.35, 0), Vector2(0.95, 1.25), Vector2(3, 4), uit, rng, true, 1)
	Huis.raam(n, b, Vector3(w * 0.46, 1.35, 0), Vector2(0.95, 1.25), Vector2(3, 4), uit, rng, true, 3)
	Huis.raam(n, b, Vector3(w * 0.5, h + 1.2, 0), Vector2(0.8, 0.9), Vector2(2, 3), uit, rng)
	for x: float in [w * 0.17, w * 0.46]:
		for s: float in [-1.0, 1.0]:
			b.blok(Vector3(0.36, 1.35, 0.06), Vector3(x + s * 0.76, 1.35, 0.06), [groen, 2, false])
	Huis.strek = []
	b.blok(Vector3(w, 0.4, 0.08), Vector3(w / 2, 0.2, 0.02), [Color(0.24, 0.23, 0.24), 0, false])
	Huis.deurlamp(n, b, w * 0.78 - 0.85, uit)
	Huis.sneeuwwal(b, 0.0, w, w * 0.78, rng)
	Huis.spullen(b, ["houtstapel", "bank", "kruiwagen"][rng.randi() % 3], Vector3(w * 0.32, 0, 0.75), rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w * 0.3, 1.4, 1.3), w])


## Alpenchalet: gestuukt beneden, hout erboven, balkons met uitgezaagde spijlen en een breed dak.
static func chalet(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("zaad", 1))
	var w: float = plan.get("breedte", 7.0)
	var verd: int = plan.get("verdiepingen", 2)
	var diep := 8.0
	var h := 2.7 + (verd - 1) * 2.3
	var nok := h + w * 0.36
	var hout := [plan.get("hout", Color(0.36, 0.22, 0.13)), Bouwer.PLANKEN, false]
	var spijl := [(hout[0] as Color).lightened(0.12), 0, true]
	b.blok(Vector3(w, 2.7, diep), Vector3(w / 2, 1.35, -diep / 2), [Color(0.80, 0.75, 0.64), 0, false])
	b.plaat(PackedVector2Array([Vector2(0, 2.7), Vector2(w, 2.7), Vector2(w, h), Vector2(w / 2, nok), Vector2(0, h)]), diep, Vector3.ZERO, hout)
	_dak(b, w, h, nok, 1.25, diep + 1.6, 1.15, 0.2, [Color(0.27, 0.17, 0.11), Bouwer.PLANKEN, false], rng, 0.97)
	b.kussen(Vector3(0.9, 0.3, diep + 1.5), Vector3(w / 2, nok + 0.25, 0.45 - diep / 2), Bouwer.VERS, Vector3.ZERO, 0.14)
	var hoek := atan2(nok - h, w / 2)
	for s: float in [-1.0, 1.0]:                               # windveer met kartels en spanten
		var a := Vector3(w / 2, nok - 0.1, 1.27)
		var e := Vector3(w / 2 + s * (w / 2 + 1.05), h - tan(hoek) * 1.05 - 0.1, 1.27)
		b.balk(a, e, 0.1, spijl)
		for i in 14:
			b.bol(0.09, a.lerp(e, (i + 0.5) / 14.0) - Vector3(0, 0.15, 0), spijl, Vector3(1, 1, 0.4))
		for z: float in [0.45, 1.1]:
			b.balk(Vector3(w / 2 + s * w * 0.48, h - 0.75, 0), Vector3(w / 2 + s * w * 0.48, h + 0.02, z), 0.07, spijl)
	b.balk(Vector3(w / 2, nok - 0.2, 1.27), Vector3(w / 2, nok - 1.1, 1.27), 0.06, spijl)
	for v in verd:                                             # balkon boven elke laag
		var y := 2.72 + v * 2.3
		var bw := w + 0.5 if v < verd - 1 else w * 0.56
		b.blok(Vector3(bw, 0.12, 1.0), Vector3(w / 2, y, 0.48), spijl)
		b.blok(Vector3(bw, 0.1, 0.13), Vector3(w / 2, y + 0.86, 0.94), spijl)
		b.kussen(Vector3(bw, 0.13, 0.24), Vector3(w / 2, y + 0.96, 0.94), Bouwer.VERS, Vector3.ZERO, 0.06)
		var aantal := int(bw / 0.24)
		for i in aantal:
			var x := w / 2 - bw / 2 + bw * (i + 0.5) / aantal
			b.blok(Vector3(0.13, 0.74, 0.04), Vector3(x, y + 0.45, 0.94), [(hout[0] as Color).lightened(0.05 + 0.12 * (i % 2)), 0, false])
			if i % 2 == 0:
				b.bol(0.045, Vector3(x, y + 0.5, 0.965), [Color(0.12, 0.07, 0.04), 0, false], Vector3(1, 1.6, 0.3))
		for i in int(bw / 0.8):                                # dennengroen aan de leuning
			b.bol(0.17, Vector3(w / 2 - bw / 2 + 0.4 + i * 0.8, y + 0.78, 1.03), [Color(0.12, 0.25, 0.14), 0, true], Vector3(1.9, 0.7, 0.6))
		for s: float in [-1.0, 1.0]:
			b.balk(Vector3(w / 2 + s * bw * 0.44, y - 0.7, 0), Vector3(w / 2 + s * bw * 0.44, y - 0.05, 0.85), 0.07, spijl)
	for v in range(1, verd):
		for i in 3:
			var x := w * (i + 0.5) / 3
			Huis.raam(n, b, Vector3(x, 2.72 + (v - 1) * 2.3 + 1.42, 0), Vector2(0.85, 1.0), Vector2(2, 3), uit, rng)
			for s: float in [-1.0, 1.0]:
				b.blok(Vector3(0.32, 1.1, 0.05), Vector3(x + s * 0.68, 2.72 + (v - 1) * 2.3 + 1.42, 0.05), [plan.get("luik", Color(0.19, 0.29, 0.18)), 2, false])
	for s: float in [-0.5, 0.5]:
		Huis.raam(n, b, Vector3(w / 2 + s * 1.2, h + 0.75, 0), Vector2(0.65, 0.75), Vector2(2, 2), uit, rng)
	Huis.deur(n, b, w / 2, Color(0.34, 0.19, 0.10), uit, rng)
	for x: float in [w * 0.17, w * 0.83]:
		Huis.raam(n, b, Vector3(x, 1.4, 0), Vector2(1.05, 1.05), Vector2(3, 2), uit, rng, true, 1 + rng.randi() % 3)
		for s: float in [-1.0, 1.0]:
			b.blok(Vector3(0.36, 1.15, 0.06), Vector3(x + s * 0.8, 1.4, 0.06), [Color(0.40, 0.24, 0.14), 2, false])
			b.bol(0.09, Vector3(x + s * 0.35, 2.08, 0.04), [Color(0.50, 0.24, 0.12), 0, false], Vector3(1.8, 0.8, 0.3))
	Huis.schoorsteen(n, b, Vector3(w * 0.76, nok - 0.9, -diep * 0.6), uit)
	Huis.ijspegels(b, 1.4, Vector3(-1.0, h - 0.75, 1.2), rng)
	Huis.deurlamp(n, b, w / 2 + 0.85, uit)
	Huis.sneeuwwal(b, 0.0, w, w / 2, rng)
	Huis.spullen(b, "houtstapel", Vector3(w * 0.17, 0, 0.75), rng)
	Huis.spullen(b, ["ton", "bank"][rng.randi() % 2], Vector3(w * 0.83, 0, 0.75), rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w * 0.25, 1.4, 1.6), w])
	uit["gevels"].append([n, Vector3(w * 0.75, 1.4, 1.6), w])


static func _wijzerplaat(n: Node3D, b: Bouwer, m: Vector3, r: float) -> Dictionary:
	b.cil(r, r, 0.1, m, Bouwer.GOUD, 24, Vector3(PI / 2, 0, 0))
	b.cil(r * 0.87, r * 0.87, 0.1, m + Vector3(0, 0, 0.04), [Color(0.55, 0.48, 0.34), Bouwer.LICHT, false], 24, Vector3(PI / 2, 0, 0))
	for u in 12:
		var a := u * TAU / 12
		b.blok(Vector3(0.05, 0.13, 0.03) * r, m + Vector3(sin(a) * 0.72 * r, cos(a) * 0.72 * r, 0.15), Bouwer.ZWART, Vector3(0, 0, -a))
	var wijzers := {}
	for d: Array in [["uur", 0.42, 0.1], ["minuut", 0.66, 0.07]]:
		var as_ := Node3D.new()
		as_.position = m + Vector3(0, 0, 0.18)
		n.add_child(as_)
		var wb := Bouwer.new()
		wb.blok(Vector3(d[2], d[1], 0.03) * r, Vector3(0, float(d[1]) * r / 2, 0), Bouwer.ZWART)
		wb.klaar(as_)
		wijzers[d[0]] = as_
	return wijzers


## Witte dorpskerk met een uientoren.
static func uienkerk(n: Node3D, uit: Dictionary) -> Dictionary:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var wit := [Color(0.84, 0.80, 0.71), 0, false]
	b.blok(Vector3(3.3, 11.0, 3.3), Vector3(1.65, 5.5, -1.65), wit)
	for y: float in [4.2, 7.6, 10.9]:
		b.blok(Vector3(3.6, 0.22, 3.6), Vector3(1.65, y, -1.65), [Color(0.62, 0.56, 0.46), 0, true])
	b.draai(PackedVector2Array([Vector2(1.8, 0), Vector2(1.55, 0.35), Vector2(1.3, 0.55), Vector2(1.75, 1.2), Vector2(1.85, 1.8), Vector2(1.5, 2.5), Vector2(0.8, 3.1), Vector2(0.3, 3.7), Vector2(0.1, 4.5), Vector2(0, 4.6)]), Vector3(1.65, 11.0, -1.65), [Color(0.42, 0.24, 0.14), Bouwer.PANNEN, false], 16)
	b.draai(PackedVector2Array([Vector2(1.72, 2.2), Vector2(1.48, 2.62), Vector2(0.85, 3.16), Vector2(0.35, 3.72), Vector2(0, 3.95)]), Vector3(1.65, 11.03, -1.65), Bouwer.VERS, 16)
	b.balk(Vector3(1.65, 15.4, -1.65), Vector3(1.65, 17.2, -1.65), 0.05, Bouwer.GOUD)
	b.blok(Vector3(0.7, 0.09, 0.09), Vector3(1.65, 16.7, -1.65), Bouwer.GOUD)
	b.bol(0.17, Vector3(1.65, 15.7, -1.65), Bouwer.GOUD)
	var w := 7.0
	b.plaat(PackedVector2Array([Vector2(0, 0), Vector2(5, 0), Vector2(5, 5), Vector2(2.5, 8.2), Vector2(0, 5)]), w, Vector3(3.3 + w, 0, -0.8), wit, Vector3(0, PI / 2, 0))
	var hoek := atan2(3.2, 2.5)
	for kant: float in [1.0, -1.0]:
		var langs := Vector3(0, -sin(hoek), cos(hoek) * kant)
		var op := Vector3(0, cos(hoek), sin(hoek) * kant)
		var m := Vector3(3.3 + w / 2, 8.25, -3.3)
		b.blok(Vector3(w + 0.4, 0.2, 4.5), m + langs * 2.25, [Color(0.36, 0.23, 0.16), Bouwer.PANNEN, false], Vector3(hoek * kant, 0, 0))
		for i in 5:
			var ll := rng.randf_range(3.9, 4.4)
			b.kussen(Vector3(w / 5 + 0.35, 0.3, ll), Vector3(3.3 + w * (i + 0.5) / 5, 8.25, -3.3) + langs * ll / 2 + op * 0.16, Bouwer.VERS, Vector3(hoek * kant, 0, 0), 0.14)
	for i in 3:
		Huis.boograam(n, b, Vector3(4.6 + i * 2.2, 1.5, -0.8), 0.85, 2.7, uit, rng)
	Huis.boograam(n, b, Vector3(1.65, 5.0, 0), 0.7, 1.6, uit, rng)
	b.plaat(Huis.boog(1.8, 2.8), 0.12, Vector3(0.75, 0, 0.08), [Color(0.62, 0.56, 0.46), 0, false])
	b.plaat(Huis.boog(1.5, 2.6), 0.1, Vector3(0.9, 0, 0.14), [Color(0.33, 0.19, 0.1), Bouwer.PLANKEN, false])
	uit["deuren"].append(n.to_global(Vector3(1.65, 0, 0.5)))
	var wijzers := _wijzerplaat(n, b, Vector3(1.65, 9.2, 0.02), 0.85)
	Huis.sneeuwwal(b, 3.4, 10.2, -9, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(6.8, 2.4, 0.9), w])
	uit["gevels"].append([n, Vector3(1.65, 6.6, 2.4), 4.0])
	return wijzers


## De koepelkerk van de Breestraat (vrij naar de Agathakerk in Beverwijk): achthoek met koepel en kapellen.
static func koepelkerk(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var steen := [Color(0.50, 0.29, 0.20), Bouwer.BAKSTEEN, false]
	var lei := [Color(0.27, 0.30, 0.34), Bouwer.PANNEN, true]
	var d := Vector3(0, PI / 8, 0)
	b.draai(PackedVector2Array([Vector2(5.6, 0), Vector2(5.6, 10.6)]), Vector3.ZERO, steen, 8, true, d)
	b.draai(PackedVector2Array([Vector2(5.95, 10.6), Vector2(5.95, 11.0), Vector2(5.5, 11.1)]), Vector3.ZERO, [Color(0.66, 0.58, 0.46), 0, true], 8, true, d)
	b.draai(PackedVector2Array([Vector2(5.5, 11.0), Vector2(5.3, 12.6), Vector2(4.5, 14.2), Vector2(3.0, 15.5), Vector2(1.2, 16.2), Vector2(0.7, 16.3)]), Vector3.ZERO, lei, 16)
	b.draai(PackedVector2Array([Vector2(4.3, 14.45), Vector2(3.0, 15.55), Vector2(1.2, 16.27), Vector2(0, 16.4)]), Vector3.ZERO, Bouwer.VERS, 16)
	for i in 8:                                                # ribben van de koepel
		var a := i * TAU / 8 + PI / 8
		var r := Vector3(cos(a), 0, sin(a))
		var pr := [Vector2(5.55, 11.0), Vector2(5.35, 12.6), Vector2(4.55, 14.2), Vector2(3.05, 15.55), Vector2(1.2, 16.3)]
		for j in 4:
			b.balk(r * pr[j].x + Vector3(0, pr[j].y, 0), r * pr[j + 1].x + Vector3(0, pr[j + 1].y, 0), 0.1, [Color(0.36, 0.38, 0.40), 0, true])
	b.cil(0.75, 0.65, 1.5, Vector3(0, 16.2, 0), [Color(0.66, 0.58, 0.46), 0, true], 8)
	b.draai(PackedVector2Array([Vector2(0.95, 17.7), Vector2(0.7, 18.2), Vector2(0.12, 18.8), Vector2(0.0, 20.0)]), Vector3.ZERO, lei, 8)
	for i in 5:                                                # ramen in de trommel en kapellen ervoor
		var a := PI / 2 + (i - 2) * PI / 4
		var r := Vector3(cos(a), 0, sin(a))
		var houder := Node3D.new()
		houder.position = r * (5.6 * cos(PI / 8))
		houder.rotation.y = PI / 2 - a
		n.add_child(houder)
		var hb := Bouwer.new()
		for x: float in [-1.15, 0.0, 1.15]:
			Huis.boograam(houder, hb, Vector3(x, 7.7, 0.0), 0.72, 1.9, uit, rng)
		hb.blok(Vector3(4.3, 0.2, 0.2), Vector3(0, 7.1, 0), [Color(0.66, 0.58, 0.46), 0, true])
		hb.klaar(houder)
		if i in [1, 2, 3]:
			var m := r * 6.6
			b.draai(PackedVector2Array([Vector2(2.3, 0), Vector2(2.3, 5.7)]), m, steen, 12)
			b.draai(PackedVector2Array([Vector2(2.6, 5.7), Vector2(0.0, 7.5)]), m, lei, 12)
			b.draai(PackedVector2Array([Vector2(1.5, 6.52), Vector2(0.0, 7.6)]), m, Bouwer.VERS, 12)
			b.cil(2.45, 2.45, 0.2, m + Vector3(0, 5.5, 0), [Color(0.66, 0.58, 0.46), 0, true], 12)
	b.klaar(n)


## Winkelpand met een kroonlijst en een glazen pui: de Breestraat.
static func winkelpand(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("zaad", 1))
	var w: float = plan.get("breedte", 4.6)
	var verd: int = plan.get("verdiepingen", 2)
	var h := 3.1 + verd * 2.2
	var muur := [plan.get("muur", Color(0.50, 0.27, 0.19)), Bouwer.EFFEN if plan.get("pleister", false) else Bouwer.BAKSTEEN, false]
	var pui := [plan.get("pui", Color(0.13, 0.25, 0.19)), 0, false]
	b.blok(Vector3(w, h, 7.0), Vector3(w / 2, h / 2, -3.5), muur)
	# kroonlijst met klossen, daarachter een plat dak of een schilddak met dakkapel
	b.blok(Vector3(w + 0.16, 0.34, 0.5), Vector3(w / 2, h + 0.05, 0.1), Huis.LIJST)
	b.blok(Vector3(w + 0.3, 0.12, 0.68), Vector3(w / 2, h + 0.28, 0.12), Bouwer.WIT)
	for i in int(w / 0.42):
		b.blok(Vector3(0.12, 0.22, 0.2), Vector3(0.24 + i * 0.42, h - 0.18, 0.12), Huis.LIJST)
	b.kussen(Vector3(w + 0.2, 0.16, 0.55), Vector3(w / 2, h + 0.4, 0.05), Bouwer.VERS, Vector3.ZERO, 0.07)
	var nok: float = 1.9 if plan.get("kap", true) else 0.25
	b.draai(PackedVector2Array([Vector2(w * 0.72, 0), Vector2(w * 0.2, nok), Vector2(0, nok)]), Vector3(w / 2, h + 0.2, -3.5), [Color(0.34, 0.20, 0.15), Bouwer.PANNEN, true], 4, true, Vector3(0, PI / 4, 0))
	if plan.get("kap", true):
		b.blok(Vector3(1.35, 1.3, 1.2), Vector3(w / 2, h + 0.95, -0.75), Huis.LIJST)
		b.plaat(PackedVector2Array([Vector2(-0.85, 0), Vector2(0.85, 0), Vector2(0, 0.55)]), 1.3, Vector3(w / 2, h + 1.6, -0.1), Huis.LIJST)
		b.kussen(Vector3(1.0, 0.13, 1.2), Vector3(w / 2 - 0.44, h + 1.98, -0.75), Bouwer.VERS, Vector3(0, 0, 0.57), 0.06)
		b.kussen(Vector3(1.0, 0.13, 1.2), Vector3(w / 2 + 0.44, h + 1.98, -0.75), Bouwer.VERS, Vector3(0, 0, -0.57), 0.06)
		Huis.raam(n, b, Vector3(w / 2, h + 1.0, -0.13), Vector2(0.8, 0.9), Vector2(2, 2), uit, rng)
	Huis.schoorsteen(n, b, Vector3(w - 0.5, h + 0.5, -2.6), uit)
	Huis.strek = [(muur[0] as Color).lerp(Color(0.72, 0.55, 0.36), 0.5), 0, false]
	var aantal := 3 if w > 4.4 else 2
	for v in verd:
		for i in aantal:
			Huis.raam(n, b, Vector3(w * (i + 0.5) / aantal, 3.1 + v * 2.2 + 1.15, 0), Vector2(0.88, 1.4), Vector2(2, 3), uit, rng)
		b.blok(Vector3(w, 0.1, 0.1), Vector3(w / 2, 3.12 + v * 2.2 + 0.18, 0.03), Huis.LIJST)
	Huis.strek = []
	# pui: penanten, borstwering, etalages en een deur in het midden
	b.blok(Vector3(w, 3.0, 0.08), Vector3(w / 2, 1.5, 0.02), pui)
	b.blok(Vector3(w + 0.1, 0.5, 0.2), Vector3(w / 2, 2.85, 0.1), pui)
	b.blok(Vector3(w * 0.7, 0.24, 0.05), Vector3(w / 2, 2.85, 0.22), [Color(0.68, 0.52, 0.26), 0, false])
	b.blok(Vector3(w + 0.2, 0.09, 0.34), Vector3(w / 2, 3.12, 0.12), Bouwer.WIT)
	for x: float in [0.12, w - 0.12]:
		b.blok(Vector3(0.24, 3.0, 0.16), Vector3(x, 1.5, 0.08), pui)
	Huis.deur(n, b, w / 2, (pui[0] as Color).darkened(0.25), uit, rng)
	var eb := w / 2 - 1.05
	for s: float in [-1.0, 1.0]:
		Huis.raam(n, b, Vector3(w / 2 + s * (0.72 + eb / 2), 1.55, 0.04), Vector2(eb, 1.8), Vector2(1, 1), uit, rng, true, 2 if s < 0 else 1)
	for i in int(w / 0.24):                                    # guirlande van dennengroen boven de pui
		var gx := 0.12 + i * 0.24
		var zak := 0.22 * sin(fmod(gx / w * 3.0, 1.0) * PI)
		b.bol(0.13, Vector3(gx, 3.0 - zak, 0.28), [Color(0.12, 0.25, 0.13), 0, true], Vector3(1.2, 0.8, 0.8))
		if i % 2 == 0:
			uit["lampjes"].append([n.to_global(Vector3(gx, 2.95 - zak, 0.38)), Color(1.0, 0.76, 0.40), null])
	if plan.has("winkel"):
		Huis.luifel(b, w / 2, w * 0.92, 3.0, plan["winkel"])
	Huis.sneeuwwal(b, 0.0, w, w / 2, rng)
	Huis.spullen(b, ["boompje", "mand", "bank", "kist"][rng.randi() % 4], Vector3(0.9, 0, 0.7), rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w * 0.25, 1.6, 1.3), w])
	uit["gevels"].append([n, Vector3(w * 0.75, 1.6, 1.3), w])


## Houten markthuisje met puntdak.
static func hut(n: Node3D, waar: Array, uit: Dictionary, rng: RandomNumberGenerator) -> void:
	var b := Bouwer.new()
	var hout := [Color(0.42, 0.27, 0.17), Bouwer.PLANKEN, false]
	b.blok(Vector3(3.2, 1.0, 0.1), Vector3(0, 0.5, 0.8), hout)
	b.blok(Vector3(3.2, 2.3, 0.1), Vector3(0, 1.15, -0.9), hout)
	for x: float in [-1.55, 1.55]:
		b.blok(Vector3(0.1, 2.3, 1.7), Vector3(x, 1.15, -0.05), hout)
		b.blok(Vector3(0.14, 2.35, 0.14), Vector3(x, 1.17, 0.8), Bouwer.HOUT)
	b.plaat(PackedVector2Array([Vector2(-1.65, 2.25), Vector2(1.65, 2.25), Vector2(0, 3.45)]), 0.1, Vector3(0, 0, 0.85), hout)
	b.blok(Vector3(3.5, 0.1, 0.65), Vector3(0, 1.04, 0.95), [Color(0.52, 0.36, 0.22), 2, false])
	for s: float in [-1.0, 1.0]:
		b.blok(Vector3(2.35, 0.1, 2.5), Vector3(s * 0.98, 2.83, 0.1), hout, Vector3(0, 0, -s * 0.63))
		b.kussen(Vector3(2.3, 0.24, 2.45), Vector3(s * 0.98, 3.0, 0.08), Bouwer.VERS, Vector3(0, 0, -s * 0.63), 0.11)
		for i in 9:
			uit["lampjes"].append([n.to_global(Vector3(s * 1.95, 2.2, 1.36).lerp(Vector3(0, 3.5, 1.36), i / 8.0)), Color(1.0, 0.76, 0.40), null])
	for i in 24:
		var k: Color = waar[i % waar.size()]
		b.bol(0.09 + 0.03 * (i % 3), Vector3(-1.35 + (i % 12) * 0.245, 1.17, 0.85 + 0.22 * (i / 12)), [k.lerp(Color(0.3, 0.2, 0.12), rng.randf() * 0.4), 0, false])
	for i in 7:                                                # hangende waar en lantaarntjes
		var hx := -1.2 + i * 0.4
		b.balk(Vector3(hx, 2.25, 0.7), Vector3(hx, 2.0, 0.7), 0.012, Bouwer.HOUT)
		b.bol(0.1, Vector3(hx, 1.92, 0.7), [Color(1.0, 0.62, 0.26), Bouwer.LICHT, false] if i % 3 == 0 else [waar[i % waar.size()], 0, false], Vector3(0.8, 1.2, 0.8))
	for i in 9:
		b.bol(0.14, Vector3(-1.6 + i * 0.4, 1.0, 1.28), [Color(0.12, 0.25, 0.13), 0, true], Vector3(1.6, 0.7, 0.6))
	Huis.spullen(b, ["ton", "kist", "mand"][rng.randi() % 3], Vector3(2.2, 0, 0.5), rng)
	b.klaar(n)
	Huis.lamp(n, Vector3(0, 1.9, 0.5), Color(1.0, 0.72, 0.38), 2.4, 4.2)


## Houten boogbrug langs x, met een lantaarn aan een boog.
static func brug(n: Node3D, lengte: float, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var hout := [Color(0.42, 0.30, 0.20), Bouwer.PLANKEN, true]
	var vorig := []
	for i in 13:
		var t := i / 12.0
		var x := (t - 0.5) * lengte
		var y := sin(t * PI) * 1.25 + 0.12
		b.blok(Vector3(lengte / 12.0 + 0.03, 0.12, 1.7), Vector3(x, y, 0), hout, Vector3(0, 0, cos(t * PI) * PI * 1.25 / lengte))
		var nu := []
		for z: float in [-0.85, 0.85]:
			var p := Vector3(x, y, z)
			if i % 2 == 0:
				b.balk(p, p + Vector3(0, 0.95, 0), 0.055, hout)
			nu.append(p)
		if i > 0:
			for k in 2:
				for hoogte: float in [0.5, 0.95]:
					b.balk(vorig[k] + Vector3(0, hoogte, 0), nu[k] + Vector3(0, hoogte, 0), 0.05, hout)
				b.balk(vorig[k] + Vector3(0, 1.02, 0), nu[k] + Vector3(0, 1.02, 0), 0.05, Bouwer.VERS)
		vorig = nu
	for x: float in [-lengte * 0.2, lengte * 0.2]:
		for z: float in [-0.7, 0.7]:
			b.cil(0.1, 0.1, 1.3, Vector3(x, -0.3, z), hout, 8)
	for i in 10:                                               # boog met lantaarn
		var a := i * PI / 10
		var a2 := (i + 1) * PI / 10
		b.balk(Vector3(cos(a) * 0.95, 1.9 + sin(a) * 1.75, 0.9), Vector3(cos(a2) * 0.95, 1.9 + sin(a2) * 1.75, 0.9), 0.05, hout)
	for s: float in [-0.95, 0.95]:
		b.balk(Vector3(s, 1.1, 0.9), Vector3(s, 1.95, 0.9), 0.05, hout)
	b.cil(0.1, 0.17, 0.36, Vector3(0, 2.95, 0.9), [Color(1.0, 0.70, 0.30), Bouwer.LICHT, false], 6)
	b.cil(0.24, 0.03, 0.2, Vector3(0, 3.31, 0.9), Bouwer.ZWART, 6)
	b.klaar(n)
	Huis.lamp(n, Vector3(0, 2.9, 1.3), Color(1.0, 0.72, 0.38), 3.6, 6.5)


## Punter: het lange platte bootje van Giethoorn, vastgevroren met een laagje sneeuw.
static func punter(n: Node3D, kleur: Color) -> void:
	var b := Bouwer.new()
	var hout := [kleur, Bouwer.PLANKEN, true]
	var l := 2.3
	for s: float in [-1.0, 1.0]:
		var vorm := [Vector3(-l, 0.62, 0), Vector3(-l * 0.6, 0.36, s * 0.46), Vector3(0, 0.3, s * 0.56), Vector3(l * 0.6, 0.36, s * 0.46), Vector3(l, 0.62, 0)]
		for i in 4:
			var a: Vector3 = vorm[i]
			var e: Vector3 = vorm[i + 1]
			b.balk(a, e, 0.045, [kleur.lightened(0.15), 0, true])
			var m := (a + e) / 2
			var d := e - a
			b.blok(Vector3(d.length() + 0.06, 0.4, 0.05), m - Vector3(0, 0.18, s * 0.05), hout, Vector3(s * 0.3, atan2(-d.z, d.x), atan2(d.y, Vector2(d.x, d.z).length())))
	b.kussen(Vector3(3.0, 0.2, 0.72), Vector3(0, 0.14, 0), Bouwer.VERS, Vector3.ZERO, 0.1)
	for x: float in [-0.9, 0.5]:
		b.blok(Vector3(0.24, 0.06, 1.0), Vector3(x, 0.32, 0), [kleur.lightened(0.1), 2, true])
	b.balk(Vector3(-1.7, 0.45, 0.2), Vector3(1.5, 0.42, -0.25), 0.035, Bouwer.HOUT)
	b.klaar(n)


## Beschoeiing: planken en palen langs het water, met een sneeuwrand.
static func wal(b: Bouwer, a: Vector3, e: Vector3, rng: RandomNumberGenerator) -> void:
	var l := a.distance_to(e)
	var d := (e - a) / l
	b.blok(Vector3(l, 0.42, 0.1), (a + e) / 2 + Vector3(0, 0.1, 0), [Color(0.33, 0.24, 0.17), 2, false], Vector3(0, atan2(-d.z, d.x), 0))
	var i := 0.0
	while i < l:
		var p := a + d * i
		b.cil(0.09, 0.08, 0.62, p, [Color(0.30, 0.21, 0.15), 0, true], 7)
		b.bol(1.0, p + d * 0.4 + Vector3(0, 0.27, 0), Bouwer.VERS, Vector3(0.62, 0.14, 0.32) * rng.randf_range(0.8, 1.2))
		i += 0.85


static func hek(b: Bouwer, a: Vector3, e: Vector3) -> void:
	var l := a.distance_to(e)
	var d := (e - a) / l
	var draai := Vector3(0, atan2(-d.z, d.x), 0)
	for y: float in [0.3, 0.62]:
		b.blok(Vector3(l, 0.06, 0.04), (a + e) / 2 + Vector3(0, y, 0), Bouwer.WIT, draai)
	for i in int(l / 0.27) + 1:
		var p := a + d * i * 0.27
		b.blok(Vector3(0.1, 0.8, 0.04), p + Vector3(0, 0.42, 0), Bouwer.WIT, draai)
		b.bol(0.07, p + Vector3(0, 0.84, 0), Bouwer.VERS)


## Bergketen in de verte.
static func bergen(n: Node3D, rng: RandomNumberGenerator) -> void:
	var b := Bouwer.new()
	for i in 15:
		var x := -70.0 + i * 10.0 + rng.randf_range(-3, 3)
		var h := rng.randf_range(13, 22) + 5.0 * sin(i * 0.9)
		var z := -52.0 + rng.randf_range(-8, 4)
		var r := h * rng.randf_range(0.7, 0.95)
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var idx := PackedInt32Array()
		var ringen := []
		for ring in 5:
			var rij := []
			for k in 11:
				var a := k * TAU / 11
				var t := ring / 4.0
				var rr := r * (1.0 - t) * rng.randf_range(0.72, 1.2)
				rij.append(Vector3(x + cos(a) * rr, h * t + rng.randf_range(-1.0, 1.0) * (1.0 if ring in [1, 2, 3] else 0.0), z + sin(a) * rr * 0.7))
			ringen.append(rij)
		for ring in 4:
			for k in 11:
				var p: Vector3 = ringen[ring][k]
				var q: Vector3 = ringen[ring][(k + 1) % 11]
				var s: Vector3 = ringen[ring + 1][k]
				var t2: Vector3 = ringen[ring + 1][(k + 1) % 11]
				for d: Array in [[p, q, s], [q, t2, s]]:
					var norm: Vector3 = (d[1] - d[0]).cross(d[2] - d[0]).normalized()
					if norm.dot((d[0] + d[1] + d[2]) / 3.0 - Vector3(x, h * 0.3, z)) < 0:
						norm = -norm
					var begin := v.size()
					for u: Vector3 in d:
						v.append(u)
						nn.append(norm)
					Bouwer._drie(v, idx, begin, begin + 1, begin + 2, norm)
		b.voeg([v, nn, idx], Transform3D.IDENTITY, [Color(0.22, 0.27, 0.38), 0, true])
	b.klaar(n)
