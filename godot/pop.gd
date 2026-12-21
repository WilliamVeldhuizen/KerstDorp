extends Node2D
## Een skeletpop: onderdelen met scharnieren uit beeld/skelet/<naam>/rig.json (gemaakt door skelet.py).
## Loopt rustig over het plein met een echte loopcyclus, staat stil, draait zich vloeiend om.
## position = waar de voeten staan, zodat het plein op voeten kan sorteren.

const VLOER := 440.0
const TEKENVOLGORDE := ["arm_achter", "been_achter", "been_voor", "romp", "hoofd", "arm_voor"]
const POPHOOGTE := 220.0          # hoogte van de pop in rig.json-pixels (HOOGTE in skelet.py)

var map := ""                     # map met rig.json en de onderdelen
var hoogte := [40.0, 62.0]        # hoogte op het plein: achteraan, vooraan

var _rig: Dictionary
var _anim: Dictionary
var _scharnier := {}              # onderdeel -> Node2D die om het gewricht draait
var _lichaam: Node2D
var _beenlengte := 100.0
var _fase := 0.0
var _toestand := "staan"
var _klok := 0.0
var _duur := 2.0
var _doel := 0.0
var _snelheid := 14.0
var _richting := 1.0              # 1: kijkt zoals het vel (rig.kijkt), -1: gespiegeld
var _draai := 1.0


func _ready() -> void:
	_rig = JSON.parse_string(FileAccess.get_file_as_string(map + "rig.json"))
	_anim = _rig.get("animatie", {})
	var delen: Dictionary = _rig["delen"]
	var g: Dictionary = _rig["gewrichten"]
	var romp_anker: Array = delen["romp"]["anker"]
	var been: Dictionary = delen["been_voor"]
	var been_tex := _textuur(been["bestand"])
	_beenlengte = been_tex.get_height() - float(been["anker"][1])

	# De pop opbouwen met de voeten op (0, 0): romp linksboven op (-breedte/2, -(heup + been)).
	var romp_tex := _textuur(delen["romp"]["bestand"])
	var romp_lb := Vector2(-romp_tex.get_width() / 2.0, -(float(g["heup_voor"][1]) + _beenlengte))
	_lichaam = Node2D.new()
	add_child(_lichaam)
	var plek := {
		"romp": romp_lb + Vector2(romp_anker[0], romp_anker[1]),
		"hoofd": romp_lb + Vector2(g["hals"][0], g["hals"][1]),
		"arm_voor": romp_lb + Vector2(g["schouder_voor"][0], g["schouder_voor"][1]),
		"arm_achter": romp_lb + Vector2(g["schouder_achter"][0], g["schouder_achter"][1]),
		"been_voor": romp_lb + Vector2(g["heup_voor"][0], g["heup_voor"][1]),
		"been_achter": romp_lb + Vector2(g["heup_achter"][0], g["heup_achter"][1]),
	}
	var volgorde: Array = TEKENVOLGORDE.duplicate()
	if _rig.get("hoofd_achter_romp", false):          # lange hals: die verdwijnt achter de kraag
		volgorde.erase("hoofd")
		volgorde.insert(volgorde.find("romp"), "hoofd")
	for n in volgorde:
		var scharnier := Node2D.new()
		scharnier.position = plek[n]
		var s := Sprite2D.new()
		s.texture = _textuur(delen[n]["bestand"])
		s.centered = false
		s.offset = -Vector2(delen[n]["anker"][0], delen[n]["anker"][1])
		scharnier.add_child(s)
		_lichaam.add_child(scharnier)
		_scharnier[n] = scharnier
	_richting = 1.0 if randf() < 0.5 else -1.0
	_draai = _richting
	_duur = randf_range(1.0, 6.0)
	_zet_schaal()


func _textuur(bestand: String) -> Texture2D:
	return ImageTexture.create_from_image(Image.load_from_file(map + bestand))


func _zet_schaal() -> void:
	var t := clampf((position.y - VLOER) / (720.0 - VLOER), 0.0, 1.0)
	var s := lerpf(hoogte[0], hoogte[1], t) / POPHOOGTE
	scale = Vector2(_draai * s, s)


func _process(delta: float) -> void:
	_klok += delta
	var s := absf(scale.y)
	match _toestand:
		"lopen":
			var dx := _doel - position.x
			var stap := signf(dx) * minf(_snelheid * delta, absf(dx))
			position.x += stap
			# Fase volgt de afgelegde weg: een hele cyclus is twee stappen, dus de voeten glijden niet.
			var paslengte := 4.0 * _beenlengte * s * sin(deg_to_rad(_anim.get("been_hoek", 22.0)))
			_fase += absf(stap) / maxf(paslengte, 0.1) * TAU
			if absf(dx) < 0.5:
				_toestand = "staan"
				_klok = 0.0
				_duur = randf_range(4.0, 12.0)
		"draaien":
			_draai = move_toward(_draai, _richting, delta / 0.35 * 2.0)
			if _draai == _richting:
				_toestand = "lopen"
		"staan":
			_fase = move_toward(_fase, roundf(_fase / PI) * PI, delta * 3.0)   # benen rustig bij elkaar
			if _klok > _duur:
				_kies_doel()
	_zet_schaal()
	_beweeg()


func _kies_doel() -> void:
	_doel = clampf(position.x + randf_range(-260.0, 260.0), 40.0, 1240.0)
	_snelheid = randf_range(11.0, 17.0)
	var nieuw := 1.0 if _doel > position.x else -1.0
	if _rig.get("kijkt", "rechts") == "links":
		nieuw = -nieuw
	_klok = 0.0
	if nieuw != _richting:
		_richting = nieuw
		_toestand = "draaien"
	else:
		_toestand = "lopen"


func _beweeg() -> void:
	var f := sin(_fase)
	var been := float(_anim.get("been_hoek", 22.0))
	_scharnier["been_voor"].rotation_degrees = been * f
	_scharnier["been_achter"].rotation_degrees = -been * f
	_scharnier["arm_voor"].rotation_degrees = -float(_anim.get("arm_voor_hoek", 16.0)) * f
	_scharnier["arm_achter"].rotation_degrees = float(_anim.get("arm_hoek", 16.0)) * f
	_scharnier["hoofd"].rotation_degrees = 2.0 * sin(2.0 * _fase) + 1.5 * sin(_klok * 0.7)
	# Deinen: het lijf is het hoogst als de benen elkaar passeren.
	_lichaam.position.y = -absf(cos(_fase)) * float(_anim.get("deinen", 2.0)) + 0.6 * sin(_klok * 1.8)
