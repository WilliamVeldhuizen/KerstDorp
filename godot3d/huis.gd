extends RefCounted
## Bouwt een Hollands huis in code: gevel (trap-, hals-, klok-, tuit- of lijstgevel), romp, zadeldak,
## schoorsteen, ramen met roedes, deur, luiken en sneeuw.
## De voorgevel staat op z = 0 en kijkt naar +z; x loopt van 0 tot de breedte.

const GEBOUW := preload("res://shaders/gebouw.gdshader")
const RAAM := preload("res://shaders/raam.gdshader")

const BENEDEN := 3.3        # hoogte van de begane grond
const VERDIEPING := 2.7
const DIEPTE := 9.0

## Een plan: {soort, breedte, verdiepingen, muur (Color), pleister (bool), deur (Color), luik (Color), zaad}
## Geeft de ramen terug: [{mesh: MeshInstance3D, plek: Vector3 (wereld), groot: bool}]
static func bouw(ouder: Node3D, plan: Dictionary) -> Array:
	var w: float = plan.get("breedte", 4.0)
	var verd: int = plan.get("verdiepingen", 2)
	var soort: String = plan.get("soort", "trap")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("zaad", 1))
	var h := BENEDEN + verd * VERDIEPING + 0.3
	var gh := w * (0.95 if soort != "lijst" else 0.0) + (0.6 if soort == "lijst" else 0.0)
	if soort == "tuit":
		gh = w * 0.75

	var muur_kleur: Color = plan.get("muur", Color(0.5, 0.2, 0.14))
	var muur := _mat(muur_kleur, 1 if plan.get("pleister", false) else 0)
	var steen := _mat(Color(0.86, 0.84, 0.78), 4)
	var dak := _mat(Color(0.32, 0.17, 0.12) if rng.randf() < 0.6 else Color(0.2, 0.21, 0.24), 2)
	dak.set_shader_parameter("sneeuw_grens", 0.25)

	# voorgevel en romp
	var omtrek := _omtrek(soort, w, h, gh)
	_stuk(ouder, _prisma(omtrek, 0.35), muur, Vector3.ZERO)
	_blok(ouder, Vector3(w, h, DIEPTE), Vector3(w / 2, h / 2, -0.35 - DIEPTE / 2), muur)
	# zadeldak achter de gevel (nok loopt naar achteren), iets lager dan de top van de gevel
	var nok := h + (gh * 0.86 if soort != "lijst" else 2.6)
	var dakvorm := PackedVector2Array([Vector2(-0.12, h - 0.15), Vector2(w + 0.12, h - 0.15), Vector2(w / 2, nok)])
	_stuk(ouder, _prisma(dakvorm, DIEPTE - 0.1), dak, Vector3(0, 0, -0.4))
	# schoorsteen
	var sx := rng.randf_range(0.25, 0.75) * w
	var helling := (nok - h) / (w / 2)
	var dakhoogte := nok - absf(sx - w / 2) * helling
	_blok(ouder, Vector3(0.55, 1.4, 0.55), Vector3(sx, dakhoogte + 0.4, -rng.randf_range(2.5, 6.0)), _mat(Color(0.38, 0.17, 0.12), 0))

	# witte stenen accenten: dekstenen op de trappen, een lijst onder de gevel
	_blok(ouder, Vector3(w + 0.1, 0.16, 0.5), Vector3(w / 2, h - 0.05, 0.05), steen)
	if soort == "trap":
		for p in omtrek:
			if p.y > h + 0.1:
				_blok(ouder, Vector3(0.18, 0.12, 0.45), Vector3(clampf(p.x, 0.09, w - 0.09), p.y + 0.06, -0.12), steen)
	elif soort == "lijst":
		_blok(ouder, Vector3(w + 0.3, 0.3, 0.7), Vector3(w / 2, h + gh, 0.0), steen)

	var ramen: Array = []
	# verdiepingen: 2 of 3 ramen per rij
	var n := 3 if w >= 4.4 else 2
	var rb := 0.95
	var rh := 1.65
	for v in verd:
		var y := BENEDEN + v * VERDIEPING + 0.55 + rh / 2
		for i in n:
			var x := w * (i + 0.5) / n
			ramen.append(_raam(ouder, Vector3(x, y, 0), Vector2(rb, rh), Vector2(2, 3), steen, rng))
	# raampje en hijsbalk in de gevel
	if soort != "lijst":
		var y := h + gh * 0.32
		ramen.append(_raam(ouder, Vector3(w / 2, y, 0), Vector2(0.8, 1.1), Vector2(2, 2), steen, rng))
		_blok(ouder, Vector3(0.16, 0.16, 0.9), Vector3(w / 2, y + 0.95, 0.4), _mat(Color(0.2, 0.12, 0.08), 3))
	# begane grond: deur aan een kant, groot (winkel)raam aan de andere
	var deur_links := rng.randf() < 0.5
	var dx := 0.85 if deur_links else w - 0.85
	var deur_kleur: Color = plan.get("deur", Color(0.12, 0.25, 0.16))
	_blok(ouder, Vector3(1.15, 2.35, 0.12), Vector3(dx, 1.175 + 0.15, 0.02), _mat(deur_kleur, 3))
	_blok(ouder, Vector3(1.4, 0.15, 0.6), Vector3(dx, 0.075, 0.3), steen)  # stoepje
	ramen.append(_raam(ouder, Vector3(dx, 2.85, 0), Vector2(1.0, 0.45), Vector2(3, 1), steen, rng))  # bovenlicht
	var wx := (w + 1.7) / 2 if deur_links else (w - 1.7) / 2
	var wb := w - 2.3
	ramen.append(_raam(ouder, Vector3(wx, 1.75, 0), Vector2(wb, 1.9), Vector2(3 if wb > 2.0 else 2, 2), steen, rng, true))
	# luiken naast het grote raam
	var luik_kleur: Color = plan.get("luik", Color(0.1, 0.3, 0.15))
	if wb < 2.6:
		var luik := _mat(luik_kleur, 5)
		luik.set_shader_parameter("kleur2", Color(0.92, 0.9, 0.84))
		for kant in [-1, 1]:
			_blok(ouder, Vector3(0.6, 1.9, 0.06), Vector3(wx + kant * (wb / 2 + 0.42), 1.75, 0.05), luik)
	return ramen


