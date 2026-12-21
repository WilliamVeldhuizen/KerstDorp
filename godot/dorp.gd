extends Node2D
## Het dorp in inhoudspixels (1280x720): vaste beeldlagen uit beeld/ plus wat live beweegt.
## Welke lagen, waar de molen staat en waar de lichtjes zitten, staat in beeld/opzet.json.

const W := 1280
const H := 720

var _tijd := 0.0
var _wieken: Sprite2D
var _molen_snelheid := 0.6
var _lantaarns: Array = []   # [Sprite2D, fase]
var _lampjes: Array = []     # [Sprite2D, fase, kleur, positie]
var _lichten: Array = []    # [Sprite2D, fase, sterkte]: lichtpunten gevonden in een geschilderd dorp
var _punten: Punten
var _plus := CanvasItemMaterial.new()
var beeld_map := ""                 # map van dit dorp; leeg = godot/beeld/
var _personage_schaal := 1.0
var slee: Node2D                    # de arrenslee (als die er is)
var hindernissen: Array[Rect2] = [] # grondvlakken van de voorwerpen op het plein
var _ramen: Array = []              # [ColorRect, aan]: een donkere laag over elk raam; doorzichtig = licht aan
var _ramen_klok := 0.0
const Pop := preload("res://pop.gd")
const Verhaal := preload("res://verhaal.gd")
const VLOER := 440


class Loper extends Sprite2D:
	## Een personage zonder skelet: rustig slenteren, lang stilstaan, vloeiend omdraaien.
	var poses: Array = []          # [staand, lopen1, lopen2, zwaaien]; het vel loopt naar links
	var hoogte := [40.0, 62.0]
	var _doel := 0.0
	var _toestand := "staan"
	var _klok := 0.0
	var _duur := 0.0
	var _snelheid := 12.0
	var _richting := 1.0           # 1: kijkt naar links zoals het vel, -1: gespiegeld
	var _draai := 1.0

	func _ready() -> void:
		centered = false
		_duur = randf_range(1.0, 8.0)
		_zet(0)

	func _zet(nr: int) -> void:
		var t: Texture2D = poses[min(nr, poses.size() - 1)]
		texture = t
		var s := lerpf(hoogte[0], hoogte[1], clampf((position.y - VLOER) / (720.0 - VLOER), 0.0, 1.0)) / float(poses[0].get_height())
		scale = Vector2(_draai * s, s)
		offset = Vector2(-t.get_width() / 2.0, -t.get_height())

	func _process(delta: float) -> void:
		_klok += delta
		match _toestand:
			"lopen":
				var dx := _doel - position.x
				position.x += signf(dx) * minf(_snelheid * delta, absf(dx))
				_zet(1 + int(_klok * 2.6) % 2)
				if absf(dx) < 0.5:
					_toestand = "zwaaien" if randf() < 0.15 and poses.size() >= 4 else "staan"
					_klok = 0.0
					_duur = randf_range(6.0, 15.0) if _toestand == "staan" else 2.5
			"draaien":
				_draai = move_toward(_draai, _richting, delta / 0.35 * 2.0)
				_zet(0)
				if _draai == _richting:
					_toestand = "lopen"
			"zwaaien":
				_zet(3 if int(_klok * 2.0) % 2 == 0 else 0)
				if _klok > _duur:
					_toestand = "staan"
					_klok = 0.0
					_duur = randf_range(3.0, 8.0)
			_:
				_zet(0)
				if _klok > _duur:
					_doel = clampf(position.x + randf_range(-220.0, 220.0), 40.0, 1240.0)
					_snelheid = randf_range(9.0, 14.0)
					_klok = 0.0
					var nieuw := 1.0 if _doel < position.x else -1.0
					if nieuw != _richting:
						_richting = nieuw
						_toestand = "draaien"
					else:
						_toestand = "lopen"


class Punten extends Node2D:
	## De lampjes zelf, boven de achtergrond getekend.
	var lampjes: Array = []
	var tijd := 0.0

	func _draw() -> void:
		for l in lampjes:
			var f: float = 0.55 + 0.45 * sin(tijd * 2.3 + l[1])
			draw_circle(l[3], 2.6, (l[2] as Color) * Color(0.5 + 0.5 * f, 0.5 + 0.5 * f, 0.5 + 0.5 * f))


