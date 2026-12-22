extends RefCounted
## Gebouwen en dingen voor de verdere dorpen: kerstmarkt, Lapland, Victoriaans, peperkoek, Noordpool, Scandinavisch, Avercamp.
## Zelfde afspraak als huis.gd: voorgevel op z = 0, x van 0 tot de breedte. Wat beweegt gaat in uit["draai"] ([ding, snelheid])
## of uit["knik"] (koppen); dat blijft live, de rest wordt doorgerekend.

const Bouwer := preload("res://bouwer.gd")
const Huis := preload("res://huis.gd")
const Gebouwen := preload("res://gebouwen.gd")

const WARM := Color(1.0, 0.76, 0.40)
const GROEN := [Color(0.12, 0.25, 0.13), 0, true]
const GLAZUUR := [Color(0.93, 0.92, 0.90), 0, false]
const SNOEP := [Color(0.72, 0.07, 0.06), Color(0.10, 0.42, 0.16), Color(0.85, 0.55, 0.08), Color(0.20, 0.32, 0.65), Color(0.72, 0.22, 0.42), Color(0.88, 0.84, 0.76)]


static func _toeval(plan: Dictionary) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("zaad", 1))
	return rng


static func _lichter(k: Color, keer: float) -> Color:
	return Color(k.r * keer, k.g * keer, k.b * keer)


## Zadeldak met de nok langs de straat. sneeuw: welk deel van het dak wit is.
static func langdak(b: Bouwer, w: float, h: float, nok: float, diep: float, verf: Array, over := 0.45, sneeuw := 0.95, x0 := 0.0, z0 := 0.0) -> void:
	var hoek := atan2(nok - h, diep / 2)
	var lengte := Vector2(diep / 2, nok - h).length() + over
	var top := Vector3(x0 + w / 2, nok, z0 - diep / 2)
	for kant: float in [1.0, -1.0]:
		var langs := Vector3(0, -sin(hoek), cos(hoek) * kant)
		var op := Vector3(0, cos(hoek), sin(hoek) * kant)
		b.blok(Vector3(w + 0.5, 0.16, lengte), top + langs * lengte / 2, verf, Vector3(hoek * kant, 0, 0))
		var ll := lengte * sneeuw
		b.sneeuwdek(Vector3(w + 0.55, 0.36, ll), top + langs * (ll / 2 - 0.05) + op * 0.2, Vector3(hoek * kant, 0, 0), 0.22)
	b.kussen(Vector3(w + 0.55, 0.3, 0.6), top + Vector3(0, 0.2, 0), Bouwer.VERS, Vector3.ZERO, 0.14)


static func _zijgevels(b: Bouwer, w: float, h: float, nok: float, diep: float, verf: Array) -> void:
	var driehoek := PackedVector2Array([Vector2(0, h), Vector2(diep, h), Vector2(diep / 2, nok)])
	for x: float in [0.0, w - 0.25]:
		b.plaat(driehoek, 0.25, Vector3(x, 0, 0), verf, Vector3(0, PI / 2, 0))


## Dakkapel op een langdak, met een raampje.
static func _kapel(n: Node3D, b: Bouwer, m: Vector3, verf: Array, dak: Array, uit: Dictionary, rng: RandomNumberGenerator) -> void:
	b.blok(Vector3(1.2, 1.2, 1.5), m + Vector3(0, 0, -0.75), verf)
	b.plaat(PackedVector2Array([Vector2(-0.6, 0.6), Vector2(0.6, 0.6), Vector2(0, 1.25)]), 1.5, m, verf)
	for s: float in [-1.0, 1.0]:
		b.blok(Vector3(1.05, 0.1, 1.75), m + Vector3(s * 0.40, 0.90, -0.68), dak, Vector3(0, 0, -s * 0.82))
		b.kussen(Vector3(1.05, 0.2, 1.75), m + Vector3(s * 0.45, 1.00, -0.68), Bouwer.VERS, Vector3(0, 0, -s * 0.82), 0.09)
	Huis.raam(n, b, m + Vector3(0, 0.02, 0), Vector2(0.72, 0.8), Vector2(2, 2), uit, rng)


static func _guirlande(n: Node3D, b: Bouwer, a: Vector3, e: Vector3, zak: float, uit: Dictionary) -> void:
	var aantal := maxi(3, int(a.distance_to(e) / 0.2))
	for i in aantal + 1:
		var t := float(i) / aantal
		var p := a.lerp(e, t) - Vector3(0, zak * 4.0 * t * (1.0 - t), 0)
		b.bol(0.11, p, GROEN, Vector3(1.3, 0.8, 0.8))
		if i % 2 == 0:
			uit["lampjes"].append([n.to_global(p + Vector3(0, -0.02, 0.11)), WARM, null])


# --- kerstmarkt --------------------------------------------------------------------------------------

## Vakwerkhuis: gepleisterd, met donkere balken; elke verdieping steekt iets verder naar voren.
static func vakwerk(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := _toeval(plan)
	var w: float = plan.get("breedte", 5.0)
	var verd: int = plan.get("verdiepingen", 2)
	var diep := 7.5
	var vh := 2.25
	var h := 2.8 + verd * vh
	var nok := h + w * 0.72
	var muur := [plan.get("muur", Color(0.76, 0.68, 0.52)), Bouwer.EFFEN, false]
	var balk := [plan.get("hout", Color(0.21, 0.12, 0.075)), Bouwer.PLANKEN, false]
	b.blok(Vector3(w, 2.8, diep), Vector3(w / 2, 1.4, -diep / 2), muur)
	b.blok(Vector3(w + 0.04, 0.55, 0.14), Vector3(w / 2, 0.27, 0.02), [Color(0.36, 0.33, 0.30), 0, true])
	for x: float in [0.12, w - 0.12]:
		b.blok(Vector3(0.24, 2.8, 0.1), Vector3(x, 1.4, 0.04), balk)
	for v in verd:
		var f := 0.16 * (v + 1)
		var y := 2.8 + v * vh
		b.blok(Vector3(w + 0.12 * (v + 1), vh, diep), Vector3(w / 2, y + vh / 2, f - diep / 2), muur)
		b.blok(Vector3(w + 0.2 + 0.12 * v, 0.24, 0.3), Vector3(w / 2, y + 0.05, f - 0.06), balk)
		for i in int(w / 0.55):                                # balkkoppen onder de overstek
			b.blok(Vector3(0.14, 0.15, 0.34), Vector3(0.28 + i * 0.55, y - 0.12, f - 0.08), balk)
		var vakken := 3 if w > 4.9 else 2
		b.blok(Vector3(w, 0.12, 0.08), Vector3(w / 2, y + 0.62, f + 0.02), balk)
		b.blok(Vector3(w, 0.14, 0.08), Vector3(w / 2, y + vh - 0.06, f + 0.02), balk)
		for i in vakken + 1:
			b.blok(Vector3(0.17, vh, 0.09), Vector3(lerpf(0.09, w - 0.09, float(i) / vakken), y + vh / 2, f + 0.02), balk)
		for i in vakken:
			var m := w * (i + 0.5) / vakken
			var br := w / vakken
			Huis.raam(n, b, Vector3(m, y + 1.38, f), Vector2(0.78, 1.1), Vector2(2, 3), uit, rng)
			for s: float in [-1.0, 1.0]:                       # schoren naast het raam en een kruis eronder
				b.blok(Vector3(0.11, 1.5, 0.07), Vector3(m + s * (br * 0.5 - 0.22), y + 1.4, f + 0.015), balk, Vector3(0, 0, s * 0.17))
				b.blok(Vector3(0.09, br * 0.93, 0.06), Vector3(m, y + 0.36, f + 0.01), balk, Vector3(0, 0, s * (PI / 2 - 0.32)))
			b.blok(Vector3(0.95, 0.2, 0.24), Vector3(m, y + 0.70, f + 0.16), balk)       # bloembak met dennengroen
			for k in 5:
				b.bol(0.11, Vector3(m - 0.36 + k * 0.18, y + 0.84, f + 0.18), GROEN)
	var ff := 0.16 * (verd + 1)
	b.plaat(PackedVector2Array([Vector2(-0.1, h), Vector2(w + 0.1, h), Vector2(w / 2, nok)]), 0.4, Vector3(0, 0, ff), muur)
	b.blok(Vector3(w + 0.4, 0.22, 0.24), Vector3(w / 2, h + 0.05, ff - 0.02), balk)
	for q: Array in [[0.38, 0.62], [0.68, 0.32]]:
		b.blok(Vector3(w * float(q[1]), 0.14, 0.09), Vector3(w / 2, lerpf(h, nok, q[0]), ff + 0.02), balk)
	for s: float in [-1.0, 1.0]:
		b.blok(Vector3(0.13, (nok - h) * 0.40, 0.08), Vector3(w / 2 + s * 0.62, h + (nok - h) * 0.2, ff + 0.02), balk)
		b.blok(Vector3(0.12, (nok - h) * 0.52, 0.07), Vector3(w / 2 + s * w * 0.27, h + (nok - h) * 0.2, ff + 0.015), balk, Vector3(0, 0, s * 0.75))
		b.balk(Vector3(w / 2, nok + 0.05, ff + 0.42), Vector3(w / 2 + s * (w / 2 + 0.38), h - 0.45, ff + 0.42), 0.1, balk)
	b.blok(Vector3(0.13, (nok - h) * 0.55, 0.08), Vector3(w / 2, nok - (nok - h) * 0.3, ff + 0.02), balk)
	Huis.raam(n, b, Vector3(w / 2, h + (nok - h) * 0.2, ff), Vector2(0.78, 0.85), Vector2(2, 2), uit, rng)
	Gebouwen._dak(b, w, h, nok, ff + 0.45, diep + 0.4, 0.55, 0.18, [plan.get("dak", Color(0.44, 0.19, 0.12)), Bouwer.PANNEN, false], rng, 0.93)
	b.kussen(Vector3(0.7, 0.3, diep), Vector3(w / 2, nok + 0.24, ff - diep / 2 + 0.3), Bouwer.VERS, Vector3.ZERO, 0.14)
	Huis.schoorsteen(n, b, Vector3(w * 0.74, nok - 1.6, -diep * 0.45), uit)
	var links := rng.randf() < 0.5
	var dx := 1.0 if links else w - 1.0
	Huis.deur(n, b, dx, plan.get("deur", Color(0.14, 0.27, 0.19)), uit, rng)
	var wb := w - 2.5
	var wx := w - wb / 2 - 0.4 if links else wb / 2 + 0.4
	Huis.raam(n, b, Vector3(wx, 1.5, 0), Vector2(wb, 1.4), Vector2(4, 3), uit, rng, true, 2 if plan.has("winkel") else 1 + rng.randi() % 3)
	if plan.has("winkel"):
		Huis.luifel(b, wx, wb + 0.4, 2.55, plan["winkel"])
	_guirlande(n, b, Vector3(0.2, 2.62, 0.42), Vector3(w / 2, 2.62, 0.42), 0.14, uit)
	_guirlande(n, b, Vector3(w / 2, 2.62, 0.42), Vector3(w - 0.2, 2.62, 0.42), 0.14, uit)
	Huis.sneeuwwal(b, 0.0, w, dx, rng)
	Huis.spullen(b, ["ton", "bank", "boompje", "mand", "kist"][rng.randi() % 5], Vector3(wx, 0, 0.65), rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(wx, 1.5, 1.2), w])


## Ruit in een ronde vorm.
static func _rond_raam(n: Node3D, m: Vector3, r: float, uit: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, 23):                                     # vanaf de rand, want render/scene.py neemt alle punten als omtrek
		for q: Vector2 in [Vector2(0.5, 0), Vector2.from_angle((i + 1) * TAU / 24) * 0.5, Vector2.from_angle(i * TAU / 24) * 0.5]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(q.x + 0.5, 0.5 - q.y))
			st.add_vertex(Vector3(q.x, q.y, 0))
	Huis._glas_erin(n, m, Vector2(r * 2, r * 2), Vector2(1, 1), uit, rng, true, st.commit())


