extends Node3D
## Een dorpeling als kerstdorpfiguurtje, gemaakt en bewogen in code. Kijkt naar +z.
## Rollen: wandel, schaats, zing, dirigeer, sta (marktkoopman, kijker), draai (orgelman), zit, en
## speel: dan stuurt verhaal.gd het poppetje met stuur() en gebaar.

const Bouwer := preload("res://bouwer.gd")
const Koppen := preload("res://koppen.gd")

const HEUP := 0.79                         # hoogte van de heupen

static var hindernissen: Array = []        # [Vector2 (x, z), straal]
static var straat := Vector3.ZERO           # x van, x tot, z van het eind (z 0 = geen straat)
const STRAAT_MOND := 6.6                  # hier komt de straat op het plein uit
static var alle: Array = []
static var plekken: Array = []             # [Vector3 waar je staat, Vector3 waar je naar kijkt]
static var deuren: Array = []
static var slee := Vector3(-100, 0, 0)
static var slee_richting := Vector3.RIGHT

var rol := "sta"
var snelheid := 1.0
var maat := 1.25
var kijk_naar := Vector3.INF
var vijver := [Vector3.ZERO, 4.0, 2.0]     # midden, straal x, straal z
var _rng := RandomNumberGenerator.new()
var _lijf: Node3D
var _been: Array[Node3D] = []
var _arm: Array[Node3D] = []
var _knie: Array[Node3D] = []
var _elleboog: Array[Node3D] = []
var _hoofd: Node3D
var _fase := 0.0
var _gang := 0.0                           # 0 = stil, 1 = lopen
var _wacht := 0.0
var _doel := Vector3.ZERO
var _doel_kijk := Vector3.INF
var _naar_binnen := false
var gebaar := ""
var gebied := Rect2()                      # waar dit poppetje mag lopen (leeg = overal)
var hoed: Node3D
var gevallen := 0.0                       # 0 = staat, 1 = zit op zijn achterste
var _vast := 0.0
var _baan := 1.0
var _rok := false
var _houding := 0                          # hoe iemand erbij staat als hij niets doet
var _loop_tempo := 1.0


