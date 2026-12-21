extends Node2D
## De show: rendert het dorp in een eigen laag en zet die, rechtgetrokken per vlak papier, op de beamer.
##
## Starten (vanuit de repo):
##   godot --path godot                          fullscreen op het beamerscherm (scene.json: bridge.scherm)
##   godot --path godot -- --venster             in een venster van 1280x720
##   godot --path godot -- --balk 600:60         zonder kalibratie: de kozijnbalk zwart houden
##   godot --path godot -- --zonder-kalibratie   kalibratie.json negeren
##   godot --path godot -- --foto uitvoer/x.png  na 2 seconden een schermafdruk opslaan en stoppen
##   godot --path godot -- --demo                het verhaal versneld (10 minuten in 2), om te bekijken
##   godot --path godot -- --dorp 5              met het vijfde dorp beginnen (volgorde: scene.json show.dorpen_voorrang)
## Escape sluit af, F12 bewaart een schermafdruk in uitvoer/, spatie springt naar het volgende dorp
## (godot/beeld/dorpen/, klaargezet met: python beelden.py alle-dorpen).

const W := 1280
const H := 720
const Dorp := preload("res://dorp.gd")
const WARP := preload("res://warp.gdshader")

var _args := {}
var _wortel := ""
var _foto := ""
var _klok := 0.0
var _foto_nr := 0
var _inhoud: SubViewport
var _dorp: Node
var _dorpen: Array[String] = []     # "" = het gekozen dorp in godot/beeld/, daarna godot/beeld/dorpen/*
var _nr := 0
var _naam: Label
var _naam_klok := 0.0


func _ready() -> void:
	_wortel = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	_args = _lees_args()
	# --demo: een periode van 10 minuten in 2 minuten; --tempo N: zelf kiezen.
	Engine.set_meta("tempo", float(_args.get("tempo", 5.0 if _args.has("demo") else 1.0)))
	var scene := _lees_json(_wortel.path_join("scene.json"))
	_zet_venster(scene)

	var inhoud := SubViewport.new()
	inhoud.size = Vector2i(W, H)
	inhoud.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(inhoud)
	_inhoud = inhoud
	_dorpen = []
	var dorpen_map := ProjectSettings.globalize_path("res://beeld/dorpen/")
	var mappen := DirAccess.get_directories_at(dorpen_map)
	mappen.sort()
	for m in mappen:
		_dorpen.append(dorpen_map + m + "/")
	if _dorpen.is_empty():
		_dorpen = [""]                              # geen dorpen klaargezet: het gekozen dorp in godot/beeld/
	var geluid := preload("res://geluid.gd").new()
	geluid.wortel = _wortel
	add_child(geluid)
	_laad_dorp(int(_args.get("dorp", 1)) - 1)

	var beeld := TextureRect.new()
	beeld.texture = inhoud.get_texture()
	beeld.size = Vector2(W, H)
	add_child(beeld)

	var kal := _lees_json(_wortel.path_join("kalibratie.json"))
	if not kal.is_empty() and not _args.has("zonder-kalibratie"):
		beeld.material = _warp(kal, scene)
		print("Kalibratie toegepast: ", kal.get("vlakken", []).size(), " vlakken")
	elif _args.has("balk"):
		var d: PackedStringArray = str(_args["balk"]).split(":")
		var balk := ColorRect.new()
		balk.color = Color.BLACK
		balk.position = Vector2(int(d[0]), 0)
		balk.size = Vector2(int(d[1]), 440)
		add_child(balk)
	_foto = str(_args.get("foto", ""))

	_naam = Label.new()
	_naam.position = Vector2(20, 14)
	_naam.add_theme_font_size_override("font_size", 22)
	_naam.add_theme_color_override("font_outline_color", Color.BLACK)
	_naam.add_theme_constant_override("outline_size", 6)
	_naam.modulate.a = 0.0
	add_child(_naam)


func _laad_dorp(nr: int) -> void:
	_nr = posmod(nr, _dorpen.size())
	if _dorp:
		_dorp.queue_free()
	_dorp = Dorp.new()
	_dorp.beeld_map = _dorpen[_nr]
	_inhoud.add_child(_dorp)
	if _naam:
		var naam := "gekozen dorp" if _dorpen[_nr] == "" else _dorpen[_nr].trim_suffix("/").get_file().replace("_", " ")
		_naam.text = "%d/%d  %s" % [_nr + 1, _dorpen.size(), naam]
		_naam_klok = 3.0


