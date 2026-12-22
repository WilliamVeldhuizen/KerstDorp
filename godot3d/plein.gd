extends RefCounted
## Alles wat op het plein staat: kraampjes, kerstboom, draaiorgel, pomp, sneeuwpop, vijver, bomen, lantaarns.

const Bouwer := preload("res://bouwer.gd")
const Huis := preload("res://huis.gd")


static func kraam(n: Node3D, kleur: Color, waar: Array, uit: Dictionary, rng: RandomNumberGenerator) -> void:
	var b := Bouwer.new()
	for x: float in [-1.45, 1.45]:
		b.blok(Vector3(0.12, 2.25, 0.12), Vector3(x, 1.12, 0.75), Bouwer.HOUT)
		b.blok(Vector3(0.12, 2.75, 0.12), Vector3(x, 1.37, -0.75), Bouwer.HOUT)
	b.blok(Vector3(3.1, 0.95, 0.75), Vector3(0, 0.48, 0.45), Bouwer.HOUT)
	b.blok(Vector3(3.3, 0.08, 0.95), Vector3(0, 0.99, 0.48), [Color(0.55, 0.36, 0.2), 2, false])
	b.blok(Vector3(3.0, 1.6, 0.06), Vector3(0, 1.75, -0.75), [Color(0.48, 0.3, 0.17), 2, false])
	# gestreept dak
	for i in 10:
		var k := kleur if i % 2 == 0 else Color(0.84, 0.79, 0.69)
		var x := -1.62 + 0.36 * i
		b.blok(Vector3(0.36, 0.06, 2.15), Vector3(x, 2.58, 0.05), [k, 0, false], Vector3(0.3, 0, 0))
		b.blok(Vector3(0.36, 0.28, 0.05), Vector3(x, 2.13, 1.08), [k, 0, false])
	b.sneeuwdek(Vector3(3.8, 0.32, 1.85), Vector3(0, 2.93, -0.42), Vector3(0.3, 0, 0), 0.22)
	# koopwaar in bakjes: elke kraam zijn eigen kleuren
	for bak in 4:
		var bx := -1.15 + bak * 0.77
		b.blok(Vector3(0.66, 0.14, 0.62), Vector3(bx, 1.1, 0.55), [Color(0.62, 0.42, 0.24), 2, false], Vector3(0.25, 0, 0))
		var k: Color = waar[bak % waar.size()]
		for i in 9:
			b.bol(0.1, Vector3(bx - 0.2 + (i % 3) * 0.2, 1.24 - (i / 3) * 0.05, 0.36 + (i / 3) * 0.19), [k.lerp(Color(0.3, 0.2, 0.12), rng.randf() * 0.45), 0, false])
	for i in 6:                                            # hangend aan de achterwand
		b.bol(0.11, Vector3(-1.2 + i * 0.48, 1.95 - 0.1 * (i % 2), -0.62), [waar[i % waar.size()], 0, false])
	Huis.spullen(b, ["mand", "ton", "kist"][rng.randi() % 3], Vector3(2.15, 0, 0.5), rng)
	for x: float in [-1.3, 0.0, 1.3]:                        # schragen en touwwerk
		b.balk(Vector3(x, 2.05, 1.05), Vector3(x + 0.12, 1.75, 1.05), 0.015, Bouwer.HOUT)
	for i in 5:
		b.bol(0.09, Vector3(-1.3 + i * 0.3, 1.04, 0.9), [Color(0.10, 0.24, 0.13), 0, false], Vector3(1.6, 0.7, 0.8))
	b.klaar(n)
	Huis.slinger(uit, n, Vector3(-1.75, 1.95, 1.12), Vector3(1.75, 1.95, 1.12), 0.05, 0.25, Color(1.0, 0.75, 0.3))
	Huis.lamp(n, Vector3(0, 1.85, 0.5), Color(1.0, 0.72, 0.38), 2.4, 4.2)