## uiterlijk: jas, broek (Color), soort (man, vrouw, kind, koor), hoed (muts, hoge, pet, kapje), sjaal
func maak(uiterlijk: Dictionary, zaad: int) -> void:
	_rng.seed = zaad
	_fase = _rng.randf() * TAU
	var jas: Color = uiterlijk.get("jas", Color(0.6, 0.12, 0.1))
	var sjaal: Color = uiterlijk.get("sjaal", Color(0.85, 0.15, 0.1))
	var broek: Color = uiterlijk.get("broek", Color(0.2, 0.18, 0.2))
	var soort: String = uiterlijk.get("soort", "man")
	var huid: Color = [Color(0.84, 0.64, 0.51), Color(0.80, 0.58, 0.45), Color(0.58, 0.38, 0.27), Color(0.87, 0.69, 0.57)][_rng.randi() % 4]
	var haar: Color = [Color(0.3, 0.17, 0.09), Color(0.75, 0.55, 0.25), Color(0.16, 0.11, 0.09), Color(0.8, 0.79, 0.77), Color(0.55, 0.25, 0.1)][_rng.randi() % 5]
	if soort == "kind":
		maat *= 0.68
	scale = Vector3.ONE * maat
	var rok := soort == "vrouw"
	_rok = rok
	var kind := soort == "kind"
	var kj := [jas, Bouwer.STOF, false]
	var ks := [sjaal, Bouwer.STOF, false]
	var kd := [jas.darkened(0.35), Bouwer.STOF, false]
	var plat := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.74)), Vector3.ZERO)     # een lijf is breder dan dik

	_lijf = Node3D.new()
	_lijf.scale = Vector3(1.15, 1.0, 1.18)        # dik ingepakt tegen de kou
	add_child(_lijf)
	_houding = _rng.randi() % 5
	var b := Bouwer.new()
	b.basis_xf = plat
	if rok:                                      # lange rok, getailleerd jak
		b.draai(PackedVector2Array([Vector2(0.0, 0.10), Vector2(0.37, 0.07), Vector2(0.36, 0.16), Vector2(0.31, 0.42), Vector2(0.245, 0.75), Vector2(0.175, 0.99), Vector2(0.16, 1.04)]), Vector3.ZERO, [broek.lerp(jas, 0.35).darkened(0.1), Bouwer.STOF, false], 24)
		b.draai(PackedVector2Array([Vector2(0.255, 0.80), Vector2(0.235, 0.90), Vector2(0.172, 1.03), Vector2(0.185, 1.17), Vector2(0.198, 1.27), Vector2(0.18, 1.36), Vector2(0.13, 1.42), Vector2(0.06, 1.49)]), Vector3.ZERO, kj, 24)
	else:                                        # lange winterjas
		var zoom := 0.62 if kind else 0.46
		b.draai(PackedVector2Array([Vector2(0.0, zoom + 0.04), Vector2(0.225, zoom), Vector2(0.222, zoom + 0.12), Vector2(0.195, 0.84), Vector2(0.182, 1.0), Vector2(0.205, 1.17), Vector2(0.222, 1.28), Vector2(0.205, 1.36), Vector2(0.15, 1.42), Vector2(0.09, 1.46), Vector2(0.06, 1.49)]), Vector3.ZERO, kj, 24)
	b.basis_xf = Transform3D.IDENTITY
	for i in 13:                                 # plooien
		var a := i * TAU / 13 + 0.2 + _rng.randf_range(-0.1, 0.1)
		if rok:
			b.balk(Vector3(cos(a) * 0.35, 0.10, sin(a) * 0.26), Vector3(cos(a) * 0.19, 0.92, sin(a) * 0.14), 0.03, [broek.lerp(jas, 0.35).darkened(0.1), Bouwer.STOF, false], 0.008, 6)
		elif i % 2 == 0:
			b.balk(Vector3(cos(a) * 0.21, 0.63 if kind else 0.47, sin(a) * 0.155), Vector3(cos(a) * 0.178, 0.96, sin(a) * 0.13), 0.02, kj, 0.006, 6)
	if rok:
		b.basis_xf = plat                        # omslagdoek
		b.draai(PackedVector2Array([Vector2(0.235, 1.12), Vector2(0.25, 1.17), Vector2(0.235, 1.32), Vector2(0.15, 1.44), Vector2(0.08, 1.50)]), Vector3.ZERO, [sjaal.lerp(jas, 0.45).darkened(0.15), Bouwer.STOF, false], 24)
		b.basis_xf = Transform3D.IDENTITY
		b.plaat(PackedVector2Array([Vector2(-0.2, 1.17), Vector2(0.2, 1.17), Vector2(0, 0.82)]), 0.02, Vector3(0, 0, -0.165), [sjaal.lerp(jas, 0.45).darkened(0.15), Bouwer.STOF, false], Vector3(0.05, 0, 0))
		if uiterlijk.get("hoed", "") == "kapje":
			b.blok(Vector3(0.24, 0.62, 0.015), Vector3(0, 0.66, 0.21), [Color(0.76, 0.73, 0.66), Bouwer.STOF, false], Vector3(-0.16, 0, 0))
	else:
		b.basis_xf = plat
		b.draai(PackedVector2Array([Vector2(0.188, 0.97), Vector2(0.194, 1.0), Vector2(0.188, 1.03)]), Vector3.ZERO, kd, 20)
		b.basis_xf = Transform3D.IDENTITY
		for y: float in [0.80, 0.92, 1.08, 1.20]:
			for x: float in [-0.05, 0.05]:
				b.bol(0.014, Vector3(x, y, 0.142 + absf(y - 0.98) * 0.03), Bouwer.GOUD)
		for x: float in [-0.12, 0.12]:           # zakkleppen
			b.blok(Vector3(0.09, 0.03, 0.02), Vector3(x, 0.86, 0.118), kd, Vector3(0, x * 4.0, 0))
	b.draai(PackedVector2Array([Vector2(0.10, 1.38), Vector2(0.135, 1.41), Vector2(0.13, 1.48), Vector2(0.075, 1.52)]), Vector3.ZERO, ks, 16)
	b.kussen(Vector3(0.085, 0.34, 0.035), Vector3(0.05, 1.25, 0.166), ks, Vector3(0.03, 0.15, 0.07), 0.017)
	b.kussen(Vector3(0.08, 0.24, 0.035), Vector3(-0.015, 1.30, 0.158), [sjaal.darkened(0.12), Bouwer.STOF, false], Vector3(0.0, -0.1, -0.14), 0.017)
	for q in 5:                                  # franje
		b.balk(Vector3(0.026 + q * 0.016, 1.085, 0.172), Vector3(0.022 + q * 0.017, 1.045, 0.174), 0.005, ks, 0.003, 4)
	b.cil(0.055, 0.052, 0.12, Vector3(0, 1.44, 0), [huid, Bouwer.HUID, false], 10)
	b.klaar(_lijf)

	_hoofd = Node3D.new()
	_hoofd.position.y = 1.50
	_hoofd.scale = Vector3(1.0 / 1.15, 1.0, 1.0 / 1.18) * (0.66 if kind else 0.55)
	_lijf.add_child(_hoofd)
	var h := Bouwer.new()
	var baard: bool = soort == "man" and _rng.randf() < 0.55
	var gezicht := MeshInstance3D.new()
	gezicht.mesh = Koppen.mens(soort, huid, haar, baard)
	gezicht.material_override = Bouwer.materiaal()
	gezicht.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # de hoed en kraag geven al schaduw
	_hoofd.add_child(gezicht)
	var kh := [haar, Bouwer.HAAR, false]
	if rok:                                      # knot, en haar langs het gezicht
		h.bol(0.1, Vector3(0, 0.16, -0.29), kh)
		for s: float in [-1.0, 1.0]:
			h.bol(0.1, Vector3(s * 0.165, 0.19, 0.02), kh, Vector3(0.5, 1.25, 1.1))
	elif kind and zaad % 2 == 0:                 # vlechten
		for s: float in [-1.0, 1.0]:
			for q in 4:
				h.bol(0.05 - q * 0.005, Vector3(s * (0.19 + q * 0.008), 0.09 - q * 0.075, 0.0), kh, Vector3(0.9, 1.0, 0.9))
	if rok or (kind and zaad % 2 == 0):
		h.klaar(_hoofd)
	hoed = Node3D.new()
	hoed.scale = Vector3(0.88, 0.95, 1.06)
	hoed.position = Vector3(0, 0.005, -0.015)
	_hoofd.add_child(hoed)
	h = Bouwer.new()
	match uiterlijk.get("hoed", "muts"):
		"hoge":
			var vilt := [Color(0.06, 0.06, 0.07), Bouwer.STOF, false]
			h.draai(PackedVector2Array([Vector2(0.0, 0.335), Vector2(0.33, 0.325), Vector2(0.365, 0.36), Vector2(0.34, 0.365), Vector2(0.25, 0.35)]), Vector3.ZERO, vilt, 22)
			h.draai(PackedVector2Array([Vector2(0.245, 0.34), Vector2(0.228, 0.5), Vector2(0.245, 0.74), Vector2(0.235, 0.755), Vector2(0.0, 0.76)]), Vector3.ZERO, vilt, 22)
			h.cil(0.25, 0.242, 0.075, Vector3(0, 0.365, 0), ks, 20)
		"pet":
			h.draai(PackedVector2Array([Vector2(0.25, 0.27), Vector2(0.31, 0.37), Vector2(0.27, 0.43), Vector2(0.12, 0.465), Vector2(0, 0.47)]), Vector3.ZERO, [jas.darkened(0.45), Bouwer.STOF, false], 20)
			h.bol(0.2, Vector3(0, 0.30, 0.17), [jas.darkened(0.55), Bouwer.STOF, false], Vector3(0.95, 0.12, 0.85))
		"kapje":                                      # wit kapje met omgekrulde punten
			var linnen := [Color(0.80, 0.77, 0.70), Bouwer.STOF, false]
			h.draai(PackedVector2Array([Vector2(0.262, 0.2), Vector2(0.27, 0.33), Vector2(0.20, 0.46), Vector2(0.09, 0.515), Vector2(0, 0.52)]), Vector3(0, 0, -0.035), linnen, 20)
			for s: float in [-1.0, 1.0]:
				h.plaat(PackedVector2Array([Vector2(0, 0), Vector2(s * 0.10, 0.02), Vector2(s * 0.18, 0.13), Vector2(s * 0.06, 0.11)]), 0.03, Vector3(s * 0.2, 0.2, 0.09), linnen)
		_:                                            # gebreide muts met een omslag
			var mk: Color = uiterlijk.get("muts", sjaal)
			h.draai(PackedVector2Array([Vector2(0.255, 0.3), Vector2(0.25, 0.38), Vector2(0.20, 0.48), Vector2(0.10, 0.545), Vector2(0, 0.56)]), Vector3.ZERO, [mk, Bouwer.STOF, false], 20)
			h.draai(PackedVector2Array([Vector2(0.25, 0.245), Vector2(0.28, 0.27), Vector2(0.278, 0.35), Vector2(0.245, 0.37)]), Vector3.ZERO, [mk.darkened(0.3), Bouwer.STOF, false], 20)
			h.bol(0.06, Vector3(0, 0.57, 0), [mk.lightened(0.25), Bouwer.STOF, false])
	h.klaar(hoed)

	var leer := [Color(0.13, 0.08, 0.055), Bouwer.METAAL, false]
	for s: float in [-1.0, 1.0]:
		var been := Node3D.new()                      # heup, met de knie eronder
		been.position = Vector3(s * 0.095, HEUP, 0)
		add_child(been)
		var bb := Bouwer.new()
		bb.balk(Vector3.ZERO, Vector3(0, -0.40, 0), 0.085, [broek, Bouwer.STOF, false], 0.062, 12)
		bb.klaar(been)
		var knie := Node3D.new()
		knie.position.y = -0.40
		been.add_child(knie)
		bb = Bouwer.new()
		bb.bol(0.062, Vector3.ZERO, [broek, Bouwer.STOF, false])
		bb.balk(Vector3.ZERO, Vector3(0, -0.22, -0.005), 0.062, [broek, Bouwer.STOF, false], 0.052, 12)
		bb.draai(PackedVector2Array([Vector2(0.05, -0.36), Vector2(0.055, -0.28), Vector2(0.068, -0.17), Vector2(0.064, -0.155), Vector2(0.03, -0.155)]), Vector3.ZERO, leer, 12)
		bb.kussen(Vector3(0.10, 0.085, 0.25), Vector3(0, -0.355, 0.055), leer, Vector3.ZERO, 0.042)
		if rol == "schaats":
			bb.blok(Vector3(0.012, 0.045, 0.34), Vector3(0, -0.415, 0.05), [Color(0.70, 0.74, 0.80), Bouwer.METAAL, false])
		bb.klaar(knie)
		_been.append(been)
		_knie.append(knie)
		var arm := Node3D.new()                       # schouder, met de elleboog eronder
		arm.position = Vector3(s * (0.166 if rok else 0.182), 1.33, 0)
		_lijf.add_child(arm)
		var ab := Bouwer.new()
		ab.bol(0.071, Vector3.ZERO, kj, Vector3(0.95, 1.12, 1.0))
		ab.balk(Vector3.ZERO, Vector3(s * 0.02, -0.29, 0), 0.070, kj, 0.056, 12)
		ab.klaar(arm)
		var onder := Node3D.new()
		onder.position = Vector3(s * 0.02, -0.29, 0)
		arm.add_child(onder)
		ab = Bouwer.new()
		ab.bol(0.056, Vector3.ZERO, kj)
		ab.balk(Vector3.ZERO, Vector3(0, -0.22, 0), 0.056, kj, 0.050, 12)
		ab.cil(0.056, 0.054, 0.035, Vector3(0, -0.235, 0), kd, 12)
		ab.bol(0.045, Vector3(0, -0.275, 0.004), ks, Vector3(0.75, 1.15, 1.0))               # want
		ab.bol(0.018, Vector3(-s * 0.032, -0.262, 0.028), ks, Vector3(0.9, 1.6, 0.9))
		if s < 0 and rol == "wandel" and not kind and _rng.randf() < 0.45:                    # hengselmand
			ab.cil(0.10, 0.14, 0.15, Vector3(-0.02, -0.56, 0.02), [Color(0.42, 0.29, 0.16), Bouwer.RIET, false], 16)
			ab.balk(Vector3(-0.02, -0.42, 0.14), Vector3(-0.01, -0.29, 0.02), 0.009, Bouwer.HOUT)
			ab.balk(Vector3(-0.02, -0.42, -0.10), Vector3(-0.01, -0.29, 0.02), 0.009, Bouwer.HOUT)
			for q in 4:
				ab.bol(0.05, Vector3(-0.02 + cos(q * 1.7) * 0.055, -0.41, 0.02 + sin(q * 1.7) * 0.055), [[Color(0.50, 0.10, 0.06), Color(0.60, 0.42, 0.22), Color(0.16, 0.26, 0.12)][(q + zaad) % 3], 0, false])
		if rol == "zing" and s > 0:                   # zangboekje
			ab.blok(Vector3(0.28, 0.20, 0.02), Vector3(-0.17, -0.31, 0.05), Bouwer.WIT, Vector3(PI / 2 + 0.5, 0, 0))
		if rol == "dirigeer" and s > 0:
			ab.balk(Vector3(0, -0.27, 0.03), Vector3(0, -0.56, 0.12), 0.007, Bouwer.WIT)
		ab.klaar(onder)
		_arm.append(arm)
		_elleboog.append(onder)
	alle.append(self)
	_doel = position
	_wacht = _rng.randf_range(1.0, 26.0)
	_baan = _rng.randf_range(0.5, 0.86)
	if kijk_naar != Vector3.INF:
		_draai_naar(kijk_naar - position, 1.0)