## Gotische kathedraal met twee torens en een roosvenster. Geeft de wijzers terug.
static func kathedraal(n: Node3D, uit: Dictionary) -> Dictionary:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var steen := [Color(0.56, 0.49, 0.39), Bouwer.EFFEN, false]
	var licht := [Color(0.68, 0.61, 0.49), Bouwer.EFFEN, true]
	var lei := [Color(0.24, 0.29, 0.30), Bouwer.PANNEN, false]
	for tx: float in [0.0, 6.2]:
		var c := tx + 1.6
		b.blok(Vector3(3.2, 10.6, 3.2), Vector3(c, 5.3, -1.6), steen)
		for sx: float in [-1.0, 1.0]:                          # steunberen met pinakels
			b.blok(Vector3(0.5, 8.6, 0.6), Vector3(c + sx * 1.5, 4.3, 0.1), steen)
			b.blok(Vector3(0.6, 0.2, 0.7), Vector3(c + sx * 1.5, 5.0, 0.12), licht)
			b.cil(0.36, 0.0, 1.5, Vector3(c + sx * 1.5, 8.6, 0.1), licht, 4, Vector3(0, PI / 4, 0))
			b.cil(0.26, 0.24, 1.0, Vector3(c + sx * 1.45, 10.6, -0.15), licht, 4, Vector3(0, PI / 4, 0))
			b.cil(0.32, 0.0, 1.3, Vector3(c + sx * 1.45, 11.6, -0.15), licht, 4, Vector3(0, PI / 4, 0))
			b.bol(0.16, Vector3(c + sx * 1.45, 11.75, -0.05), Bouwer.VERS, Vector3(1.2, 0.8, 1.0))
		for y: float in [3.6, 7.2, 10.6]:
			b.blok(Vector3(3.5, 0.2, 3.5), Vector3(c, y, -1.6), licht)
		b.kussen(Vector3(3.3, 0.18, 0.4), Vector3(c, 10.78, 0.0), Bouwer.VERS, Vector3.ZERO, 0.08)
		b.cil(1.75, 0.05, 7.2, Vector3(c, 10.7, -1.6), lei, 8, Vector3(0, PI / 8, 0))
		for i in 8:                                            # sneeuw op de ribben
			var a := i * TAU / 8 + PI / 8
			b.balk(Vector3(c + cos(a) * 1.76, 10.75, -1.6 + sin(a) * 1.76), Vector3(c, 17.8, -1.6), 0.085, Bouwer.VERS, 0.03)
		b.balk(Vector3(c, 17.8, -1.6), Vector3(c, 18.7, -1.6), 0.04, Bouwer.GOUD)
		b.blok(Vector3(0.4, 0.07, 0.07), Vector3(c, 18.4, -1.6), Bouwer.GOUD)
		for x: float in [-0.55, 0.55]:
			Huis.boograam(n, b, Vector3(c + x, 7.8, 0), 0.62, 2.2, uit, rng)
		Huis.boograam(n, b, Vector3(c, 4.1, 0), 0.95, 2.5, uit, rng)
		Huis.boograam(n, b, Vector3(c, 0.9, 0), 0.95, 2.3, uit, rng)
	# middendeel met portaal, roosvenster en puntgevel
	b.blok(Vector3(3.0, 8.4, 3.0), Vector3(4.7, 4.2, -1.8), steen)
	b.plaat(PackedVector2Array([Vector2(3.2, 8.4), Vector2(6.2, 8.4), Vector2(4.7, 11.0)]), 0.5, Vector3(0, 0, -0.35), steen)
	for s: float in [-1.0, 1.0]:
		b.balk(Vector3(4.7 + s * 1.5, 8.45, -0.3), Vector3(4.7, 11.1, -0.3), 0.14, Bouwer.VERS)
	_rond_raam(n, Vector3(4.7, 6.55, -0.22), 1.12, uit, rng)
	for i in 24:
		var a := i * TAU / 24
		b.balk(Vector3(4.7, 6.55, -0.2) + Vector3(cos(a), sin(a), 0) * 1.2, Vector3(4.7, 6.55, -0.2) + Vector3(cos(a + TAU / 24), sin(a + TAU / 24), 0) * 1.2, 0.13, licht)
	for i in 12:                                               # maaswerk
		var d := Vector3(cos(i * TAU / 12), sin(i * TAU / 12), 0)
		b.balk(Vector3(4.7, 6.55, -0.17) + d * 0.3, Vector3(4.7, 6.55, -0.17) + d * 1.12, 0.035, licht)
		b.bol(0.09, Vector3(4.7, 6.55, -0.15) + d * 0.3, licht, Vector3(1, 1, 0.4))
	b.blok(Vector3(3.0, 0.2, 0.4), Vector3(4.7, 5.1, -0.2), licht)
	for i in 4:                                                # portaal in lagen
		var br := 2.7 - i * 0.32
		b.plaat(Huis.boog(br, 4.2 - i * 0.3), 0.22, Vector3(4.7 - br / 2, 0, -0.12 + i * 0.07), licht if i % 2 == 0 else steen)
	b.plaat(Huis.boog(1.5, 3.1), 0.08, Vector3(3.95, 0, 0.16), [Color(0.30, 0.16, 0.08), Bouwer.PLANKEN, false])
	uit["deuren"].append(n.to_global(Vector3(4.7, 0, 0.8)))
	b.blok(Vector3(3.4, 0.16, 1.0), Vector3(4.7, 0.08, 0.6), licht)
	# schip erachter
	b.blok(Vector3(5.6, 6.8, 9.0), Vector3(4.7, 3.4, -7.6), steen)
	b.basis_xf = Bouwer.xf(Vector3(1.9, 0, 0))
	Gebouwen._dak(b, 5.6, 6.8, 10.6, -3.0, 9.0, 0.3, 0.18, lei, rng, 0.95)
	b.basis_xf = Transform3D.IDENTITY
	var wijzers := Gebouwen._wijzerplaat(n, b, Vector3(1.6, 6.95, 0.12), 0.5)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(4.7, 2.4, 1.8), 4.0])
	uit["gevels"].append([n, Vector3(4.7, 6.6, 2.2), 6.0])
	return wijzers


## Draaimolen: vloer, dak en middenzuil staan stil, de paardjes draaien.
static func draaimolen(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rood := Color(0.60, 0.10, 0.08)
	var creme := Color(0.84, 0.78, 0.64)
	b.cil(2.75, 2.75, 0.3, Vector3.ZERO, [Color(0.42, 0.10, 0.08), 0, false], 24)
	b.cil(2.8, 2.8, 0.08, Vector3(0, 0.28, 0), Bouwer.GOUD, 24)
	b.cil(0.75, 0.75, 2.8, Vector3(0, 0.3, 0), [creme, 0, false], 12)
	for i in 12:                                               # spiegels en goud op de middenzuil
		var a := i * TAU / 12
		b.blok(Vector3(0.24, 1.5, 0.05), Vector3(cos(a) * 0.74, 1.7, sin(a) * 0.74), [[rood, Color(0.16, 0.30, 0.42)][i % 2], Bouwer.METAAL, false], Vector3(0, PI / 2 - a, 0))
	for i in 24:                                               # gestreept dak met een golvende rand
		var a := i * TAU / 24
		var a2 := (i + 1) * TAU / 24
		var k := [rood if i % 2 == 0 else creme, 0, false]
		var p := PackedVector3Array([Vector3(cos(a) * 3.0, 3.05, sin(a) * 3.0), Vector3(cos(a2) * 3.0, 3.05, sin(a2) * 3.0), Vector3(0, 4.7, 0)])
		var norm := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
		norm = -norm if norm.y < 0 else norm
		var idx := PackedInt32Array()
		Bouwer._drie(p, idx, 0, 1, 2, norm)
		b.voeg([p, PackedVector3Array([norm, norm, norm]), idx], Transform3D.IDENTITY, k)
		var m := Vector3(cos((a + a2) / 2), 0, sin((a + a2) / 2))
		b.blok(Vector3(0.80, 0.42, 0.06), m * 2.97 + Vector3(0, 2.9, 0), k, Vector3(0, PI / 2 - (a + a2) / 2, 0))
		b.bol(0.2, m * 2.98 + Vector3(0, 2.68, 0), k, Vector3(1.0, 0.7, 1.0))
		uit["lampjes"].append([n.to_global(m * 3.06 + Vector3(0, 3.1, 0)), WARM, null])
	b.draai(PackedVector2Array([Vector2(2.1, 3.62), Vector2(1.4, 4.05), Vector2(0.5, 4.55), Vector2(0, 4.72)]), Vector3.ZERO, Bouwer.VERS, 24)
	b.bol(0.2, Vector3(0, 4.9, 0), Bouwer.GOUD)
	b.balk(Vector3(0, 4.9, 0), Vector3(0, 5.5, 0), 0.03, Bouwer.GOUD)
	b.klaar(n)
	Huis.lamp(n, Vector3(0, 2.5, 1.9), Color(1.0, 0.74, 0.42), 2.4, 4.6)
	var ring := Node3D.new()
	n.add_child(ring)
	var r := Bouwer.new()
	for i in 8:
		var a := i * TAU / 8
		r.basis_xf = Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * (2.15 if i % 2 == 0 else 1.75), 0.35 + 0.16 * (i % 3), sin(a) * (2.15 if i % 2 == 0 else 1.75)))
		_paardje(r, [Color(0.80, 0.76, 0.68), Color(0.28, 0.16, 0.10), Color(0.50, 0.32, 0.18)][i % 3], [rood, Color(0.14, 0.32, 0.20), Color(0.16, 0.24, 0.46)][i % 3])
	r.klaar(ring)
	uit["draai"].append([ring, -0.32])


static func _paardje(b: Bouwer, vacht: Color, zadel: Color) -> void:
	var v := [vacht, 0, false]
	b.cil(0.025, 0.025, 2.5, Vector3(0, -0.1, 0), Bouwer.GOUD, 8)
	b.kussen(Vector3(0.28, 0.34, 0.85), Vector3(0, 0.85, 0), v, Vector3.ZERO, 0.14)
	b.balk(Vector3(0, 0.92, 0.32), Vector3(0, 1.32, 0.58), 0.14, v, 0.09, 10)
	b.kussen(Vector3(0.16, 0.18, 0.38), Vector3(0, 1.36, 0.72), v, Vector3(0.5, 0, 0), 0.07)
	b.balk(Vector3(0, 1.02, 0.28), Vector3(0, 1.46, 0.52), 0.05, [vacht.darkened(0.6), 0, false])
	b.balk(Vector3(0, 0.95, -0.40), Vector3(0, 0.5, -0.62), 0.06, [vacht.darkened(0.6), 0, false], 0.02)
	b.kussen(Vector3(0.32, 0.12, 0.36), Vector3(0, 1.03, -0.02), [zadel, 0, false], Vector3.ZERO, 0.05)
	for x: float in [-0.09, 0.09]:
		b.balk(Vector3(x, 0.75, 0.32), Vector3(x, 0.45, 0.55), 0.055, v, 0.04)
		b.balk(Vector3(x, 0.45, 0.55), Vector3(x, 0.22, 0.42), 0.04, v, 0.045)
		b.balk(Vector3(x, 0.75, -0.32), Vector3(x, 0.45, -0.50), 0.06, v, 0.04)
		b.balk(Vector3(x, 0.45, -0.50), Vector3(x, 0.20, -0.62), 0.04, v, 0.045)


## Kerstpiramide uit het Ertsgebergte: houten verdiepingen met kaarsen, bovenin draaien de wieken.
static func piramide(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var hout := [Color(0.50, 0.32, 0.18), 0, true]
	var rood := [Color(0.52, 0.10, 0.08), 0, false]
	b.cil(1.75, 1.75, 1.5, Vector3.ZERO, [Color(0.42, 0.26, 0.15), Bouwer.PLANKEN, false], 8, Vector3(0, PI / 8, 0))
	b.cil(1.95, 1.95, 0.14, Vector3(0, 1.0, 0), hout, 8, Vector3(0, PI / 8, 0))
	b.blok(Vector3(1.3, 0.55, 0.08), Vector3(0, 1.32, 1.62), [Color(1.0, 0.66, 0.30), Bouwer.LICHT, false])
	var y := 1.5
	for t in 3:
		var r := 1.75 - t * 0.42
		b.cil(r + 0.14, r + 0.14, 0.14, Vector3(0, y, 0), hout, 16)
		b.draai(PackedVector2Array([Vector2(r + 0.02, 0.14), Vector2(r + 0.12, 0.17), Vector2(r - 0.12, 0.24)]), Vector3(0, y, 0), Bouwer.VERS, 16)
		for i in 8:
			var a := i * TAU / 8
			var p := Vector3(cos(a) * r, y + 0.1, sin(a) * r)
			b.balk(p, p + Vector3(0, 1.3, 0), 0.05, rood if i % 2 == 0 else hout)
			var q := Vector3(cos(a + 0.4) * (r + 0.06), y + 0.14, sin(a + 0.4) * (r + 0.06))
			b.cil(0.045, 0.045, 0.3, q, [Color(0.85, 0.80, 0.70), 0, false], 8)
			b.bol(0.05, q + Vector3(0, 0.36, 0), [Color(1.0, 0.66, 0.26), Bouwer.LICHT, false], Vector3(0.7, 1.5, 0.7))
		y += 1.4
	b.cil(0.75, 0.75, 0.12, Vector3(0, y, 0), hout, 16)
	b.draai(PackedVector2Array([Vector2(0.72, 0.1), Vector2(0.3, 0.4), Vector2(0, 0.5)]), Vector3(0, y, 0), Bouwer.VERS, 16)
	b.klaar(n)
	Huis.slinger(uit, n, Vector3(-1.4, 1.42, 1.4), Vector3(1.4, 1.42, 1.4), 0.04, 0.26, WARM)
	Huis.lamp(n, Vector3(0, 2.4, 1.9), Color(1.0, 0.70, 0.36), 2.4, 4.6)
	var as_ := Node3D.new()
	n.add_child(as_)
	var w := Bouwer.new()
	w.cil(0.05, 0.05, y - 0.9, Vector3(0, 1.5, 0), hout, 8)
	for t in 3:                                                # figuurtjes op elke verdieping
		var r := 1.25 - t * 0.38
		for i in 6 - t:
			var a := i * TAU / (6 - t)
			var p := Vector3(cos(a) * r, 1.66 + t * 1.4, sin(a) * r)
			var k: Color = [Color(0.18, 0.30, 0.48), Color(0.56, 0.12, 0.10), Color(0.18, 0.36, 0.22), Color(0.70, 0.54, 0.24)][(i + t) % 4]
			w.draai(PackedVector2Array([Vector2(0.17, 0), Vector2(0.10, 0.5), Vector2(0.05, 0.56)]), p, [k, 0, false], 10)
			w.bol(0.1, p + Vector3(0, 0.64, 0), [Color(0.80, 0.60, 0.45), 0, false])
			w.cil(0.09, 0.05, 0.16, p + Vector3(0, 0.70, 0), [k.darkened(0.4), 0, false], 8)
	for i in 12:
		var a := i * TAU / 12
		w.blok(Vector3(1.75, 0.03, 0.42), Vector3(cos(a) * 1.05, y + 0.75, sin(a) * 1.05), [Color(0.60, 0.42, 0.25), 0, false], Vector3(0.45, -a, 0))
	w.bol(0.16, Vector3(0, y + 0.8, 0), Bouwer.GOUD)
	w.klaar(as_)
	uit["draai"].append([as_, 0.42])


# --- Lapland en Scandinavie ----------------------------------------------------------------------------

## Blokhut van ronde stammen, topgevel naar voren.
static func blokhut(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := _toeval(plan)
	var w: float = plan.get("breedte", 6.0)
	var diep := 6.5
	var h := 2.7
	var nok := h + w * 0.46
	var kl := _lichter(plan.get("hout", Color(0.44, 0.27, 0.15)), 1.4)
	b.blok(Vector3(w - 0.1, h, diep - 0.1), Vector3(w / 2, h / 2, -diep / 2 - 0.12), [kl.darkened(0.4), Bouwer.PLANKEN, false])
	b.plaat(PackedVector2Array([Vector2(0.05, h), Vector2(w - 0.05, h), Vector2(w / 2, nok)]), 0.3, Vector3(0, 0, -0.17), [kl.darkened(0.4), Bouwer.PLANKEN, false])
	var y := 0.14
	while y < nok - 0.25:                                      # stam voor stam
		var half := w / 2 + 0.28 if y < h else (w / 2) * (nok - y) / (nok - h)
		var verf := [kl.lerp(kl.lightened(0.25), rng.randf()), Bouwer.BAST, false]
		b.balk(Vector3(w / 2 - half, y, -0.09), Vector3(w / 2 + half, y, -0.09), 0.145, verf, -1.0, 10)
		if y < h:
			for x: float in [0.05, w - 0.05]:
				b.balk(Vector3(x, y + 0.13, 0.22), Vector3(x, y + 0.13, -diep), 0.14, verf, -1.0, 10)
				b.cil(0.12, 0.12, 0.02, Vector3(x, y + 0.13, 0.215), [Color(0.66, 0.48, 0.30), 0, false], 10, Vector3(PI / 2, 0, 0))
		y += 0.265
	Gebouwen._dak(b, w, h, nok, 0.95, diep + 1.2, 0.75, 0.2, [Color(0.28, 0.17, 0.10), Bouwer.PLANKEN, false], rng, 0.97)
	b.kussen(Vector3(0.9, 0.36, diep + 1.1), Vector3(w / 2, nok + 0.25, 0.35 - diep / 2), Bouwer.VERS, Vector3.ZERO, 0.17)
	for s: float in [-1.0, 1.0]:
		b.balk(Vector3(w / 2, nok, 0.97), Vector3(w / 2 + s * (w / 2 + 0.68), h - 0.62, 0.97), 0.1, [kl.lightened(0.15), 0, true])
		b.balk(Vector3(w / 2, nok, 0.97), Vector3(w / 2 - s * 0.45, nok + 0.6, 0.97), 0.08, [kl.lightened(0.15), 0, true])
	Huis.strek = []
	var dx := w * (0.30 if rng.randf() < 0.5 else 0.70)
	Huis.deur(n, b, dx, plan.get("deur", Color(0.46, 0.13, 0.09)), uit, rng)
	Huis.raam(n, b, Vector3(w - dx, 1.45, 0.02), Vector2(1.45, 1.1), Vector2(3, 2), uit, rng, true, 1 + rng.randi() % 3)
	Huis.raam(n, b, Vector3(w / 2, h + 0.75, 0.02), Vector2(0.75, 0.8), Vector2(2, 2), uit, rng)
	# gekruiste ski's en een gewei
	for s: float in [-1.0, 1.0]:
		b.blok(Vector3(0.09, 1.9, 0.03), Vector3(w * 0.5, 1.5, 0.14), [Color(0.52, 0.13, 0.09), 0, false], Vector3(0, 0, s * 0.3))
	gewei(b, Vector3(dx, 2.86, 0.2), 0.55)
	Huis.schoorsteen(n, b, Vector3(w * 0.72, nok - 1.2, -diep * 0.55), uit)
	Huis.ijspegels(b, w * 0.4, Vector3(-0.45, h - 0.62, 0.9), rng)
	Huis.deurlamp(n, b, dx + 0.85, uit)
	Huis.sneeuwwal(b, -0.3, w + 0.3, dx, rng)
	Huis.spullen(b, ["houtstapel", "ton"][rng.randi() % 2], Vector3(w - dx, 0, 0.75), rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w - dx, 1.4, 1.5), w])


