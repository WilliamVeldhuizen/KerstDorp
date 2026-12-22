extends Node3D
## Een dorpeling als kerstdorpfiguurtje, gemaakt en bewogen in code. Kijkt naar +z.
## Rollen: wandel, schaats, zing, dirigeer, sta (marktkoopman, kijker), draai (orgelman), zit.

const Bouwer := preload("res://bouwer.gd")

static var hindernissen: Array = []        # [Vector2 (x, z), straal]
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
var _hoofd: Node3D
var _fase := 0.0
var _gang := 0.0                           # 0 = stil, 1 = lopen
var _wacht := 0.0
var _doel := Vector3.ZERO
var _doel_kijk := Vector3.INF
var _naar_binnen := false
var _gebaar := ""
var _vast := 0.0
var _baan := 1.0
var _rok := false


## uiterlijk: jas, broek (Color), soort (man, vrouw, kind, koor), hoed (muts, hoge, pet, kapje), sjaal
func maak(uiterlijk: Dictionary, zaad: int) -> void:
	_rng.seed = zaad
	_fase = _rng.randf() * TAU
	var jas: Color = uiterlijk.get("jas", Color(0.6, 0.12, 0.1))
	var sjaal: Color = uiterlijk.get("sjaal", Color(0.85, 0.15, 0.1))
	var broek: Color = uiterlijk.get("broek", Color(0.2, 0.18, 0.2))
	var soort: String = uiterlijk.get("soort", "man")
	var huid: Color = [Color(0.96, 0.76, 0.62), Color(0.93, 0.7, 0.55), Color(0.72, 0.48, 0.34), Color(0.98, 0.8, 0.68)][_rng.randi() % 4]
	var haar: Color = [Color(0.3, 0.17, 0.09), Color(0.75, 0.55, 0.25), Color(0.16, 0.11, 0.09), Color(0.8, 0.79, 0.77), Color(0.55, 0.25, 0.1)][_rng.randi() % 5]
	if soort == "kind":
		maat *= 0.68
	scale = Vector3.ONE * maat
	var rok := soort == "vrouw"
	_rok = rok
	var kj := [jas, 0, false]
	var ks := [sjaal, 0, false]

	_lijf = Node3D.new()
	add_child(_lijf)
	var b := Bouwer.new()
	var profiel := PackedVector2Array([Vector2(0.0, 0.14), Vector2(0.37, 0.12), Vector2(0.34, 0.3), Vector2(0.21, 0.86), Vector2(0.24, 1.08), Vector2(0.2, 1.22), Vector2(0.09, 1.3)]) if rok \
		else PackedVector2Array([Vector2(0.0, 0.42), Vector2(0.28, 0.4), Vector2(0.25, 0.75), Vector2(0.24, 1.05), Vector2(0.21, 1.22), Vector2(0.09, 1.3)])
	b.draai(profiel, Vector3.ZERO, kj, 14)
	if rok:                                      # bontrand en schort
		b.draai(PackedVector2Array([Vector2(0.36, 0.1), Vector2(0.4, 0.14), Vector2(0.39, 0.21), Vector2(0.34, 0.24)]), Vector3.ZERO, [Color(0.95, 0.93, 0.9), 0, false], 14)
		if uiterlijk.get("hoed", "") == "kapje":
			b.blok(Vector3(0.3, 0.6, 0.03), Vector3(0, 0.55, 0.285), [Color(0.95, 0.94, 0.9), 0, false], Vector3(-0.2, 0, 0))
	else:
		b.draai(PackedVector2Array([Vector2(0.265, 0.74), Vector2(0.265, 0.82)]), Vector3.ZERO, [jas.darkened(0.55), 0, false], 14)
		for y: float in [0.62, 0.92, 1.08]:
			b.bol(0.028, Vector3(0, y, 0.26), Bouwer.GOUD)
	b.draai(PackedVector2Array([Vector2(0.13, 1.18), Vector2(0.21, 1.22), Vector2(0.2, 1.33), Vector2(0.1, 1.36)]), Vector3.ZERO, ks, 12)
	b.blok(Vector3(0.12, 0.42, 0.05), Vector3(0.1, 1.05, 0.26), ks, Vector3(0.08, 0, 0.1))
	b.klaar(_lijf)

	_hoofd = Node3D.new()
	_hoofd.position.y = 1.32
	_lijf.add_child(_hoofd)
	var h := Bouwer.new()
	var vel := [huid, 0, false]
	h.bol(0.235, Vector3(0, 0.2, 0), vel, Vector3(1, 1.03, 0.97))
	h.bol(0.045, Vector3(0, 0.135, 0.235), [huid.lerp(Color(0.95, 0.4, 0.35), 0.45), 0, false])
	for s: float in [-1.0, 1.0]:
		h.bol(0.027, Vector3(s * 0.085, 0.185, 0.222), Bouwer.ZWART)
		h.bol(0.045, Vector3(s * 0.14, 0.12, 0.175), [huid.lerp(Color(1.0, 0.35, 0.3), 0.5), 0, false], Vector3(1, 0.8, 0.5))
	h.bol(0.245, Vector3(0, 0.235, -0.06), [haar, 0, false], Vector3(1, 1, 0.95))
	if rok:
		h.bol(0.1, Vector3(0, 0.14, -0.25), [haar, 0, false])
	elif soort == "man" and _rng.randf() < 0.55:
		h.bol(0.17, Vector3(0, 0.05, 0.11), [haar, 0, false], Vector3(1.05, 0.95, 0.8))
	else:
		for i in 5:                                   # glimlach
			h.bol(0.014, Vector3((i - 2) * 0.024, 0.058 + absf(i - 2) * 0.009, 0.192), [Color(0.6, 0.15, 0.13), 0, false])
	match uiterlijk.get("hoed", "muts"):
		"hoge":
			h.cil(0.36, 0.36, 0.035, Vector3(0, 0.34, 0), Bouwer.ZWART, 14)
			h.cil(0.225, 0.245, 0.4, Vector3(0, 0.35, 0), Bouwer.ZWART, 14)
			h.cil(0.235, 0.238, 0.08, Vector3(0, 0.375, 0), ks, 14)
		"pet":
			h.draai(PackedVector2Array([Vector2(0.24, 0.27), Vector2(0.29, 0.36), Vector2(0.22, 0.44), Vector2(0, 0.46)]), Vector3.ZERO, [jas.darkened(0.45), 0, false], 12)
			h.blok(Vector3(0.28, 0.03, 0.17), Vector3(0, 0.31, 0.27), [jas.darkened(0.6), 0, false], Vector3(0.2, 0, 0))
		"kapje":                                      # wit kapje met omgekrulde punten
			h.draai(PackedVector2Array([Vector2(0.255, 0.2), Vector2(0.265, 0.33), Vector2(0.17, 0.47), Vector2(0, 0.52)]), Vector3(0, 0, -0.03), Bouwer.WIT, 12)
			for s: float in [-1.0, 1.0]:
				h.plaat(PackedVector2Array([Vector2(0, 0), Vector2(s * 0.14, 0.02), Vector2(s * 0.25, 0.17), Vector2(s * 0.08, 0.14)]), 0.05, Vector3(s * 0.2, 0.2, 0.09), Bouwer.WIT)
		_:
			var km := [uiterlijk.get("muts", sjaal), 0, false]
			h.draai(PackedVector2Array([Vector2(0.245, 0.3), Vector2(0.24, 0.38), Vector2(0.16, 0.5), Vector2(0, 0.55)]), Vector3.ZERO, km, 12)
			h.draai(PackedVector2Array([Vector2(0.24, 0.26), Vector2(0.28, 0.28), Vector2(0.275, 0.36), Vector2(0.23, 0.37)]), Vector3.ZERO, Bouwer.WIT, 12)
			h.bol(0.08, Vector3(0, 0.58, 0), Bouwer.WIT)
	h.klaar(_hoofd)

	for s: float in [-1.0, 1.0]:
		var been := Node3D.new()
		been.position = Vector3(s * 0.12, 0.5, 0)
		add_child(been)
		var bb := Bouwer.new()
		bb.cil(0.085, 0.1, 0.42, Vector3(0, -0.42, 0), [broek, 0, false], 8)
		bb.kussen(Vector3(0.17, 0.15, 0.31), Vector3(0, -0.42, 0.05), [Color(0.17, 0.1, 0.07), 0, false], Vector3.ZERO, 0.07)
		if rol == "schaats":
			bb.blok(Vector3(0.03, 0.07, 0.46), Vector3(0, -0.52, 0.07), [Color(0.75, 0.8, 0.88), Bouwer.METAAL, false])
		bb.klaar(been)
		_been.append(been)
		var arm := Node3D.new()
		arm.position = Vector3(s * 0.22, 1.17, 0)
		_lijf.add_child(arm)
		var ab := Bouwer.new()
		ab.balk(Vector3.ZERO, Vector3(s * 0.06, -0.42, 0.02), 0.085, kj, 0.075, 8)
		ab.bol(0.09, Vector3.ZERO, kj)
		ab.bol(0.085, Vector3(s * 0.065, -0.48, 0.03), ks)
		if rol == "zing" and s > 0:                   # zangboekje
			ab.blok(Vector3(0.36, 0.26, 0.03), Vector3(-0.2, -0.52, 0.1), Bouwer.WIT, Vector3(PI / 2 - 0.4, 0, 0))
		if rol == "dirigeer" and s > 0:
			ab.balk(Vector3(0.065, -0.5, 0.03), Vector3(0.07, -0.85, 0.12), 0.014, Bouwer.WIT)
		ab.klaar(arm)
		_arm.append(arm)
	alle.append(self)
	_doel = position
	_wacht = _rng.randf_range(0.0, 2.5)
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
		"zit":
			for i in 2:
				_been[i].rotation.x = -1.35
				_arm[i].rotation.x = -0.9
			_fase += delta
			_lijf.rotation.z = sin(_fase * 2.0) * 0.03
			return
		_:
			_fase += delta * 2.0
	_beweeg(delta)


