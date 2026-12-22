extends Node
## Kerstdorp in 3D: tekent het dorp in een eigen laag en schildert die na als olieverf.
##
## Starten (vanuit de repo):
##   godot --path godot3d -- --venster              in een venster van 1280x720
##   godot --path godot3d -- --dorp 2               1 Hollands, 2 Giethoorn, 3 Alpen, 4 Breestraat
##   godot --path godot3d -- --wissel 10            elke 10 minuten het volgende dorp
##   godot --path godot3d -- --scene sneeuwpop      begin met: sneeuwpop, sneeuwballen, slee, koor, valpartij,
##                                                  lantaarns, hond, kat, oliebollen, praatje
##   godot --path godot3d -- --regisseur            de AI-regisseur (regisseur.py) erbij: kiest verhalen, schrijft teksten
##   godot --path godot3d -- --foto uitvoer/3d.png  schermafdruk(ken), met --reeks N --elke S
##   godot --path godot3d -- --demo                 alles 2x zo snel, en geluid ook na 23:00
##   godot --path godot3d -- --camera 2             ander standpunt (1 dorp, 2 plein, 3 rechts, 4 links, 5 van boven, 6 vooraan)
##   godot --path godot3d -- --licht                lichter voor een zwakke videokaart
##   godot --path godot3d -- --verf 1               hoe sterk het olieverffilter is: 0 (foto) tot 1 (schilderij); standaard 0.3
##   godot --path godot3d -- --geen-plaat           het dorp live bouwen in plaats van de doorgerekende platen (render_dorp.py)
##   godot --path godot3d -- --geen-filter          zonder het geschilderde filter
##   godot --path godot3d -- --scherm rechts        op welk scherm: een nummer, of het meest rechtse
##   godot --path godot3d -- --stil                 zonder geluid
## Toetsen: pijl omlaag/omhoog volgende/vorige dorp, spatie nieuw verhaal, 1-6 standpunt,
## pijl links/rechts draaien, page up/down kantelen, plus/min zoomen,
## F filter aan/uit, F12 schermafdruk, Escape stopt.

const Dorp := preload("res://dorp.gd")
const Regie := preload("res://regie.gd")
const W := 1280
const H := 720

var _args := {}
var _wortel := ""
var _foto := ""
var _foto_nr := 0
var _klok := 0.0
var _doek: SubViewport
var _fijn := 1.0
var _dorp: Node3D
var _nr := 0
var _verf: ShaderMaterial
var _ballonnen: Control
var _naam: Label
var _naam_klok := 0.0
var _geluid: Node
var _regie: Node
var _regisseur_loopt := false
var _nummer_klok := 0.0
var _wissel_klok := 0.0


func _ready() -> void:
	_wortel = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	_args = _lees_args()
	Engine.set_meta("tempo", float(_args.get("tempo", 2.0 if _args.has("demo") else 1.0)))
	_zet_venster()
	_fijn = 1.0 if _args.has("licht") else 1.5          # het dorp zelf in 1920x1080: de platen zijn zo scherp
	_doek = _laag(Vector2i(int(W * _fijn), int(H * _fijn)))
	_doek.own_world_3d = true
	_doek.msaa_3d = Viewport.MSAA_2X if _args.has("licht") else Viewport.MSAA_4X
	if _args.has("licht"):                          # minder pixels, daarna bijgescherpt
		_doek.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		_doek.scaling_3d_scale = 0.67
	_maak_schilder()
	_ballonnen = Control.new()
	_ballonnen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ballonnen)
	_naam = Label.new()
	_naam.position = Vector2(20, 14)
	_naam.add_theme_font_size_override("font_size", 22)
	_naam.add_theme_color_override("font_outline_color", Color.BLACK)
	_naam.add_theme_constant_override("outline_size", 6)
	add_child(_naam)
	_foto = str(_args.get("foto", ""))
	if _foto == "" and not _args.has("stil"):
		_maak_geluid()
	_regie = Regie.new()
	_regie.wortel = _wortel
	_regie.meldt = _foto == "" or _args.has("regisseur")
	_regie.nummer.connect(func(titel: String) -> void:
		if _geluid:
			_geluid.speel(titel)
			_nummer_klok = 600.0)
	add_child(_regie)
	_laad(int(_args.get("dorp", 1)) - 1)


