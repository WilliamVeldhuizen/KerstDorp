extends RefCounted
## Hoofden naar echte beelden (modellen/*.bin, zie modellen/LICENTIE.md): mensen en het paard.
## Een .bin bevat punten, normalen, een masker (x haar, y lippen en blos, z oog, w baard) en driehoeken.

const Bouwer := preload("res://bouwer.gd")

static var _data := {}
static var _klaar := {}


static func _lees(naam: String) -> Array:
	if not _data.has(naam):
		var b := FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://modellen/%s.bin" % naam))
		var nv := b.decode_s32(0)
		var ni := b.decode_s32(4)
		var p := 8
		var delen := []
		for maat: int in [12, 12, 16]:
			delen.append(b.slice(p, p + nv * maat))
			p += nv * maat
		_data[naam] = [delen[0].to_vector3_array(), delen[1].to_vector3_array(), delen[2].to_vector4_array(), b.slice(p, p + ni * 4).to_int32_array()]
	return _data[naam]


## soort: man, vrouw of kind.
static func mens(soort: String, huid: Color, haar: Color, baard: bool) -> Mesh:
	var sleutel := [soort, huid, haar, baard].hash()
	if _klaar.has(sleutel):
		return _klaar[sleutel]
	var d := _lees("hoofd")
	var v: PackedVector3Array = d[0].duplicate()
	var m: PackedVector4Array = d[2]
	var kl := PackedColorArray()
	var uv := PackedVector2Array()
	kl.resize(v.size())
	uv.resize(v.size())
	var rood := huid.lerp(Color(0.60, 0.20, 0.17), 0.55)
	for i in v.size():
		var p := v[i]
		var q := m[i]
		var h := maxf(q.x, q.w) if baard else q.x
		var c := huid.lerp(rood, q.y * (0.75 if soort == "man" else 0.95)).lerp(haar, h)
		if q.z > 0.75:
			c = Color(0.10, 0.07, 0.05)
		elif q.z > 0.25:
			c = Color(0.62, 0.59, 0.56)
		kl[i] = c
		uv[i] = Vector2(Bouwer.HAAR if h > 0.6 else Bouwer.HUID, 0.0)
		if baard and q.w > 0.0:                                 # baard: dikker, en langer bij de kin
			p += d[1][i] * 0.028 * q.w
			p.y -= 0.05 * q.w * smoothstep(0.10, -0.02, p.y) * smoothstep(0.0, 0.2, p.z)
		if soort != "man" and q.z < 0.25:
			var klein := soort == "kind"
			var neus := smoothstep(0.075, 0.02, absf(p.x)) * smoothstep(0.03, 0.10, p.y) * smoothstep(0.25, 0.18, p.y) * smoothstep(0.17, 0.24, p.z)
			p.z -= neus * (0.028 if klein else 0.012)
			p.x *= lerpf(0.92 if not klein else 1.0, 1.0, smoothstep(-0.02, 0.16, p.y))
			if klein:                                           # rond gezicht, bolle wangen
				var wang := smoothstep(0.10, 0.0, Vector2(absf(p.x) - 0.10, p.y - 0.10).length()) * smoothstep(0.02, 0.12, p.z)
				p += Vector3(signf(p.x) * 0.014, 0.0, 0.014) * wang
				p.y = lerpf(p.y, p.y * 0.86 + 0.028, smoothstep(0.2, 0.0, p.y))
		v[i] = p
	_klaar[sleutel] = _mesh(v, d[1], kl, uv, d[3])
	return _klaar[sleutel]


static func paard(vacht: Color, manen: Color) -> Mesh:
	var d := _lees("paardenhoofd")
	var m: PackedVector4Array = d[2]
	var kl := PackedColorArray()
	var uv := PackedVector2Array()
	for q in m:
		var c := vacht.lerp(Color(0.10, 0.07, 0.06), q.y * 0.8).lerp(manen, q.x)
		kl.append(Color(0.02, 0.015, 0.01) if q.z > 0.5 else c)
		uv.append(Vector2(Bouwer.METAAL if q.z > 0.5 else Bouwer.HAAR, 0.0))
	return _mesh(d[0], d[1], kl, uv, d[3])