func _beweeg(delta: float) -> void:
	var s := sin(_fase)
	var lus := sin(_fase * 2.0)
	var been := s * (0.32 if _rok else 0.62) * _gang
	_been[0].rotation.x = been
	_been[1].rotation.x = -been
	var links := -s * 0.55 * _gang
	var rechts := s * 0.55 * _gang
	var zl := 0.08
	var zr := 0.08
	_lijf.position.y = absf(cos(_fase)) * 0.045 * _gang + (1.0 - _gang) * 0.008 * lus
	_lijf.rotation = Vector3(0.06 * _gang, s * 0.07 * _gang, cos(_fase) * 0.05 * _gang)
	if _gang < 0.3:
		match rol if rol != "wandel" else _gebaar:
			"zing":
				links = -1.05
				rechts = -1.05
				_lijf.rotation.z = sin(_fase * 0.8) * 0.07
				_hoofd.rotation.x = -0.12 + 0.07 * lus
			"dirigeer":
				rechts = -1.9 + 0.55 * sin(_fase * 1.6)
				links = -1.5 + 0.4 * sin(_fase * 1.6 + 0.4)
				zr = 0.35 + 0.35 * cos(_fase * 1.6)
				zl = zr
			"draai":
				rechts = -1.2 + 0.4 * sin(_fase * 1.7)
				zr = 0.3 + 0.2 * cos(_fase * 1.7)
			"zwaai":
				rechts = 0.0
				zr = 2.6 + 0.3 * sin(_fase * 4.0)
			"klap":
				links = -1.35
				rechts = -1.35
				zl = -0.3 - 0.22 * sin(_fase * 5.0)
				zr = zl
			"wijs":
				rechts = -1.45
			"sta":                                 # marktkoopman: roept en gebaart
				var roep := maxf(0.0, sin(_fase * 0.23 + 1.0))
				zr = 0.1 + 2.3 * smoothstep(0.55, 0.9, roep) + 0.25 * roep * sin(_fase * 3.0)
				links = -0.5
				_hoofd.rotation.y = sin(_fase * 0.35) * 0.5
			_:
				_hoofd.rotation.y = sin(_fase * 0.4) * 0.35
	else:
		_hoofd.rotation = _hoofd.rotation.lerp(Vector3.ZERO, minf(1.0, delta * 5.0))
	var t := minf(1.0, delta * 9.0)
	_arm[0].rotation.x = lerpf(_arm[0].rotation.x, links, t)
	_arm[1].rotation.x = lerpf(_arm[1].rotation.x, rechts, t)
	_arm[0].rotation.z = lerpf(_arm[0].rotation.z, -zl, t)
	_arm[1].rotation.z = lerpf(_arm[1].rotation.z, zr, t)


