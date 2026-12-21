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
var _doel := Vector2.ZERO
var plein: Node                   # het dorp: weet waar de voorwerpen staan (pad_vrij, ligt_vrij)
var _snelheid := 14.0
var _richting := 1.0              # 1: kijkt zoals het vel (rig.kijkt), -1: gespiegeld
var _draai := 1.0
var rol := ""                     # bakker, smid, ...: zo vindt de regisseur hem
var _actie := ""                  # zwaaien, klappen, dansen, zingen: armen en lijf doen iets anders
var _actie_klok := 0.0
var _regie := false               # door de regisseur gestuurd: na aankomst langer blijven staan
var _weg := false                 # naar huis: buiten beeld, komt later terug


func _ready() -> void:
	_rig = JSON.parse_string(FileAccess.get_file_as_string(map + "rig.json"))
	_anim = _rig.get("animatie", {})
	var delen: Dictionary = _rig["delen"]
	var g: Dictionary = _rig["gewrichten"]
	var romp_anker: Array = delen["romp"]["anker"]
	_beenlengte = maxf(_lengte_been(delen, "voor"), _lengte_been(delen, "achter"))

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
		# Been met knie: het onderbeen hangt aan de knie en draait mee, achter het bovenbeen.
		if n.begins_with("been_") and delen[n].has("knie") and delen.has("onder" + n):
			var knie := Node2D.new()
			knie.position = Vector2(delen[n]["knie"][0], delen[n]["knie"][1]) - Vector2(delen[n]["anker"][0], delen[n]["anker"][1])
			var o := Sprite2D.new()
			o.texture = _textuur(delen["onder" + n]["bestand"])
			o.centered = false
			o.offset = -Vector2(delen["onder" + n]["anker"][0], delen["onder" + n]["anker"][1])
			knie.add_child(o)
			scharnier.add_child(knie)
			scharnier.move_child(knie, 0)
			_scharnier["knie_" + n.trim_prefix("been_")] = knie
	_richting = 1.0 if randf() < 0.5 else -1.0
	_draai = _richting
	_duur = randf_range(1.0, 6.0)
	_zet_schaal()


## Van heup tot voetzool: een heel been, of bovenbeen tot de knie plus het onderbeen.
func _lengte_been(delen: Dictionary, kant: String) -> float:
	var been: Dictionary = delen["been_" + kant]
	var anker := float(been["anker"][1])
	if been.has("knie") and delen.has("onderbeen_" + kant):
		var onder: Dictionary = delen["onderbeen_" + kant]
		return float(been["knie"][1]) - anker + _textuur(onder["bestand"]).get_height() - float(onder["anker"][1])
	return _textuur(been["bestand"]).get_height() - anker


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
			var naar := _doel - position
			var stap := minf(_snelheid * delta, naar.length())
			if naar.length() > 0.001:
				position += naar.normalized() * stap
			# Fase volgt de afgelegde weg: een hele cyclus is twee stappen, dus de voeten glijden niet.
			var paslengte := 4.0 * _beenlengte * s * sin(deg_to_rad(_anim.get("been_hoek", 22.0)))
			_fase += stap / maxf(paslengte, 0.1) * TAU
			if naar.length() < 0.5:
				_toestand = "staan"
				_klok = 0.0
				_duur = randf_range(14.0, 24.0) if _regie else randf_range(4.0, 12.0)
				_regie = false
				if _weg:
					visible = false
					_duur = randf_range(25.0, 50.0)
		"draaien":
			_draai = move_toward(_draai, _richting, delta / 0.35 * 2.0)
			if _draai == _richting:
				_toestand = "lopen"
		"staan":
			_fase = move_toward(_fase, roundf(_fase / PI) * PI, delta * 3.0)   # benen rustig bij elkaar
			if _klok > _duur:
				if _weg:                       # terugkomen vanaf de rand
					_weg = false
					visible = true
				_kies_doel()
	if _actie != "":
		_actie_klok -= delta
		if _actie_klok <= 0.0:
			_actie = ""
	_zet_schaal()
	_beweeg()


# --- opdrachten van de regisseur ------------------------------------------------------------------------

func loop_naar(x: float) -> void:
	_regie = true
	x = clampf(x, 30.0, 1250.0)
	# Een plek bij x waar de rechte weg erheen vrij is: eerst op dezelfde hoogte, dan steeds verder ervoor of erachter.
	for dy in [0.0, 12.0, -12.0, 24.0, -24.0, 40.0, -40.0, 60.0, -60.0, 85.0, -85.0]:
		var p := Vector2(x, clampf(position.y + dy, VLOER + 30.0, 712.0))
		if _vrij(p):
			_ga_naar(p, randf_range(17.0, 24.0))
			return
	_regie = false                                  # geen vrije weg: dan blijft hij waar hij is


func _vrij(p: Vector2) -> bool:
	return plein == null or (plein.ligt_vrij(p) and plein.pad_vrij(position, p))