static func gewei(b: Bouwer, p: Vector3, s: float) -> void:
	var been := [Color(0.62, 0.52, 0.38), 0, false]
	for z: float in [-1.0, 1.0]:
		var a := p + Vector3(z * 0.08, 0, 0) * s
		var m := p + Vector3(z * 0.42, 0.42, -0.12) * s
		var e := p + Vector3(z * 0.38, 1.0, 0.05) * s
		b.balk(a, m, 0.05 * s, been, 0.04 * s)
		b.balk(m, e, 0.04 * s, been, 0.015 * s)
		for q: Array in [[0.35, 0.10, 0.25], [0.65, 0.30, 0.18], [0.95, 0.28, -0.05]]:
			var t := a.lerp(m, minf(1.0, float(q[0]) * 1.4)) if q[0] < 0.6 else m.lerp(e, float(q[0]) - 0.4)
			b.balk(t, t + Vector3(z * float(q[1]) * 0.6, 0.30, q[2]) * s, 0.03 * s, been, 0.01 * s)


## Staafkerk: steile daken boven elkaar met drakenkoppen; ook als eenvoudige houten kapel (plan: hout, hoog).
static func staafkerk(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := _toeval(plan)
	var kl: Color = plan.get("hout", Color(0.27, 0.16, 0.09))
	var hout := [kl, Bouwer.PLANKEN, false]
	var lat := [kl.lightened(0.18), 0, true]
	var dak := [kl.darkened(0.25), Bouwer.PANNEN, false]
	# elke laag: breedte, onderkant, muurhoogte, nok, voorkant
	var lagen := [[7.0, 0.0, 2.5, 4.9, 0.0, 9.0], [4.8, 4.0, 2.2, 8.9, -0.8, 7.0], [2.9, 7.9, 1.5, 11.6, -1.6, 4.4]]
	for l: Array in lagen:
		var br: float = l[0]
		var x0 := (7.0 - br) / 2
		var top: float = float(l[1]) + float(l[2])
		b.blok(Vector3(br, l[2], l[5]), Vector3(3.5, float(l[1]) + float(l[2]) / 2, float(l[4]) - float(l[5]) / 2), hout)
		b.plaat(PackedVector2Array([Vector2(x0, top), Vector2(x0 + br, top), Vector2(3.5, l[3])]), 0.3, Vector3(0, 0, l[4]), hout)
		for i in int(br / 0.7) + 1:                            # staande staven
			b.blok(Vector3(0.12, l[2], 0.08), Vector3(x0 + 0.06 + i * (br - 0.12) / int(br / 0.7), float(l[1]) + float(l[2]) / 2, float(l[4]) + 0.03), lat)
		b.basis_xf = Bouwer.xf(Vector3(x0, 0, 0))
		Gebouwen._dak(b, br, top, l[3], float(l[4]) + 0.6, float(l[5]) + 0.9, 0.6, 0.16, dak, rng, 0.9)
		b.basis_xf = Transform3D.IDENTITY
		b.kussen(Vector3(0.55, 0.26, l[5]), Vector3(3.5, float(l[3]) + 0.2, float(l[4]) - float(l[5]) / 2 + 0.3), Bouwer.VERS, Vector3.ZERO, 0.12)
		var hoek := atan2(float(l[3]) - top, br / 2)
		for s: float in [-1.0, 1.0]:
			b.balk(Vector3(3.5, l[3], float(l[4]) + 0.62), Vector3(3.5 + s * (br / 2 + cos(hoek) * 0.55), top - sin(hoek) * 0.55, float(l[4]) + 0.62), 0.1, lat)
		# drakenkop op de nok
		var k := Vector3(3.5, float(l[3]) + 0.1, float(l[4]) + 0.5)
		for q: Array in [[Vector3(0, 0, 0), Vector3(0, 0.5, 0.35), 0.09], [Vector3(0, 0.5, 0.35), Vector3(0, 0.95, 0.3), 0.075], [Vector3(0, 0.95, 0.3), Vector3(0, 1.05, 0.7), 0.07]]:
			b.balk(k + q[0], k + q[1], q[2], lat, float(q[2]) * 0.7)
	b.blok(Vector3(1.5, 1.7, 1.5), Vector3(3.5, 12.1, -4.0), hout)
	b.cil(1.35, 0.03, 4.4, Vector3(3.5, 12.9, -4.0), dak, 4, Vector3(0, PI / 4, 0))
	for s: float in [-1.0, 1.0]:
		b.balk(Vector3(3.5 + s * 0.94, 12.98, -3.06), Vector3(3.5, 17.2, -4.0), 0.11, Bouwer.VERS, 0.03)
	b.balk(Vector3(3.5, 17.2, -4.0), Vector3(3.5, 18.3, -4.0), 0.04, Bouwer.GOUD)
	b.blok(Vector3(0.42, 0.07, 0.07), Vector3(3.5, 17.95, -4.0), Bouwer.GOUD)
	for x: float in [1.1, 5.9]:
		Huis.boograam(n, b, Vector3(x, 0.85, 0), 0.72, 1.5, uit, rng)
	for x: float in [2.55, 4.45]:
		Huis.boograam(n, b, Vector3(x, 4.55, -0.8), 0.6, 1.4, uit, rng)
	Huis.boograam(n, b, Vector3(3.5, 8.25, -1.6), 0.7, 1.5, uit, rng)
	b.plaat(Huis.boog(2.0, 2.9), 0.16, Vector3(2.5, 0, 0.14), lat)
	b.plaat(Huis.boog(1.5, 2.6), 0.12, Vector3(2.75, 0, 0.2), [Color(0.42, 0.12, 0.08), Bouwer.PLANKEN, false])
	uit["deuren"].append(n.to_global(Vector3(3.5, 0, 0.6)))
	Huis.sneeuwwal(b, 0.0, 7.0, 3.5, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(3.5, 2.2, 1.4), 7.0])
	uit["gevels"].append([n, Vector3(3.5, 6.0, 2.2), 5.0])


## Iglo van blokken, met warm licht dat door de kieren schijnt.
static func iglo(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var r := 1.9
	var blok := [Color(0.80, 0.86, 0.93), 0, false]
	for rij in 6:
		var h0 := rij * 0.235 + 0.12
		var aantal := maxi(5, int(cos(h0) * r * TAU / 0.72))
		for i in aantal:
			var a := (i + 0.5 * (rij % 2)) * TAU / aantal
			if rij < 3 and absf(angle_difference(a, PI / 2)) < 0.36:
				continue                                       # ingang
			var p := Vector3(cos(a) * cos(h0), sin(h0), sin(a) * cos(h0))
			b.voeg(Bouwer._kussenvorm(Vector3(TAU * r * cos(h0) / aantal - 0.035, 0.42, 0.30), 0.06), Transform3D(Basis.from_euler(Vector3(-h0, PI / 2 - a, 0)), p * r), blok)
	b.bol(r - 0.17, Vector3.ZERO, [Color(1.0, 0.56, 0.22), Bouwer.LICHT, false])
	b.kussen(Vector3(1.1, 0.3, 1.1), Vector3(0, r + 0.02, 0), Bouwer.VERS, Vector3.ZERO, 0.14)
	for z: float in [1.75, 2.15, 2.55]:                        # gangetje
		for i in 7:
			var a := PI * (i + 0.5) / 7
			b.voeg(Bouwer._kussenvorm(Vector3(0.36, 0.26, 0.38), 0.05), Transform3D(Basis(Vector3.BACK, a - PI / 2), Vector3(cos(a) * 0.78, sin(a) * 0.95, z)), blok)
	b.blok(Vector3(1.2, 1.3, 0.05), Vector3(0, 0.55, 1.62), [Color(1.0, 0.62, 0.26), Bouwer.LICHT, false])
	for i in 9:
		b.bol(1.0, Vector3(cos(i * 0.7) * 2.1, 0, sin(i * 0.7) * 2.1) if i != 2 else Vector3(1.4, 0, 2.2), Bouwer.VERS, Vector3(0.6, 0.22, 0.5))
	b.klaar(n)
	Huis.lamp(n, Vector3(0, 0.8, 3.0), Color(1.0, 0.62, 0.28), 2.4, 4.6)


## Rendier; de kop knikt af en toe.
static func rendier(n: Node3D, uit: Dictionary, neus := false) -> void:
	var b := Bouwer.new()
	var vacht := [Color(0.40, 0.29, 0.20), Bouwer.STOF, false]
	var bleek := [Color(0.62, 0.55, 0.45), Bouwer.STOF, false]
	b.kussen(Vector3(0.50, 0.56, 1.25), Vector3(0, 1.05, 0), vacht, Vector3.ZERO, 0.24)
	b.kussen(Vector3(0.46, 0.42, 0.5), Vector3(0, 1.10, 0.48), bleek, Vector3.ZERO, 0.2)
	b.bol(0.11, Vector3(0, 1.18, -0.66), bleek)
	for x: float in [-0.15, 0.15]:
		for z: float in [-0.45, 0.45]:
			b.balk(Vector3(x, 0.95, z), Vector3(x, 0.45, z - 0.03), 0.095, vacht, 0.055, 9)
			b.balk(Vector3(x, 0.45, z - 0.03), Vector3(x, 0.05, z), 0.052, bleek, 0.045, 9)
			b.cil(0.07, 0.05, 0.09, Vector3(x, 0, z + 0.02), [Color(0.09, 0.07, 0.06), 0, false], 8)
	b.klaar(n)
	var kop := Node3D.new()
	kop.position = Vector3(0, 1.2, 0.55)
	n.add_child(kop)
	var k := Bouwer.new()
	k.balk(Vector3(0, -0.06, -0.05), Vector3(0, 0.42, 0.30), 0.19, bleek, 0.125, 12)
	k.kussen(Vector3(0.23, 0.25, 0.52), Vector3(0, 0.47, 0.44), vacht, Vector3(0.32, 0, 0), 0.10)
	k.bol(0.075, Vector3(0, 0.40, 0.70), [Color(1.0, 0.10, 0.06), Bouwer.LICHT, false] if neus else [Color(0.07, 0.05, 0.05), 0, false])
	for x: float in [-1.0, 1.0]:
		k.bol(0.028, Vector3(x * 0.105, 0.53, 0.50), Bouwer.ZWART)
		k.bol(0.09, Vector3(x * 0.19, 0.58, 0.28), vacht, Vector3(1.5, 0.55, 0.7))
	gewei(k, Vector3(0, 0.60, 0.30), 0.85)
	k.cil(0.17, 0.17, 0.07, Vector3(0, 0.12, 0.05), [Color(0.55, 0.10, 0.08), 0, false], 12, Vector3(0.6, 0, 0))
	k.bol(0.05, Vector3(0, 0.08, 0.24), Bouwer.GOUD)
	k.klaar(kop)
	uit["knik"].append(kop)


## Omheining van ruwe stammetjes; punten is de lijn op de grond.
static func stamhek(b: Bouwer, punten: Array) -> void:
	var hout := [Color(0.36, 0.24, 0.15), Bouwer.BAST, false]
	for i in punten.size() - 1:
		var a: Vector3 = punten[i]
		var e: Vector3 = punten[i + 1]
		var stukken := maxi(1, int(a.distance_to(e) / 1.5))
		for s in stukken:
			var p := a.lerp(e, float(s) / stukken)
			var q := a.lerp(e, float(s + 1) / stukken)
			b.cil(0.08, 0.07, 1.15, p, hout, 8)
			b.bol(0.11, p + Vector3(0, 1.16, 0), Bouwer.VERS, Vector3(1, 0.7, 1))
			for y: float in [0.45, 0.85]:
				b.balk(p + Vector3(0, y, 0), q + Vector3(0, y + 0.04, 0), 0.05, hout, -1.0, 7)
				b.balk(p + Vector3(0, y + 0.06, 0), q + Vector3(0, y + 0.10, 0), 0.04, Bouwer.VERS)


## Noors houten huis: geverfde planken, witte hoeken en kozijnen, nok langs de straat.
static func houten_huis(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := _toeval(plan)
	var w: float = plan.get("breedte", 6.0)
	var verd: int = plan.get("verdiepingen", 1)
	var diep := 5.6
	var h := 2.9 + verd * 1.0
	var nok := h + 2.7
	var muur := [plan.get("muur", Color(0.50, 0.12, 0.08)), Bouwer.PLANKEN, false]
	var dak := [Color(0.25, 0.24, 0.25), Bouwer.PANNEN, false]
	b.blok(Vector3(w, h, diep), Vector3(w / 2, h / 2, -diep / 2), muur)
	_zijgevels(b, w, h, nok, diep, muur)
	b.blok(Vector3(w + 0.1, 0.42, 0.12), Vector3(w / 2, 0.21, 0.02), [Color(0.40, 0.39, 0.38), 0, false])
	for x: float in [0.1, w - 0.1]:
		b.blok(Vector3(0.22, h, 0.08), Vector3(x, h / 2, 0.03), Huis.LIJST)
	b.blok(Vector3(w + 0.3, 0.22, 0.1), Vector3(w / 2, h - 0.08, 0.05), Huis.LIJST)
	langdak(b, w, h, nok, diep, dak)
	if verd > 0:
		for x: float in ([w * 0.25, w * 0.75] if w > 5.0 else [w * 0.5]):
			_kapel(n, b, Vector3(x, h + 1.12, -0.42), muur, dak, uit, rng)
	var dx := w / 2
	Huis.deur(n, b, dx, plan.get("deur", Color(0.16, 0.28, 0.24)), uit, rng)
	b.plaat(PackedVector2Array([Vector2(-1.0, 0), Vector2(1.0, 0), Vector2(0, 0.6)]), 0.75, Vector3(dx, 2.72, 0.75), Huis.LIJST)    # afdakje
	for s: float in [-1.0, 1.0]:
		b.kussen(Vector3(1.25, 0.15, 0.85), Vector3(dx + s * 0.52, 3.1, 0.38), Bouwer.VERS, Vector3(0, 0, -s * 0.54), 0.07)
		b.blok(Vector3(0.1, 2.7, 0.1), Vector3(dx + s * 0.9, 1.35, 0.68), Huis.LIJST)
		for q: float in [0.17, 0.83] if w <= 6.6 else [0.13, 0.33, 0.67, 0.87]:
			if (q < 0.5) == (s < 0):
				Huis.raam(n, b, Vector3(w * q, 1.6, 0), Vector2(0.95, 1.3), Vector2(2, 3), uit, rng, true, [1, 3, 4][rng.randi() % 3])
	Huis.schoorsteen(n, b, Vector3(w * 0.62, nok - 0.8, -diep * 0.5), uit)
	Huis.ijspegels(b, w, Vector3(0, h - 0.32, 0.32), rng)
	Huis.sneeuwwal(b, 0.0, w, dx, rng)
	Huis.spullen(b, ["houtstapel", "bank", "ton"][rng.randi() % 3], Vector3(w * 0.17, 0, 0.7), rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w * 0.25, 1.5, 1.3), w])
	uit["gevels"].append([n, Vector3(w * 0.75, 1.5, 1.3), w])