func _draai_naar(d: Vector3, t: float) -> void:
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), t)


func _wandel(delta: float) -> void:
	if _wacht > 0.0:
		_wacht -= delta
		_gang = move_toward(_gang, 0.0, delta * 4.0)
		_fase += delta * 2.0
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
			position = deuren[_rng.randi() % deuren.size()]
			_wacht = _rng.randf_range(3.0, 10.0)
		else:
			_wacht = _rng.randf_range(3.0, 10.0)
			_gebaar = ["", "zwaai", "klap", "wijs", ""][_rng.randi() % 5]
		_vast = 0.0
		return
	var r := _stuur(naar.normalized())
	# voorrang voor de arrenslee
	var ts := slee - position
	ts.y = 0
	if ts.length() < 5.0 and ts.length() > 1.6 and r.dot(ts) > 0.0 and slee_richting.dot(-ts) > -1.5:
		_gang = move_toward(_gang, 0.0, delta * 4.0)
		_fase += delta * 2.0
		_gebaar = "zwaai"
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


func _kies_doel() -> void:
	_gebaar = ""
	_naar_binnen = _rng.randf() < 0.14 and not deuren.is_empty()
	if _naar_binnen:
		_doel = deuren[_rng.randi() % deuren.size()]
		_doel_kijk = Vector3.INF
		return
	var p: Array = plekken[_rng.randi() % plekken.size()]
	_doel = p[0] + Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.4, 0.4))
	_doel_kijk = p[1]