func _exit_tree() -> void:
	alle.erase(self)


func _process(delta: float) -> void:
	delta *= float(Engine.get_meta("tempo", 1.0))
	delta = minf(delta, 0.1)
	match rol:
		"wandel":
			_wandel(delta)
		"schaats":
			_schaats(delta)
			return
		"speel":
			_speel(delta)
		"trek":                                       # loopt; dorp.gd bepaalt waar
			_gang = 1.0
			_fase += delta * 3.6
		"zit":
			for i in 2:
				_been[i].rotation.x = -1.4
				_been[i].position.y = HEUP - 0.27
				_knie[i].rotation.x = 1.3
				_arm[i].rotation.x = -0.6
				_elleboog[i].rotation.x = -0.9
			_lijf.position.y = -0.27
			_fase += delta
			_lijf.rotation.z = sin(_fase * 2.0) * 0.03
			return
		_:
			_fase += delta * 1.2
	_beweeg(delta)


func _beweeg(delta: float) -> void:
	var s := sin(_fase)
	var lus := sin(_fase * 2.0)
	var been := s * (0.24 if _rok else 0.46) * _gang
	_been[0].rotation.x = been
	_been[1].rotation.x = -been
	# de knie buigt als het been naar voren zwaait
	_knie[0].rotation.x = (0.10 + 0.75 * maxf(0.0, -cos(_fase))) * _gang * (0.5 if _rok else 1.0)
	_knie[1].rotation.x = (0.10 + 0.75 * maxf(0.0, cos(_fase))) * _gang * (0.5 if _rok else 1.0)
	var el := -0.22 - 0.25 * _gang                      # ellebogen, links en rechts
	var er := el
	var links := -s * 0.34 * _gang
	var rechts := s * 0.34 * _gang
	var zl := 0.08
	var zr := 0.08
	_lijf.position.y = absf(cos(_fase)) * 0.028 * _gang + (1.0 - _gang) * 0.008 * lus
	_lijf.rotation = Vector3(0.06 * _gang, s * 0.04 * _gang, cos(_fase) * 0.025 * _gang)
	if _gang < 0.3:
		match rol if rol != "wandel" and rol != "speel" else gebaar:
			"zing":
				el = -1.15
				er = -1.15
				links = -0.55
				rechts = -0.55
				_lijf.rotation.z = sin(_fase * 0.8) * 0.07
				_hoofd.rotation.x = -0.12 + 0.07 * lus
			"dirigeer":
				el = -0.7
				er = -0.6
				rechts = -1.2 + 0.3 * sin(_fase * 1.6)
				links = -1.2 + 0.2 * sin(_fase * 1.6 + 0.4)
				zr = 0.3 + 0.18 * cos(_fase * 1.6)
				zl = zr
			"draai":
				er = -0.6
				rechts = -1.2 + 0.4 * sin(_fase * 1.7)
				zr = 0.3 + 0.2 * cos(_fase * 1.7)
			"zwaai":
				er = -0.35
				rechts = 0.0
				zr = 2.6 + 0.3 * sin(_fase * 4.0)
			"klap":
				el = -0.8
				er = -0.8
				links = -1.35
				rechts = -1.35
				zl = -0.3 - 0.22 * sin(_fase * 5.0)
				zr = zl
			"wijs":
				er = -0.05
				rechts = -1.45
			"duw":                                 # handen op de sneeuwbal
				el = -0.25
				er = -0.25
				links = -1.35
				rechts = -1.35
				_lijf.rotation.x = 0.3
			"buk":
				el = -0.2
				er = -0.2
				links = -0.9
				rechts = -0.9
				_lijf.rotation.x = 0.75
			"schuil":                              # wegduiken achter het walletje
				el = -1.2
				er = -1.2
				_lijf.rotation.x = 0.5
				_lijf.position.y = -0.22
				for i in 2:                         # door de knieën
					_been[i].rotation.x = -0.85
					_knie[i].rotation.x = 1.5
				links = -1.0
				rechts = -1.0
			"haal":                                # sneeuwbal klaar achter het hoofd
				er = -1.0
				el = -0.7
				rechts = -3.6
				links = -0.6
				_lijf.rotation.x = -0.12
			"gooi":
				er = -0.1
				rechts = -0.9
				links = 0.3
				_lijf.rotation.x = 0.28
			"klim":
				el = -0.8 - 0.4 * sin(_fase * 3.0)
				er = -0.8 + 0.4 * sin(_fase * 3.0)
				links = -2.5 + 0.35 * sin(_fase * 3.0)
				rechts = -2.5 - 0.35 * sin(_fase * 3.0)
				_knie[0].rotation.x = 0.6 - 0.3 * sin(_fase * 3.0)
				_knie[1].rotation.x = 0.6 + 0.3 * sin(_fase * 3.0)
				_been[0].rotation.x = -0.35 + 0.3 * sin(_fase * 3.0)
				_been[1].rotation.x = -0.35 - 0.3 * sin(_fase * 3.0)
			"steek":                               # met de lange stok bij de lantaarn
				er = -0.3
				rechts = -2.2
			"eet":
				er = -2.0
				rechts = -0.75 + 0.12 * sin(_fase * 2.0)
				zr = -0.3
			"juich":
				el = -0.3
				er = -0.3
				zl = 2.7
				zr = 2.7
				_lijf.position.y = absf(sin(_fase * 4.0)) * 0.09
			"schrik":
				el = -1.0
				er = -1.0
				zl = 1.3
				zr = 1.3
				_lijf.rotation.x = -0.22
			"hand_op_hoofd":
				er = -1.7
				rechts = -2.3
				zr = 0.25
			"sta":                                 # marktkoopman: roept en gebaart
				el = -1.0
				var roep := smoothstep(0.86, 0.98, sin(_fase * 0.16 + 1.0))
				zr = 0.1 + 2.0 * roep + 0.15 * roep * sin(_fase * 3.0)
				links = -0.5
				_hoofd.rotation.y = sin(_fase * 0.3) * 0.35
			_:
				_hoofd.rotation.y = sin(_fase * 0.35) * 0.32
				_hoofd.rotation.x = 0.05 * sin(_fase * 0.23)
				_lijf.rotation.z = 0.035 * sin(_fase * 0.11)          # van het ene been op het andere
				match _houding:
					1:                                                 # handen in elkaar
						el = -1.25
						er = -1.25
						links = -0.30
						rechts = -0.34
						zl = -0.24
						zr = -0.24
					2:                                                 # hand in de zij
						er = -1.35
						rechts = 0.35
						zr = 0.55
					3:                                                 # handen op de rug
						el = -0.75
						er = -0.75
						links = 0.62
						rechts = 0.62
						zl = -0.10
						zr = -0.10
					4:                                                 # kleumen: armen voor de borst
						el = -1.75
						er = -1.65
						links = -0.45
						rechts = -0.50
						zl = -0.30
						zr = -0.30
	else:
		_hoofd.rotation = _hoofd.rotation.lerp(Vector3.ZERO, minf(1.0, delta * 5.0))
	var t := minf(1.0, delta * 9.0)
	var spreid := 0.055 * (1.0 - _gang) if not _rok else 0.0
	_been[0].rotation.z = -spreid
	_been[1].rotation.z = spreid
	_arm[0].rotation.x = lerpf(_arm[0].rotation.x, links, t)
	_arm[1].rotation.x = lerpf(_arm[1].rotation.x, rechts, t)
	_elleboog[0].rotation.x = lerpf(_elleboog[0].rotation.x, el, t)
	_elleboog[1].rotation.x = lerpf(_elleboog[1].rotation.x, er, t)
	_been[0].position.y = HEUP + minf(0.0, _lijf.position.y)
	_been[1].position.y = _been[0].position.y
	_arm[0].rotation.z = lerpf(_arm[0].rotation.z, -zl, t)
	_arm[1].rotation.z = lerpf(_arm[1].rotation.z, zr, t)
	_om_heupen()


