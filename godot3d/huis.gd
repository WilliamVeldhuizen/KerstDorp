extends RefCounted
## De gebouwen van het dorp. Elk gebouw staat met de voorgevel op z = 0 en kijkt naar +z,
## x loopt van 0 tot de breedte. Resultaat gaat in `uit`: ramen, deuren, lampjes en schoorstenen.

const Bouwer := preload("res://bouwer.gd")
const RAAM := preload("res://shaders/raam.gdshader")

const BENEDEN := 2.75
const VERDIEPING := 2.25
const DIEPTE := 7.0
const LAMPKLEUREN := [Color(1.0, 0.72, 0.25), Color(1.0, 0.25, 0.18), Color(0.3, 0.65, 1.0), Color(0.35, 0.95, 0.4), Color(1.0, 0.5, 0.75)]

static var _glas: ShaderMaterial
static var _ruit: QuadMesh


## Grachtenpand. plan: soort (trap, hals, klok, tuit), breedte, verdiepingen, muur, planken, deur, winkel, zaad
static func pand(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("zaad", 1))
	var w: float = plan.get("breedte", 4.4)
	var verd: int = plan.get("verdiepingen", 2)
	var soort: String = plan.get("soort", "trap")
	var h := BENEDEN + verd * VERDIEPING + 0.15
	var gh := w * (0.72 if soort == "tuit" else 0.86)
	var muur := [plan.get("muur", Color(0.62, 0.27, 0.17)), Bouwer.PLANKEN if plan.get("planken", false) else Bouwer.BAKSTEEN, false]

	var top := omtrek(soort, w, h, gh)
	b.plaat(top, 0.35, Vector3.ZERO, muur)
	b.blok(Vector3(w - 0.02, h, DIEPTE), Vector3(w / 2, h / 2, -0.35 - DIEPTE / 2), muur)
	# witte rand met een laagje sneeuw langs de hele geveltop
	for i in range(2, top.size() - 1):
		var p := top[i]
		var q := top[i + 1]
		var d := q - p
		if d.length() < 0.02 or (p.y <= h + 0.01 and q.y <= h + 0.01):
			continue
		var m := (p + q) / 2
		var hoek := atan2(d.y, d.x)
		b.blok(Vector3(d.length() + 0.13, 0.15, 0.5), Vector3(m.x, m.y, -0.15), [Color(0.95, 0.94, 0.9), 0, false], Vector3(0, 0, hoek))
		if absf(d.x) > absf(d.y) * 0.5:
			b.kussen(Vector3(d.length() + 0.12, 0.17, 0.56), Vector3(m.x, m.y + 0.13, -0.15), Bouwer.VERS, Vector3(0, 0, hoek), 0.08)
	# dak met een dik pak sneeuw
	zadeldak(b, w, h, gh * 0.9, -0.4, DIEPTE - 0.05)
	schoorsteen(n, b, Vector3(w * (0.25 if rng.randf() < 0.5 else 0.75), h + gh * 0.45, -rng.randf_range(2.6, 4.5)), uit)
	# plint en lijsten
	b.blok(Vector3(w, 0.35, 0.1), Vector3(w / 2, 0.17, 0.03), [Color(0.35, 0.34, 0.36), 0, true])
	b.blok(Vector3(w, 0.14, 0.18), Vector3(w / 2, h + 0.02, 0.05), Bouwer.WIT)
	b.blok(Vector3(w, 0.12, 0.14), Vector3(w / 2, BENEDEN, 0.04), Bouwer.WIT)

	var aantal := 3 if w >= 4.9 else 2
	for v in verd:
		for i in aantal:
			raam(n, b, Vector3(w * (i + 0.5) / aantal, BENEDEN + v * VERDIEPING + 1.2, 0), Vector2(0.98, 1.4), Vector2(2, 3), uit, rng)
	raam(n, b, Vector3(w / 2, h + gh * 0.3, 0), Vector2(0.75, 0.9), Vector2(2, 2), uit, rng)
	b.balk(Vector3(w / 2, h + gh * 0.3 + 0.85, -0.2), Vector3(w / 2, h + gh * 0.3 + 0.95, 0.8), 0.07, Bouwer.HOUT)

	var links := rng.randf() < 0.5
	var dx := 0.95 if links else w - 0.95
	deur(n, b, dx, plan.get("deur", Color(0.1, 0.32, 0.2)), uit, rng)
	var wb := w - 2.35
	var wx := w - wb / 2 - 0.4 if links else wb / 2 + 0.4
	raam(n, b, Vector3(wx, 1.45, 0), Vector2(wb, 1.5), Vector2(3, 2), uit, rng, true)
	if plan.has("winkel"):
		luifel(b, wx, wb + 0.4, 2.5, plan["winkel"])
	b.klaar(n)
	uit["gevels"].append([n, Vector3(wx, 1.5, 1.1), w])