## Met minder driehoeken in de verte.
static func _mesh(v: PackedVector3Array, n: PackedVector3Array, kl: PackedColorArray, uv: PackedVector2Array, idx: PackedInt32Array) -> Mesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = kl
	a[Mesh.ARRAY_TEX_UV2] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 60.0, [])
	return im.get_mesh()


## Het lijf van een model gladder: elke driehoek in vieren, bol gemaakt met de gemiddelde normalen.
## Driehoeken die vooral aan de botten in `weg` vastzitten vallen eruit. kleur(plek, oude kleur) -> Color.
static func gladder(mesh: Mesh, botten: Skin, weg: Array, kleuren: Array, kleur: Callable) -> ArrayMesh:
	var plek_n := {}                                            # normalen per plek, over alle vlakken heen
	var lagen := []
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		lagen.append(a)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			var nn := (v[idx[i + 2]] - v[idx[i]]).cross(v[idx[i + 1]] - v[idx[i]])
			for k in 3:
				var p := v[idx[i + k]].snappedf(0.00001)
				plek_n[p] = plek_n.get(p, Vector3.ZERO) + nn
	var uit := ArrayMesh.new()
	for s in lagen.size():
		var a: Array = lagen[s]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var ge: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := bo.size() / v.size()
		var nv := PackedVector3Array()
		var nn := PackedVector3Array()
		var nb := PackedInt32Array()
		var nw := PackedFloat32Array()
		var kl := PackedColorArray()
		var uv := PackedVector2Array()
		for i in range(0, idx.size(), 3):
			var stem := 0.0
			var hoek := []                                      # per hoek: plek, normaal, gewicht per bot
			for k in 3:
				var q := idx[i + k]
				var g := {}
				for b in per:
					var w := ge[q * per + b]
					if w > 0.0:
						var bot := bo[q * per + b]
						g[bot] = g.get(bot, 0.0) + w
						if botten.get_bind_name(bot) in weg:
							stem += w / 3.0
				hoek.append([v[q], (plek_n[v[q].snappedf(0.00001)] as Vector3).normalized(), g])
			if stem > 0.5:
				continue
			for k in 3:
				hoek.append(_midden(hoek[k], hoek[(k + 1) % 3]))
			for d: int in [0, 3, 5, 3, 1, 4, 5, 4, 2, 3, 4, 5]:
				var h: Array = hoek[d]
				nv.append(h[0])
				nn.append(h[1])
				var c: Color = kleur.call(h[0], kleuren[s])
				kl.append(c)
				uv.append(Vector2(Bouwer.HAAR, 0.0))
				var rij: Array = (h[2] as Dictionary).keys()
				rij.sort_custom(func(x: int, y: int) -> bool: return h[2][x] > h[2][y])
				var som := 0.0
				for b in mini(4, rij.size()):
					som += h[2][rij[b]]
				for b in 4:
					nb.append(rij[b] if b < rij.size() else 0)
					nw.append(h[2][rij[b]] / som if b < rij.size() else 0.0)
		if nv.is_empty():
			continue
		var n := []
		n.resize(Mesh.ARRAY_MAX)
		n[Mesh.ARRAY_VERTEX] = nv
		n[Mesh.ARRAY_NORMAL] = nn
		n[Mesh.ARRAY_COLOR] = kl
		n[Mesh.ARRAY_TEX_UV2] = uv
		n[Mesh.ARRAY_BONES] = nb
		n[Mesh.ARRAY_WEIGHTS] = nw
		uit.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, n)
	return uit


static func _midden(a: Array, b: Array) -> Array:
	var m: Vector3 = (a[0] + b[0]) / 2.0
	var pa := m - (a[1] as Vector3) * (m - (a[0] as Vector3)).dot(a[1])
	var pb := m - (b[1] as Vector3) * (m - (b[0] as Vector3)).dot(b[1])
	var g := {}
	for bron: Dictionary in [a[2], b[2]]:
		for bot: int in bron:
			g[bot] = g.get(bot, 0.0) + bron[bot] * 0.5
	return [m.lerp((pa + pb) / 2.0, 0.7), ((a[1] as Vector3) + (b[1] as Vector3)).normalized(), g]
