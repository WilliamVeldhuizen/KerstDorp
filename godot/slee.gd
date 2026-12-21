extends Node2D
## De arrenslee: paard en slee in één stuk, met vier benen die in stapgang lopen (beeld/skelet/_slee, skelet.py).
## Rijdt af en toe over het plein, van de ene rand naar de andere, met sleebelletjes. position = de grond.

const VLOER := 440.0

var map := ""
var schaal := 1.0                   # personagegrootte van dit dorp
var plein: Node                     # het dorp: zoekt een vrije rijbaan
var _rig: Dictionary
var _lijf: Node2D
var _benen: Array = []              # [Node2D, fase]
var _fase := 0.0
var _rijdt := false
var _richting := 1.0
var _snelheid := 42.0
var _wacht := 0.0
var _route := PackedFloat32Array()   # y per 16 pixels, vanaf x = -320


func _ready() -> void:
	_rig = JSON.parse_string(FileAccess.get_file_as_string(map + "rig.json"))
	_lijf = Node2D.new()
	add_child(_lijf)
	var grond := float(_rig["grond"])
	var lijf_tex := _textuur(_rig["lijf"])
	# Verre benen eerst; alle benen achter het lijf, zodat de dij in de buik verdwijnt.
	for ver in [true, false]:
		for b in _rig["benen"]:
			if b["ver"] != ver:
				continue
			var gewricht := Node2D.new()
			gewricht.position = Vector2(b["plek"][0], b["plek"][1] - grond)
			var s := Sprite2D.new()
			s.texture = _textuur(b["bestand"])
			s.centered = false
			s.offset = -Vector2(b["anker"][0], b["anker"][1])
			gewricht.add_child(s)
			_lijf.add_child(gewricht)
			_benen.append([gewricht, float(b["fase"])])
	var l := Sprite2D.new()
	l.texture = lijf_tex
	l.centered = false
	l.position = Vector2(-lijf_tex.get_width() / 2.0, -grond)   # midden van de slee + paard boven de grond
	for b in _benen:
		b[0].position.x -= lijf_tex.get_width() / 2.0
	_lijf.add_child(l)
	visible = false
	_wacht = randf_range(8.0, 25.0)


func _textuur(bestand: String) -> Texture2D:
	return ImageTexture.create_from_image(Image.load_from_file(map + bestand))


## Rijd over het plein (ook als de regisseur erom vraagt).
func rijd() -> void:
	if _rijdt:
		return
	# Een route die om alle voorwerpen heen buigt.
	_route = plein.rijroute() if plein else PackedFloat32Array()
	_rijdt = true
	_richting = 1.0 if randf() < 0.5 else -1.0
	position.y = _route_y(-260.0 if _richting > 0.0 else 1540.0) if not _route.is_empty() else randf_range(VLOER + 90.0, 700.0)
	var s := _maat()
	position.x = -260.0 * s if _richting > 0.0 else 1280.0 + 260.0 * s
	visible = true
	var geluid := get_tree().get_first_node_in_group("geluid")
	if geluid:
		geluid.belletjes(true)


func _maat() -> float:
	var t := clampf((position.y - VLOER) / (720.0 - VLOER), 0.0, 1.0)
	return lerpf(0.42, 0.62, t) * schaal


func _process(delta: float) -> void:
	var tempo: float = Engine.get_meta("tempo", 1.0)
	if not _rijdt:
		_wacht -= delta * tempo
		if _wacht <= 0.0:
			rijd()
		return
	var s := _maat()
	scale = Vector2(_richting * s, s)
	var stap := _snelheid * delta
	position.x += _richting * stap
	if not _route.is_empty():
		position.y = _route_y(position.x)
	# Fase volgt de afgelegde weg, zoals bij de personages: de hoeven glijden niet.
	var been_lengte := 90.0 * s
	_fase += stap / maxf(4.0 * been_lengte * sin(deg_to_rad(float(_rig["animatie"]["been_hoek"]))), 0.1) * TAU
	for b in _benen:
		b[0].rotation_degrees = float(_rig["animatie"]["been_hoek"]) * sin(_fase + float(b[1]) * TAU)
	_lijf.position.y = -absf(cos(2.0 * _fase)) * float(_rig["animatie"]["deinen"])
	if (_richting > 0.0 and position.x > 1280.0 + 260.0 * s) or (_richting < 0.0 and position.x < -260.0 * s):
		_rijdt = false
		visible = false
		_wacht = randf_range(90.0, 240.0)
		var geluid := get_tree().get_first_node_in_group("geluid")
		if geluid:
			geluid.belletjes(false)


func _route_y(x: float) -> float:
	var f := clampf((x + 320.0) / 16.0, 0.0, _route.size() - 1.001)
	var k := int(f)
	return lerpf(_route[k], _route[mini(k + 1, _route.size() - 1)], f - k)