## Laag huis met de nok langs de straat (herberg, bakker, boerderij).
## plan: breedte, hoogte, muur, planken/pleister, riet, luik, deur, lampjes, bord, zaad
static func laag(n: Node3D, plan: Dictionary, uit: Dictionary) -> void:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("zaad", 1))
	var w: float = plan.get("breedte", 7.0)
	var h: float = plan.get("hoogte", 2.9)
	var diep := 5.6
	var nok := h + 3.3
	var stof := Bouwer.BAKSTEEN
	if plan.get("planken", false):
		stof = Bouwer.PLANKEN
	elif plan.get("pleister", false):
		stof = Bouwer.EFFEN
	var muur := [plan.get("muur", Color(0.93, 0.87, 0.72)), stof, false]
	b.blok(Vector3(w, h, diep), Vector3(w / 2, h / 2, -diep / 2), muur)
	# topgevels opzij
	var driehoek := PackedVector2Array([Vector2(0, h), Vector2(diep, h), Vector2(diep / 2, nok)])
	b.plaat(driehoek, 0.25, Vector3(0, 0, 0), muur, Vector3(0, PI / 2, 0))
	b.plaat(driehoek, 0.25, Vector3(w - 0.25, 0, 0), muur, Vector3(0, PI / 2, 0))
	# dakvlakken: riet of pannen, met daarop sneeuw die net niet tot de rand komt
	var riet: bool = plan.get("riet", false)
	var dak := [Color(0.55, 0.43, 0.24), Bouwer.RIET, false] if riet else [Color(0.5, 0.2, 0.13), Bouwer.PANNEN, false]
	var hoek := atan2(nok - h, diep / 2)
	var lengte := Vector2(diep / 2, nok - h).length() + 0.45
	for kant: float in [1.0, -1.0]:
		var langs := Vector3(0, -sin(hoek), cos(hoek) * kant)
		var op := Vector3(0, cos(hoek), sin(hoek) * kant)
		var m := Vector3(w / 2, nok, -diep / 2) + langs * lengte / 2
		b.blok(Vector3(w + 0.5, 0.3 if riet else 0.16, lengte), m, dak, Vector3(hoek * kant, 0, 0))
		b.kussen(Vector3(w + 0.55, 0.34, lengte - 0.35), m + op * 0.2 - langs * 0.2, Bouwer.VERS, Vector3(hoek * kant, 0, 0), 0.16)
	b.kussen(Vector3(w + 0.6, 0.35, 0.6), Vector3(w / 2, nok + 0.18, -diep / 2), Bouwer.VERS, Vector3.ZERO, 0.17)
	ijspegels(b, w, Vector3(0, nok - sin(hoek) * lengte - 0.05, -diep / 2 + cos(hoek) * lengte), rng)
	schoorsteen(n, b, Vector3(w * 0.8, nok - 0.6, -diep / 2 - 0.5), uit)
	# dakkapel
	var kx := w * 0.42
	var ky := h + 1.05
	b.blok(Vector3(1.3, 1.25, 1.6), Vector3(kx, ky, -0.95), muur)
	b.kussen(Vector3(1.65, 0.3, 1.9), Vector3(kx, ky + 0.72, -0.85), Bouwer.VERS, Vector3(0.12, 0, 0), 0.14)
	raam(n, b, Vector3(kx, ky, -0.15), Vector2(0.8, 0.8), Vector2(2, 2), uit, rng)
	# beneden: deur in het midden, ramen met zandloperluiken
	b.blok(Vector3(w, 0.3, 0.1), Vector3(w / 2, 0.15, 0.03), [Color(0.35, 0.34, 0.36), 0, true])
	deur(n, b, w / 2, plan.get("deur", Color(0.1, 0.32, 0.2)), uit, rng)
	for x: float in [w * 0.2, w * 0.8]:
		raam(n, b, Vector3(x, 1.5, 0), Vector2(1.05, 1.15), Vector2(3, 2), uit, rng, true)
		for kant: float in [-1.0, 1.0]:
			luik(b, Vector3(x + kant * 0.92, 1.5, 0.05), plan.get("luik", Color(0.1, 0.4, 0.2)))
	if plan.get("lampjes", true):
		slinger(uit, n, Vector3(-0.1, h - 0.1, 0.62), Vector3(w + 0.1, h - 0.1, 0.62), 0.12, 0.33)
	if plan.has("bord"):
		b.balk(Vector3(w - 0.25, 2.55, 0), Vector3(w - 0.25, 2.55, 1.0), 0.04, Bouwer.ZWART)
		b.blok(Vector3(0.08, 0.62, 0.7), Vector3(w - 0.25, 2.18, 0.62), [plan["bord"], 0, true])
		b.bol(0.17, Vector3(w - 0.31, 2.18, 0.62), Bouwer.GOUD, Vector3(0.3, 1, 1))
	b.klaar(n)
	uit["gevels"].append([n, Vector3(w * 0.2, 1.4, 1.2), w])
	uit["gevels"].append([n, Vector3(w * 0.8, 1.4, 1.2), w])