static func kerstboom(n: Node3D, h: float, uit: Dictionary, rng: RandomNumberGenerator, groot := true) -> void:
	var b := Bouwer.new()
	var s := h / 8.5
	b.cil(0.28 * s, 0.22 * s, 6.0 * s, Vector3.ZERO, [Color(0.17, 0.13, 0.10), Bouwer.BAST, false], 9)
	b.klaar(n)
	spar(n, h * 0.94, 3.0 * s, 30 if groot else 13, 21 if groot else 12, 0.62, rng).set_meta("spar", [h * 0.94, 3.0 * s])
	# kerstballen en lampjes in een spiraal
	var ballen := Bouwer.new()
	var aantal := 170 if groot else 34
	for j in aantal:
		var t := j / float(aantal)
		var y := (0.95 + t * 6.7) * s
		var r := lerpf(2.95, 0.3, t) * s
		var a := t * TAU * (9.0 if groot else 5.0)
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		if j % 5 == 2 and groot:
			ballen.bol(0.13, p, [[Color(0.62, 0.08, 0.06), Color(0.80, 0.56, 0.18), Color(0.55, 0.12, 0.08)][j / 5 % 3], Bouwer.METAAL, false])
		else:
			uit["lampjes"].append([n.to_global(p), Huis.LAMPKLEUREN[j % 5], null])
	# ster
	var ster := PackedVector2Array()
	for i in 10:
		var r := (0.55 if i % 2 == 0 else 0.23) * s
		ster.append(Vector2(sin(i * PI / 5) * r, cos(i * PI / 5) * r))
	ballen.plaat(ster, 0.12, Vector3(0, 8.75 * s, 0.06), [Color(1.0, 0.80, 0.42), Bouwer.LICHT, false])
	ballen.klaar(n).set_meta("ballen", true)
	if groot:
		Huis.lamp(n, Vector3(0, 1.0, 3.6), Color(1.0, 0.64, 0.28), 1.8, 8.0)
		Huis.lamp(n, Vector3(1.5, 5.5, 3.0), Color(1.0, 0.8, 0.5), 2.2, 5.0)


static var _takmat: ShaderMaterial