func _laad(nr: int) -> void:
	_wissel_klok = 0.0
	_nr = posmod(nr, Dorp.DORPEN.size())
	if _dorp:
		_doek.remove_child(_dorp)
		_dorp.queue_free()
	for b in _ballonnen.get_children():
		b.queue_free()
	_dorp = Dorp.new()
	_dorp.thema = Dorp.DORPEN[_nr][0]
	_dorp.licht = _args.has("licht")
	_dorp.met_plaat = not _args.has("geen-plaat")
	_dorp.eerste_scene = str(_args.get("scene", ""))
	_dorp.regie = _regie
	_dorp.zegt.connect(_ballon)
	_dorp.verhaal_begint.connect(_toon_naam)
	_dorp.slee_gaat.connect(func(rijdt: bool) -> void:
		if _geluid:
			_geluid.belletjes(rijdt))
	_doek.add_child(_dorp)
	_dorp.kies_standpunt(int(_args.get("camera", 1)) - 1)
	if _geluid:
		_geluid.belletjes(false)
	_toon_naam("%d/%d  %s" % [_nr + 1, Dorp.DORPEN.size(), Dorp.DORPEN[_nr][1]])
	_regie.ander_dorp(Dorp.DORPEN[_nr][0], Dorp.DORPEN[_nr][1], _dorp.kan())
	if _args.has("regisseur") and not _regisseur_loopt:
		_regisseur_loopt = true
		_regie.start_regisseur()


func _toon_naam(tekst: String) -> void:
	_naam.text = tekst
	_naam_klok = 3.5 if _foto == "" else 0.0


func _process(delta: float) -> void:
	_klok += delta
	_naam_klok -= delta
	_wissel_klok += delta
	if _args.has("wissel") and _wissel_klok > float(_args["wissel"]) * 60.0:
		_laad(_nr + 1)
	_naam.modulate.a = clampf(_naam_klok, 0.0, 1.0)
	for b: Control in _ballonnen.get_children():
		_plaats_ballon(b, delta)
	if _geluid:
		_nummer_klok -= delta
		if _nummer_klok <= 0.0:
			_nummer_klok = 180.0
			var nummers: Array = _geluid.beschikbaar()
			if not nummers.is_empty():
				_geluid.speel(nummers.pick_random())
	if _foto != "":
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
	if _foto != "" or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: Key = event.keycode
	if k == KEY_ESCAPE:
		get_tree().quit()
	elif k == KEY_DOWN:
		_laad(_nr + 1)
	elif k == KEY_UP:
		_laad(_nr - 1)
	elif k == KEY_SPACE:
		for b in _ballonnen.get_children():
			b.queue_free()
		_dorp.nieuw_verhaal()
	elif k == KEY_F12:
		_bewaar(_wortel.path_join("uitvoer/3d_%s.png" % Time.get_time_string_from_system().replace(":", "")))
	elif k == KEY_F:
		_verf.set_shader_parameter("aan", 0.0 if float(_verf.get_shader_parameter("aan")) > 0.5 else 1.0)
	elif k >= KEY_1 and k <= KEY_6:
		_dorp.kies_standpunt(k - KEY_1)


# --- schilderen --------------------------------------------------------------------------------

func _laag(maat: Vector2i, hdr := false) -> SubViewport:
	var v := SubViewport.new()
	v.size = maat
	v.use_hdr_2d = hdr
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	return v


func _vlak(ouder: Node, maat: Vector2, shader: Shader, beeld: Texture2D) -> ShaderMaterial:
	var r := ColorRect.new()
	r.size = maat
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("beeld", beeld)
	r.material = m
	ouder.add_child(r)
	return m


func _maak_schilder() -> void:
	var richting := _laag(Vector2i(640, 360), true)
	richting.disable_3d = true
	_vlak(richting, Vector2(640, 360), preload("res://shaders/richting.gdshader"), _doek.get_texture())
	var glad := _laag(Vector2i(320, 180), true)
	glad.disable_3d = true
	_vlak(glad, Vector2(320, 180), preload("res://shaders/vervaag.gdshader"), richting.get_texture())
	_verf = _vlak(self, Vector2(W, H), preload("res://shaders/schilder.gdshader"), _doek.get_texture())
	_verf.set_shader_parameter("stappen", 4 if _args.has("licht") else 6)
	var verf := clampf(float(_args.get("verf", 0.3)), 0.0, 1.0)
	_verf.set_shader_parameter("straal", lerpf(1.5, 4.5, verf))
	_verf.set_shader_parameter("scherpte", lerpf(0.95, 0.22, verf))
	_verf.set_shader_parameter("haren", verf)
	_verf.set_shader_parameter("richting", glad.get_texture())
	var rng := RandomNumberGenerator.new()                    # ruis voor de penseelharen
	rng.seed = 4
	var ruis := FastNoiseLite.new()
	ruis.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruis.frequency = 0.16
	ruis.fractal_octaves = 3
	var beeld := ruis.get_seamless_image(512, 512)
	beeld.generate_mipmaps()
	_verf.set_shader_parameter("ruis", ImageTexture.create_from_image(beeld))
	_verf.set_shader_parameter("aan", 0.0 if _args.has("geen-filter") else 1.0)