## Smederij: laag huis met een open, gloeiende werkplaats.
static func smederij(n: Node3D, uit: Dictionary) -> void:
	laag(n, {"breedte": 5.6, "muur": Color(0.42, 0.24, 0.17), "luik": Color(0.25, 0.25, 0.28), "bord": Color(0.12, 0.12, 0.14), "lampjes": false, "zaad": 77}, uit)
	var b := Bouwer.new()
	b.blok(Vector3(1.9, 2.0, 0.1), Vector3(4.3, 1.05, 0.12), [Color(1.0, 0.42, 0.08), Bouwer.LICHT, false])
	b.blok(Vector3(2.2, 0.18, 0.3), Vector3(4.3, 2.12, 0.15), Bouwer.HOUT)
	b.cil(0.22, 0.26, 0.45, Vector3(4.2, 0.02, 1.1), Bouwer.HOUT)                     # aambeeld
	b.blok(Vector3(0.6, 0.16, 0.22), Vector3(4.2, 0.55, 1.1), Bouwer.ZWART)
	b.klaar(n)
	var l := lamp(n, Vector3(4.3, 1.2, 1.3), Color(1.0, 0.42, 0.12), 5.0, 6.0)
	uit["vuur"].append(l)


static func kerk(n: Node3D, uit: Dictionary) -> Dictionary:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var steen := [Color(0.58, 0.29, 0.19), Bouwer.BAKSTEEN, false]
	var lei := [Color(0.26, 0.33, 0.42), Bouwer.PANNEN, false]
	# toren
	b.blok(Vector3(3.9, 10.4, 3.9), Vector3(1.95, 5.2, -1.95), steen)
	for x: float in [0.0, 3.9]:
		b.blok(Vector3(0.45, 7.5, 0.45), Vector3(x, 3.75, 0), steen)
		b.kussen(Vector3(0.55, 0.22, 0.55), Vector3(x, 7.6, 0), Bouwer.VERS, Vector3.ZERO, 0.1)
	b.blok(Vector3(4.3, 0.25, 4.3), Vector3(1.95, 10.45, -1.95), Bouwer.WIT)
	b.cil(3.05, 0.04, 7.2, Vector3(1.95, 10.6, -1.95), lei, 4, Vector3(0, PI / 4, 0))
	for s: float in [-1.0, 1.0]:                          # sneeuw op de randen van de spits
		b.balk(Vector3(1.95 + s * 2.12, 10.72, 0.17), Vector3(1.95, 17.7, -1.95), 0.13, Bouwer.VERS, 0.04)
	b.kussen(Vector3(4.5, 0.2, 0.35), Vector3(1.95, 10.68, 0.12), Bouwer.VERS, Vector3.ZERO, 0.1)
	b.balk(Vector3(1.95, 17.7, -1.95), Vector3(1.95, 19.0, -1.95), 0.05, Bouwer.GOUD)
	b.bol(0.16, Vector3(1.95, 18.0, -1.95), Bouwer.GOUD)
	b.blok(Vector3(0.65, 0.42, 0.06), Vector3(2.28, 18.75, -1.95), Bouwer.GOUD)
	# schip
	var w := 7.4
	b.blok(Vector3(w, 4.4, 5.0), Vector3(3.9 + w / 2, 2.2, -3.1), steen)
	var hoek := atan2(3.6, 2.5)
	for kant: float in [1.0, -1.0]:
		var langs := Vector3(0, -sin(hoek), cos(hoek) * kant)
		var op := Vector3(0, cos(hoek), sin(hoek) * kant)
		var m := Vector3(3.9 + w / 2, 8.0, -3.1) + langs * 2.35
		b.blok(Vector3(w + 0.3, 0.2, 4.7), m, lei, Vector3(hoek * kant, 0, 0))
		b.kussen(Vector3(w + 0.35, 0.32, 4.35), m + op * 0.18 - langs * 0.18, Bouwer.VERS, Vector3(hoek * kant, 0, 0), 0.15)
	b.plaat(PackedVector2Array([Vector2(0, 4.4), Vector2(5, 4.4), Vector2(2.5, 8.0)]), 0.3, Vector3(3.6 + w, 0, -0.6), steen, Vector3(0, PI / 2, 0))
	for i in 3:
		boograam(n, b, Vector3(5.1 + i * 2.35, 1.0, -0.6), 0.95, 2.6, uit, rng)
	for i in 2:
		b.blok(Vector3(0.4, 3.4, 0.6), Vector3(6.27 + i * 2.35, 1.7, -0.4), steen)
		b.kussen(Vector3(0.5, 0.2, 0.7), Vector3(6.27 + i * 2.35, 3.45, -0.4), Bouwer.VERS, Vector3(0.3, 0, 0), 0.1)
	boograam(n, b, Vector3(1.95, 7.9, 0), 0.95, 1.9, uit, rng)
	boograam(n, b, Vector3(1.95, 3.3, 0), 0.85, 1.6, uit, rng)
	# deur met boog
	b.plaat(boog(1.9, 2.75), 0.12, Vector3(1.0, 0, 0.08), Bouwer.WIT)
	b.plaat(boog(1.6, 2.55), 0.1, Vector3(1.15, 0, 0.14), [Color(0.33, 0.19, 0.1), Bouwer.PLANKEN, false])
	uit["deuren"].append(n.to_global(Vector3(1.95, 0, 0.5)))
	# wijzerplaat
	b.cil(1.0, 1.0, 0.1, Vector3(1.95, 6.55, 0.02), Bouwer.GOUD, 24, Vector3(PI / 2, 0, 0))
	b.cil(0.88, 0.88, 0.1, Vector3(1.95, 6.55, 0.06), [Color(0.62, 0.56, 0.42), Bouwer.LICHT, false], 24, Vector3(PI / 2, 0, 0))
	for u in 12:
		var a := u * TAU / 12
		b.blok(Vector3(0.06, 0.16, 0.03), Vector3(1.95 + sin(a) * 0.73, 6.55 + cos(a) * 0.73, 0.17), Bouwer.ZWART, Vector3(0, 0, -a))
	b.klaar(n)
	var wijzers := {}
	for d: Array in [["uur", 0.42, 0.1], ["minuut", 0.66, 0.07]]:
		var as_ := Node3D.new()
		as_.position = Vector3(1.95, 6.55, 0.2)
		n.add_child(as_)
		var wb := Bouwer.new()
		wb.blok(Vector3(d[2], d[1], 0.03), Vector3(0, float(d[1]) / 2 - 0.05, 0), [Color(0.05, 0.05, 0.06), 0, false])
		wb.klaar(as_)
		wijzers[d[0]] = as_
	uit["gevels"].append([n, Vector3(7.4, 2.0, 0.9), w])
	uit["gevels"].append([n, Vector3(1.95, 7.0, 2.4), 4.0])
	return wijzers