## Een spar van losse takken, elk twee gebogen kaarten met de getekende tak. sneeuw: 0 tot 1.
static func spar(n: Node3D, h: float, straal: float, lagen: int, takken: int, sneeuw: float, rng: RandomNumberGenerator) -> MeshInstance3D:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var kl := PackedColorArray()
	var idx := PackedInt32Array()
	for l in lagen:
		var t := float(l) / (lagen - 1)
		var r := straal * lerpf(1.0, 0.13, pow(t, 0.92))
		var y := h * lerpf(0.10, 0.93, t)
		var aantal := maxi(5, int(lerpf(takken, 5, t)))
		for k in aantal:
			var a := (k + 0.5 * (l % 2) + rng.randf_range(-0.2, 0.2)) * TAU / aantal
			var uit_ := Vector3(cos(a), 0, sin(a))
			var zij := Vector3(-sin(a), 0, cos(a))
			var lang := r * rng.randf_range(0.86, 1.12)
			var hang := lerpf(0.42, -0.35, t) + rng.randf_range(-0.07, 0.07)      # onderaan hangend, bovenaan omhoog
			var tint := Color(0.10, 0.22, 0.13).lerp(Color(0.21, 0.33, 0.17), rng.randf())
			for kaart in 2:
				var kantel := (0.45 if kaart == 0 else -0.5) + rng.randf_range(-0.15, 0.15)
				var dwars := (zij * cos(kantel) + Vector3.UP * sin(kantel)) * lang * 0.34
				var begin := v.size()
				for q in 4:
					var u := q / 3.0
					var m := uit_ * lang * u + Vector3(0, y + lang * hang * (1.0 - u) + lang * 0.16 * u * u - lang * 0.16, 0)
					for kant: float in [-1.0, 1.0]:
						v.append(m + dwars * kant)
						nn.append((uit_ * (0.35 + 0.5 * u) + Vector3.UP * 0.75 + zij * kant * 0.25).normalized())
						uv.append(Vector2(0.5 + kant * 0.5, 1.0 - u))
						kl.append(Color(tint * lerpf(0.42, 1.0, u), sneeuw * lerpf(0.5, 1.1, u)))
				for q in 3:
					var i := begin + q * 2
					idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
	# donkere kern, zodat je niet door de boom heen kijkt
	var kern := v.size()
	for q in 9:
		var a := q * TAU / 8
		var uit_ := Vector3(cos(a), 0, sin(a))
		v.append_array([uit_ * straal * 0.55 + Vector3(0, h * 0.10, 0), uit_ * 0.01 + Vector3(0, h * 0.95, 0)])
		nn.append_array([uit_, uit_])
		uv.append_array([Vector2(0.5, 0.55), Vector2(0.5, 0.55)])
		kl.append_array([Color(0.035, 0.07, 0.05, 0.0), Color(0.05, 0.10, 0.07, 0.0)])
		if q < 8:
			var i := kern + q * 2
			idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_NORMAL] = nn
	d[Mesh.ARRAY_TEX_UV] = uv
	d[Mesh.ARRAY_COLOR] = kl
	d[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	mesh.surface_set_material(0, takmateriaal())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	n.add_child(mi)
	return mi


static func takmateriaal() -> ShaderMaterial:
	if _takmat == null:
		var beeld := Image.load_from_file(ProjectSettings.globalize_path("res://texturen/tak.png"))
		beeld.generate_mipmaps()
		_takmat = ShaderMaterial.new()
		_takmat.shader = preload("res://shaders/tak.gdshader")
		_takmat.set_shader_parameter("tak", ImageTexture.create_from_image(beeld))
	return _takmat


static func orgel(n: Node3D, uit: Dictionary) -> Node3D:
	var b := Bouwer.new()
	var rood := [Color(0.55, 0.11, 0.08), 0, false]
	b.blok(Vector3(3.0, 0.55, 1.3), Vector3(0, 0.95, 0), [Color(0.13, 0.27, 0.21), 0, false])
	b.blok(Vector3(2.8, 1.7, 0.9), Vector3(0, 2.05, -0.1), rood)
	b.plaat(PackedVector2Array([Vector2(-1.6, 2.9), Vector2(1.6, 2.9), Vector2(1.2, 3.4), Vector2(0.5, 3.6), Vector2(0, 3.95), Vector2(-0.5, 3.6), Vector2(-1.2, 3.4)]), 0.95, Vector3(0, 0, 0.4), [Color(0.13, 0.27, 0.21), 0, false])
	b.kussen(Vector3(3.0, 0.2, 0.9), Vector3(0, 3.45, -0.15), Bouwer.VERS, Vector3.ZERO, 0.09)
	b.blok(Vector3(3.3, 0.12, 1.1), Vector3(0, 2.92, 0), Bouwer.GOUD)
	b.blok(Vector3(3.2, 0.1, 1.4), Vector3(0, 1.25, 0), Bouwer.GOUD)
	for i in 11:                                           # orgelpijpen
		var x := (i - 5) * 0.17
		var h := 1.3 - absf(i - 5) * 0.09
		b.cil(0.065, 0.065, h, Vector3(x, 1.4, 0.42), Bouwer.GOUD, 8)
	for x: float in [-1.2, 1.2]:                           # zijpanelen met een beeldje
		b.blok(Vector3(0.42, 1.4, 0.08), Vector3(x, 2.05, 0.38), [Color(0.96, 0.9, 0.75), 0, false])
		b.draai(PackedVector2Array([Vector2(0.17, 1.35), Vector2(0.08, 1.95), Vector2(0.0, 2.05)]), Vector3(x, 0, 0.55), [Color(0.2, 0.4, 0.75), 0, false], 10)
		b.bol(0.1, Vector3(x, 2.1, 0.55), [Color(0.95, 0.75, 0.6), 0, false])
	for x: float in [-1.05, 1.05]:
		for z: float in [-0.7, 0.7]:
			wiel(b, Vector3(x, 0.5, z), 0.5)
	b.klaar(n)
	Huis.slinger(uit, n, Vector3(-1.6, 3.0, 0.6), Vector3(1.6, 3.0, 0.6), 0.0, 0.26)
	Huis.lamp(n, Vector3(0, 2.2, 1.6), Color(1.0, 0.75, 0.4), 2.2, 4.0)
	# slinger aan de zijkant, wordt gedraaid door de orgelman
	var kruk := Node3D.new()
	kruk.position = Vector3(1.55, 1.6, -0.1)
	n.add_child(kruk)
	var k := Bouwer.new()
	k.blok(Vector3(0.06, 0.4, 0.08), Vector3(0, 0.2, 0), Bouwer.GOUD)
	k.blok(Vector3(0.3, 0.07, 0.07), Vector3(0.15, 0.38, 0), Bouwer.HOUT)
	k.klaar(kruk)
	return kruk


static func wiel(b: Bouwer, m: Vector3, r: float) -> void:
	for i in 12:
		var a := i * TAU / 12
		var p := m + Vector3(cos(a), sin(a), 0) * r
		b.balk(p, m + Vector3(cos(a + TAU / 12), sin(a + TAU / 12), 0) * r, 0.06, Bouwer.GOUD)
		if i % 2 == 0:
			b.balk(m, p, 0.03, Bouwer.GOUD)


static func pomp(n: Node3D) -> void:
	var b := Bouwer.new()
	var groen := [Color(0.13, 0.30, 0.25), Bouwer.METAAL, true]
	b.blok(Vector3(1.5, 0.3, 1.5), Vector3(0, 0.15, 0), [Color(0.58, 0.58, 0.62), 0, true])
	b.draai(PackedVector2Array([Vector2(0.36, 0.3), Vector2(0.36, 0.5), Vector2(0.24, 0.6), Vector2(0.22, 1.9), Vector2(0.34, 2.0), Vector2(0.34, 2.12), Vector2(0.12, 2.5), Vector2(0.0, 2.55)]), Vector3.ZERO, groen, 10)
	b.bol(0.13, Vector3(0, 2.62, 0), Bouwer.GOUD)
	b.balk(Vector3(0.15, 1.2, 0), Vector3(0.65, 1.1, 0), 0.07, groen)
	b.balk(Vector3(0.65, 1.1, 0), Vector3(0.7, 0.9, 0), 0.07, groen)
	b.balk(Vector3(-0.15, 1.7, 0), Vector3(-0.75, 2.0, 0), 0.05, groen)
	b.balk(Vector3(-0.75, 2.0, 0), Vector3(-0.95, 1.2, 0), 0.05, groen)
	b.cil(0.2, 0.25, 0.35, Vector3(0.7, 0.3, 0), Bouwer.HOUT, 10)
	b.kussen(Vector3(0.55, 0.14, 0.55), Vector3(0, 2.18, 0), Bouwer.VERS, Vector3.ZERO, 0.07)
	b.klaar(n)


static func sneeuwpop(n: Node3D) -> void:
	var b := Bouwer.new()
	b.bol(0.72, Vector3(0, 0.6, 0), Bouwer.VERS)
	b.bol(0.52, Vector3(0, 1.5, 0), Bouwer.VERS)
	b.bol(0.37, Vector3(0, 2.18, 0), Bouwer.VERS)
	b.cil(0.07, 0.0, 0.42, Vector3(0, 2.18, 0.33), [Color(1.0, 0.45, 0.1), 0, false], 8, Vector3(PI / 2, 0, 0))
	for x: float in [-0.13, 0.13]:
		b.bol(0.05, Vector3(x, 2.3, 0.33), Bouwer.ZWART)
	for y: float in [1.3, 1.52, 1.74]:
		b.bol(0.055, Vector3(0, y, 0.5), Bouwer.ZWART)
	for i in 5:
		b.bol(0.025, Vector3(-0.12 + i * 0.06, 2.04 + absf(i - 2) * 0.02, 0.35), Bouwer.ZWART)
	b.cil(0.42, 0.42, 0.05, Vector3(0, 2.46, 0), Bouwer.ZWART, 14)
	b.cil(0.27, 0.3, 0.5, Vector3(0, 2.48, 0), Bouwer.ZWART, 14)
	b.cil(0.285, 0.285, 0.1, Vector3(0, 2.52, 0), [Color(0.58, 0.10, 0.08), 0, false], 14)
	b.cil(0.33, 0.33, 0.15, Vector3(0, 1.88, 0), [Color(0.58, 0.10, 0.08), 0, false], 12)
	b.blok(Vector3(0.16, 0.6, 0.06), Vector3(0.2, 1.6, 0.46), [Color(0.58, 0.10, 0.08), 0, false], Vector3(-0.1, 0, 0.1))
	for s: float in [-1.0, 1.0]:
		b.balk(Vector3(s * 0.45, 1.6, 0), Vector3(s * 1.15, 2.0, 0.1), 0.035, Bouwer.HOUT)
		b.balk(Vector3(s * 0.95, 1.88, 0.07), Vector3(s * 1.05, 2.15, 0.1), 0.025, Bouwer.HOUT)
	b.klaar(n)


static func vijver(n: Node3D, rx: float, rz: float, rng: RandomNumberGenerator) -> void:
	var ijs := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 0.02
	c.radial_segments = 48
	ijs.mesh = c
	ijs.scale = Vector3(rx, 1, rz)
	ijs.position.y = 0.03
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ijs.gdshader")
	ijs.material_override = m
	n.add_child(ijs)
	var b := Bouwer.new()
	for i in 46:
		var a := i * TAU / 46
		var g := rng.randf_range(0.6, 1.0)
		b.bol(1.0, Vector3(cos(a) * (rx + 0.25), 0.0, sin(a) * (rz + 0.25)), Bouwer.VERS, Vector3(0.6 * g, 0.24 * g, 0.5 * g))
	b.klaar(n)


## Koek-en-zopie: een ronde rood-witte tent met een vlag.
static func koek_en_zopie(n: Node3D, uit: Dictionary) -> void:
	var b := Bouwer.new()
	for i in 12:
		var a := i * TAU / 12
		var k := Color(0.60, 0.12, 0.09) if i % 2 == 0 else Color(0.84, 0.79, 0.69)
		if not (i in [2, 3, 4]):                           # opening aan de voorkant
			b.blok(Vector3(0.74, 1.9, 0.05), Vector3(cos(a) * 1.35, 0.95, sin(a) * 1.35), [k, 0, false], Vector3(0, PI / 2 - a, 0))
		var p := [Vector3(cos(a - TAU / 24) * 1.75, 1.85, sin(a - TAU / 24) * 1.75), Vector3(cos(a + TAU / 24) * 1.75, 1.85, sin(a + TAU / 24) * 1.75), Vector3(0, 3.2, 0)]
		var norm: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
		if norm.y < 0:
			norm = -norm
		var v := PackedVector3Array(p)
		var idx := PackedInt32Array()
		Bouwer._drie(v, idx, 0, 1, 2, norm)
		b.voeg([v, PackedVector3Array([norm, norm, norm]), idx], Transform3D.IDENTITY, [k, 0, false])
	b.draai(PackedVector2Array([Vector2(0.75, 2.62), Vector2(0.45, 2.95), Vector2(0.0, 3.3)]), Vector3.ZERO, Bouwer.VERS, 12)
	b.blok(Vector3(1.9, 0.9, 0.4), Vector3(0, 0.45, 1.15), Bouwer.HOUT)
	b.cil(0.24, 0.28, 0.4, Vector3(-0.45, 0.9, 1.15), Bouwer.ZWART)            # ketel snert
	for i in 4:
		b.cil(0.07, 0.08, 0.16, Vector3(0.1 + i * 0.2, 0.9, 1.2), Bouwer.WIT, 8)
	b.balk(Vector3(0, 3.2, 0), Vector3(0, 4.7, 0), 0.04, Bouwer.HOUT)
	for i in 3:
		b.blok(Vector3(1.0, 0.2, 0.03), Vector3(0.52, 4.55 - i * 0.2, 0), [[Color(0.62, 0.10, 0.09), Color(0.86, 0.84, 0.78), Color(0.13, 0.22, 0.42)][i], 0, false])
	b.klaar(n)
	Huis.lamp(n, Vector3(0, 1.6, 0.9), Color(1.0, 0.7, 0.35), 2.6, 4.5)
	uit["rook"].append(n.to_global(Vector3(-0.45, 1.35, 1.15)))


static func kale_boom(n: Node3D, rng: RandomNumberGenerator) -> void:
	var b := Bouwer.new()
	_groei(b, Vector3.ZERO, Vector3(0.03, 1, 0.02), 1.5, 0.2, 5, rng)
	b.klaar(n)


static func _groei(b: Bouwer, p: Vector3, richting: Vector3, l: float, dik: float, diep: int, rng: RandomNumberGenerator) -> void:
	var e := p + richting.normalized() * l
	b.balk(p, e, dik, [Color(0.27, 0.21, 0.17), Bouwer.BAST, true], dik * 0.68, 9)
	if diep < 4 and absf(richting.normalized().y) < 0.88:
		b.balk(p + Vector3(0, dik * 0.8, 0), e + Vector3(0, dik * 0.55, 0), dik * 0.6, Bouwer.VERS, dik * 0.4, 5)
	if diep == 0:
		return
	var draai := rng.randf() * TAU
	for i in 3 if diep > 2 else 2:
		var a := draai + i * TAU / (3 if diep > 2 else 2) + rng.randf_range(-0.4, 0.4)
		var zij := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.5, 0.85)
		_groei(b, e, richting.normalized() + zij + Vector3(0, 0.12, 0), l * rng.randf_range(0.66, 0.82), dik * 0.66, diep - 1, rng)