## Droogrek met stokvis.
static func droogrek(n: Node3D) -> void:
	var b := Bouwer.new()
	var hout := [Color(0.42, 0.32, 0.23), Bouwer.BAST, false]
	for x: float in [-1.7, 1.7]:
		for s: float in [-1.0, 1.0]:
			b.balk(Vector3(x, 0, s * 0.85), Vector3(x, 2.1, -s * 0.1), 0.06, hout)
	for z: float in [-0.35, 0.35]:
		b.balk(Vector3(-2.0, 1.45, z), Vector3(2.0, 1.45, z), 0.045, hout)
		for i in 13:
			var p := Vector3(-1.6 + i * 0.27, 1.45, z)
			b.balk(p, p - Vector3(0.02, 0.55, 0), 0.05, [Color(0.60, 0.53, 0.42), 0, false], 0.09, 6)
			b.balk(p - Vector3(0.02, 0.55, 0), p - Vector3(0.02, 0.68, 0), 0.08, [Color(0.48, 0.42, 0.34), 0, false], 0.02, 6)
	b.balk(Vector3(-2.0, 2.05, 0), Vector3(2.0, 2.05, 0), 0.06, hout)
	b.balk(Vector3(-1.9, 2.13, 0), Vector3(1.9, 2.13, 0), 0.06, Bouwer.VERS)
	b.klaar(n)


# --- Victoriaans ---------------------------------------------------------------------------------------

## Engels rijtjeshuis met een erker over twee verdiepingen, dakkapellen en een smeedijzeren hek.
static func rijtjeshuis(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := _toeval(plan)
	var w: float = plan.get("breedte", 5.2)
	var diep := 6.0
	var h := 6.2
	var nok := h + 2.5
	var muur := [plan.get("muur", Color(0.44, 0.23, 0.16)), Bouwer.EFFEN if plan.get("pleister", false) else Bouwer.BAKSTEEN, false]
	var dak := [Color(0.23, 0.24, 0.27), Bouwer.PANNEN, false]
	b.blok(Vector3(w, h, diep), Vector3(w / 2, h / 2, -diep / 2), muur)
	_zijgevels(b, w, h, nok, diep, muur)
	langdak(b, w - 0.3, h, nok, diep, dak, 0.25, 0.95, 0.15)
	b.blok(Vector3(w, 0.26, 0.3), Vector3(w / 2, h - 0.05, 0.08), Huis.LIJST)
	for i in int(w / 0.36):
		b.blok(Vector3(0.12, 0.16, 0.18), Vector3(0.2 + i * 0.36, h - 0.26, 0.08), Huis.LIJST)
	b.blok(Vector3(w, 0.12, 0.1), Vector3(w / 2, 3.2, 0.03), Huis.LIJST)
	var links: bool = plan.get("links", true)
	var ex := w - 1.55 if links else 1.55
	var dx := 0.95 if links else w - 0.95
	# erker: middenvlak en twee schuine zijden
	var ed := 0.72
	for q: Array in [[0.0, 3.05], [3.2, 2.75]]:
		var y: float = q[0]
		var eh: float = q[1]
		b.basis_xf = Bouwer.xf(Vector3(ex, y, 0), Vector3(PI / 2, 0, 0))
		b.basis_xf = Transform3D.IDENTITY
		b.blok(Vector3(1.5, eh, ed), Vector3(ex, y + eh / 2, ed / 2), Huis.LIJST if y > 0 or plan.get("pleister", false) else muur)
		for s: float in [-1.0, 1.0]:
			b.blok(Vector3(0.95, eh, 0.12), Vector3(ex + s * 1.04, y + eh / 2, ed / 2 - 0.02), Huis.LIJST, Vector3(0, s * 0.80, 0))
			b.blok(Vector3(0.09, eh, 0.09), Vector3(ex + s * 0.74, y + eh / 2, ed + 0.03), Huis.LIJST)
		Huis.raam(n, b, Vector3(ex, y + 1.55, ed), Vector2(1.18, 1.6), Vector2(2, 3), uit, rng, y == 0.0, 1 + rng.randi() % 3)
		b.blok(Vector3(2.5, 0.14, ed + 0.3), Vector3(ex, y + eh + 0.04, ed / 2), Huis.LIJST)
	b.sneeuwdek(Vector3(2.5, 0.3, ed + 0.4), Vector3(ex, 6.2, ed / 2 + 0.05), Vector3(0.12, 0, 0), 0.06)
	Huis.strek = [(muur[0] as Color).lerp(Color(0.72, 0.60, 0.44), 0.5), 0, false]
	Huis.raam(n, b, Vector3(dx, 4.65, 0), Vector2(0.88, 1.5), Vector2(2, 3), uit, rng)
	Huis.strek = []
	Huis.deur(n, b, dx, plan.get("deur", Color(0.12, 0.22, 0.17)), uit, rng)
	for s: float in [-1.0, 1.0]:
		b.cil(0.1, 0.09, 2.6, Vector3(dx + s * 0.75, 0, 0.32), Huis.LIJST, 10)
	b.blok(Vector3(1.9, 0.2, 0.7), Vector3(dx, 2.72, 0.25), Huis.LIJST)
	b.kussen(Vector3(1.9, 0.2, 0.7), Vector3(dx, 2.9, 0.27), Bouwer.VERS, Vector3.ZERO, 0.09)
	for x: float in [w * 0.28, w * 0.72]:
		_kapel(n, b, Vector3(x, h + 1.12, -0.42), Huis.LIJST, dak, uit, rng)
	for x: float in [0.35, w - 0.35]:                          # dubbele schoorstenen met potten
		b.blok(Vector3(0.62, 2.0, 1.3), Vector3(x, nok + 0.1, -diep / 2), [Color(0.42, 0.22, 0.15), Bouwer.BAKSTEEN, false])
		b.blok(Vector3(0.75, 0.16, 1.45), Vector3(x, nok + 1.1, -diep / 2), Huis.LIJST)
		b.kussen(Vector3(0.7, 0.16, 1.4), Vector3(x, nok + 1.24, -diep / 2), Bouwer.VERS, Vector3.ZERO, 0.07)
		for z: float in [-0.4, 0.0, 0.4]:
			b.cil(0.13, 0.1, 0.4, Vector3(x, nok + 1.2, z - diep / 2), [Color(0.55, 0.30, 0.18), 0, false], 9)
	uit["schoorstenen"].append(n.to_global(Vector3(0.35, nok + 1.6, -diep / 2)))
	var x := 0.1 if not links else 1.9                          # hekje voor de erker
	var x2 := w - 1.9 if not links else w - 0.1
	while x < x2:
		b.balk(Vector3(x, 0, 1.25), Vector3(x, 0.92, 1.25), 0.018, Bouwer.ZWART)
		b.bol(0.035, Vector3(x, 0.95, 1.25), Bouwer.ZWART)
		x += 0.17
	b.blok(Vector3(x2 - (0.1 if not links else 1.9), 0.04, 0.04), Vector3((x2 + (0.1 if not links else 1.9)) / 2, 0.8, 1.25), Bouwer.ZWART)
	_guirlande(n, b, Vector3(ex - 1.15, 3.0, ed + 0.2), Vector3(ex + 1.15, 3.0, ed + 0.2), 0.14, uit)
	Huis.deurlamp(n, b, dx + (1.0 if links else -1.0), uit)
	Huis.sneeuwwal(b, 0.0, w, dx, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(ex, 1.6, 1.9), w])


## Vierkante Engelse kerktoren met kantelen en pinakels. Geeft de wijzers terug.
static func engelse_kerk(n: Node3D, uit: Dictionary) -> Dictionary:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var steen := [Color(0.50, 0.46, 0.39), Bouwer.EFFEN, false]
	var licht := [Color(0.62, 0.57, 0.48), Bouwer.EFFEN, true]
	b.blok(Vector3(4.4, 14.0, 4.4), Vector3(2.2, 7.0, -2.2), steen)
	for y: float in [4.2, 8.6, 13.6]:
		b.blok(Vector3(4.8, 0.24, 4.8), Vector3(2.2, y, -2.2), licht)
	for sx: float in [0.05, 4.35]:
		b.blok(Vector3(0.65, 12.2, 0.75), Vector3(sx, 6.1, 0.0), steen)
		b.kussen(Vector3(0.7, 0.25, 0.8), Vector3(sx, 12.3, 0.02), Bouwer.VERS, Vector3(0.3, 0, 0), 0.1)
		for z: float in [0.0, -4.35]:
			b.cil(0.34, 0.30, 1.5, Vector3(sx, 13.9, z), licht, 4, Vector3(0, PI / 4, 0))
			b.cil(0.40, 0.0, 1.7, Vector3(sx, 15.4, z), licht, 4, Vector3(0, PI / 4, 0))
			b.kussen(Vector3(0.5, 0.18, 0.5), Vector3(sx, 15.42, z + 0.05), Bouwer.VERS, Vector3.ZERO, 0.08)
	for i in 5:
		b.blok(Vector3(0.5, 0.7, 0.35), Vector3(0.55 + i * 0.82, 14.25, -0.1), licht)
		b.kussen(Vector3(0.55, 0.18, 0.4), Vector3(0.55 + i * 0.82, 14.68, -0.1), Bouwer.VERS, Vector3.ZERO, 0.08)
	for x: float in [1.4, 3.0]:
		Huis.boograam(n, b, Vector3(x, 9.4, 0), 0.85, 3.4, uit, rng)
	Huis.boograam(n, b, Vector3(2.2, 1.0, 0), 1.3, 2.9, uit, rng)
	var wijzers := Gebouwen._wijzerplaat(n, b, Vector3(2.2, 6.6, 0.02), 1.05)
	# schip
	b.blok(Vector3(7.5, 5.0, 5.0), Vector3(8.1, 2.5, -3.0), steen)
	langdak(b, 7.5, 5.0, 8.2, 5.0, [Color(0.25, 0.26, 0.29), Bouwer.PANNEN, false], 0.3, 0.95, 4.35, -0.5)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(2.2, 7.2, 2.6), 4.0])
	return wijzers