## Het lijf buigt vanuit de heupen, niet vanuit de voeten. Aanroepen als draaiing en hoogte zijn gezet.
func _om_heupen() -> void:
	var heup := Vector3(0, HEUP, 0)
	_lijf.position = Vector3(0, _lijf.position.y, 0) + heup - _lijf.basis * heup


func _draai_naar(d: Vector3, t: float) -> void:
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), t)


func _wandel(delta: float) -> void:
	if _wacht > 0.0:
		_wacht -= delta
		_gang = move_toward(_gang, 0.0, delta * 4.0)
		_fase += delta * 1.1
		if _doel_kijk != Vector3.INF:
			_draai_naar(_doel_kijk - position, minf(1.0, delta * 5.0))
		if _wacht <= 0.0:
			visible = true
			_kies_doel()
		return
	var naar := _doel - position
	naar.y = 0
	if naar.length() < 0.3 or _vast > 3.0:
		if _naar_binnen and _vast <= 3.0:                      # thuis: even weg, straks bij een andere deur weer naar buiten
			visible = false
			var uitgang := deuren.filter(_in_gebied)
			position = uitgang[_rng.randi() % uitgang.size()]
			_wacht = _rng.randf_range(10.0, 25.0)
		else:
			_wacht = _rng.randf_range(12.0, 34.0)
			gebaar = ["", "", "", "", "zwaai", "wijs"][_rng.randi() % 6]
		_vast = 0.0
		return
	var r := _stuur(naar.normalized())
	# voorrang voor de arrenslee
	var ts := slee - position
	ts.y = 0
	if ts.length() < 5.0 and ts.length() > 1.6 and r.dot(ts) > 0.0 and slee_richting.dot(-ts) > -1.5:
		_gang = move_toward(_gang, 0.0, delta * 4.0)
		_fase += delta * 2.0
		gebaar = "zwaai"
		return
	var oud := position
	position += r * snelheid * delta
	for h in hindernissen:                                      # nooit door iets heen
		var w := Vector2(position.x, position.z) - (h[0] as Vector2)
		var straal: float = h[1] + 0.25
		if w.length() < straal:
			w = w.normalized() * straal + (h[0] as Vector2)
			position.x = w.x
			position.z = w.y
	position.z = maxf(position.z, 0.9)
	if gebied.size.x > 0.0:
		position.x = clampf(position.x, gebied.position.x, gebied.end.x)
		position.z = clampf(position.z, gebied.position.y, gebied.end.y)
	var vooruit := (position - oud).length() / maxf(delta, 0.0001)
	_vast = _vast + delta if vooruit < snelheid * 0.4 else maxf(0.0, _vast - delta)
	_gang = move_toward(_gang, 1.0, delta * 4.0)
	_fase += delta * snelheid * 5.2 / maat
	_draai_naar(r, minf(1.0, delta * 7.0))