static func lantaarn(n: Node3D, schaduw: bool) -> void:
	var b := Bouwer.new()
	b.draai(PackedVector2Array([Vector2(0.24, 0), Vector2(0.24, 0.25), Vector2(0.1, 0.45), Vector2(0.07, 0.6), Vector2(0.06, 2.9), Vector2(0.13, 3.0), Vector2(0.16, 3.08)]), Vector3.ZERO, Bouwer.ZWART, 8)
	b.cil(0.14, 0.23, 0.5, Vector3(0, 3.08, 0), [Color(0.10, 0.12, 0.15), Bouwer.METAAL, false], 4, Vector3(0, PI / 4, 0))
	var glas := Node3D.new()                                  # brandend glas, los zodat de lantaarn uit kan
	n.add_child(glas)
	var gb := Bouwer.new()
	gb.cil(0.15, 0.24, 0.5, Vector3(0, 3.08, 0), [Color(1.0, 0.72, 0.3), Bouwer.LICHT, false], 4, Vector3(0, PI / 4, 0))
	glas.set_meta("glas", true)
	gb.klaar(glas).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.cil(0.34, 0.06, 0.26, Vector3(0, 3.58, 0), Bouwer.ZWART, 4, Vector3(0, PI / 4, 0))
	b.kussen(Vector3(0.36, 0.14, 0.36), Vector3(0, 3.8, 0), Bouwer.VERS, Vector3.ZERO, 0.07)
	for i in 4:
		var a := i * PI / 2 + PI / 4
		b.balk(Vector3(cos(a) * 0.16, 3.08, sin(a) * 0.16), Vector3(cos(a) * 0.25, 3.58, sin(a) * 0.25), 0.018, Bouwer.ZWART)
	# dennengroen met een rode strik
	for i in 8:
		b.bol(0.09, Vector3(cos(i * TAU / 8) * 0.13, 2.72, sin(i * TAU / 8) * 0.13), [Color(0.11, 0.25, 0.14), 0, false])
	b.blok(Vector3(0.34, 0.14, 0.08), Vector3(0, 2.6, 0.17), [Color(0.58, 0.10, 0.08), 0, false])
	var mi := b.klaar(n)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("glas", glas)
	n.set_meta("lamp", Huis.lamp(n, Vector3(0, 3.3, 0), Color(1.0, 0.63, 0.28), 4.0, 9.0, schaduw))