## Stellingmolen. Geeft het draaiende wiekenkruis terug.
static func molen(n: Node3D, uit: Dictionary) -> Node3D:
	var b := Bouwer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	b.draai(PackedVector2Array([Vector2(2.6, 0), Vector2(2.45, 3.0)]), Vector3.ZERO, [Color(0.55, 0.25, 0.17), Bouwer.BAKSTEEN, false], 8, true, Vector3(0, PI / 8, 0))
	b.draai(PackedVector2Array([Vector2(2.35, 3.0), Vector2(1.75, 6.5), Vector2(1.4, 9.3)]), Vector3.ZERO, [Color(0.52, 0.42, 0.27), Bouwer.RIET, false], 8, true, Vector3(0, PI / 8, 0))
	# stelling (rondgang) met hek
	b.cil(3.6, 3.6, 0.14, Vector3(0, 3.0, 0), Bouwer.HOUT, 16)
	b.draai(PackedVector2Array([Vector2(2.5, 0), Vector2(3.55, 0), Vector2(3.5, 0.12), Vector2(2.4, 0.16)]), Vector3(0, 3.14, 0), Bouwer.VERS, 16)
	for i in 16:
		var a := i * TAU / 16
		var p := Vector3(cos(a) * 3.5, 3.1, sin(a) * 3.5)
		var q := Vector3(cos(a + TAU / 16) * 3.5, 3.1, sin(a + TAU / 16) * 3.5)
		b.balk(p, p + Vector3.UP * 0.75, 0.045, Bouwer.WIT)
		b.balk(p + Vector3.UP * 0.75, q + Vector3.UP * 0.75, 0.045, Bouwer.WIT)
		if i % 2 == 0:
			b.balk(p, Vector3(cos(a) * 2.5, 1.7, sin(a) * 2.5), 0.07, Bouwer.HOUT)
	# kap met sneeuw
	b.draai(PackedVector2Array([Vector2(1.62, 9.3), Vector2(1.6, 9.7), Vector2(1.1, 10.7), Vector2(0.0, 11.2)]), Vector3.ZERO, [Color(0.34, 0.2, 0.13), Bouwer.RIET, false], 12)
	b.draai(PackedVector2Array([Vector2(1.5, 10.0), Vector2(1.2, 10.75), Vector2(0.6, 11.25), Vector2(0.0, 11.4)]), Vector3.ZERO, Bouwer.VERS, 12)
	b.cil(0.2, 0.2, 1.9, Vector3(0, 10.0, 0.6), Bouwer.HOUT, 8, Vector3(PI / 2, 0, 0))
	b.klaar(n)
	# deur en ramen in de romp
	var d := Bouwer.new()
	d.basis_xf = Bouwer.xf(Vector3(0, 0, 2.4))
	d.blok(Vector3(1.2, 2.1, 0.12), Vector3(0, 1.05, 0.02), [Color(0.1, 0.36, 0.22), Bouwer.PLANKEN, false])
	d.klaar(n)
	for r: Array in [[4.4, 1.98], [6.6, 1.64]]:
		var rb := Bouwer.new()
		var houder := Node3D.new()
		houder.position = Vector3(0, r[0], r[1])
		houder.rotation.x = -0.17
		n.add_child(houder)
		raam(houder, rb, Vector3.ZERO, Vector2(0.75, 0.95), Vector2(2, 2), uit, rng)
		rb.klaar(houder)
	var kruis := Node3D.new()
	kruis.position = Vector3(0, 10.0, 2.55)
	n.add_child(kruis)
	var k := Bouwer.new()
	k.bol(0.3, Vector3.ZERO, Bouwer.HOUT)
	var hout := [Color(0.72, 0.6, 0.42), 0, false]
	for i in 4:
		k.basis_xf = Transform3D(Basis(Vector3.BACK, i * PI / 2 + 0.5), Vector3.ZERO)
		k.blok(Vector3(0.2, 5.9, 0.14), Vector3(0, 2.95, 0), hout)
		for lat in 9:
			k.blok(Vector3(1.05, 0.06, 0.05), Vector3(0.52, 1.1 + lat * 0.58, 0.02), hout)
		for x: float in [0.52, 1.04]:
			k.blok(Vector3(0.06, 4.75, 0.05), Vector3(x, 3.42, 0.02), hout)
		k.blok(Vector3(0.98, 3.4, 0.02), Vector3(0.52, 2.75, -0.02), [Color(0.86, 0.78, 0.62), 0, false])   # zeil
		for t in 7:
			uit["lampjes"].append([kruis.to_global(k.basis_xf * Vector3(0, 0.9 + t * 0.8, 0.14)), Color(1.0, 0.75, 0.3), kruis])
	k.klaar(kruis)
	return kruis