static func muziektent(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var r := 2.5
	var ijzer := [Color(0.10, 0.20, 0.16), Bouwer.METAAL, true]
	b.cil(r + 0.35, r + 0.3, 0.35, Vector3.ZERO, [Color(0.46, 0.42, 0.37), 0, true], 8, Vector3(0, PI / 8, 0))
	b.cil(r + 0.1, r + 0.1, 0.35, Vector3(0, 0.35, 0), [Color(0.40, 0.25, 0.15), Bouwer.PLANKEN, false], 8, Vector3(0, PI / 8, 0))
	b.blok(Vector3(1.5, 0.3, 0.6), Vector3(0, 0.15, r + 0.45), [Color(0.46, 0.42, 0.37), 0, true])
	for i in 8:
		var a := i * TAU / 8 + PI / 8
		var a2 := a + TAU / 8
		var p := Vector3(cos(a) * r, 0.7, sin(a) * r)
		var q := Vector3(cos(a2) * r, 0.7, sin(a2) * r)
		b.draai(PackedVector2Array([Vector2(0.11, 0), Vector2(0.07, 0.25), Vector2(0.055, 2.3), Vector2(0.12, 2.55)]), p, ijzer, 9)
		for k in 2:                                            # krullen onder de dakrand
			var h: Vector3 = [q - p, p - q][k].normalized()
			var c: Vector3 = [p, q][k]
			b.balk(c + Vector3(0, 1.9, 0), c + h * 0.35 + Vector3(0, 2.3, 0), 0.025, ijzer)
			b.balk(c + h * 0.35 + Vector3(0, 2.3, 0), c + h * 0.75 + Vector3(0, 2.45, 0), 0.025, ijzer)
			b.cil(0.11, 0.11, 0.03, c + h * 0.2 + Vector3(0, 2.32, 0), ijzer, 10, Vector3(PI / 2, 0, 0))
		b.balk(p + Vector3(0, 2.52, 0), q + Vector3(0, 2.52, 0), 0.06, ijzer)
		if i != 1:                                             # voorkant blijft open
			b.balk(p + Vector3(0, 0.85, 0), q + Vector3(0, 0.85, 0), 0.04, ijzer)
			b.balk(p + Vector3(0, 0.12, 0), q + Vector3(0, 0.12, 0), 0.03, ijzer)
			for k in 11:
				var m := p.lerp(q, (k + 0.5) / 11.0)
				b.balk(m + Vector3(0, 0.12, 0), m + Vector3(0, 0.85, 0), 0.013, ijzer)
		_guirlande(n, b, p * Vector3(1.08, 1, 1.08) + Vector3(0, 2.55, 0), q * Vector3(1.08, 1, 1.08) + Vector3(0, 2.55, 0), 0.14, uit)
	b.draai(PackedVector2Array([Vector2(r + 0.4, 3.25), Vector2(1.7, 3.95), Vector2(0.8, 4.7), Vector2(0.35, 5.0)]), Vector3.ZERO, [Color(0.18, 0.30, 0.25), Bouwer.METAAL, false], 8, true, Vector3(0, PI / 8, 0))
	b.draai(PackedVector2Array([Vector2(r + 0.25, 3.30), Vector2(r + 0.18, 3.48), Vector2(1.7, 4.12), Vector2(0.8, 4.86), Vector2(0.2, 5.15), Vector2(0, 5.15)]), Vector3.ZERO, Bouwer.VERS, 8, false, Vector3(0, PI / 8, 0))
	b.draai(PackedVector2Array([Vector2(0.2, 5.05), Vector2(0.1, 5.4), Vector2(0.2, 5.6), Vector2(0.03, 5.9), Vector2(0, 6.4)]), Vector3.ZERO, Bouwer.GOUD, 10)
	b.klaar(n)
	Huis.lamp(n, Vector3(0, 2.7, 0), Color(1.0, 0.74, 0.42), 2.6, 5.5)


static func brievenbus(n: Node3D) -> void:
	var b := Bouwer.new()
	var rood := [Color(0.62, 0.05, 0.04), Bouwer.METAAL, false]
	b.draai(PackedVector2Array([Vector2(0.36, 0), Vector2(0.36, 0.16), Vector2(0.30, 0.2), Vector2(0.30, 1.42), Vector2(0.38, 1.46), Vector2(0.38, 1.56), Vector2(0.24, 1.68), Vector2(0, 1.74)]), Vector3.ZERO, rood, 18)
	b.blok(Vector3(0.3, 0.05, 0.06), Vector3(0, 1.28, 0.29), Bouwer.ZWART)
	b.blok(Vector3(0.24, 0.2, 0.03), Vector3(0, 1.0, 0.30), Bouwer.WIT)
	b.kussen(Vector3(0.66, 0.22, 0.66), Vector3(0, 1.74, 0), Bouwer.VERS, Vector3.ZERO, 0.1)
	b.klaar(n)


## Handkar met gepofte kastanjes.
static func kastanjekar(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var hout := [Color(0.42, 0.13, 0.09), Bouwer.PLANKEN, false]
	b.blok(Vector3(2.0, 0.6, 1.0), Vector3(0, 0.95, 0), hout)
	b.blok(Vector3(2.15, 0.08, 1.15), Vector3(0, 1.27, 0), Bouwer.GOUD)
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.45, 0.45]:
			b.balk(Vector3(x, 1.25, z), Vector3(x, 2.35, z), 0.035, Bouwer.GOUD)
	for i in 8:
		b.blok(Vector3(0.29, 0.06, 1.5), Vector3(-1.02 + i * 0.29, 2.42, 0), [Color(0.55, 0.10, 0.08) if i % 2 == 0 else Color(0.82, 0.77, 0.66), 0, false])
		b.blok(Vector3(0.29, 0.2, 0.03), Vector3(-1.02 + i * 0.29, 2.3, 0.75), [Color(0.55, 0.10, 0.08) if i % 2 == 0 else Color(0.82, 0.77, 0.66), 0, false])
	b.sneeuwdek(Vector3(2.4, 0.26, 1.5), Vector3(0, 2.56, 0), Vector3.ZERO, 0.06)
	for z: float in [-0.56, 0.56]:
		preload("res://plein.gd").wiel(b, Vector3(-0.35, 0.55, z), 0.55)
	for z: float in [-0.4, 0.4]:
		b.balk(Vector3(1.0, 0.95, z), Vector3(1.75, 1.05, z), 0.035, Bouwer.HOUT)
		b.balk(Vector3(0.8, 0.8, z), Vector3(0.85, 0, z), 0.04, Bouwer.HOUT)
	b.cil(0.34, 0.40, 0.32, Vector3(-0.45, 1.3, 0.1), Bouwer.ZWART, 14)
	b.cil(0.35, 0.35, 0.03, Vector3(-0.45, 1.60, 0.1), [Color(1.0, 0.40, 0.10), Bouwer.LICHT, false], 14)
	for i in 14:
		b.bol(0.065, Vector3(-0.45 + cos(i * 2.4) * 0.07 * sqrt(i), 1.66, 0.1 + sin(i * 2.4) * 0.07 * sqrt(i)), [Color(0.28, 0.13, 0.06), 0, false])
	for i in 4:
		b.cil(0.08, 0.1, 0.26, Vector3(0.25 + i * 0.2, 1.3, 0.25), [Color(0.78, 0.70, 0.54), 0, false], 8)
	b.klaar(n)
	Huis.lamp(n, Vector3(-0.2, 2.0, 0.7), Color(1.0, 0.62, 0.28), 2.4, 4.2)
	uit["rook"].append(n.to_global(Vector3(-0.45, 1.8, 0.1)))


# --- peperkoek en Noordpool ----------------------------------------------------------------------------

## Zuurstok: wit met een rode spiraal, met of zonder kromme bovenkant.
static func zuurstok(b: Bouwer, p: Vector3, h: float, r: float, haak := 0.0, kleur := Color(0.70, 0.06, 0.05)) -> void:
	var wit := [Color(0.90, 0.87, 0.82), 0, false]
	var rood := [kleur, 0, false]
	b.cil(r, r, h, p, wit, 14)
	var stappen := int(h / (r * 0.42))
	for i in stappen:
		var a := i * 0.62
		var a2 := (i + 1) * 0.62
		b.balk(p + Vector3(cos(a) * r * 0.93, h * i / stappen, sin(a) * r * 0.93), p + Vector3(cos(a2) * r * 0.93, h * (i + 1) / stappen, sin(a2) * r * 0.93), r * 0.36, rood)
	if haak != 0.0:
		var m := p + Vector3(haak, h, 0)
		for i in 12:
			var a := PI - i * PI * 1.1 / 12
			var a2 := PI - (i + 1) * PI * 1.1 / 12
			b.balk(m + Vector3(cos(a) * haak, sin(a) * absf(haak), 0), m + Vector3(cos(a2) * haak, sin(a2) * absf(haak), 0), r, rood if i % 2 else wit, -1.0, 12)
	else:
		b.bol(r * 1.5, p + Vector3(0, h + r, 0), Bouwer.GOUD)


static func lolly(b: Bouwer, p: Vector3, h: float, r: float, kleur: Color) -> void:
	b.cil(0.05, 0.05, h, p, [Color(0.88, 0.85, 0.80), 0, false], 8)
	var m := p + Vector3(0, h + r * 0.8, 0)
	b.kussen(Vector3(r * 2, r * 2, 0.2), m, [Color(0.90, 0.86, 0.80), 0, false], Vector3.ZERO, 0.1)
	b.cil(r, r, 0.24, m - Vector3(0, 0, 0.12), [Color(0.90, 0.86, 0.80), 0, false], 24, Vector3(PI / 2, 0, 0))
	for i in 46:                                               # krul
		var t := i / 46.0
		var t2 := (i + 1) / 46.0
		b.balk(m + Vector3(cos(t * 17.0) * r * t, sin(t * 17.0) * r * t, 0.12), m + Vector3(cos(t2 * 17.0) * r * t2, sin(t2 * 17.0) * r * t2, 0.12), r * 0.09, [kleur, 0, false])
	b.kussen(Vector3(r * 1.3, 0.14, 0.26), m + Vector3(0, r * 0.98, 0), Bouwer.VERS, Vector3.ZERO, 0.06)


## Peperkoekhuis met glazuur, dropjes en zuurstokken.
static func peperkoek(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := _toeval(plan)
	var w: float = plan.get("breedte", 5.4)
	var diep := 6.0
	var h: float = plan.get("hoogte", 3.6)
	var nok := h + w * 0.86
	var koek := [_lichter(plan.get("koek", Color(0.47, 0.25, 0.11)), 1.45), Bouwer.EFFEN, false]
	b.blok(Vector3(w, h, diep), Vector3(w / 2, h / 2, -diep / 2 - 0.05), koek)
	b.plaat(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(w / 2, nok), Vector2(0, h)]), 0.3, Vector3.ZERO, koek)
	Gebouwen._dak(b, w, h, nok, 0.55, diep + 0.6, 0.7, 0.26, [(koek[0] as Color).darkened(0.2), 0, false], rng, 0.98)
	b.kussen(Vector3(0.8, 0.34, diep + 0.5), Vector3(w / 2, nok + 0.26, -diep / 2 + 0.25), Bouwer.VERS, Vector3.ZERO, 0.16)
	var hoek := atan2(nok - h, w / 2)
	for s: float in [-1.0, 1.0]:                               # druipend glazuur en dropjes langs de dakrand
		var a := Vector3(w / 2, nok + 0.08, 0.58)
		var e := Vector3(w / 2 + s * (w / 2 + cos(hoek) * 0.66), h - sin(hoek) * 0.66 + 0.08, 0.58)
		b.balk(a, e, 0.15, GLAZUUR, -1.0, 9)
		var aantal := int(a.distance_to(e) / 0.32)
		for i in aantal:
			var p := a.lerp(e, (i + 0.6) / aantal)
			b.bol(0.15, p - Vector3(0, 0.15, 0), GLAZUUR, Vector3(0.85, rng.randf_range(0.9, 1.7), 0.7))
			if i % 2 == 0:
				b.bol(0.135, p + Vector3(s * 0.05, 0.12, 0.06), [SNOEP[(i / 2 + int(s) + 1) % 5], Bouwer.METAAL, false])
			uit["lampjes"].append([n.to_global(p + Vector3(0, -0.02, 0.17)), WARM, null])
		zuurstok(b, Vector3(w / 2 + s * (w / 2 - 0.12), 0, 0.2), h - 0.1, 0.14)
	b.balk(Vector3(0.1, h, 0.06), Vector3(w - 0.1, h, 0.06), 0.09, GLAZUUR)
	for i in int(w / 0.3):                                     # guirlande van glazuur
		var x := 0.2 + i * 0.3
		b.balk(Vector3(x, h - 0.06, 0.06), Vector3(x + 0.15, h - 0.32, 0.06), 0.035, GLAZUUR)
		b.balk(Vector3(x + 0.15, h - 0.32, 0.06), Vector3(x + 0.3, h - 0.06, 0.06), 0.035, GLAZUUR)
	# hart of pepermuntje in de top
	var top := Vector3(w / 2, h + (nok - h) * 0.62, 0.06)
	b.cil(0.40, 0.40, 0.12, top, [Color(0.90, 0.87, 0.82), 0, false], 24, Vector3(PI / 2, 0, 0))
	for i in 6:
		b.blok(Vector3(0.15, 0.32, 0.05), top + Vector3(cos(i * TAU / 6) * 0.2, sin(i * TAU / 6) * 0.2, 0.12), [Color(0.70, 0.06, 0.05), 0, false], Vector3(0, 0, i * TAU / 6 + PI / 2 - 0.35))
	Huis.raam(n, b, Vector3(w / 2, h + (nok - h) * 0.24, 0), Vector2(0.85, 0.95), Vector2(2, 2), uit, rng)
	# deur met een boog van snoepjes
	Huis.deur(n, b, w / 2, plan.get("deur", Color(0.36, 0.12, 0.07)), uit, rng)
	for i in 15:
		var a := PI * i / 14.0
		b.bol(0.12, Vector3(w / 2 + cos(a) * 0.92, 2.05 + sin(a) * 0.86, 0.12), [SNOEP[i % 5], Bouwer.METAAL, false])
	for s: float in [-1.0, 1.0]:
		var x := w / 2 + s * w * 0.32
		Huis.raam(n, b, Vector3(x, 1.65, 0), Vector2(0.85, 1.15), Vector2(2, 3), uit, rng, true, 1 + rng.randi() % 3)
		for i in 9:                                            # krullen van glazuur onder en boven het raam
			b.bol(0.075, Vector3(x - 0.56 + i * 0.14, 2.42 + 0.10 * sin(i * PI / 8.0), 0.08), GLAZUUR)
		for q: float in [-0.42, 0.0, 0.42]:
			b.bol(0.12, Vector3(x + q, 0.72, 0.08), [SNOEP[int(absf(q) * 5.0) + (1 if s > 0 else 0)], Bouwer.METAAL, false], Vector3(1, 1, 0.7))
	for i in int(w / 0.36):                                    # dropjes langs de voet
		if absf(0.2 + i * 0.36 - w / 2) > 0.9:
			b.bol(0.17, Vector3(0.2 + i * 0.36, 0.14, 0.28), [SNOEP[(i * 2) % 5], 0, true], Vector3(1, 1.15, 1))
	Huis.schoorsteen(n, b, Vector3(w * 0.76, nok - 2.0, -diep * 0.4), uit)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w * 0.25, 1.5, 1.4), w])
	uit["gevels"].append([n, Vector3(w * 0.75, 1.5, 1.4), w])


## Een poort van twee zuurstokken.
static func zuurstokpoort(n: Node3D, br: float) -> void:
	var b := Bouwer.new()
	zuurstok(b, Vector3(-br / 2, 0, 0), 2.6, 0.16, br / 4)
	zuurstok(b, Vector3(br / 2, 0, 0), 2.6, 0.16, -br / 4)
	b.blok(Vector3(0.5, 0.2, 0.12), Vector3(0, 2.75, 0.12), [Color(0.60, 0.07, 0.06), 0, false])
	b.bol(0.14, Vector3(0, 2.75, 0.18), Bouwer.GOUD)
	b.klaar(n)