# --- tekstballonnen, boven het schilderij -------------------------------------------------------

func _ballon(wie: Node3D, tekst: String, seconden: float) -> void:
	var p := PanelContainer.new()
	var stijl := StyleBoxFlat.new()
	stijl.bg_color = Color(0.95, 0.91, 0.80, 0.95)
	stijl.border_color = Color(0.29, 0.20, 0.13)
	stijl.set_border_width_all(2)
	stijl.set_corner_radius_all(11)
	stijl.content_margin_left = 11
	stijl.content_margin_right = 11
	stijl.content_margin_top = 4
	stijl.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", stijl)
	var l := Label.new()
	l.text = tekst
	if tekst.length() > 32:                                   # lange zinnen op twee regels
		var knip := tekst.rfind(" ", tekst.length() / 2 + 3)
		if knip > 0:
			l.text = tekst.left(knip) + "\n" + tekst.substr(knip + 1)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Color(0.20, 0.13, 0.09))
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "serif"])
	l.add_theme_font_override("font", font)
	p.add_child(l)
	p.set_meta("wie", wie)
	p.set_meta("tijd", seconden)
	p.modulate.a = 0.0
	_ballonnen.add_child(p)


func _plaats_ballon(b: Control, delta: float) -> void:
	var tijd: float = float(b.get_meta("tijd")) - delta * float(Engine.get_meta("tempo", 1.0))
	b.set_meta("tijd", tijd)
	var wie = b.get_meta("wie")
	if tijd <= 0.0 or not is_instance_valid(wie) or not wie.is_inside_tree():
		b.queue_free()
		return
	b.modulate.a = minf(minf(1.0, tijd * 3.0), b.modulate.a + delta * 4.0)
	var plek: Vector2 = _dorp.camera.unproject_position(wie.global_position + Vector3(0, 2.75, 0)) / _fijn
	b.position = (plek - Vector2(b.size.x / 2, b.size.y)).clamp(Vector2(8, 8), Vector2(W, H) - b.size - Vector2(8, 8))


# --- geluid, venster, argumenten, schermafdrukken -----------------------------------------------

func _maak_geluid() -> void:
	# het geluid van de 2D-show, zonder het te kopieren
	var script := GDScript.new()
	script.source_code = FileAccess.get_file_as_string(_wortel.path_join("godot/geluid.gd"))
	if script.source_code == "" or script.reload() != OK:
		push_warning("Geen geluid: godot/geluid.gd niet geladen")
		return
	_geluid = script.new()
	_geluid.wortel = _wortel
	add_child(_geluid)


func _bewaar(pad: String) -> void:
	DirAccess.make_dir_recursive_absolute(pad.get_base_dir())
	get_viewport().get_texture().get_image().save_png(pad)
	print("opgeslagen: ", pad, "  (", Engine.get_frames_per_second(), " fps)")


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


func _zet_venster() -> void:
	var standaard := 1
	var pad := _wortel.path_join("scene.json")
	if FileAccess.file_exists(pad):
		var data = JSON.parse_string(FileAccess.get_file_as_string(pad))
		if data is Dictionary:
			standaard = int(data.get("bridge", {}).get("scherm", 1))
	var scherm := int(_args.get("scherm", 0 if _args.has("venster") else standaard))
	if str(_args.get("scherm", "")) == "rechts":
		scherm = 0
		for i in DisplayServer.get_screen_count():
			if DisplayServer.screen_get_position(i).x > DisplayServer.screen_get_position(scherm).x:
				scherm = i
	if _args.has("foto"):                           # niet voor je neus springen terwijl je werkt
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	if scherm >= DisplayServer.get_screen_count():
		scherm = 0
	DisplayServer.window_set_current_screen(scherm)
	if _args.has("venster") or _args.has("foto"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(W, H))
		var r := DisplayServer.screen_get_usable_rect(scherm)
		DisplayServer.window_set_position(r.position + (r.size - Vector2i(W, H)) / 2)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