func _process(delta: float) -> void:
	_klok += delta
	if _naam_klok > 0.0:
		_naam_klok -= delta
		_naam.modulate.a = clampf(_naam_klok, 0.0, 1.0)
	if _foto != "":
		# --reeks N --elke S: N schermafdrukken, S seconden uit elkaar (x_1.png, x_2.png, ...)
		var reeks := int(_args.get("reeks", 1))
		var elke := float(_args.get("elke", 2.0))
		var nr := int(_klok / elke)
		if nr >= 1 and nr > _foto_nr:
			_foto_nr = nr
			var pad := _foto if _foto.is_absolute_path() else _wortel.path_join(_foto)
			_bewaar(pad if reeks == 1 else pad.get_basename() + "_%d.png" % nr)
			if nr >= reeks:
				get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if _foto != "":                                   # schermafdrukken maken: toetsenbord negeren
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			get_tree().quit()
		elif event.keycode == KEY_SPACE:
			_laad_dorp(_nr + 1)
		elif event.keycode == KEY_BACKSPACE:
			_laad_dorp(_nr - 1)
		elif event.keycode == KEY_F12:
			_bewaar(_wortel.path_join("uitvoer/godot_%s.png" % Time.get_time_string_from_system().replace(":", "")))


func _bewaar(pad: String) -> void:
	DirAccess.make_dir_recursive_absolute(pad.get_base_dir())
	get_viewport().get_texture().get_image().save_png(pad)
	print("opgeslagen: ", pad)


# --- venster en argumenten ---------------------------------------------------------------------

func _lees_args() -> Dictionary:
	var uit := {}
	var lijst := OS.get_cmdline_user_args()
	var i := 0
	while i < lijst.size():
		var a: String = lijst[i]
		if a.begins_with("--"):
			a = a.substr(2)
			if "=" in a:
				uit[a.get_slice("=", 0)] = a.get_slice("=", 1)
			elif i + 1 < lijst.size() and not lijst[i + 1].begins_with("--"):
				uit[a] = lijst[i + 1]
				i += 1
			else:
				uit[a] = true
		i += 1
	return uit


func _zet_venster(scene: Dictionary) -> void:
	var standaard: int = scene.get("bridge", {}).get("scherm", 1)
	var scherm := int(_args.get("scherm", 0 if _args.has("venster") else standaard))
	if scherm >= DisplayServer.get_screen_count():
		push_warning("Scherm %d bestaat niet, ik gebruik scherm 0." % scherm)
		scherm = 0
	DisplayServer.window_set_current_screen(scherm)
	if _args.has("venster"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(W, H))
		var r := DisplayServer.screen_get_usable_rect(scherm)
		DisplayServer.window_set_position(r.position + (r.size - Vector2i(W, H)) / 2)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _lees_json(pad: String) -> Dictionary:
	if not FileAccess.file_exists(pad):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(pad))
	return data if data is Dictionary else {}


# --- kalibratie --------------------------------------------------------------------------------

