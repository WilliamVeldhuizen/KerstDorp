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
var _punten: Punten
var _plus := CanvasItemMaterial.new()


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
	_punten.tijd = _tijd
	_punten.queue_redraw()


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