func _stuur(richting: Vector3) -> Vector3:
	var p := Vector2(position.x, position.z)
	var r := Vector2(richting.x, richting.z)
	for h in hindernissen:
		var weg: Vector2 = p - (h[0] as Vector2)
		var rand: float = weg.length() - float(h[1]) - 0.25
		if rand < 1.3 and r.dot(-weg) > 0.0:
			var zij := Vector2(-weg.y, weg.x).normalized()
			if zij.dot(r) < 0:
				zij = -zij
			r = r.lerp(zij, clampf(1.0 - rand / 1.3, 0.0, 1.0)).normalized()
	for f in alle:
		if f == self or not f.visible:
			continue
		var weg := p - Vector2(f.position.x, f.position.z)
		var d := weg.length()
		if d < 1.2 and d > 0.01:
			r += weg / d * (1.2 - d) * 1.3 + Vector2(-weg.y, weg.x) / d * (1.2 - d) * 0.5
	r = r.normalized()
	return Vector3(r.x, 0, r.y)


func _in_gebied(p: Vector3) -> bool:
	return gebied.size.x <= 0.0 or gebied.grow(1.2).has_point(Vector2(p.x, p.z))


## Tot hoe ver naar voren iemand mag die een eigen stuk land heeft; verder ligt het water.
func _kaderand(p: Vector3) -> float:
	var rand := gebied.end.y + 0.7
	return rand if gebied.size.x > 0.0 and p.z < rand + 2.5 else INF