# --- onderdelen --------------------------------------------------------------------------------

static func raam(n: Node3D, b: Bouwer, m: Vector3, maat: Vector2, ruiten: Vector2, uit: Dictionary, rng: RandomNumberGenerator, groot := false) -> void:
	b.blok(Vector3(maat.x + 0.2, maat.y + 0.2, 0.1), m + Vector3(0, 0, 0.02), [Color(0.95, 0.94, 0.9), 0, false])
	b.blok(Vector3(maat.x + 0.34, 0.08, 0.24), m + Vector3(0, -maat.y / 2 - 0.12, 0.1), Bouwer.WIT)
	b.kussen(Vector3(maat.x + 0.3, 0.11, 0.24), m + Vector3(0, -maat.y / 2 - 0.05, 0.13), Bouwer.VERS, Vector3.ZERO, 0.05)
	_glas_erin(n, m + Vector3(0, 0, 0.08), maat, ruiten, uit, rng, groot)


static func _glas_erin(n: Node3D, m: Vector3, maat: Vector2, ruiten: Vector2, uit: Dictionary, rng: RandomNumberGenerator, groot: bool, vorm: Mesh = null) -> void:
	if _glas == null:
		_glas = ShaderMaterial.new()
		_glas.shader = RAAM
		_ruit = QuadMesh.new()
		_ruit.size = Vector2.ONE
	var g := MeshInstance3D.new()
	g.mesh = vorm if vorm else _ruit
	g.scale = Vector3(maat.x, maat.y, 1)
	g.position = m
	g.material_override = _glas
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(g)
	g.set_instance_shader_parameter("ruiten", ruiten)
	g.set_instance_shader_parameter("zaad", rng.randf() * 10.0)
	g.set_instance_shader_parameter("licht", Color(1.0, 0.62, 0.22).lerp(Color(1.0, 0.78, 0.42), rng.randf()))
	uit["ramen"].append({"mesh": g, "groot": groot, "aan": 1.0, "doel": 1.0})