## Raam met kozijn, vensterbank (vangt sneeuw) en glas. Geeft {mesh, plek, groot} terug.
static func _raam(ouder: Node3D, midden: Vector3, maat: Vector2, ruiten: Vector2, steen: ShaderMaterial, rng: RandomNumberGenerator, groot := false) -> Dictionary:
	_blok(ouder, Vector3(maat.x + 0.18, maat.y + 0.18, 0.1), midden + Vector3(0, 0, 0.02), steen)
	_blok(ouder, Vector3(maat.x + 0.3, 0.08, 0.28), midden + Vector3(0, -maat.y / 2 - 0.12, 0.1), steen)
	var glas := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = maat
	glas.mesh = q
	glas.position = midden + Vector3(0, 0, 0.075)
	var mat := ShaderMaterial.new()
	mat.shader = RAAM
	glas.material_override = mat
	ouder.add_child(glas)
	glas.set_instance_shader_parameter("ruiten", ruiten)
	glas.set_instance_shader_parameter("zaad", rng.randf() * 10.0)
	var warm := Color(1.0, 0.58, 0.25).lerp(Color(1.0, 0.75, 0.45), rng.randf())
	glas.set_instance_shader_parameter("licht", warm)
	return {"mesh": glas, "plek": glas.global_position, "groot": groot, "kleur": warm}