static func cadeaus(n: Node3D, aantal: int, zaad: int) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = zaad
	for i in aantal:
		var m := Vector3(rng.randf_range(0.4, 0.75), rng.randf_range(0.3, 0.6), rng.randf_range(0.4, 0.7))
		var a := i * 2.4
		var laag := 0.0 if i < aantal * 0.65 else 0.48
		var p := Vector3(cos(a) * 0.36 * sqrt(i), laag + m.y / 2, sin(a) * 0.28 * sqrt(i)) if laag == 0.0 else Vector3(cos(a) * 0.35, laag + m.y / 2, sin(a) * 0.3)
		var d := Vector3(0, rng.randf_range(-0.6, 0.6), 0)
		var lint := [[Color(0.80, 0.62, 0.22), Color(0.85, 0.82, 0.76)][i % 2], 0, false]
		b.blok(m, p, [SNOEP[i % 4], 0, false], d)
		b.blok(Vector3(0.09, m.y + 0.02, m.z + 0.02), p, lint, d)
		b.blok(Vector3(m.x + 0.02, m.y + 0.02, 0.09), p, lint, d)
		for s: float in [-1.0, 1.0]:
			b.bol(0.1, p + Vector3(s * 0.09, m.y / 2 + 0.06, 0), lint, Vector3(1.2, 0.7, 0.5))
	b.klaar(n)


## De werkplaats van de Kerstman: rood hout, rood dak, brede ramen en een poort met zuurstokken.
static func werkplaats(n: Node3D, uit: Dictionary) -> Dictionary:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var w := 13.0
	var diep := 7.0
	var h := 4.0
	var nok := 8.4
	var muur := [Color(0.50, 0.10, 0.07), Bouwer.PLANKEN, false]
	var dak := [Color(0.58, 0.09, 0.06), Bouwer.PANNEN, false]
	b.blok(Vector3(w, h, diep), Vector3(w / 2, h / 2, -diep / 2), muur)
	_zijgevels(b, w, h, nok, diep, muur)
	langdak(b, w, h, nok, diep, dak, 0.7, 0.70)
	b.blok(Vector3(w + 0.2, 0.5, 0.14), Vector3(w / 2, 0.25, 0.03), [Color(0.42, 0.40, 0.38), 0, false])
	for x: float in [0.12, 4.2, 8.8, w - 0.12]:
		b.blok(Vector3(0.24, h, 0.1), Vector3(x, h / 2, 0.04), Huis.LIJST)
	b.blok(Vector3(w + 0.4, 0.26, 0.14), Vector3(w / 2, h - 0.1, 0.07), Huis.LIJST)
	# voorgevel in het midden
	var c := w / 2
	b.blok(Vector3(4.6, 4.6, 2.6), Vector3(c, 2.3, -0.4), muur)
	b.plaat(PackedVector2Array([Vector2(c - 2.3, 4.6), Vector2(c + 2.3, 4.6), Vector2(c, 8.3)]), 0.4, Vector3(0, 0, 0.9), muur)
	b.basis_xf = Bouwer.xf(Vector3(c - 2.3, 0, 0))
	Gebouwen._dak(b, 4.6, 4.6, 8.3, 1.45, 5.4, 0.7, 0.2, dak, rng, 0.72)
	b.basis_xf = Transform3D.IDENTITY
	b.kussen(Vector3(0.8, 0.34, 5.2), Vector3(c, 8.56, -1.2), Bouwer.VERS, Vector3.ZERO, 0.16)
	for s: float in [-1.0, 1.0]:
		b.balk(Vector3(c, 8.3, 1.48), Vector3(c + s * 2.75, 3.98, 1.48), 0.13, Huis.LIJST)
		for i in 9:
			uit["lampjes"].append([n.to_global(Vector3(c, 8.2, 1.62).lerp(Vector3(c + s * 2.75, 3.9, 1.62), (i + 0.5) / 9.0)), Huis.LAMPKLEUREN[i % 5], null])
		zuurstok(b, Vector3(c + s * 2.05, 0, 1.5), 3.4, 0.17)
	b.blok(Vector3(4.7, 0.2, 0.3), Vector3(c, 4.6, 0.95), Huis.LIJST)
	var wijzers := Gebouwen._wijzerplaat(n, b, Vector3(c, 6.35, 0.92), 0.72)
	b.blok(Vector3(3.0, 0.62, 0.12), Vector3(c, 3.72, 0.98), [Color(0.13, 0.27, 0.16), 0, true])      # uithangbord met sterren
	for i in 5:
		b.bol(0.13, Vector3(c - 1.2 + i * 0.6, 3.72, 1.06), Bouwer.GOUD, Vector3(1, 1, 0.5))
	b.basis_xf = Bouwer.xf(Vector3(0, 0, 0.9))
	b.blok(Vector3(2.5, 2.9, 0.12), Vector3(c, 1.45, 0.03), Huis.LIJST)
	for s: float in [-1.0, 1.0]:
		b.blok(Vector3(1.08, 2.6, 0.1), Vector3(c + s * 0.57, 1.3, 0.09), [Color(0.12, 0.30, 0.17), Bouwer.PLANKEN, false])
		b.balk(Vector3(c + s * 0.1, 0.4, 0.16), Vector3(c + s * 1.0, 2.2, 0.16), 0.05, Huis.LIJST)
		for i in 10:
			var a := i * TAU / 10
			b.bol(0.09, Vector3(c + s * 0.57 + cos(a) * 0.27, 1.75 + sin(a) * 0.27, 0.2), GROEN if i % 3 else [Color(0.62, 0.08, 0.06), 0, false])
	b.basis_xf = Transform3D.IDENTITY
	uit["deuren"].append(n.to_global(Vector3(c, 0, 1.6)))
	for x: float in [1.2, 3.05, w - 3.05, w - 1.2]:
		Huis.raam(n, b, Vector3(x, 1.9, 0), Vector2(1.35, 1.6), Vector2(3, 3), uit, rng, true, [2, 1, 2, 3][int(x) % 4])
		b.blok(Vector3(1.6, 0.24, 0.3), Vector3(x, 0.92, 0.2), [Color(0.13, 0.27, 0.16), 0, false])
		for k in 7:
			b.bol(0.13, Vector3(x - 0.62 + k * 0.205, 1.08, 0.22), GROEN if k % 3 else [Color(0.62, 0.08, 0.06), 0, false])
	_guirlande(n, b, Vector3(0.3, 3.55, 0.4), Vector3(4.1, 3.55, 0.4), 0.3, uit)
	_guirlande(n, b, Vector3(w - 4.1, 3.55, 0.4), Vector3(w - 0.3, 3.55, 0.4), 0.3, uit)
	for x: float in [2.1, w - 2.1]:
		_kapel(n, b, Vector3(x, h + 1.25, -0.55), muur, dak, uit, rng)
	Huis.schoorsteen(n, b, Vector3(2.0, nok - 0.9, -diep * 0.55), uit)
	Huis.schoorsteen(n, b, Vector3(w - 2.6, nok - 0.7, -diep * 0.5), uit)
	Huis.ijspegels(b, 3.8, Vector3(0.1, h - 0.5, 0.52), rng)
	Huis.ijspegels(b, 3.8, Vector3(w - 3.9, h - 0.5, 0.52), rng)
	Huis.sneeuwwal(b, 0.0, 4.0, -9.0, rng)
	Huis.sneeuwwal(b, w - 4.0, w, -9.0, rng)
	b.klaar(n)
	for x: float in [2.1, w - 2.1]:
		uit["gevels"].append([n, Vector3(x, 1.8, 1.5), w])
	uit["gevels"].append([n, Vector3(c, 3.0, 2.8), w])
	return wijzers


## Elfenhuisje: smal en steil, met een scheve punt en een gekleurd dak.
static func elfenhuis(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := _toeval(plan)
	var w: float = plan.get("breedte", 4.2)
	var diep := 5.0
	var h := 2.9
	var nok := h + w * 1.12
	var muur := [plan.get("muur", Color(0.72, 0.63, 0.47)), 0, false]
	var hout := [Color(0.27, 0.15, 0.08), Bouwer.PLANKEN, false]
	var dak := [plan.get("dak", Color(0.14, 0.34, 0.18)), Bouwer.PANNEN, false]
	b.blok(Vector3(w, h, diep), Vector3(w / 2, h / 2, -diep / 2 - 0.05), muur)
	b.plaat(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(w / 2, nok), Vector2(0, h)]), 0.3, Vector3.ZERO, muur)
	Gebouwen._dak(b, w, h, nok, 0.7, diep + 0.9, 0.75, 0.22, dak, rng, 0.81)
	b.kussen(Vector3(0.7, 0.32, diep + 0.8), Vector3(w / 2, nok + 0.25, -diep / 2 + 0.3), Bouwer.VERS, Vector3.ZERO, 0.15)
	var hoek := atan2(nok - h, w / 2)
	for s: float in [-1.0, 1.0]:
		var e := Vector3(w / 2 + s * (w / 2 + cos(hoek) * 0.72), h - sin(hoek) * 0.72, 0.72)
		b.balk(Vector3(w / 2, nok, 0.72), e, 0.12, Huis.LIJST)
		b.cil(0.16, 0.16, 0.1, e + Vector3(s * 0.14, 0.1, -0.05), Huis.LIJST, 12, Vector3(PI / 2, 0, 0))       # omgekrulde goot
		b.blok(Vector3(0.18, h, 0.08), Vector3(w / 2 + s * (w / 2 - 0.09), h / 2, 0.04), hout)
		b.blok(Vector3(0.13, 1.5, 0.07), Vector3(w / 2 + s * w * 0.28, h + 0.62, 0.03), hout, Vector3(0, 0, s * 0.5))
		for i in 7:
			uit["lampjes"].append([n.to_global(Vector3(w / 2, nok - 0.1, 0.86).lerp(e + Vector3(0, 0, 0.14), (i + 0.5) / 7.0)), Huis.LAMPKLEUREN[i % 5], null])
	b.blok(Vector3(w, 0.17, 0.09), Vector3(w / 2, h, 0.04), hout)
	# kromme punt met een belletje
	var p := Vector3(w / 2, nok, 0.4)
	for q: Array in [[Vector3(0, 0, 0), Vector3(0.05, 0.7, 0.1), 0.2, 0.14], [Vector3(0.05, 0.7, 0.1), Vector3(0.35, 1.15, 0.2), 0.14, 0.07], [Vector3(0.35, 1.15, 0.2), Vector3(0.75, 1.2, 0.25), 0.07, 0.03]]:
		b.balk(p + q[0], p + q[1], q[2], dak, q[3], 10)
	b.bol(0.12, p + Vector3(0.8, 1.12, 0.25), Bouwer.GOUD)
	var links := rng.randf() < 0.5
	var dx := w * (0.30 if links else 0.70)
	Huis.deur(n, b, dx, plan.get("deur", Color(0.50, 0.10, 0.07)), uit, rng)
	Huis.raam(n, b, Vector3(w - dx, 1.5, 0), Vector2(1.0, 1.1), Vector2(2, 2), uit, rng, true, 1 + rng.randi() % 3)
	Huis.raam(n, b, Vector3(w / 2, h + 1.05, 0), Vector2(0.8, 1.0), Vector2(2, 2), uit, rng)
	Huis.schoorsteen(n, b, Vector3(w * 0.78, nok - 2.4, -diep * 0.5), uit)
	Huis.deurlamp(n, b, dx + (0.8 if links else -0.8), uit)
	Huis.sneeuwwal(b, 0.0, w, dx, rng)
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w - dx, 1.5, 1.4), w])


# --- Avercamp --------------------------------------------------------------------------------------------

## Houten ophaalbrug over de volle breedte van het water; ligt langs z, van 0 tot -lengte.
static func ophaalbrug(n: Node3D, lengte: float) -> void:
	var b := Bouwer.new()
	var hout := [Color(0.36, 0.25, 0.17), Bouwer.PLANKEN, true]
	var wit := [Color(0.74, 0.70, 0.61), 0, true]
	b.blok(Vector3(2.3, 0.16, lengte), Vector3(0, 0.62, -lengte / 2), hout)
	b.kussen(Vector3(1.9, 0.12, lengte), Vector3(0, 0.74, -lengte / 2), Bouwer.VERS, Vector3.ZERO, 0.05)
	for i in 5:
		for x: float in [-0.95, 0.95]:
			b.cil(0.13, 0.13, 1.3, Vector3(x, -0.7, -lengte * (i + 0.5) / 5), hout, 9)
	for x: float in [-1.1, 1.1]:
		var i := 0.0
		while i <= lengte:
			b.balk(Vector3(x, 0.65, -i), Vector3(x, 1.6, -i), 0.05, wit)
			i += lengte / 9.0
		for y: float in [1.15, 1.6]:
			b.balk(Vector3(x, y, 0), Vector3(x, y, -lengte), 0.045, wit)
		b.balk(Vector3(x, 1.68, 0), Vector3(x, 1.68, -lengte), 0.05, Bouwer.VERS)
		b.balk(Vector3(x * 1.1, 0.4, -lengte * 0.62), Vector3(x * 1.0, 4.9, -lengte * 0.62), 0.13, wit)            # hameipoort
		b.balk(Vector3(x * 0.8, 5.35, -lengte * 0.62 - 2.6), Vector3(x * 0.8, 4.75, -lengte * 0.62 + 3.0), 0.1, wit)   # balans
		b.balk(Vector3(x * 0.8, 5.42, -lengte * 0.62 - 2.5), Vector3(x * 0.8, 4.86, -lengte * 0.62 + 2.8), 0.08, Bouwer.VERS)
		b.balk(Vector3(x * 0.8, 4.75, -lengte * 0.62 + 2.9), Vector3(x * 0.95, 0.7, -lengte * 0.62 + 2.9), 0.018, Bouwer.ZWART)
	for z: float in [-2.5, 2.9]:
		b.balk(Vector3(-0.9, 5.05 - z * 0.107, -lengte * 0.62 + z), Vector3(0.9, 5.05 - z * 0.107, -lengte * 0.62 + z), 0.1, wit)
	b.balk(Vector3(-1.2, 4.9, -lengte * 0.62), Vector3(1.2, 4.9, -lengte * 0.62), 0.14, wit)
	b.kussen(Vector3(2.5, 0.16, 0.34), Vector3(0, 5.08, -lengte * 0.62), Bouwer.VERS, Vector3.ZERO, 0.07)
	b.klaar(n)


