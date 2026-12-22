extends RefCounted
## Verzamelt vormen tot een enkel mesh: een heel gebouw is dan maar een tekenopdracht.
## Verf: [Color, soort, sneeuw]. Soorten staan in shaders/gebouw.gdshader; sneeuw = true legt sneeuw
## op vlakken die omhoog kijken.

const EFFEN := 0
const BAKSTEEN := 1
const PLANKEN := 2
const PANNEN := 3
const RIET := 4
const LICHT := 5            # geeft zelf licht
const SNEEUW := 6
const METAAL := 7
const STOF := 9              # wol: kleren, zeil
const HUID := 10
const BAST := 11
const ROTS := 12
const HAAR := 13

const WIT := [Color(0.80, 0.76, 0.67), EFFEN, true]
const VERS := [Color(0.93, 0.95, 1.0), SNEEUW, false]
const HOUT := [Color(0.40, 0.26, 0.16), PLANKEN, true]
const ZWART := [Color(0.07, 0.08, 0.09), METAAL, true]
const GOUD := [Color(0.80, 0.58, 0.24), METAAL, false]

static var _voorraad := {}
static var _materiaal: ShaderMaterial
static var _fotos: Array = []
static var _golf: FastNoiseLite

static var uitlezen := false             # voor uitlezen.gd: losse spullen worden alleen genoteerd, niet gebouwd

var dingen: Array = []                   # [naam, plek in het gebouw], zie Huis.spullen
var basis_xf := Transform3D.IDENTITY     # verschuift alles wat hierna wordt toegevoegd
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _t := PackedVector2Array()
var _i := PackedInt32Array()


static func xf(plek: Vector3, draai := Vector3.ZERO, schaal := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(draai) * Basis.from_scale(schaal), plek)


func voeg(vorm: Array, waar: Transform3D, verf: Array) -> void:
	var t := basis_xf * waar
	var v: PackedVector3Array = vorm[0]
	var n: PackedVector3Array = vorm[1]
	var idx: PackedInt32Array = vorm[2]
	var begin := _v.size()
	_v.append_array(t * v)
	_n.append_array(Transform3D(t.basis.inverse().transposed(), Vector3.ZERO) * n)
	var kl := PackedColorArray()
	kl.resize(v.size())
	kl.fill(verf[0])
	_c.append_array(kl)
	var s := PackedVector2Array()
	s.resize(v.size())
	s.fill(Vector2(float(verf[1]), 1.0 if verf[2] else 0.0))
	_t.append_array(s)
	for k in idx:
		_i.append(begin + k)


func blok(maat: Vector3, plek: Vector3, verf: Array, draai := Vector3.ZERO) -> void:
	voeg(_blokvorm(), xf(plek, draai, maat), verf)


## Blok met ronde randen; met VERS een dik pak sneeuw.
func kussen(maat: Vector3, plek: Vector3, verf: Array, draai := Vector3.ZERO, r := 0.12) -> void:
	voeg(_kussenvorm(maat, r), xf(plek, draai), verf)


## Pak sneeuw op een dakvlak: ongelijk dik, met een ronde, rafelige rand. maat.y is de gemiddelde dikte.
func sneeuwdek(maat: Vector3, plek: Vector3, draai := Vector3.ZERO, rafel := 0.18) -> void:
	if _golf == null:
		_golf = FastNoiseLite.new()
		_golf.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_golf.frequency = 0.42
		_golf.fractal_octaves = 3
	var o := (basis_xf * plek) * 7.3
	var us := _verdeel(maat.x)
	var ws := _verdeel(maat.z)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for w in ws:
		for u in us:
			var x := u * maat.x
			var z := w * maat.z
			var e := minf((0.5 - absf(u)) * maat.x, (0.5 - absf(w)) * maat.z)
			var t := 1.0 - clampf(e / 0.30, 0.0, 1.0)
			var dik := maat.y * (1.05 + 0.85 * _golf.get_noise_3d(x + o.x, z + o.z, o.y))
			var y := -maat.y * 0.5 + dik * sqrt(maxf(0.0, 1.0 - t * t))
			x += pow(absf(u) * 2.0, 5.0) * signf(u) * rafel * 1.8 * _golf.get_noise_3d(z * 2.2 + o.z, o.x + signf(u) * 9.0, 3.0)
			z += pow(absf(w) * 2.0, 5.0) * signf(w) * rafel * 1.8 * _golf.get_noise_3d(x * 2.2 + o.x, o.z + signf(w) * 9.0, 8.0)
			v.append(Vector3(x, y, z))
			n.append(Vector3.ZERO)
	var br := us.size()
	for j in ws.size() - 1:
		for i in br - 1:
			var a := j * br + i
			for d: Array in [[a, a + 1, a + br], [a + 1, a + br + 1, a + br]]:
				var nn := (v[d[1]] - v[d[0]]).cross(v[d[2]] - v[d[0]])
				if nn.y < 0.0:
					nn = -nn
				for k: int in d:
					n[k] += nn
				_drie(v, idx, d[0], d[1], d[2], nn)
	for i in n.size():
		n[i] = n[i].normalized()
	voeg([v, n, idx], xf(plek, draai), VERS)