func _ready() -> void:
	_plus.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var hoofdmap := ProjectSettings.globalize_path("res://beeld/")
	var map := beeld_map if beeld_map != "" else hoofdmap
	var opzet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(map + "opzet.json"))

	for laag in opzet.get("lagen", []):
		var s := Sprite2D.new()
		s.texture = laad_textuur(map + laag["bestand"])
		s.centered = false
		s.position = Vector2(laag["pos"][0], laag["pos"][1])
		add_child(s)

	var molen: Dictionary = opzet.get("molen", {})
	if not molen.is_empty():
		_wieken = Sprite2D.new()
		_wieken.texture = laad_textuur(map + molen["bestand"])
		_wieken.position = Vector2(molen["as"][0], molen["as"][1])
		_molen_snelheid = molen.get("snelheid", 0.6)
		add_child(_wieken)

	_maak_ramen(opzet.get("ramen", []))

	var gloed := maak_gloed()
	for p in opzet.get("lantaarns", []):
		_lantaarns.append([gloed_sprite(gloed, Vector2(p[0], p[1]), 80.0, Color(1.0, 0.67, 0.27)), randf() * TAU])

	_punten = Punten.new()
	for l in opzet.get("boomlampjes", []):
		var kleur := Color(l[2])
		var pos := Vector2(l[0], l[1])
		_lampjes.append([gloed_sprite(gloed, pos, 28.0, kleur), l[3], kleur, pos])
	_punten.lampjes = _lampjes
	add_child(_punten)

	for l in opzet.get("lichten", []):
		_lichten.append([gloed_sprite(gloed, Vector2(l[0], l[1]), float(l[2]), Color(1.0, 0.75, 0.4)), randf() * TAU, randf_range(0.25, 0.45), _raam_bij(Vector2(l[0], l[1]))])

	# Het plein: voorwerpen en personages samen, gesorteerd op waar hun voeten staan.
	var plein := Node2D.new()
	plein.y_sort_enabled = true
	add_child(plein)
	for v in opzet.get("voorgrond", []):
		var s := Sprite2D.new()
		s.texture = laad_textuur(map + v["bestand"])
		if s.texture:
			# Grondvlak: het stuk sneeuw waar het voorwerp op staat; daar loopt en rijdt niemand doorheen.
			var hoog := float(v["voet"] - v["pos"][1])
			var diep := clampf(hoog * 0.3, 12.0, 45.0)
			hindernissen.append(Rect2(float(v["pos"][0]) + 6.0, float(v["voet"]) - diep,
				s.texture.get_width() - 12.0, diep + 6.0))
		s.centered = false
		s.position = Vector2(v["pos"][0], v["voet"])
		s.offset = Vector2(0, v["pos"][1] - v["voet"])
		plein.add_child(s)
	var hoofd_opzet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(hoofdmap + "opzet.json"))
	_personage_schaal = float(opzet.get("personage_schaal", 1.0))
	var poppen := _maak_personages(hoofdmap, hoofd_opzet.get("personages", {}), plein)
	if FileAccess.file_exists(hoofdmap + "skelet/_slee/rig.json"):
		slee = preload("res://slee.gd").new()
		slee.map = hoofdmap + "skelet/_slee/"
		slee.schaal = _personage_schaal
		slee.plein = self
		plein.add_child(slee)

	# De regisseur: speelt het draaiboek af met de poppen, op plekken die in dit dorp staan.
	var verhaal := Verhaal.new()
	verhaal.dorp = self
	verhaal.poppen = poppen
	verhaal.plekken = _plekken(opzet.get("voorgrond", []))
	verhaal.wortel = hoofdmap.path_join("../..").simplify_path()
	verhaal.thema = str(opzet.get("thema", "hollands"))
	add_child(verhaal)

	maak_sneeuw(220, 1.0, 2.2, 22.0, 45.0, Color(0.92, 0.94, 1.0))   # voorgrond: groot en snel
	maak_sneeuw(260, 0.6, 1.2, 12.0, 25.0, Color(0.75, 0.79, 0.88))  # achtergrond: klein en traag