func begin_op_ijs(hoek: float, baan: float) -> void:
	_fase = hoek
	_baan = baan


## Rondjes over het ijs: afzetten, glijden en in de bocht hangen.
func _schaats(delta: float) -> void:
	_fase += delta * 0.42 / _baan
	var slag := _fase * 5.0 * _baan
	var rx: float = float(vijver[1]) * (_baan + 0.05 * sin(slag * 0.5))
	var rz: float = float(vijver[2]) * (_baan + 0.05 * sin(slag * 0.5))
	var p: Vector3 = vijver[0] + Vector3(cos(_fase) * rx, 0.1, sin(_fase) * rz)
	var d := p - position
	position = p
	_draai_naar(d, 1.0 if d.length() > 0.001 else 0.0)
	_lijf.rotation = Vector3(0.22, sin(slag) * 0.12, -0.12 + sin(slag) * 0.09)
	var uitslag := 0.3 if _rok else 0.75
	_been[0].rotation = Vector3(maxf(0.0, sin(slag)) * uitslag, 0, -maxf(0.0, sin(slag)) * 0.3)
	_been[1].rotation = Vector3(maxf(0.0, -sin(slag)) * uitslag, 0, maxf(0.0, -sin(slag)) * 0.3)
	_arm[0].rotation = Vector3(0.75 + sin(slag) * 0.5, 0, -0.35)
	_arm[1].rotation = Vector3(0.75 - sin(slag) * 0.5, 0, 0.35)