## Voor verhaal.gd: loop hierheen en kijk daarna die kant op.
func stuur(doel: Vector3, kijk := Vector3.INF, tempo := 1.0) -> void:
	rol = "speel"
	visible = true
	gebaar = ""
	_doel = Vector3(doel.x, doel.y, minf(doel.z, _kaderand(doel)))
	_doel_kijk = kijk
	_loop_tempo = tempo
	_vast = 0.0


func aangekomen() -> bool:
	return Vector2(position.x - _doel.x, position.z - _doel.z).length() < 0.12


func laat_los() -> void:
	position.y = 0.0
	rol = "wandel"
	gebaar = ""
	_doel = position
	_wacht = _rng.randf_range(2.0, 12.0)


func kijk(naar: Vector3) -> void:
	_doel_kijk = naar


## Iets in de rechterhand (stok, oliebol); geeft de knoop terug om in te bouwen.
func in_hand() -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(0, -0.28, 0.03)
	_elleboog[1].add_child(n)
	return n


## Plek van de rechterhand (om uit te gooien).
func hand() -> Vector3:
	return to_global(Vector3(0.25, 1.65, 0.15))


## Loopt er een straat de diepte in, dan gaat iedereen die erin of eruit moet langs het begin ervan, niet door de huizen.
func _tussendoel() -> Vector3:
	if straat.z >= 0.0 or _in_straat(position) == _in_straat(_doel):
		return _doel
	var binnen := position if _in_straat(position) else _doel
	var mond := Vector3(clampf(binnen.x, straat.x + 0.9, straat.y - 0.9), position.y, STRAAT_MOND + 0.4)
	if not _in_straat(position) and absf(position.x - mond.x) < 0.6:
		return _doel
	return mond