## Punten van -0.5 tot 0.5, dichter op elkaar bij de randen.
static func _verdeel(l: float) -> Array[float]:
	var p: Array[float] = []
	for r: float in [0.0, 0.03, 0.09, 0.18, 0.30]:
		p.append(minf(r, l * 0.45) / l - 0.5)
	var midden := l - 0.6
	var aantal := maxi(2, int(midden / 0.24))
	for i in range(1, aantal):
		p.append((0.30 + midden * i / aantal) / l - 0.5)
	for r: float in [0.30, 0.18, 0.09, 0.03, 0.0]:
		p.append(0.5 - minf(r, l * 0.45) / l)
	return p


func bol(r: float, plek: Vector3, verf: Array, schaal := Vector3.ONE) -> void:
	voeg(_bolvorm(), xf(plek, Vector3.ZERO, schaal * r), verf)


## Staande kegel of cilinder; plek is het midden van de onderkant.
func cil(r_onder: float, r_boven: float, h: float, plek: Vector3, verf: Array, zijden := 12, draai := Vector3.ZERO) -> void:
	var p := PackedVector2Array([Vector2(0, 0), Vector2(r_onder, 0), Vector2(r_boven, h), Vector2(0, h)])
	voeg(draaivorm(p, zijden, true), xf(plek, draai), verf)


## Omwentelingsvorm uit (straal, hoogte)-punten van onder naar boven.
func draai(profiel: PackedVector2Array, plek: Vector3, verf: Array, zijden := 14, hoekig := false, rot := Vector3.ZERO) -> void:
	voeg(draaivorm(profiel, zijden, hoekig), xf(plek, rot), verf)


## Vlakke omtrek in XY, uitgetrokken van z = 0 naar z = -diepte.
func plaat(omtrek: PackedVector2Array, diepte: float, plek: Vector3, verf: Array, rot := Vector3.ZERO) -> void:
	voeg(_plaatvorm(omtrek, diepte), xf(plek, rot), verf)


## Balk tussen twee punten.
func balk(a: Vector3, b: Vector3, dik: float, verf: Array, dik2 := -1.0, zijden := 5) -> void:
	var d := b - a
	if d.length() < 0.001:
		return
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var p := PackedVector2Array([Vector2(0, 0), Vector2(dik, 0), Vector2(dik if dik2 < 0 else dik2, d.length()), Vector2(0, d.length())])
	voeg(draaivorm(p, zijden, false), Transform3D(Basis(x, y, x.cross(y)), a), verf)


func klaar(ouder: Node3D) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV2] = _t
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	if not _v.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = materiaal()
	if not dingen.is_empty():
		mi.set_meta("dingen", dingen)
	ouder.add_child(mi)
	return mi


static func materiaal() -> ShaderMaterial:
	if _materiaal == null:
		_materiaal = ShaderMaterial.new()
		_materiaal.shader = preload("res://shaders/gebouw.gdshader")
		geef_fotos(_materiaal)
	return _materiaal


## De materiaalfoto's (texturen/, gemaakt met texturen_maken.py) aan een shader met materiaal.gdshaderinc geven.
static func geef_fotos(m: ShaderMaterial) -> void:
	if _fotos.is_empty():
		for wat: String in ["kleur", "detail"]:
			var lagen: Array[Image] = []
			for i in 9:
				var beeld := Image.load_from_file(ProjectSettings.globalize_path("res://texturen/%d_%s.jpg" % [i, wat]))
				beeld.convert(Image.FORMAT_RGB8)
				beeld.generate_mipmaps()
				lagen.append(beeld)
			var t := Texture2DArray.new()
			t.create_from_images(lagen)
			_fotos.append(t)
	m.set_shader_parameter("fotokleur", _fotos[0])
	m.set_shader_parameter("fotodetail", _fotos[1])


# --- vormen: [punten, normalen, indexen] --------------------------------------------------------

## Driehoek met de goede draairichting (Godot: met de klok mee is de voorkant).
static func _drie(v: PackedVector3Array, idx: PackedInt32Array, a: int, b: int, c: int, n: Vector3) -> void:
	idx.append(a)
	if (v[b] - v[a]).cross(v[c] - v[a]).dot(n) > 0.0:
		idx.append(c)
		idx.append(b)
	else:
		idx.append(b)
		idx.append(c)