## Achtergrond: donkere sparren en een tweede rij daken.
static func bos(n: Node3D, rng: RandomNumberGenerator) -> void:
	var soorten: Array = []
	for i in 4:
		var mi := spar(n, 1.0, rng.randf_range(0.22, 0.33), 16, 10, 1.15, rng)
		soorten.append(mi.mesh)
		mi.queue_free()
	for mesh: Mesh in soorten:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = 54
		for i in mm.instance_count:
			var x := rng.randf_range(-52, 52)
			var z := lerpf(-17.0, -40.0, pow(rng.randf(), 0.8))
			var h := rng.randf_range(3.2, 9.0) * (1.0 if rng.randf() < 0.75 else 0.55)
			if absf(x) > 26.0 and rng.randf() < 0.4:            # ook opzij van het dorp
				z = rng.randf_range(-16.0, 4.0)
			else:
				z -= vlak - 9.0
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), Vector3(x, heuvel(x, z) - 0.05 * h, z)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.set_meta("bos", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)


static var vlak := 9.0                            # hoe ver naar achteren de grond vlak blijft; dorp.gd zet dit per dorp


static func heuvel(x: float, z: float) -> float:
	var rand := smoothstep(20.0, 34.0, absf(x)) * 2.2 + smoothstep(-vlak, -vlak - 15.0, z) * 5.0 + smoothstep(18.5, 24.0, z) * 0.5
	return rand * (0.75 + 0.35 * sin(x * 0.17 + 1.0) * cos(z * 0.13))