func _process(delta: float) -> void:
	_tijd += delta
	if _wieken:
		_wieken.rotation = _tijd * _molen_snelheid
	for l in _lantaarns:
		var f: float = 0.85 + 0.15 * sin(_tijd * 7.0 + l[1]) * sin(_tijd * 3.1 + l[1])
		(l[0] as Sprite2D).modulate.a = 0.55 * f
	for l in _lampjes:
		var f: float = 0.55 + 0.45 * sin(_tijd * 2.3 + l[1])
		(l[0] as Sprite2D).modulate.a = 0.25 + 0.4 * f
	for l in _lichten:
		var raam_aan: float = 1.0 if l.size() < 4 or l[3] < 0 else 1.0 - _ramen[l[3]][0].modulate.a / 0.88
		(l[0] as Sprite2D).modulate.a = raam_aan * l[2] * (0.85 + 0.15 * sin(_tijd * 5.0 + l[1]) * sin(_tijd * 2.3 + l[1] * 2.0))
	_regel_ramen(delta)
	_punten.tijd = _tijd
	_punten.queue_redraw()


## Waar de plekken uit het draaiboek in dit dorp liggen (x op het plein), afgeleid van de voorwerpen.
func _plekken(voorgrond: Array) -> Dictionary:
	var kramen: Array = []
	var boom := -1.0
	var grootste := 640.0
	var grootste_opp := 0.0
	for v in voorgrond:
		var x := float(v.get("midden", v["pos"][0]))
		if v.get("soort") == "boom":
			boom = x
		elif v.get("soort") == "kraam":
			kramen.append(x)
		var opp := float(v["voet"] - v["pos"][1])
		if opp > grootste_opp:
			grootste_opp = opp
			grootste = x
	var kraam: float = kramen.pick_random() if not kramen.is_empty() else randf_range(200.0, 1080.0)
	return {"plein": 640.0, "kerstboom": boom if boom >= 0.0 else grootste, "marktkraam": kraam,
		"bakker": kramen.pick_random() if not kramen.is_empty() else kraam}


func _maak_personages(map: String, cfg: Dictionary, plein: Node2D) -> Dictionary:
	## Personages met een skelet (beeld/skelet/<naam>/rig.json) worden poppen, de rest lopers.
	var soorten: Array = []
	var figuren: Dictionary = cfg.get("figuren", {})
	for naam in figuren:
		if FileAccess.file_exists(map + "skelet/%s/rig.json" % naam):
			soorten.append({"skelet": map + "skelet/%s/" % naam, "naam": naam})
			continue
		var poses: Array = []
		for i in range(1, int(figuren[naam]) + 1):
			var t := laad_textuur(map + "personages/%s_%d.png" % [naam, i])
			if t:
				poses.append(t)
		if poses.size() >= 3:
			soorten.append({"poses": poses, "naam": naam})
	var poppen := {}
	if soorten.is_empty():
		return poppen
	soorten.sort_custom(func(a, b): return a.has("skelet") and not b.has("skelet"))   # poppen eerst
	for i in maxi(int(cfg.get("aantal", 9)), soorten.size()):   # iedereen minstens één keer
		var soort: Dictionary = soorten[i % soorten.size()]
		var p: Node2D
		if soort.has("skelet"):
			p = Pop.new()
			p.map = soort["skelet"]
			p.plein = self
			p.hoogte = [40.0 * _personage_schaal, 62.0 * _personage_schaal]
		else:
			p = Loper.new()
			p.poses = soort["poses"]
		for poging in 40:                                       # een beginplek buiten de grondvlakken
			p.position = Vector2(randf_range(40.0, 1240.0), randf_range(VLOER + 35.0, 710.0))
			if ligt_vrij(p.position):
				break
		plein.add_child(p)
		if soort.has("skelet") and not poppen.has(soort["naam"]):
			p.rol = soort["naam"]
			poppen[soort["naam"]] = p
	return poppen