static func _blokvorm() -> Array:
	if not _voorraad.has("blok"):
		var a := BoxMesh.new().get_mesh_arrays()
		_voorraad["blok"] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_INDEX]]
	return _voorraad["blok"]


static func _bolvorm() -> Array:
	if not _voorraad.has("bol"):
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 20
		s.rings = 11
		var a := s.get_mesh_arrays()
		_voorraad["bol"] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_INDEX]]
	return _voorraad["bol"]


static func _kussenvorm(maat: Vector3, r: float) -> Array:
	var h := maat / 2
	r = minf(r, minf(h.x, minf(h.y, h.z)))
	var sleutel := "k%.2f_%.2f_%.2f_%.2f" % [maat.x, maat.y, maat.z, r]
	if _voorraad.has(sleutel):
		return _voorraad[sleutel]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var rand: Array = []
	for a in 3:
		rand.append([-h[a], -h[a] + r * 0.35, -h[a] + r, h[a] - r, h[a] - r * 0.35, h[a]])
	for a in 3:
		var u := (a + 1) % 3
		var w := (a + 2) % 3
		for kant: float in [-1.0, 1.0]:
			var begin := v.size()
			for i in 6:
				for j in 6:
					var p := Vector3.ZERO
					p[a] = kant * h[a]
					p[u] = rand[u][i]
					p[w] = rand[w][j]
					var kern := p.clamp(-h + Vector3.ONE * r, h - Vector3.ONE * r)
					var nn := (p - kern).normalized()
					v.append(kern + nn * r)
					n.append(nn)
			var buiten := Vector3.ZERO
			buiten[a] = kant
			for i in 5:
				for j in 5:
					var q := begin + i * 6 + j
					_drie(v, idx, q, q + 1, q + 7, buiten)
					_drie(v, idx, q, q + 7, q + 6, buiten)
	_voorraad[sleutel] = [v, n, idx]
	return _voorraad[sleutel]


static func draaivorm(p: PackedVector2Array, zijden: int, hoekig: bool) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var norm: Array[Vector2] = []                              # per stuk; ronde vormen vloeien in elkaar over
	for s in p.size() - 1:
		var r := p[s + 1] - p[s]
		norm.append(Vector2(r.y, -r.x).normalized())
	for s in p.size() - 1:
		var a := p[s]
		var b := p[s + 1]
		var d := b - a
		if d.length() < 0.0001:
			continue
		var plat := norm[s]                                  # naar buiten
		var na := plat
		var nb := plat
		if not hoekig and s > 0 and norm[s - 1].dot(plat) > 0.45:
			na = (norm[s - 1] + plat).normalized()
		if not hoekig and s < norm.size() - 1 and norm[s + 1].dot(plat) > 0.45:
			nb = (norm[s + 1] + plat).normalized()
		for k in zijden:
			var h0 := TAU * k / zijden
			var h1 := TAU * (k + 1) / zijden
			var hm := (h0 + h1) / 2
			var begin := v.size()
			for hoek: float in [h0, h1]:
				var nh := hm if hoekig and zijden <= 8 else hoek
				for q: Vector2 in [a, b]:
					v.append(Vector3(cos(hoek) * q.x, q.y, sin(hoek) * q.x))
					var m2 := na if q == a else nb
					n.append(Vector3(cos(nh) * m2.x, m2.y, sin(nh) * m2.x).normalized())
			var m := Vector3(cos(hm) * plat.x, plat.y, sin(hm) * plat.x)
			if a.x > 0.0001:
				_drie(v, idx, begin, begin + 1, begin + 2, m)
			if b.x > 0.0001:
				_drie(v, idx, begin + 1, begin + 3, begin + 2, m)
	return [v, n, idx]


static func _plaatvorm(omtrek: PackedVector2Array, diepte: float) -> Array:
	var p := omtrek.duplicate()
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var drie := Geometry2D.triangulate_polygon(p)
	if drie.is_empty():
		push_warning("Omtrek is niet in driehoeken te verdelen")
	for kant: float in [1.0, -1.0]:
		var begin := v.size()
		for q in p:
			v.append(Vector3(q.x, q.y, 0.0 if kant > 0 else -diepte))
			n.append(Vector3(0, 0, kant))
		for i in range(0, drie.size(), 3):
			_drie(v, idx, begin + drie[i], begin + drie[i + 1], begin + drie[i + 2], Vector3(0, 0, kant))
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var nn := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		var begin := v.size()
		for q: Vector2 in [a, b]:
			for z: float in [0.0, -diepte]:
				v.append(Vector3(q.x, q.y, z))
				n.append(nn)
		_drie(v, idx, begin, begin + 1, begin + 2, nn)
		_drie(v, idx, begin + 1, begin + 3, begin + 2, nn)
	return [v, n, idx]