static func boog(w: float, h: float) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(0, 0), Vector2(w, 0)])
	var r := w / 2
	for i in 7:                                            # spitsboog
		var t := i / 6.0
		p.append(Vector2(w - r * (1.0 - cos(t * PI / 2)), h - w * 0.8 + w * 0.8 * sin(t * PI / 2)))
	for i in range(5, -1, -1):
		var t := i / 6.0
		p.append(Vector2(r * (1.0 - cos(t * PI / 2)), h - w * 0.8 + w * 0.8 * sin(t * PI / 2)))
	return p


static func boograam(n: Node3D, b: Bouwer, onder: Vector3, w: float, h: float, uit: Dictionary, rng: RandomNumberGenerator) -> void:
	b.plaat(boog(w + 0.24, h + 0.24), 0.1, onder + Vector3(-w / 2 - 0.12, -0.12, 0.06), Bouwer.WIT)
	b.kussen(Vector3(w + 0.4, 0.14, 0.3), onder + Vector3(0, -0.08, 0.12), Bouwer.VERS, Vector3.ZERO, 0.06)
	# glas in de vorm van de boog, met UV voor de roedes
	var p := boog(1.0, h / w)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(p)
	for i in range(0, idx.size(), 3):
		var d := [p[idx[i]], p[idx[i + 1]], p[idx[i + 2]]]
		if (d[1] - d[0]).cross(d[2] - d[0]) > 0.0:
			d = [d[0], d[2], d[1]]
		for q: Vector2 in d:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(q.x, 1.0 - q.y / (h / w)))
			st.add_vertex(Vector3(q.x - 0.5, q.y * w / h, 0))
	_glas_erin(n, onder + Vector3(0, 0, 0.09), Vector2(w, h), Vector2(2, 5), uit, rng, false, st.commit())