static func laad_textuur(pad: String) -> Texture2D:
	if not FileAccess.file_exists(pad):
		push_warning("beeld ontbreekt: " + pad)
		return null
	return ImageTexture.create_from_image(Image.load_from_file(pad))


func maak_gloed() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 0.45))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func gloed_sprite(tex: Texture2D, pos: Vector2, doorsnede: float, kleur: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	s.scale = Vector2.ONE * doorsnede / 128.0
	s.modulate = kleur
	s.material = _plus
	add_child(s)
	return s


func maak_sneeuw(aantal: int, klein: float, groot: float, traag: float, snel: float, kleur: Color) -> void:
	var vlok := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.5, Color(1, 1, 1, 0.9))
	vlok.gradient = g
	vlok.fill = GradientTexture2D.FILL_RADIAL
	vlok.fill_from = Vector2(0.5, 0.5)
	vlok.fill_to = Vector2(1.0, 0.5)
	vlok.width = 8
	vlok.height = 8
	var p := CPUParticles2D.new()
	p.texture = vlok
	p.amount = aantal
	p.lifetime = (H + 20) / traag
	p.preprocess = p.lifetime
	p.position = Vector2(W / 2.0, -10)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(W / 2.0 + 60, 1)
	p.direction = Vector2(0.15, 1)
	p.spread = 12.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = traag
	p.initial_velocity_max = snel
	p.scale_amount_min = klein
	p.scale_amount_max = groot
	p.color = kleur
	add_child(p)


# --- ramen ------------------------------------------------------------------------------------------------

func _maak_ramen(ramen: Array) -> void:
	var laag := Node2D.new()
	add_child(laag)
	var doel := _doel_ramen()
	for r in ramen:
		var c := ColorRect.new()
		c.position = Vector2(r[0], r[1]) - Vector2(1, 1)
		c.size = Vector2(r[2], r[3]) + Vector2(2, 2)
		c.color = Color(0.07, 0.07, 0.13)
		var aan := randf() < doel
		c.modulate.a = 0.0 if aan else 0.88
		laag.add_child(c)
		_ramen.append([c, aan])


func _raam_bij(p: Vector2) -> int:
	for i in _ramen.size():
		var c: ColorRect = _ramen[i][0]
		if Rect2(c.position - Vector2(6, 6), c.size + Vector2(12, 12)).has_point(p):
			return i
	return -1


## Welk deel van de ramen nu aan hoort te zijn: 's avonds steeds meer, 's nachts bijna niets.
func _doel_ramen() -> float:
	if Engine.get_meta("tempo", 1.0) > 1.0:                     # voorbeeld: avond en nacht in 2,5 minuut
		return 0.5 + 0.42 * sin(_tijd * TAU / 150.0)
	var t := Time.get_time_dict_from_system()
	var m: float = t["hour"] * 60 + t["minute"]
	if m < 16 * 60 + 30:
		return 0.3
	if m < 17 * 60 + 30:
		return lerpf(0.3, 0.9, (m - 990.0) / 60.0)
	if m < 22 * 60:
		return 0.9
	if m < 23 * 60:
		return lerpf(0.9, 0.2, (m - 1320.0) / 60.0)
	return 0.08


func _regel_ramen(delta: float) -> void:
	if _ramen.is_empty():
		return
	for r in _ramen:                                             # zacht aan- en uitfaden
		var c: ColorRect = r[0]
		c.modulate.a = move_toward(c.modulate.a, 0.0 if r[1] else 0.88, delta * 1.6)
	_ramen_klok -= delta
	if _ramen_klok > 0.0:
		return
	_ramen_klok = 0.6 if Engine.get_meta("tempo", 1.0) > 1.0 else 4.0
	var aan := _ramen.filter(func(r): return r[1])
	var uit := _ramen.filter(func(r): return not r[1])
	var nu := float(aan.size()) / _ramen.size()
	var doel := _doel_ramen()
	if nu < doel - 0.03 and not uit.is_empty():
		uit.pick_random()[1] = true
	elif nu > doel + 0.03 and not aan.is_empty():
		aan.pick_random()[1] = false
	elif randf() < 0.15 and not aan.is_empty() and not uit.is_empty():   # iemand doet het licht aan, een ander uit
		aan.pick_random()[1] = false
		uit.pick_random()[1] = true


