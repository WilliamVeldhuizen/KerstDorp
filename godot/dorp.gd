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
const VLOER := 440


class Loper extends Sprite2D:
	## Een personage dat over het plein slentert: lopen, stilstaan, af en toe zwaaien.
	var poses: Array = []          # [staand, lopen1, lopen2, zwaaien]
	var snelheid := 22.0
	var hoogte := [34.0, 54.0]
	var _doel := 0.0
	var _toestand := "staan"
	var _klok := 0.0
	var _duur := 0.0
	var _basis_y := 0.0

	func _ready() -> void:
		centered = false
		_basis_y = position.y
		_kies_doel()

	func _kies_doel() -> void:
		_doel = randf_range(30.0, 1250.0)
		_basis_y = clampf(_basis_y + randf_range(-25.0, 25.0), VLOER + 30.0, 712.0)
		_toestand = "lopen"
		snelheid = randf_range(16.0, 30.0)

	func _zet(nr: int) -> void:
		var t: Texture2D = poses[min(nr, poses.size() - 1)]
		texture = t
		var s := lerpf(hoogte[0], hoogte[1], (_basis_y - VLOER) / (720.0 - VLOER)) / float(poses[0].get_height())
		scale = Vector2(s, s)
		offset = Vector2(-t.get_width() / 2.0, -t.get_height())

	func _process(delta: float) -> void:
		_klok += delta
		if _toestand == "lopen":
			var stap := signf(_doel - position.x) * snelheid * delta
			position.x += stap
			flip_h = stap > 0.0             # het vel loopt naar links
			position.y = _basis_y - absf(sin(_klok * 9.0)) * 1.2
			_zet(1 + int(_klok * 4.5) % 2)
			if absf(_doel - position.x) < 2.0:
				_toestand = "zwaaien" if randf() < 0.3 and poses.size() >= 4 else "staan"
				_duur = randf_range(2.0, 6.0)
				_klok = 0.0
				flip_h = false
		else:
			position.y = _basis_y
			if _toestand == "zwaaien":
				_zet(3 if int(_klok * 2.5) % 2 == 0 else 0)
			else:
				_zet(0)
			if _klok > _duur:
				_klok = 0.0
				_kies_doel()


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
	var map := ProjectSettings.globalize_path("res://beeld/")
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
		_lichten.append([gloed_sprite(gloed, Vector2(l[0], l[1]), float(l[2]), Color(1.0, 0.75, 0.4)), randf() * TAU, randf_range(0.25, 0.45)])

	# Het plein: voorwerpen en personages samen, gesorteerd op waar hun voeten staan.
	var plein := Node2D.new()
	plein.y_sort_enabled = true
	add_child(plein)
	for v in opzet.get("voorgrond", []):
		var s := Sprite2D.new()
		s.texture = laad_textuur(map + v["bestand"])
		s.centered = false
		s.position = Vector2(v["pos"][0], v["voet"])
		s.offset = Vector2(0, v["pos"][1] - v["voet"])
		plein.add_child(s)
	_maak_personages(map, opzet.get("personages", {}), plein)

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
		(l[0] as Sprite2D).modulate.a = l[2] * (0.85 + 0.15 * sin(_tijd * 5.0 + l[1]) * sin(_tijd * 2.3 + l[1] * 2.0))
	_punten.tijd = _tijd
	_punten.queue_redraw()


func _maak_personages(map: String, cfg: Dictionary, plein: Node2D) -> void:
	var figuren: Dictionary = cfg.get("figuren", {})
	var soorten: Array = []
	for naam in figuren:
		var poses: Array = []
		for i in range(1, int(figuren[naam]) + 1):
			var t := laad_textuur(map + "personages/%s_%d.png" % [naam, i])
			if t:
				poses.append(t)
		if poses.size() >= 3:
			soorten.append(poses)
	if soorten.is_empty():
		return
	for i in int(cfg.get("aantal", 14)):
		var l := Loper.new()
		l.poses = soorten[i % soorten.size()]
		l.hoogte = cfg.get("hoogte", [34, 54])
		l.position = Vector2(randf_range(40.0, 1240.0), randf_range(VLOER + 30.0, 710.0))
		plein.add_child(l)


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