static func deur(n: Node3D, b: Bouwer, x: float, kleur: Color, uit: Dictionary, rng: RandomNumberGenerator) -> void:
	b.blok(Vector3(1.3, 2.62, 0.1), Vector3(x, 1.31, 0.03), [Color(0.95, 0.94, 0.9), 0, false])
	b.blok(Vector3(1.02, 1.98, 0.1), Vector3(x, 1.02, 0.08), [kleur, 0, false])
	for y: float in [0.6, 1.45]:
		b.blok(Vector3(0.7, 0.6, 0.03), Vector3(x, y, 0.14), [kleur.lightened(0.12), 0, false])
	b.bol(0.05, Vector3(x + 0.38, 1.0, 0.17), Bouwer.GOUD)
	_glas_erin(n, Vector3(x, 2.28, 0.09), Vector2(1.0, 0.4), Vector2(3, 1), uit, rng, false)
	# kerstkrans met strik
	for i in 10:
		var a := i * TAU / 10
		b.bol(0.09, Vector3(x + cos(a) * 0.23, 1.5 + sin(a) * 0.23, 0.2), [Color(0.1, 0.42, 0.18) if i % 3 else Color(0.85, 0.12, 0.1), 0, false])
	b.blok(Vector3(0.24, 0.1, 0.06), Vector3(x, 1.25, 0.25), [Color(0.85, 0.1, 0.1), 0, false])
	b.blok(Vector3(1.5, 0.14, 0.6), Vector3(x, 0.07, 0.35), [Color(0.6, 0.6, 0.64), 0, true])
	uit["deuren"].append(n.to_global(Vector3(x, 0, 0.6)))


static func luik(b: Bouwer, m: Vector3, kleur: Color) -> void:
	b.blok(Vector3(0.5, 1.3, 0.06), m, [Color(0.95, 0.93, 0.87), 0, false])
	for s: float in [-1.0, 1.0]:
		b.plaat(PackedVector2Array([Vector2(s * 0.23, -0.62), Vector2(s * 0.23, 0.62), Vector2(s * 0.02, 0)]), 0.02, m + Vector3(0, 0, 0.05), [kleur, 0, false])


static func luifel(b: Bouwer, x: float, w: float, y: float, kleur: Color) -> void:
	var banen := int(w / 0.32)
	var bw := w / banen
	for i in banen:
		var k := kleur if i % 2 == 0 else Color(0.96, 0.94, 0.9)
		var bx := x - w / 2 + bw * (i + 0.5)
		b.blok(Vector3(bw, 0.05, 1.15), Vector3(bx, y - 0.2, 0.55), [k, 0, false], Vector3(0.42, 0, 0))
		b.blok(Vector3(bw, 0.22, 0.04), Vector3(bx, y - 0.53, 1.08), [k, 0, false])
	b.kussen(Vector3(w + 0.05, 0.16, 0.8), Vector3(x, y - 0.03, 0.4), Bouwer.VERS, Vector3(0.42, 0, 0), 0.07)


static func ijspegels(b: Bouwer, w: float, begin: Vector3, rng: RandomNumberGenerator) -> void:
	var x := 0.1
	while x < w:
		var l := rng.randf_range(0.12, 0.42)
		b.cil(0.045, 0.0, l, begin + Vector3(x, 0, 0), [Color(0.8, 0.9, 1.0), Bouwer.METAAL, false], 5, Vector3(PI, 0, 0))
		x += rng.randf_range(0.15, 0.5)


static func schoorsteen(n: Node3D, b: Bouwer, voet: Vector3, uit: Dictionary) -> void:
	b.blok(Vector3(0.6, 2.0, 0.6), voet + Vector3(0, 0.7, 0), [Color(0.5, 0.24, 0.17), Bouwer.BAKSTEEN, false])
	b.kussen(Vector3(0.75, 0.24, 0.75), voet + Vector3(0, 1.78, 0), Bouwer.VERS, Vector3.ZERO, 0.11)
	b.cil(0.15, 0.13, 0.32, voet + Vector3(0, 1.82, 0), [Color(0.4, 0.2, 0.15), 0, false], 8)
	uit["schoorstenen"].append(n.to_global(voet + Vector3(0, 2.15, 0)))