## Iemand komt thuis: ergens gaat een licht aan.
func iemand_thuis() -> void:
	var uit := _ramen.filter(func(r): return not r[1])
	if not uit.is_empty():
		uit.pick_random()[1] = true


# --- grondvlakken: waar niemand doorheen loopt of rijdt ---------------------------------------------------

func ligt_vrij(p: Vector2, marge := 8.0) -> bool:
	for r in hindernissen:
		if r.grow(marge).has_point(p):
			return false
	return true


## Is de rechte weg van a naar b vrij? (in stapjes van 4 pixels langs de grondvlakken)
func pad_vrij(a: Vector2, b: Vector2, marge := 8.0) -> bool:
	var n := maxi(1, int(a.distance_to(b) / 4.0))
	for i in range(1, n + 1):
		if not ligt_vrij(a.lerp(b, float(i) / n), marge):
			return false
	return true


## Een rijbaan (y) die over de hele breedte vrij is, voor de arrenslee; -1 als die er niet is.
func vrije_baan(boven: float, onder: float) -> float:
	var vrij: Array = []
	for y in range(int(VLOER + 90.0), 706, 3):
		var ok := true
		for r in hindernissen:
			if y > r.position.y - onder and y < r.end.y + boven:
				ok = false
				break
		if ok:
			vrij.append(float(y))
	return vrij.pick_random() if not vrij.is_empty() else -1.0


## Een route voor de arrenslee van links naar rechts: per kolom van 16 pixels een y, die om de grondvlakken
## heen buigt met zo min mogelijk slingeren (dynamisch programmeren over een raster). Index 0 = x -320.
func rijroute() -> PackedFloat32Array:
	const STAP := 16.0
	const DY := 4.0
	var kolommen := int((1600.0 + 320.0) / STAP) + 1
	var ys: Array[float] = []
	var y := VLOER + 80.0
	while y <= 705.0:
		ys.append(y)
		y += DY
	var n := ys.size()
	# kosten[k][j]: hoe erg het is om in kolom k op hoogte ys[j] te rijden (de slee is ±80 px lang)
	var bezet := []
	for k in kolommen:
		var x := -320.0 + k * STAP
		var rij := PackedFloat32Array()
		rij.resize(n)
		for j in n:
			var c := 0.0
			for r in hindernissen:
				if x > r.position.x - 80.0 and x < r.end.x + 80.0 and ys[j] > r.position.y - 6.0 and ys[j] < r.end.y + 10.0:
					c += 1000.0
			rij[j] = c
		bezet.append(rij)
	var kosten: PackedFloat32Array = bezet[0].duplicate()
	var terug := []
	for k in range(1, kolommen):
		var nieuw := PackedFloat32Array()
		nieuw.resize(n)
		var van := PackedInt32Array()
		van.resize(n)
		for j in n:
			var beste := INF
			var bj := j
			for d in range(-2, 3):                      # per kolom hooguit 8 pixels omhoog of omlaag
				var i := j + d
				if i < 0 or i >= n:
					continue
				var c: float = kosten[i] + absf(d) * 2.0
				if c < beste:
					beste = c
					bj = i
			nieuw[j] = beste + bezet[k][j]
			van[j] = bj
		kosten = nieuw
		terug.append(van)
	# de goedkoopste eindhoogte, en (bij gelijke kosten) een willekeurige
	var minimum := INF
	for j in n:
		minimum = minf(minimum, kosten[j])
	var kandidaten := []
	for j in n:
		if kosten[j] <= minimum + 6.0:
			kandidaten.append(j)
	var j: int = kandidaten.pick_random()
	var route := PackedFloat32Array()
	route.resize(kolommen)
	for k in range(kolommen - 1, -1, -1):
		route[k] = ys[j]
		if k > 0:
			j = terug[k - 1][j]
	return route