func doe(actie: String, duur: float = 5.0) -> void:
	_actie = actie
	_actie_klok = duur


func ga_naar_huis() -> void:
	var rand := -60.0 if position.x < 640.0 else 1340.0
	for dy in [0.0, 15.0, -15.0, 30.0, -30.0, 50.0, -50.0, 80.0, -80.0]:
		var p := Vector2(rand, clampf(position.y + dy, VLOER + 30.0, 712.0))
		if plein == null or plein.pad_vrij(position, p):
			_weg = true
			_ga_naar(p, randf_range(16.0, 20.0))
			return


func is_bezig() -> bool:
	return _regie or _weg or _actie != ""


## Bovenkant van het hoofd, in pleincoördinaten: daar komt een tekstballon.
func kruin() -> Vector2:
	return position + Vector2(0, -POPHOOGTE * absf(scale.y) - 4.0)


func _ga_naar(doel: Vector2, snelheid: float) -> void:
	_doel = doel
	_snelheid = snelheid
	var nieuw := 1.0 if _doel.x > position.x else -1.0
	if _rig.get("kijkt", "rechts") == "links":
		nieuw = -nieuw
	_klok = 0.0
	if nieuw != _richting:
		_richting = nieuw
		_toestand = "draaien"
	else:
		_toestand = "lopen"


func _kies_doel() -> void:
	# Een willekeurig doel in de buurt, waar de rechte weg erheen langs alle voorwerpen gaat.
	for poging in 25:
		var p := Vector2(clampf(position.x + randf_range(-260.0, 260.0), 40.0, 1240.0),
			clampf(position.y + randf_range(-45.0, 45.0), VLOER + 30.0, 712.0))
		if _vrij(p):
			_ga_naar(p, randf_range(11.0, 17.0))
			return
	_klok = 0.0
	_duur = randf_range(2.0, 5.0)                    # even geen vrije weg: straks opnieuw proberen


func _beweeg() -> void:
	var f := sin(_fase)
	var been := float(_anim.get("been_hoek", 22.0))
	_scharnier["been_voor"].rotation_degrees = been * f
	_scharnier["been_achter"].rotation_degrees = -been * f
	# Knie buigt als het been naar voren zwaait.
	var knie := float(_anim.get("knie_hoek", 28.0))
	if _scharnier.has("knie_voor"):
		_scharnier["knie_voor"].rotation_degrees = knie * maxf(0.0, cos(_fase))
	if _scharnier.has("knie_achter"):
		_scharnier["knie_achter"].rotation_degrees = knie * maxf(0.0, -cos(_fase))
	_scharnier["arm_voor"].rotation_degrees = -float(_anim.get("arm_voor_hoek", 16.0)) * f
	_scharnier["arm_achter"].rotation_degrees = float(_anim.get("arm_hoek", 16.0)) * f
	_scharnier["hoofd"].rotation_degrees = 2.0 * sin(2.0 * _fase) + 1.5 * sin(_klok * 0.7)
	# Deinen: het lijf is het hoogst als de benen elkaar passeren.
	_lichaam.position.y = -absf(cos(_fase)) * float(_anim.get("deinen", 2.0)) + 0.6 * sin(_klok * 1.8)
	_lichaam.rotation_degrees = 0.0
	# Acties van de regisseur. Armen hangen omlaag; negatief draait ze naar voren.
	var t := Time.get_ticks_msec() / 1000.0
	match _actie:
		"zwaaien":
			_scharnier["arm_voor"].rotation_degrees = -150.0 + 18.0 * sin(t * 9.0)
		"klappen":
			var k := 10.0 * sin(t * 11.0)
			_scharnier["arm_voor"].rotation_degrees = -75.0 + k
			_scharnier["arm_achter"].rotation_degrees = -70.0 - k
		"dansen":
			_lichaam.position.y -= absf(sin(t * 6.0)) * 5.0
			_lichaam.rotation_degrees = 6.0 * sin(t * 3.0)
			_scharnier["arm_voor"].rotation_degrees = -120.0 + 25.0 * sin(t * 6.0)
			_scharnier["arm_achter"].rotation_degrees = -110.0 - 25.0 * sin(t * 6.0)
			_scharnier["been_voor"].rotation_degrees = 12.0 * sin(t * 6.0)
			_scharnier["been_achter"].rotation_degrees = -12.0 * sin(t * 6.0)
		"zingen":
			_scharnier["hoofd"].rotation_degrees = -8.0 + 3.0 * sin(t * 2.0)
			_scharnier["arm_voor"].rotation_degrees = -40.0 + 8.0 * sin(t * 2.0)
			_lichaam.rotation_degrees = 2.0 * sin(t * 2.0)
		"roepen":
			_scharnier["hoofd"].rotation_degrees = -6.0
			_scharnier["arm_voor"].rotation_degrees = -100.0 + 6.0 * sin(t * 5.0)