func _in_straat(p: Vector3) -> bool:
	return p.z < STRAAT_MOND and p.x > straat.x - 0.4 and p.x < straat.y + 1.4


func _speel(delta: float) -> void:
	_fase += delta * 1.6
	var heen := _tussendoel()
	var d := heen - position
	d.y = 0
	if d.length() > 0.1:
		var r := d.normalized()
		if _vast < 2.5:                                         # wie vastloopt, gaat er rechtdoor
			r = _stuur(r)
		var stap := minf(snelheid * _loop_tempo * delta, d.length())
		var oud := d.length()
		position += r * stap
		position.z = minf(position.z, _kaderand(position))
		if straat.z < 0.0 and position.z < STRAAT_MOND - 0.4 and absf(position.x - straat.x) < 1.2:      # niet tegen de gevels op
			position.x = maxf(position.x, straat.x + 0.25)
		if (heen - position).length() > oud - stap * 0.3:
			_vast += delta
		_gang = move_toward(_gang, 1.0 if gebaar != "duw" else 0.29, delta * 4.0)
		_fase += delta * snelheid * _loop_tempo * 4.2 / maat
		_draai_naar(r, minf(1.0, delta * 7.0))
		if gebaar == "duw":
			_been[0].rotation.x = sin(_fase) * 0.4
			_been[1].rotation.x = -sin(_fase) * 0.4
	else:
		_gang = move_toward(_gang, 0.0, delta * 5.0)
		if _doel_kijk != Vector3.INF:
			_draai_naar(_doel_kijk - position, minf(1.0, delta * 6.0))