func _warp(kal: Dictionary, scene: Dictionary) -> ShaderMaterial:
	var gebieden: Dictionary = scene.get("projectie", {}).get("inhoud", {})
	var schaal := Vector2(W, H) / Vector2(kal.get("beamer", [W, H])[0], kal.get("beamer", [W, H])[1])
	var rij0: Array[Vector3] = []
	var rij1: Array[Vector3] = []
	var rij2: Array[Vector3] = []
	var gebied: Array[Vector4] = []
	for paar in _benoem(kal.get("vlakken", [])):
		var vlak: Dictionary = paar[0]
		var naam: String = paar[1]
		if not gebieden.has(naam):
			push_warning("Geen inhoud voor vlak '%s' in scene.json (projectie.inhoud)." % naam)
			continue
		var q: Array[Vector2] = []
		for p in vlak["hoeken_beamer"]:
			q.append(Vector2(p[0], p[1]) * schaal)
		var m := _inverse(_vierkant_naar_vierhoek(q))
		rij0.append(Vector3(m[0], m[1], m[2]))
		rij1.append(Vector3(m[3], m[4], m[5]))
		rij2.append(Vector3(m[6], m[7], m[8]))
		var g: Array = gebieden[naam]
		gebied.append(Vector4(g[0] / W, g[1] / H, g[2] / W, g[3] / H))
		print("  ", naam, ": ", q)
	while rij0.size() < 4:
		rij0.append(Vector3.ZERO)
		rij1.append(Vector3.ZERO)
		rij2.append(Vector3(0, 0, 1))
		gebied.append(Vector4.ZERO)
	var mat := ShaderMaterial.new()
	mat.shader = WARP
	mat.set_shader_parameter("aan", true)
	mat.set_shader_parameter("aantal", min(4, _benoem(kal.get("vlakken", [])).size()))
	mat.set_shader_parameter("maat", Vector2(W, H))
	mat.set_shader_parameter("rij0", rij0)
	mat.set_shader_parameter("rij1", rij1)
	mat.set_shader_parameter("rij2", rij2)
	mat.set_shader_parameter("gebied", gebied)
	return mat


## Welk vlak is wat? Een naam uit kalibratie.json wint; anders: één vlak = alles,
## het laagste vlak = vloer, de rest van links naar rechts de achterwand.
func _benoem(vlakken: Array) -> Array:
	if vlakken.size() == 1:
		return [[vlakken[0], vlakken[0].get("naam") if vlakken[0].get("naam") else "alles"]]
	var rest := vlakken.duplicate()
	rest.sort_custom(func(a, b): return _midden(a).y > _midden(b).y)
	var uit := [[rest[0], "vloer"]]
	rest.remove_at(0)
	rest.sort_custom(func(a, b): return _midden(a).x < _midden(b).x)
	var namen := ["achterwand"] if rest.size() == 1 else ["achterwand_links", "achterwand_rechts", "extra_1", "extra_2"]
	for i in rest.size():
		uit.append([rest[i], namen[min(i, namen.size() - 1)]])
	for paar in uit:
		if paar[0].get("naam"):
			paar[1] = paar[0]["naam"]
	return uit


func _midden(vlak: Dictionary) -> Vector2:
	var s := Vector2.ZERO
	for p in vlak["hoeken_beamer"]:
		s += Vector2(p[0], p[1])
	return s / 4.0


## Homografie van het eenheidsvierkant naar de vierhoek (linksboven, rechtsboven, rechtsonder, linksonder).
func _vierkant_naar_vierhoek(q: Array[Vector2]) -> PackedFloat64Array:
	var sx := q[0].x - q[1].x + q[2].x - q[3].x
	var sy := q[0].y - q[1].y + q[2].y - q[3].y
	var g := 0.0
	var h := 0.0
	if abs(sx) > 1e-9 or abs(sy) > 1e-9:
		var dx1 := q[1].x - q[2].x
		var dx2 := q[3].x - q[2].x
		var dy1 := q[1].y - q[2].y
		var dy2 := q[3].y - q[2].y
		var den := dx1 * dy2 - dx2 * dy1
		g = (sx * dy2 - dx2 * sy) / den
		h = (dx1 * sy - sx * dy1) / den
	return PackedFloat64Array([
		q[1].x - q[0].x + g * q[1].x, q[3].x - q[0].x + h * q[3].x, q[0].x,
		q[1].y - q[0].y + g * q[1].y, q[3].y - q[0].y + h * q[3].y, q[0].y,
		g, h, 1.0])


func _inverse(m: PackedFloat64Array) -> PackedFloat64Array:
	var a := m[0]; var b := m[1]; var c := m[2]
	var d := m[3]; var e := m[4]; var f := m[5]
	var g := m[6]; var h := m[7]; var i := m[8]
	var A := e * i - f * h
	var B := -(d * i - f * g)
	var C := d * h - e * g
	var det := a * A + b * B + c * C
	return PackedFloat64Array([
		A / det, -(b * i - c * h) / det, (b * f - c * e) / det,
		B / det, (a * i - c * g) / det, -(a * f - c * d) / det,
		C / det, -(a * h - b * g) / det, (a * e - b * d) / det])