## De omtrek van de voorgevel, tegen de klok in, van linksonder.
static func _omtrek(soort: String, w: float, h: float, gh: float) -> PackedVector2Array:
	var rechts: Array[Vector2] = []   # rechterhelft van (w, h) omhoog tot het midden
	var c := w / 2
	match soort:
		"trap":
			var n := 3 if w >= 4.2 else 2
			var top := w * 0.24
			var sw := (c - top / 2) / n
			var sh := gh / (n + 1)
			for i in n:
				rechts.append(Vector2(w - i * sw, h + (i + 1) * sh))
				rechts.append(Vector2(w - (i + 1) * sw, h + (i + 1) * sh))
			rechts.append(Vector2(c + top / 2, h + gh))
		"hals":
			var hals := w * 0.2
			rechts.append(Vector2(w, h + 0.25))
			for t in [0.25, 0.5, 0.75, 1.0]:      # holle schouder
				var a: float = t * PI / 2
				rechts.append(Vector2(c + hals + (w - c - hals) * cos(a), h + 0.25 + gh * 0.35 * sin(a)))
			rechts.append(Vector2(c + hals, h + gh * 0.82))
			rechts.append(Vector2(c + hals + 0.12, h + gh * 0.82))
			rechts.append(Vector2(c + hals + 0.12, h + gh * 0.86))
		"klok":
			var hals := w * 0.22
			for i in 9:                            # klokvorm: S-curve naar de hals
				var t := (i + 1) / 9.0
				var x := w - (w - c - hals) * (0.5 - 0.5 * cos(t * PI))
				rechts.append(Vector2(x, h + gh * 0.72 * t))
			for i in 5:                            # ronde kap
				var a := (i + 1) / 6.0 * PI / 2
				rechts.append(Vector2(c + hals * cos(a), h + gh * 0.72 + gh * 0.28 * sin(a)))
		"tuit":
			rechts.append(Vector2(c + 0.25, h + gh - 0.2))
			rechts.append(Vector2(c + 0.25, h + gh))
		_:
			rechts.append(Vector2(w, h + gh))
	var omtrek := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h)])
	for p in rechts:
		omtrek.append(p)
	for i in range(rechts.size() - 1, -1, -1):
		var p := rechts[i]
		if absf(p.x - c) > 0.001:
			omtrek.append(Vector2(w - p.x, p.y))
	omtrek.append(Vector2(0, h))
	return omtrek


# --- vormen ------------------------------------------------------------------------------------

static func _mat(kleur: Color, soort: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GEBOUW
	m.set_shader_parameter("kleur", kleur)
	m.set_shader_parameter("soort", soort)
	return m


static func _blok(ouder: Node3D, maat: Vector3, plek: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = maat
	mi.mesh = b
	mi.position = plek
	mi.material_override = mat
	ouder.add_child(mi)
	return mi


static func _stuk(ouder: Node3D, mesh: Mesh, mat: Material, plek: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = plek
	mi.material_override = mat
	ouder.add_child(mi)
	return mi


## Een vlakke omtrek in XY, uitgetrokken van z = 0 naar z = -diepte.
static func _prisma(omtrek: PackedVector2Array, diepte: float) -> ArrayMesh:
	var p := omtrek
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drie := Geometry2D.triangulate_polygon(p)
	for i in range(0, drie.size(), 3):
		var a := p[drie[i]]
		var b := p[drie[i + 1]]
		var c := p[drie[i + 2]]
		_drie(st, Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(c.x, c.y, 0), Vector3(0, 0, 1))
		_drie(st, Vector3(a.x, a.y, -diepte), Vector3(b.x, b.y, -diepte), Vector3(c.x, c.y, -diepte), Vector3(0, 0, -1))
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var d := b - a
		var n := Vector3(d.y, -d.x, 0).normalized()
		var a0 := Vector3(a.x, a.y, 0)
		var b0 := Vector3(b.x, b.y, 0)
		var a1 := Vector3(a.x, a.y, -diepte)
		var b1 := Vector3(b.x, b.y, -diepte)
		_drie(st, a0, b0, b1, n)
		_drie(st, a0, b1, a1, n)
	return st.commit()


## Driehoek met de goede draairichting voor normaal n (Godot: met de klok mee is de voorkant).
static func _drie(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	st.set_normal(n)
	st.set_uv(Vector2(a.x, a.y))
	st.add_vertex(a)
	st.set_normal(n)
	st.set_uv(Vector2(b.x, b.y))
	st.add_vertex(b)
	st.set_normal(n)
	st.set_uv(Vector2(c.x, c.y))
	st.add_vertex(c)