## Vastgevroren tjalk met mast, zeil op de giek en zwaarden.
static func tjalk(n: Node3D, kleur: Color) -> void:
	var b := Bouwer.new()
	var hout := [kleur, Bouwer.PLANKEN, false]
	var rand := [kleur.lightened(0.25), 0, true]
	var vorm := [Vector2(-3.4, 0.25), Vector2(-3.0, 0.85), Vector2(-1.8, 1.15), Vector2(0.0, 1.2), Vector2(1.8, 1.1), Vector2(3.0, 0.8), Vector2(3.5, 0.2)]
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var hoog := 0.75 + 0.35 * pow(absf(i - 2.5) / 2.5, 2.0)
			var hoog2 := 0.75 + 0.35 * pow(absf(i - 1.5) / 2.5, 2.0)
			var a := Vector3(vorm[i].x, hoog, vorm[i].y * s)
			var e := Vector3(vorm[i + 1].x, hoog2, vorm[i + 1].y * s)
			var d := e - a
			for laag in 4:                                     # gangen, naar onderen smaller
				var t := laag / 4.0
				var af := Vector3(0, -0.24 * laag - 0.10, 0)
				var m := (a + e) / 2 + af
				m.z *= 1.0 - t * 0.25
				b.blok(Vector3(Vector2(d.x, d.z).length() + 0.08, 0.26, 0.08), m, [kleur.darkened(0.08 * laag), Bouwer.PLANKEN, false], Vector3(s * 0.25, atan2(-d.z, d.x), 0))
			b.balk(a, e, 0.06, rand)
			b.balk(a + Vector3(0, 0.08, 0), e + Vector3(0, 0.08, 0), 0.05, Bouwer.VERS)
		b.cil(0.5, 0.36, 0.1, Vector3(0.6, 0.35, s * 1.32), hout, 12, Vector3(s * PI / 2, 0, 0))                    # zwaard
	b.blok(Vector3(5.2, 0.1, 1.9), Vector3(-0.1, 0.62, 0), hout)
	b.kussen(Vector3(5.0, 0.18, 1.8), Vector3(-0.1, 0.72, 0), Bouwer.VERS, Vector3.ZERO, 0.08)
	b.blok(Vector3(1.7, 0.7, 1.4), Vector3(-1.6, 1.0, 0), hout)                                                 # roef
	b.sneeuwdek(Vector3(1.9, 0.26, 1.6), Vector3(-1.6, 1.46, 0), Vector3.ZERO, 0.06)
	b.blok(Vector3(0.3, 0.3, 0.04), Vector3(-1.6, 1.02, 0.71), [Color(1.0, 0.66, 0.30), Bouwer.LICHT, false])
	b.balk(Vector3(0.9, 0.6, 0), Vector3(0.9, 7.0, 0), 0.09, [Color(0.45, 0.32, 0.20), Bouwer.BAST, false], 0.05, 9)
	b.balk(Vector3(0.9, 1.9, 0), Vector3(-2.6, 2.3, 0.1), 0.055, rand)
	for i in 9:                                                # opgedoekt zeil
		b.bol(0.2, Vector3(0.6, 2.12, 0).lerp(Vector3(-2.4, 2.48, 0.1), i / 8.0), [Color(0.42, 0.19, 0.12), Bouwer.STOF, true], Vector3(1.3, 0.9, 1.0))
	for q: Array in [[Vector3(3.3, 1.0, 0)], [Vector3(-0.2, 0.8, 1.15)], [Vector3(-0.2, 0.8, -1.15)], [Vector3(-3.2, 1.0, 0)]]:
		b.balk(Vector3(0.9, 6.6, 0), q[0], 0.012, Bouwer.ZWART)
	for i in 3:
		b.blok(Vector3(0.5, 0.11, 0.02), Vector3(0.65, 7.05 - i * 0.11, 0), [[Color(0.62, 0.10, 0.09), Color(0.86, 0.84, 0.78), Color(0.13, 0.22, 0.42)][i], 0, false])
	b.klaar(n)


## De bak van een arrenslee, met glijders en lantaarntjes; de voorkant is +z.
static func arrenslee(b: Bouwer) -> void:
	var rood := [Color(0.50, 0.07, 0.05), Bouwer.METAAL, false]
	var zijkant := PackedVector2Array([Vector2(-1.25, 0.5), Vector2(0.9, 0.5), Vector2(1.35, 0.8), Vector2(1.5, 1.45), Vector2(1.3, 1.5), Vector2(1.0, 1.05), Vector2(0.2, 0.95), Vector2(-0.5, 1.15), Vector2(-1.0, 1.75), Vector2(-1.4, 1.8)])
	for x: float in [-0.68, 0.6]:
		b.plaat(zijkant, 0.08, Vector3(x, 0, 0), rood, Vector3(0, -PI / 2, 0))
		for i in range(4, 9):
			var p := zijkant[i]
			var q := zijkant[i + 1]
			b.balk(Vector3(x + 0.04, p.y, p.x), Vector3(x + 0.04, q.y, q.x), 0.06, Bouwer.GOUD)
	b.blok(Vector3(1.3, 0.1, 2.1), Vector3(0, 0.52, -0.15), rood)
	b.blok(Vector3(1.3, 1.25, 0.1), Vector3(0, 1.15, -1.25), rood, Vector3(-0.12, 0, 0))
	b.blok(Vector3(1.3, 0.7, 0.1), Vector3(0, 0.95, 1.25), rood, Vector3(0.35, 0, 0))
	b.kussen(Vector3(1.2, 0.3, 0.7), Vector3(0, 0.85, -0.75), [Color(0.72, 0.66, 0.55), 0, false], Vector3.ZERO, 0.12)
	b.kussen(Vector3(1.2, 0.25, 0.5), Vector3(0, 0.8, 0.4), [Color(0.72, 0.66, 0.55), 0, false], Vector3.ZERO, 0.1)
	for x: float in [-0.6, 0.6]:
		var punten := [Vector3(x, 0.07, -1.5), Vector3(x, 0.07, 1.5), Vector3(x, 0.25, 1.95), Vector3(x, 0.65, 2.1), Vector3(x, 0.85, 1.9)]
		for i in 4:
			b.balk(punten[i], punten[i + 1], 0.05, Bouwer.GOUD)
		for z: float in [-0.9, 0.8]:
			b.balk(Vector3(x, 0.07, z), Vector3(x, 0.52, z), 0.04, Bouwer.GOUD)
	for x: float in [-0.75, 0.75]:                           # lantaarntjes
		b.blok(Vector3(0.16, 0.26, 0.16), Vector3(x, 1.65, 1.3), [Color(1.0, 0.75, 0.35), Bouwer.LICHT, false])
		b.cil(0.15, 0.02, 0.12, Vector3(x, 1.78, 1.3), Bouwer.ZWART, 4)


## Kampvuur in een ring van stenen; de vlammen zelf zijn live (uit["vlam"]).
static func kampvuur(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var bast := [Color(0.30, 0.20, 0.13), Bouwer.BAST, false]
	for i in 13:
		var a := i * TAU / 13
		b.bol(0.24, Vector3(cos(a) * 1.05, 0.08, sin(a) * 1.05), [Color(0.34, 0.33, 0.33), Bouwer.ROTS, i % 3 == 0], Vector3(1.0, 0.75, 0.8 + 0.3 * (i % 2)))
	b.cil(0.86, 0.80, 0.07, Vector3.ZERO, [Color(0.10, 0.06, 0.05), 0, false], 18)
	for i in 6:                                                # blokken tegen elkaar aan
		var a := i * TAU / 6 + 0.3
		b.balk(Vector3(cos(a) * 0.72, 0.08, sin(a) * 0.72), Vector3(-cos(a) * 0.10, 0.92, -sin(a) * 0.10), 0.10, bast, 0.08, 9)
	for i in 22:                                               # gloeiende kooltjes
		var a := i * 2.4
		var r := 0.13 * sqrt(i)
		b.bol(0.085, Vector3(cos(a) * r, 0.10, sin(a) * r), [Color(1.0, 0.34, 0.08) if i % 3 else Color(1.0, 0.60, 0.20), Bouwer.LICHT, false], Vector3(1, 0.7, 1))
	b.klaar(n)
	var l := Huis.lamp(n, Vector3(0, 1.15, 0), Color(1.0, 0.56, 0.22), 2.9, 11.0)
	l.set_meta("watt", 620.0)
	uit["vuur"].append(l)
	uit["vlam"].append(n.to_global(Vector3(0, 0.25, 0)))
	uit["rook"].append(n.to_global(Vector3(0, 1.7, 0)))


## Een dikke omgezaagde stam om op te zitten.
static func zitstam(n: Node3D, lengte: float) -> void:
	var b := Bouwer.new()
	b.cil(0.27, 0.25, lengte, Vector3(-lengte / 2, 0.24, 0), [Color(0.34, 0.23, 0.15), Bouwer.BAST, false], 12, Vector3(0, 0, -PI / 2))
	for s: float in [-1.0, 1.0]:
		b.cil(0.24, 0.24, 0.02, Vector3(s * (lengte / 2 + 0.005) - 0.01, 0.245, 0), [Color(0.62, 0.46, 0.28), Bouwer.PLANKEN, false], 12, Vector3(0, 0, -PI / 2))
	b.kussen(Vector3(lengte * 0.96, 0.12, 0.34), Vector3(0, 0.49, -0.06), Bouwer.VERS, Vector3.ZERO, 0.055)
	b.klaar(n)


## Heuvel van sneeuw om vanaf te sleeën: hoogte op een plek. van en naar op de grond, hoog = de top.
static func helling_hoogte(p: Vector2, van: Vector2, naar: Vector2, hoog: float) -> float:
	var d := naar - van
	var u := (p - van).dot(d) / d.length_squared()
	var v := absf((p - van).dot(d.orthogonal().normalized()))
	var prof := smoothstep(-0.26, -0.04, u) if u < 0.0 else 1.0 - smoothstep(0.0, 1.0, u * 0.92 + 0.08 * u * u)
	return hoog * prof * (1.0 - smoothstep(1.4, 3.6 + 0.8 * prof, v))


static func helling(n: Node3D, van: Vector2, naar: Vector2, hoog: float) -> void:
	var d := (naar - van).normalized()
	var dwars := d.orthogonal()
	var l := van.distance_to(naar)
	var nu := 90
	var nv := 60
	var ruis := FastNoiseLite.new()
	ruis.frequency = 0.45
	var h := func(p: Vector2) -> float:
		var v := (p - van).dot(dwars)
		var u := (p - van).dot(d) / l
		var y := helling_hoogte(p, van, naar, hoog)
		var spoor := 0.0
		for baan: float in [-0.85, 0.05, 0.95]:            # sporen van de sleetjes
			for s: float in [-0.2, 0.2]:
				spoor += smoothstep(0.13, 0.03, absf(v - baan - s - 0.12 * sin(u * 5.0 + baan))) * smoothstep(-0.05, 0.05, u) * smoothstep(1.1, 0.9, u)
		return y - 0.05 * minf(spoor, 1.0) * minf(1.0, y * 4.0) + 0.09 * ruis.get_noise_2dv(p) * minf(1.0, y) - 0.10 * (1.0 - smoothstep(0.0, 0.25, y))
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in nv + 1:
		for i in nu + 1:
			var p := van + d * lerpf(-0.30, 1.05, float(i) / nu) * l + dwars * lerpf(-4.8, 4.8, float(j) / nv)
			pv.append(Vector3(p.x, h.call(p), p.y))
			var e := 0.06
			pn.append(Vector3(h.call(p - Vector2(e, 0)) - h.call(p + Vector2(e, 0)), 2.0 * e, h.call(p - Vector2(0, e)) - h.call(p + Vector2(0, e))).normalized())
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			Bouwer._drie(pv, idx, a, a + 1, a + nu + 1, Vector3.UP)
			Bouwer._drie(pv, idx, a + 1, a + nu + 2, a + nu + 1, Vector3.UP)
	var b := Bouwer.new()
	b.voeg([pv, pn, idx], Transform3D.IDENTITY, Bouwer.VERS)
	b.klaar(n)


static func sleetje(b: Bouwer, kleur: Color) -> void:
	b.blok(Vector3(0.56, 0.07, 1.05), Vector3(0, 0.27, 0), [Color(0.62, 0.40, 0.22), Bouwer.PLANKEN, false])
	for x: float in [-0.23, 0.23]:
		b.blok(Vector3(0.06, 0.06, 1.15), Vector3(x, 0.05, 0), [kleur, 0, false])
		b.balk(Vector3(x, 0.05, 0.56), Vector3(x, 0.30, 0.78), 0.03, [kleur, 0, false])
		for z: float in [-0.35, 0.35]:
			b.blok(Vector3(0.05, 0.22, 0.05), Vector3(x, 0.16, z), Bouwer.HOUT)


## De grote slee van de Kerstman, volgeladen; de voorkant is +z.
static func kerstslee(n: Node3D) -> void:
	var b := Bouwer.new()
	b.basis_xf = Transform3D(Basis.from_scale(Vector3(1.45, 1.35, 1.40)), Vector3.ZERO)
	arrenslee(b)
	b.basis_xf = Transform3D.IDENTITY
	var zak := [Color(0.46, 0.10, 0.07), Bouwer.STOF, false]
	b.bol(1.0, Vector3(0, 1.85, -1.0), zak, Vector3(0.92, 1.05, 0.72))
	b.bol(0.36, Vector3(0.1, 2.88, -1.0), zak, Vector3(1.0, 0.8, 1.0))
	b.cil(0.27, 0.27, 0.12, Vector3(0.08, 2.66, -1.0), Bouwer.GOUD, 12)
	b.kussen(Vector3(0.9, 0.16, 0.7), Vector3(-0.15, 2.78, -1.2), Bouwer.VERS, Vector3(0.2, 0, 0.35), 0.07)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 15:
		var m := Vector3(rng.randf_range(0.35, 0.62), rng.randf_range(0.3, 0.55), rng.randf_range(0.35, 0.6))
		var p := Vector3(rng.randf_range(-0.65, 0.65), 1.02 + 0.34 * (i / 6) + m.y / 2, rng.randf_range(-0.1, 1.15))
		var dr := Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.7, 0.7), rng.randf_range(-0.15, 0.15))
		var lint := [[Color(0.80, 0.62, 0.22), Color(0.85, 0.82, 0.76)][i % 2], 0, false]
		b.blok(m, p, [SNOEP[i % 5], 0, false], dr)
		b.blok(Vector3(0.09, m.y + 0.02, m.z + 0.02), p, lint, dr)
		b.blok(Vector3(m.x + 0.02, m.y + 0.02, 0.09), p, lint, dr)
	b.klaar(n)