## Dak met de nok naar achteren (grachtenpand).
static func zadeldak(b: Bouwer, w: float, h: float, gh: float, z: float, diep: float) -> void:
	var hoek := atan2(gh, w / 2)
	var lengte := Vector2(w / 2, gh).length()
	b.plaat(PackedVector2Array([Vector2(0, h), Vector2(w, h), Vector2(w / 2, h + gh)]), diep, Vector3(0, 0, z), [Color(0.42, 0.18, 0.12), Bouwer.PANNEN, false])
	for kant: float in [1.0, -1.0]:
		var m := Vector3(w / 2 + kant * w / 4, h + gh / 2, z - diep / 2)
		var op := Vector3(sin(hoek) * kant, cos(hoek), 0)
		b.kussen(Vector3(lengte + 0.1, 0.3, diep), m + op * 0.08, Bouwer.VERS, Vector3(0, 0, -hoek * kant), 0.14)


## Slinger lampjes tussen twee punten (lokaal in n), met doorhang.
static func slinger(uit: Dictionary, n: Node3D, a: Vector3, e: Vector3, zak: float, stap := 0.4, kleur = null) -> void:
	var aantal := maxi(2, int(a.distance_to(e) / stap))
	for i in aantal + 1:
		var t := float(i) / aantal
		var p := a.lerp(e, t) - Vector3(0, zak * 4.0 * t * (1.0 - t), 0)
		var k: Color = LAMPKLEUREN[i % LAMPKLEUREN.size()] if kleur == null else kleur
		uit["lampjes"].append([n.to_global(p), k, null])


static func lamp(n: Node3D, plek: Vector3, kleur: Color, energie: float, bereik: float, schaduw := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = plek
	l.light_color = kleur
	l.light_energy = energie
	l.omni_range = bereik
	l.omni_attenuation = 1.3
	l.shadow_enabled = schaduw
	l.set_meta("energie", energie)
	n.add_child(l)
	return l


## De omtrek van de voorgevel, tegen de klok in, van linksonder.
static func omtrek(soort: String, w: float, h: float, gh: float) -> PackedVector2Array:
	var r: Array[Vector2] = []           # rechterhelft, van de goot omhoog tot het midden
	var c := w / 2
	match soort:
		"trap":
			var trap := 4
			var top := w * 0.13
			var sw := (c - top) / trap
			var sh := gh / (trap + 0.6)
			for i in trap:
				r.append(Vector2(w - i * sw, h + (i + 1) * sh))
				r.append(Vector2(w - (i + 1) * sw, h + (i + 1) * sh))
			r.append(Vector2(c + top, h + gh))
		"hals":
			var hals := w * 0.24
			r.append(Vector2(w, h + 0.35))
			for i in 6:                      # holle klauwstukken naast de hals
				var a := i / 5.0 * PI / 2
				r.append(Vector2(w - (w - c - hals) * sin(a), h + 0.35 + gh * 0.5 * (1.0 - cos(a))))
			r.append(Vector2(c + hals, h + gh * 0.8))
			r.append(Vector2(c + hals + 0.14, h + gh * 0.82))
			r.append(Vector2(c, h + gh * 1.08))
		"klok":
			var hals := w * 0.2
			r.append(Vector2(w, h + 0.25))
			for i in 8:
				var t := (i + 1) / 8.0
				r.append(Vector2(w - (w - c - hals) * (0.5 - 0.5 * cos(t * PI)), h + 0.25 + gh * 0.66 * t))
			for i in 5:
				var a := (i + 1) / 5.0 * PI / 2
				r.append(Vector2(c + hals * cos(a), h + 0.25 + gh * 0.66 + gh * 0.24 * sin(a)))
		_:
			r.append(Vector2(c + 0.3, h + gh - 0.15))
			r.append(Vector2(c + 0.3, h + gh + 0.2))
	var p := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h)])
	for q in r:
		p.append(q)
	for i in range(r.size() - 1, -1, -1):
		if absf(r[i].x - c) > 0.001:
			p.append(Vector2(w - r[i].x, r[i].y))
	p.append(Vector2(0, h))
	return p