func _kies_doel() -> void:
	gebaar = ""
	var mijn_deuren := deuren.filter(_in_gebied)
	_naar_binnen = _rng.randf() < 0.14 and not mijn_deuren.is_empty()
	if _naar_binnen:
		_doel = mijn_deuren[_rng.randi() % mijn_deuren.size()]
		_doel_kijk = Vector3.INF
		return
	var keuze := plekken.filter(func(q: Array) -> bool: return _in_gebied(q[0]))
	if keuze.is_empty():
		_doel = position
		return
	var p: Array = keuze[_rng.randi() % keuze.size()]
	_doel = p[0] + Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.4, 0.4))
	_doel_kijk = p[1]


func begin_op_ijs(hoek: float, baan: float) -> void:
	_fase = hoek
	_baan = baan


## Rondjes over het ijs: afzetten, glijden en in de bocht hangen.
func _schaats(delta: float) -> void:
	_fase += delta * 1.45 / (_baan * float(vijver[1])) * (1.0 - minf(1.0, gevallen * 3.0))
	var slag := _fase * 1.0 * _baan * float(vijver[1])
	var rx: float = float(vijver[1]) * (_baan + 0.05 * sin(slag * 0.5))
	var rz: float = float(vijver[2]) * (_baan + 0.05 * sin(slag * 0.5))
	var p: Vector3 = vijver[0] + Vector3(cos(_fase) * rx, 0.1, sin(_fase) * rz)
	var d := p - position
	position = p
	if gevallen <= 0.0:
		_draai_naar(d, 1.0 if d.length() > 0.001 else 0.0)
	_lijf.rotation = Vector3(0.22, sin(slag) * 0.12, -0.12 + sin(slag) * 0.09)
	if gevallen > 0.0:                                # uitgegleden: zit op het ijs en krabbelt weer op
		_lijf.position.y = -0.62 * gevallen
		_lijf.rotation = Vector3(-0.25 * gevallen, 0, 0)
		for i in 2:
			_been[i].position.y = HEUP - 0.64 * gevallen
			_knie[i].rotation.x = 0.5 * gevallen
			_been[i].rotation = Vector3(-1.45 * gevallen, 0, (0.35 if i == 1 else -0.35) * gevallen)
			_arm[i].rotation = Vector3(0.5 * gevallen, 0, (0.9 if i == 1 else -0.9) * gevallen)
		_om_heupen()
		return
	_lijf.position.y = 0.0
	_om_heupen()
	_been[0].position.y = HEUP
	_been[1].position.y = HEUP
	_knie[0].rotation.x = 0.35 + 0.25 * sin(slag)
	_knie[1].rotation.x = 0.35 - 0.25 * sin(slag)
	var uitslag := 0.3 if _rok else 0.75
	_been[0].rotation = Vector3(maxf(0.0, sin(slag)) * uitslag, 0, -maxf(0.0, sin(slag)) * 0.3)
	_been[1].rotation = Vector3(maxf(0.0, -sin(slag)) * uitslag, 0, maxf(0.0, -sin(slag)) * 0.3)
	_arm[0].rotation = Vector3(0.75 + sin(slag) * 0.5, 0, -0.35)
	_arm[1].rotation = Vector3(0.75 - sin(slag) * 0.5, 0, 0.35)