## Paal van de Noordpool: rood-wit met een gouden bol en wegwijzers.
static func poolpaal(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	for i in 9:                                                # sneeuw rond de voet
		var a := i * TAU / 9
		b.bol(0.55, Vector3(cos(a) * 0.55, 0.0, sin(a) * 0.55), Bouwer.VERS, Vector3(1.1, 0.5 + 0.12 * (i % 3), 1.1))
	b.cil(0.62, 0.55, 0.35, Vector3(0, 0.2, 0), Bouwer.VERS, 16)
	zuurstok(b, Vector3.ZERO, 5.0, 0.24)
	b.bol(0.52, Vector3(0, 5.5, 0), [Color(0.86, 0.62, 0.24), Bouwer.METAAL, false])
	b.kussen(Vector3(0.62, 0.2, 0.62), Vector3(0, 5.98, 0), Bouwer.VERS, Vector3.ZERO, 0.09)
	var i := 0
	for q: Array in [[3.9, 0.12, 1.0], [3.35, -0.25, -1.0], [2.8, 0.3, 1.0]]:
		var bord := PackedVector2Array([Vector2(-0.35, -0.2), Vector2(1.25, -0.2), Vector2(1.6, 0.0), Vector2(1.25, 0.2), Vector2(-0.35, 0.2)])
		var draai := Vector3(0, float(q[1]) + (0.0 if q[2] > 0 else PI), 0)
		b.plaat(bord, 0.07, Vector3(0, q[0], 0.26 * float(q[2]) + (0.0 if q[2] > 0 else 0.55)), [[Color(0.60, 0.42, 0.25), Color(0.20, 0.40, 0.24), Color(0.62, 0.14, 0.10)][i], Bouwer.PLANKEN, true], draai)
		i += 1
	b.klaar(n)
	for k in 26:                                               # lampjes om de paal gedraaid
		var a := k * 0.75
		uit["lampjes"].append([n.to_global(Vector3(cos(a) * 0.32, 0.6 + k * 0.165, sin(a) * 0.32)), Huis.LAMPKLEUREN[k % 5], null])


## Laag ijzeren parkhek langs een lijn van punten.
static func parkhek(b: Bouwer, punten: Array) -> void:
	var ijzer := [Color(0.08, 0.13, 0.11), Bouwer.METAAL, false]
	for i in punten.size() - 1:
		var a: Vector3 = punten[i]
		var e: Vector3 = punten[i + 1]
		b.cil(0.06, 0.05, 1.0, a, ijzer, 8)
		b.bol(0.085, a + Vector3(0, 1.05, 0), ijzer)
		for y: float in [0.2, 0.78]:
			b.balk(a + Vector3(0, y, 0), e + Vector3(0, y, 0), 0.028, ijzer)
		b.balk(a + Vector3(0, 0.83, 0), e + Vector3(0, 0.83, 0), 0.04, Bouwer.VERS)
		var st := maxi(2, int(a.distance_to(e) / 0.24))
		for k in range(1, st):
			var p := a.lerp(e, float(k) / st)
			b.balk(p + Vector3(0, 0.1, 0), p + Vector3(0, 0.95, 0), 0.016, ijzer)


## Buxushaagje met een laag sneeuw.
static func haag(b: Bouwer, a: Vector3, e: Vector3) -> void:
	var st := maxi(1, int(a.distance_to(e) / 0.5))
	for i in st + 1:
		var p := a.lerp(e, float(i) / st)
		b.bol(0.42, p + Vector3(0, 0.30, 0), [Color(0.09, 0.19, 0.10), 0, true], Vector3(0.95, 1.0 + 0.1 * (i % 2), 0.75))
		b.bol(0.36, p + Vector3(0, 0.62, 0), Bouwer.VERS, Vector3(0.95, 0.38, 0.75))


## Steiger van planken op palen, langs +z; het dek ligt op hoogte y.
static func steiger(n: Node3D, lengte: float, br: float, y: float) -> void:
	var b := Bouwer.new()
	var hout := [Color(0.40, 0.29, 0.20), Bouwer.PLANKEN, false]
	var st := int(lengte / 0.26)
	for i in st:
		b.blok(Vector3(br + 0.05 * (i % 3), 0.07, 0.225), Vector3(0.02 * (i % 2), y, (i + 0.5) * 0.26), [Color(0.40, 0.29, 0.20).darkened(0.16 * ((i * 7) % 5) / 4.0), Bouwer.PLANKEN, false])
		if i % 3 != 1:
			b.kussen(Vector3(br * (0.30 + 0.12 * (i % 4)), 0.06, 0.25), Vector3([-0.3, 0.32][i % 2] * br, y + 0.05, (i + 0.5) * 0.26), Bouwer.VERS, Vector3.ZERO, 0.028)
	var z := 0.3
	while z <= lengte + 0.1:
		for x: float in [-br / 2 - 0.05, br / 2 + 0.05]:
			b.cil(0.12, 0.10, y + 1.0, Vector3(x, -0.5, z), [Color(0.28, 0.20, 0.14), Bouwer.BAST, false], 10)
			b.bol(0.14, Vector3(x, y + 0.52, z), Bouwer.VERS, Vector3(1, 0.6, 1))
		z += 1.9
	b.klaar(n)


## Romp van een boot: per punt [x, halve breedte, hoogte van het boord, kiel].
static func _romp(b: Bouwer, st: Array, kleur: Color, bies: Color) -> void:
	for s: float in [-1.0, 1.0]:
		for i in st.size() - 1:
			var ring := []
			for q: Array in [st[i], st[i + 1]]:
				var x: float = q[0]
				var w: float = q[1]
				ring.append([Vector3(x, q[2], s * w), Vector3(x * 0.99, lerpf(q[3], q[2], 0.72), s * w * 0.99), Vector3(x * 0.97, lerpf(q[3], q[2], 0.35), s * w * 0.80), Vector3(x * 0.94, q[3], 0.0)])
			for k in 3:
				var v := PackedVector3Array([ring[0][k], ring[1][k], ring[1][k + 1], ring[0][k + 1]])
				var nn := (v[1] - v[0]).cross(v[2] - v[0]).normalized()
				if nn.z * s < 0:
					nn = -nn
				var idx := PackedInt32Array()
				Bouwer._drie(v, idx, 0, 1, 2, nn)
				Bouwer._drie(v, idx, 0, 2, 3, nn)
				b.voeg([v, PackedVector3Array([nn, nn, nn, nn]), idx], Transform3D.IDENTITY, [bies if k == 0 else kleur, Bouwer.PLANKEN, false])
			b.balk(ring[0][0], ring[1][0], 0.055, [Color(0.74, 0.70, 0.62), 0, false])
			b.balk(ring[0][0] + Vector3(0, 0.06, 0), ring[1][0] + Vector3(0, 0.06, 0), 0.05, Bouwer.VERS)


## Vissersboot met stuurhut, mast en lampjes in het want; de boeg wijst naar +x.
static func vissersboot(n: Node3D, kleur: Color, uit: Dictionary) -> void:
	var b := Bouwer.new()
	_romp(b, [[-3.1, 0.75, 1.05, -0.05], [-2.4, 1.12, 0.95, -0.3], [-0.8, 1.28, 0.88, -0.4], [0.9, 1.22, 0.95, -0.4], [2.2, 0.82, 1.18, -0.3], [3.1, 0.30, 1.48, -0.05], [3.5, 0.03, 1.66, 0.35]], kleur, _lichter(kleur, 0.6))
	b.blok(Vector3(0.08, 0.9, 1.45), Vector3(-3.08, 0.6, 0), [kleur, Bouwer.PLANKEN, false])
	b.blok(Vector3(5.4, 0.08, 2.0), Vector3(-0.3, 0.66, 0), [Color(0.44, 0.32, 0.21), Bouwer.PLANKEN, false])
	b.kussen(Vector3(2.6, 0.14, 1.7), Vector3(0.7, 0.74, 0), Bouwer.VERS, Vector3.ZERO, 0.06)
	var wit := [Color(0.74, 0.72, 0.66), Bouwer.PLANKEN, false]
	b.blok(Vector3(1.5, 1.7, 1.35), Vector3(-1.6, 1.5, 0), wit)
	b.blok(Vector3(1.75, 0.1, 1.6), Vector3(-1.6, 2.39, 0), [_lichter(kleur, 0.8), 0, false])
	b.sneeuwdek(Vector3(1.75, 0.24, 1.6), Vector3(-1.6, 2.53, 0), Vector3.ZERO, 0.05)
	for x: float in [-2.0, -1.25]:
		b.blok(Vector3(0.46, 0.46, 0.05), Vector3(x, 1.85, 0.68), [Color(1.0, 0.68, 0.32), Bouwer.LICHT, false])
		b.blok(Vector3(0.54, 0.05, 0.07), Vector3(x, 1.60, 0.69), Bouwer.HOUT)
	b.blok(Vector3(0.05, 0.46, 0.9), Vector3(-0.84, 1.85, 0), [Color(1.0, 0.68, 0.32), Bouwer.LICHT, false])
	b.cil(0.14, 0.12, 0.7, Vector3(-2.15, 2.5, -0.35), Bouwer.ZWART, 10)
	var mast := [Color(0.50, 0.36, 0.22), Bouwer.BAST, false]
	b.balk(Vector3(0.7, 0.6, 0), Vector3(0.7, 5.6, 0), 0.085, mast, 0.05, 9)
	b.balk(Vector3(0.7, 1.7, 0), Vector3(2.6, 3.4, 0), 0.05, mast, 0.035, 8)
	b.balk(Vector3(0.7, 5.3, 0), Vector3(2.6, 3.4, 0), 0.012, Bouwer.ZWART)
	for q: Vector3 in [Vector3(3.4, 1.65, 0), Vector3(-3.0, 1.1, 0), Vector3(0.2, 0.95, 1.2), Vector3(0.2, 0.95, -1.2)]:
		b.balk(Vector3(0.7, 5.4, 0), q, 0.012, Bouwer.ZWART)
	for i in 5:                                                # net aan de giek, en kisten vis
		b.bol(0.22, Vector3(1.25 + i * 0.27, 2.0 + i * 0.27, 0), [Color(0.24, 0.32, 0.28), Bouwer.STOF, true], Vector3(1.0, 1.3, 0.8))
	for x: float in [0.2, 0.95]:
		b.blok(Vector3(0.6, 0.3, 0.5), Vector3(x, 0.88, 0.62), Bouwer.HOUT, Vector3(0, x, 0))
	for i in 4:                                                # stootkussens
		b.bol(0.17, Vector3(-1.8 + i * 1.2, 0.45, 1.33), [Color(0.70, 0.34, 0.12), 0, false], Vector3(0.9, 1.25, 0.8))
	b.blok(Vector3(0.03, 0.34, 0.5), Vector3(0.7, 5.75, 0.28), [Color(0.55, 0.08, 0.07), Bouwer.STOF, false])
	b.klaar(n)
	for i in 13:
		var t := i / 12.0
		uit["lampjes"].append([n.to_global(Vector3(-3.0, 1.15, 0).lerp(Vector3(0.7, 5.4, 0), t) - Vector3(0, sin(t * PI) * 0.3, 0)), WARM, null])
		uit["lampjes"].append([n.to_global(Vector3(0.7, 5.4, 0).lerp(Vector3(3.4, 1.7, 0), t) - Vector3(0, sin(t * PI) * 0.3, 0)), WARM, null])


## Vuurtorentje aan het eind van de kade.
static func vuurtoren(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rood := [Color(0.62, 0.12, 0.09), Bouwer.PLANKEN, false]
	var wit := [Color(0.82, 0.79, 0.72), Bouwer.PLANKEN, false]
	b.cil(1.55, 1.35, 0.5, Vector3.ZERO, [Color(0.36, 0.35, 0.35), Bouwer.ROTS, true], 12)
	for i in 4:
		b.cil(1.08 - i * 0.10, 1.0 - i * 0.10, 1.15, Vector3(0, 0.45 + i * 1.12, 0), rood if i % 2 == 0 else wit, 20)
	b.cil(1.05, 1.05, 0.12, Vector3(0, 4.95, 0), Bouwer.ZWART, 16)
	b.draai(PackedVector2Array([Vector2(1.02, 5.06), Vector2(0.95, 5.16), Vector2(0.6, 5.2)]), Vector3.ZERO, Bouwer.VERS, 16)
	for i in 12:
		var a := i * TAU / 12
		var a2 := (i + 1) * TAU / 12
		b.balk(Vector3(cos(a), 5.05, sin(a)), Vector3(cos(a), 5.6, sin(a)), 0.022, Bouwer.ZWART)
		b.balk(Vector3(cos(a), 5.6, sin(a)), Vector3(cos(a2), 5.6, sin(a2)), 0.025, Bouwer.ZWART)
	b.cil(0.46, 0.46, 1.0, Vector3(0, 5.05, 0), [Color(1.0, 0.76, 0.38), Bouwer.LICHT, false], 12)
	for i in 6:
		var a := i * TAU / 6
		b.balk(Vector3(cos(a) * 0.48, 5.05, sin(a) * 0.48), Vector3(cos(a) * 0.48, 6.05, sin(a) * 0.48), 0.035, Bouwer.ZWART)
	b.cil(0.68, 0.08, 0.6, Vector3(0, 6.05, 0), rood, 16)
	b.draai(PackedVector2Array([Vector2(0.62, 6.16), Vector2(0.40, 6.42), Vector2(0.1, 6.72), Vector2(0, 6.74)]), Vector3.ZERO, Bouwer.VERS, 14)
	b.plaat(Huis.boog(0.8, 1.6), 0.12, Vector3(-0.4, 0.45, 1.02), [Color(0.14, 0.26, 0.20), Bouwer.PLANKEN, false])
	b.blok(Vector3(0.34, 0.46, 0.1), Vector3(0, 3.2, 0.86), [Color(1.0, 0.68, 0.32), Bouwer.LICHT, false], Vector3(-0.08, 0, 0))
	b.klaar(n)
	var l := Huis.lamp(n, Vector3(0, 5.6, 1.1), Color(1.0, 0.74, 0.40), 2.8, 9.0)
	l.set_meta("watt", 260.0)
