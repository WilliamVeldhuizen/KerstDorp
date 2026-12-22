extends Node3D
## Kerstdorp in 3D: een oud-Hollands dorpsplein als kerstdorp in het klein, van bovenaf gezien.
##
## Starten (vanuit de repo):
##   godot --path godot3d -- --venster              in een venster van 1280x720
##   godot --path godot3d -- --foto uitvoer/3d.png  schermafdruk(ken), met --reeks N --elke S
##   godot --path godot3d -- --demo                 alles 2x zo snel, en geluid ook na 23:00
##   godot --path godot3d -- --camera 2             ander standpunt (1 dorp, 2 plein, 3 vijver, 4 markt, 5 van boven)
##   godot --path godot3d -- --geen-filter          zonder het geschilderde filter
##   godot --path godot3d -- --licht                lichter voor een zwakke videokaart
##   godot --path godot3d -- --stil                 zonder geluid
## Toetsen: Escape stopt, F12 bewaart een schermafdruk, 1-5 wisselt het standpunt, F schakelt het filter,
## pijltjes draaien en plus/min zoomt.

const Bouwer := preload("res://bouwer.gd")
const Huis := preload("res://huis.gd")
const Plein := preload("res://plein.gd")
const Poppetje := preload("res://poppetje.gd")
const MAAN := Vector3(0.09, 0.062, -0.994)      # waar de maan aan de lucht staat
const W := 1280
const H := 720

const BAAN := Vector4(-0.5, 7.7, 8.2, 4.7)       # sleebaan: midden x, z en straal x, z
const VIJVER := Vector3(13.6, 0, 12.0)
const VIJVER_RX := 4.6
const VIJVER_RZ := 2.5

const STANDPUNTEN := [                           # van, naar, beeldhoek
	[Vector3(0, 15.0, 41.0), Vector3(0, 6.3, 3.0), 36.0],
	[Vector3(-1.5, 5.0, 23.0), Vector3(-0.5, 3.4, 3.0), 40.0],
	[Vector3(12.0, 5.5, 23.5), Vector3(12.5, 1.6, 7.0), 38.0],
	[Vector3(-9.0, 4.2, 18.5), Vector3(-12.5, 2.0, 4.0), 40.0],
	[Vector3(0, 30.0, 24.0), Vector3(0, 0, 5.0), 40.0],
]

var _args := {}
var _wortel := ""
var _foto := ""
var _foto_nr := 0
var _klok := 0.0
var _camera: Camera3D
var _camera_doel := Vector3.ZERO
var _filter: CanvasLayer
var _uit := {"ramen": [], "deuren": [], "lampjes": [], "schoorstenen": [], "gevels": [], "vuur": [], "rook": []}
var _gevel_licht: Array = []
var _wieken: Node3D
var _wijzers := {}
var _kruk: Node3D
var _slee: Node3D
var _paard: Node3D
var _paard_speler: AnimationPlayer
var _slee_t := 2.6
var _sleetje: Node3D
var _trekker: Node3D
var _hond: Node3D
var _baasje: Node3D
var _geluid: Node
var _nummer_klok := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2026
	_wortel = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	_args = _lees_args()
	Engine.set_meta("tempo", float(_args.get("tempo", 2.0 if _args.has("demo") else 1.0)))
	_zet_venster()
	_maak_omgeving()
	_maak_grond()
	_maak_gebouwen()
	_maak_plein()
	_maak_lampjes()
	_maak_gevellicht()
	_maak_mensen()
	_maak_slee()
	_maak_sneeuwval()
	for p: Vector3 in _uit["schoorstenen"]:
		if _rng.randf() < 0.6:
			_maak_rook(p, 1.0)
	for p: Vector3 in _uit["rook"]:
		_maak_rook(p, 0.35)
	_camera = Camera3D.new()
	add_child(_camera)
	_kies_standpunt(int(_args.get("camera", 1)) - 1)
	_filter = _maak_filter()
	_filter.visible = not (_args.has("geen-filter") or _args.has("licht"))
	if _args.has("licht"):
		get_viewport().msaa_3d = Viewport.MSAA_2X
		for l: OmniLight3D in find_children("*", "OmniLight3D", true, false):
			l.shadow_enabled = false
	_foto = str(_args.get("foto", ""))
	if _foto == "" and not _args.has("stil"):
		_maak_geluid()


func _process(delta: float) -> void:
	_klok += delta
	var tempo := float(Engine.get_meta("tempo", 1.0))
	_wieken.rotate_object_local(Vector3.FORWARD, delta * 0.3 * tempo)
	_kruk.rotation.x += delta * 3.4 * tempo
	var nu := Time.get_time_dict_from_system()
	_wijzers["minuut"].rotation.z = -TAU * float(nu["minute"]) / 60.0
	_wijzers["uur"].rotation.z = -TAU * (float(int(nu["hour"]) % 12) + float(nu["minute"]) / 60.0) / 12.0
	for l: OmniLight3D in _uit["vuur"]:
		l.light_energy = float(l.get_meta("energie")) * (0.85 + 0.15 * sin(_klok * 9.0) + 0.12 * sin(_klok * 23.0))
	_ramen(delta)
	_rijd(delta * tempo)
	_volg(_sleetje, _trekker, 1.9, delta * tempo)
	_volg(_hond, _baasje, 1.3, delta * tempo)
	_hond.position.y = absf(sin(_klok * 9.0 * tempo)) * 0.07 if _hond.get_meta("loopt", false) else 0.0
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
	else:
		var draai := Input.get_axis("ui_left", "ui_right")
		var hoog := Input.get_axis("ui_down", "ui_up")
		var zoom := float(Input.is_key_pressed(KEY_MINUS)) - float(Input.is_key_pressed(KEY_EQUAL))
		if draai != 0.0 or hoog != 0.0 or zoom != 0.0:
			var v := (_camera.position - _camera_doel).rotated(Vector3.UP, draai * delta * 0.6)
			v = v.rotated(_camera.basis.x, -hoog * delta * 0.5) * (1.0 + zoom * delta * 0.8)
			if v.normalized().y > 0.03 and v.normalized().y < 0.97 and v.length() > 5.0 and v.length() < 70.0:
				_camera.look_at_from_position(_camera_doel + v, _camera_doel)


func _unhandled_input(event: InputEvent) -> void:
	if _foto != "" or not (event is InputEventKey and event.pressed):
		return
	var k: Key = event.keycode
	if k == KEY_ESCAPE:
		get_tree().quit()
	elif k == KEY_F12:
		_bewaar(_wortel.path_join("uitvoer/3d_%s.png" % Time.get_time_string_from_system().replace(":", "")))
	elif k == KEY_F:
		_filter.visible = not _filter.visible
	elif k >= KEY_1 and k <= KEY_5:
		_kies_standpunt(k - KEY_1)


func _kies_standpunt(nr: int) -> void:
	var s: Array = STANDPUNTEN[clampi(nr, 0, STANDPUNTEN.size() - 1)]
	_camera_doel = s[1]
	_camera.look_at_from_position(s[0], s[1])
	_camera.fov = s[2]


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
	_geluid.belletjes(true)


# --- wereld ------------------------------------------------------------------------------------

func _maak_omgeving() -> void:
	var lucht_mat := ShaderMaterial.new()
	lucht_mat.shader = preload("res://shaders/lucht.gdshader")
	lucht_mat.set_shader_parameter("maan", MAAN)
	var lucht := Sky.new()
	lucht.sky_material = lucht_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = lucht
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.55, 0.88)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 3.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.2, 0.25, 0.46)
	env.fog_depth_begin = 36.0
	env.fog_depth_end = 85.0
	env.fog_density = 0.85
	env.fog_sky_affect = 0.0
	env.ssao_enabled = not _args.has("licht")
	env.ssao_radius = 0.8
	env.ssao_intensity = 2.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# maanlicht schuin van voren, zodat gevels en poppetjes vorm krijgen
	var zon := DirectionalLight3D.new()
	zon.light_color = Color(0.62, 0.74, 1.0)
	zon.light_energy = 0.8
	zon.shadow_enabled = true
	zon.shadow_blur = 1.6
	zon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	zon.directional_shadow_max_distance = 75.0
	add_child(zon)
	zon.look_at_from_position(Vector3(-16, 20, 17), Vector3.ZERO)


func _maak_grond() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 60
	var nz := 45
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(-60.0, 60.0, float(i) / nx)
			var z := lerpf(-50.0, 40.0, float(j) / nz)
			st.add_vertex(Vector3(x, Plein.heuvel(x, z), z))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			for k: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/grond.gdshader")
	mat.set_shader_parameter("baan", BAAN)
	mi.material_override = mat
	add_child(mi)


func _plek(x: float, z: float, graden := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(x, 0, z)
	n.rotation_degrees.y = graden
	add_child(n)
	return n


func _maak_gebouwen() -> void:
	# van links naar rechts, de uiteinden draaien om het plein heen
	_wieken = Huis.molen(_plek(-20.4, 1.6, 22), _uit)
	Huis.laag(_plek(-17.6, -0.9, 9), {"breedte": 6.4, "hoogte": 2.6, "muur": Color(0.62, 0.3, 0.2), "riet": true, "lampjes": false, "deur": Color(0.1, 0.36, 0.22), "zaad": 3}, _uit)
	Huis.pand(_plek(-11.1, -1.6, 2), {"soort": "trap", "breedte": 4.3, "verdiepingen": 2, "muur": Color(0.63, 0.26, 0.16), "winkel": Color(0.12, 0.42, 0.24), "zaad": 11}, _uit)
	_wijzers = Huis.kerk(_plek(-6.6, -2.0), _uit)
	Huis.pand(_plek(4.9, -1.5), {"soort": "hals", "breedte": 4.0, "verdiepingen": 2, "planken": true, "muur": Color(0.16, 0.44, 0.31), "deur": Color(0.75, 0.13, 0.1), "zaad": 21}, _uit)
	Huis.pand(_plek(9.0, -1.4, -2), {"soort": "klok", "breedte": 4.0, "verdiepingen": 2, "muur": Color(0.8, 0.4, 0.2), "winkel": Color(0.8, 0.12, 0.1), "zaad": 34}, _uit)
	Huis.pand(_plek(13.1, -1.2, -5), {"soort": "trap", "breedte": 4.2, "verdiepingen": 1, "muur": Color(0.52, 0.2, 0.14), "deur": Color(0.12, 0.25, 0.5), "zaad": 42}, _uit)
	Huis.pand(_plek(17.4, -0.7, -10), {"soort": "tuit", "breedte": 3.8, "verdiepingen": 1, "planken": true, "muur": Color(0.27, 0.4, 0.56), "deur": Color(0.8, 0.65, 0.2), "zaad": 55}, _uit)
	Huis.smederij(_plek(21.2, 0.4, -26), _uit)
	# tweede rij: daken boven het dorp uit
	var achter := [
		[-27.0, -8.0, "laag", Color(0.7, 0.5, 0.35)], [-16.0, -10.5, "trap", Color(0.5, 0.25, 0.2)],
		[-11.0, -11.5, "laag", Color(0.8, 0.72, 0.58)], [6.5, -12.0, "laag", Color(0.6, 0.3, 0.22)],
		[14.6, -11.0, "klok", Color(0.55, 0.3, 0.22)], [19.5, -10.5, "laag", Color(0.82, 0.76, 0.62)],
		[27.0, -7.0, "tuit", Color(0.3, 0.4, 0.35)],
	]
	var i := 0
	for a: Array in achter:
		var n := _plek(a[0], a[1], _rng.randf_range(-6, 6))
		if a[2] == "laag":
			Huis.laag(n, {"breedte": 7.0, "hoogte": 3.0, "muur": a[3], "pleister": true, "lampjes": false, "zaad": 200 + i}, _uit)
		else:
			Huis.pand(n, {"soort": a[2], "breedte": 4.2, "verdiepingen": 2, "muur": a[3], "zaad": 200 + i}, _uit)
		i += 1
	Plein.bos(self, _rng)
	# bewoners gebruiken alleen de deuren aan het plein
	Poppetje.deuren = _uit["deuren"].filter(func(p: Vector3) -> bool: return p.z > -3.0)


func _hinder(x: float, z: float, r: float) -> void:
	Poppetje.hindernissen.append([Vector2(x, z), r])


func _maak_plein() -> void:
	Poppetje.hindernissen = []
	Poppetje.plekken = []
	var midden := Vector3(BAAN.x, 0, BAAN.y)
	Plein.kerstboom(_plek(midden.x, 6.6), 9.4, _uit, _rng)
	_hinder(midden.x, 6.6, 2.7)
	for a: float in [0.6, 1.4, 2.3, 3.3]:
		Poppetje.plekken.append([Vector3(midden.x + cos(a) * 4.4, 0, 6.8 + sin(a) * 2.7), Vector3(midden.x, 0, 6.6)])

	# kraampjes: [x, z, draai, kleur, koopwaar]
	var kramen := [
		[-14.6, 4.2, 24.0, Color(0.83, 0.1, 0.08), [Color(1.0, 0.5, 0.08), Color(0.95, 0.72, 0.15)]],
		[-12.0, 9.4, 52.0, Color(0.1, 0.45, 0.24), [Color(0.85, 0.1, 0.1), Color(0.35, 0.65, 0.15)]],
		[11.2, 4.0, -14.0, Color(0.14, 0.3, 0.7), [Color(0.75, 0.45, 0.2), Color(0.95, 0.8, 0.55)]],
		[16.0, 5.0, -26.0, Color(0.83, 0.1, 0.08), [Color(0.85, 0.15, 0.2), Color(0.9, 0.7, 0.2), Color(0.25, 0.55, 0.85)]],
	]
	for k: Array in kramen:
		var n := _plek(k[0], k[1], k[2])
		n.scale = Vector3.ONE * 1.2
		Plein.kraam(n, k[3], k[4], _uit, _rng)
		_hinder(k[0], k[1], 2.0)
		for x: float in [-0.9, 0.9]:
			Poppetje.plekken.append([n.to_global(Vector3(x, 0, 2.2)), n.to_global(Vector3(x, 0, 0))])
		_pop("sta", n.to_global(Vector3(0.1, 0, -0.35)), n.to_global(Vector3(0.1, 0, 3)), {"soort": "man", "jas": Color(0.93, 0.9, 0.84), "sjaal": k[3], "hoed": "pet"})

	var o := _plek(-13.0, 13.4, 58)
	_kruk = Plein.orgel(o, _uit)
	_hinder(-13.0, 13.4, 1.8)
	_pop("draai", o.to_global(Vector3(2.15, 0, 0.0)), o.to_global(Vector3(1.0, 0, 6)), {"soort": "man", "jas": Color(0.15, 0.2, 0.42), "hoed": "hoge", "sjaal": Color(0.9, 0.7, 0.2)})
	_hinder(o.to_global(Vector3(2.15, 0, 0)).x, o.to_global(Vector3(2.15, 0, 0)).z, 0.5)
	for x: float in [-1.0, 0.4]:
		Poppetje.plekken.append([o.to_global(Vector3(x, 0, 2.7)), o.position])

	Plein.pomp(_plek(9.3, 7.9, 20))
	_hinder(9.3, 7.9, 0.9)
	Poppetje.plekken.append([Vector3(10.4, 0, 8.6), Vector3(9.3, 0, 7.9)])
	Plein.sneeuwpop(_plek(-17.6, 8.6, 35))
	_hinder(-17.6, 8.6, 0.85)
	Poppetje.plekken.append([Vector3(-16.4, 0, 9.6), Vector3(-17.6, 0, 8.6)])
	Plein.vijver(_plek(VIJVER.x, VIJVER.z), VIJVER_RX, VIJVER_RZ, _rng)
	for x: float in [-2.6, 0.0, 2.6]:
		_hinder(VIJVER.x + x, VIJVER.z, 2.8 - absf(x) * 0.15)
	for x: float in [-2.5, 0.5]:
		Poppetje.plekken.append([VIJVER + Vector3(x, 0, -3.5), VIJVER])
	var t := _plek(19.6, 9.0, -40)
	t.scale = Vector3.ONE * 1.2
	Plein.koek_en_zopie(t, _uit)
	_hinder(19.6, 9.0, 1.7)
	Poppetje.plekken.append([t.to_global(Vector3(0, 0, 2.6)), t.position])
	_pop("sta", t.to_global(Vector3(0, 0, 0.4)), t.to_global(Vector3(0, 0, 5)), {"soort": "vrouw", "jas": Color(0.2, 0.35, 0.65), "hoed": "kapje", "sjaal": Color(0.9, 0.2, 0.15)})

	for p: Array in [[-20.6, 11.0], [20.8, 15.2], [22.4, 4.6]]:
		Plein.kale_boom(_plek(p[0], p[1]), _rng)
		_hinder(p[0], p[1], 0.35)
	for p: Array in [[-19.4, 6.2, 3.2], [-9.6, 0.6, 2.6], [22.6, 12.4, 4.0], [4.2, 0.4, 2.3], [-23.5, 8.5, 4.6]]:
		Plein.kerstboom(_plek(p[0], p[1]), p[2], _uit, _rng, false)
		_hinder(p[0], p[1], float(p[2]) * 0.3)

	var palen := [Vector3(-9.9, 0, 4.4), Vector3(-9.6, 0, 11.7), Vector3(8.6, 0, 3.3), Vector3(8.0, 0, 11.6), Vector3(-16.6, 0, 11.6), Vector3(18.6, 0, 7.0)]
	for i in palen.size():
		Plein.lantaarn(_plek(palen[i].x, palen[i].z), i < 4)
		_hinder(palen[i].x, palen[i].z, 0.25)
	# lichtslingers van de lantaarns naar de grote boom en naar de gevels
	var boomtop := Vector3(midden.x, 6.4, 6.6)
	for i in 4:
		Huis.slinger(_uit, self, palen[i] + Vector3(0, 3.7, 0), boomtop + (palen[i] - midden).normalized() * 0.9, 0.5, 0.42)
	Huis.slinger(_uit, self, palen[2] + Vector3(0, 3.7, 0), Vector3(9.2, 5.0, -1.2), 0.3, 0.42)
	Huis.slinger(_uit, self, palen[0] + Vector3(0, 3.7, 0), Vector3(-9.0, 5.0, -1.5), 0.3, 0.42)


func _maak_lampjes() -> void:
	var groepen := {}
	for l: Array in _uit["lampjes"]:
		var ouder: Node3D = l[2] if l[2] else self
		if not groepen.has(ouder):
			groepen[ouder] = []
		groepen[ouder].append(l)
	var bol := SphereMesh.new()
	bol.radius = 0.07
	bol.height = 0.14
	bol.radial_segments = 8
	bol.rings = 4
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/lampjes.gdshader")
	for ouder: Node3D in groepen:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = bol
		mm.instance_count = groepen[ouder].size()
		for i in mm.instance_count:
			var l: Array = groepen[ouder][i]
			mm.set_instance_transform(i, Transform3D(Basis(), ouder.to_local(l[0])))
			var k: Color = l[1]
			k.a = _rng.randf()
			mm.set_instance_color(i, k)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ouder.add_child(mi)


func _maak_gevellicht() -> void:
	for r: Dictionary in _uit["ramen"]:
		var aan := 1.0 if r["groot"] or _rng.randf() < 0.84 else 0.0
		r["aan"] = aan
		r["doel"] = aan
		(r["mesh"] as MeshInstance3D).set_instance_shader_parameter("aan", aan)
	for g: Array in _uit["gevels"]:
		var n: Node3D = g[0]
		if n.global_position.z > -5.0:                        # de achterste rij heeft geen lampen nodig
			Huis.lamp(n, g[1], Color(1.0, 0.66, 0.3), 3.6, 6.0)


func _ramen(delta: float) -> void:
	# af en toe gaat er ergens een raam aan of uit
	if _rng.randf() < delta * 0.5:
		var r: Dictionary = _uit["ramen"][_rng.randi() % _uit["ramen"].size()]
		if not r["groot"]:
			r["doel"] = 1.0 - float(r["doel"])
	for r: Dictionary in _uit["ramen"]:
		if r["aan"] != r["doel"]:
			r["aan"] = move_toward(r["aan"], r["doel"], delta * 1.5)
			(r["mesh"] as MeshInstance3D).set_instance_shader_parameter("aan", r["aan"])


# --- mensen en dieren --------------------------------------------------------------------------

func _pop(rol: String, plek: Vector3, kijk: Vector3, uiterlijk: Dictionary) -> Node3D:
	var p := Poppetje.new()
	p.rol = rol
	p.position = plek
	p.kijk_naar = kijk
	add_child(p)
	p.maak(uiterlijk, _rng.randi())
	return p


func _maak_mensen() -> void:
	var jassen := [Color(0.72, 0.13, 0.1), Color(0.14, 0.27, 0.58), Color(0.13, 0.42, 0.24), Color(0.62, 0.4, 0.16), Color(0.45, 0.17, 0.42), Color(0.2, 0.45, 0.52), Color(0.85, 0.55, 0.15)]
	var sjaals := [Color(0.9, 0.18, 0.12), Color(0.95, 0.78, 0.25), Color(0.92, 0.92, 0.9), Color(0.25, 0.55, 0.85), Color(0.3, 0.7, 0.35)]
	var kleed := func(i: int) -> Dictionary:
		var soort: String = ["man", "vrouw", "vrouw", "man", "kind"][i % 5]
		var hoed: String = {"man": ["pet", "hoge", "muts"], "vrouw": ["kapje", "muts", "kapje"], "kind": ["muts", "muts", "muts"]}[soort][(i / 5 + i) % 3]
		return {"soort": soort, "hoed": hoed, "jas": jassen[(i * 3) % jassen.size()], "sjaal": sjaals[(i * 2 + 1) % sjaals.size()], "muts": sjaals[(i + 3) % sjaals.size()]}
	# wandelaars beginnen verspreid bij de plekken waar iets te zien is
	for i in 22:
		var start: Array = Poppetje.plekken[(i * 5) % Poppetje.plekken.size()]
		var p := _pop("wandel", start[0] + Vector3(_rng.randf_range(-1.2, 1.2), 0, _rng.randf_range(-0.6, 0.6)), start[1], kleed.call(i))
		p.snelheid = _rng.randf_range(1.0, 1.45)
		if i == 3:
			_trekker = p
		elif i == 7:
			_baasje = p
	# schaatsers
	for i in 7:
		var p := _pop("schaats", VIJVER, Vector3.INF, kleed.call(i * 2 + 1))
		p.vijver = [VIJVER, VIJVER_RX, VIJVER_RZ]
		p.snelheid = _rng.randf_range(0.95, 1.15)
		p.begin_op_ijs(i * TAU / 7.0, 0.5 + 0.17 * (i % 3))
	# kerstkoor voor de boom, met dirigent
	var voor := Vector3(BAAN.x, 0, 13.9)
	for i in 8:
		var a := lerpf(-1.0, 1.0, (i % 4) / 3.0) + (0.17 if i > 3 else 0.0)
		var r := 2.1 if i < 4 else 2.9
		var plek := voor + Vector3(sin(a) * r - 0.2, 0, 1.3 - cos(a) * r * 0.55)
		_pop("zing", plek, voor + Vector3(0, 0, 5.0), {"soort": ["vrouw", "man"][i % 2], "hoed": ["muts", "pet"][i % 2], "jas": Color(0.62, 0.09, 0.1) if i % 2 == 0 else Color(0.13, 0.33, 0.22), "sjaal": Color(0.95, 0.93, 0.88), "muts": Color(0.75, 0.12, 0.1)})
	_pop("dirigeer", voor + Vector3(-0.2, 0, 2.6), voor, {"soort": "man", "jas": Color(0.12, 0.12, 0.16), "hoed": "hoge", "sjaal": Color(0.85, 0.12, 0.1)})
	for x: float in [-2.0, 0.0, 2.0]:
		_hinder(voor.x + x, voor.z + 0.9, 1.4)
	# een kind op een sleetje, en een hond
	_sleetje = _plek(_trekker.position.x - 1.5, _trekker.position.z)
	var b := Bouwer.new()
	b.blok(Vector3(0.6, 0.07, 1.1), Vector3(0, 0.3, 0), [Color(0.65, 0.4, 0.2), 0, false])
	for x: float in [-0.25, 0.25]:
		b.blok(Vector3(0.06, 0.06, 1.3), Vector3(x, 0.06, 0.05), [Color(0.75, 0.12, 0.1), 0, false])
		b.blok(Vector3(0.05, 0.24, 0.05), Vector3(x, 0.18, 0.35), Bouwer.HOUT)
		b.blok(Vector3(0.05, 0.24, 0.05), Vector3(x, 0.18, -0.35), Bouwer.HOUT)
	b.balk(Vector3(0, 0.3, 0.6), Vector3(0, 0.85, 1.8), 0.02, Bouwer.HOUT)
	b.klaar(_sleetje)
	var kind := Poppetje.new()
	kind.rol = "zit"
	kind.position = Vector3(0, -0.05, -0.1)
	_sleetje.add_child(kind)
	kind.maak({"soort": "kind", "jas": Color(0.95, 0.7, 0.15), "muts": Color(0.2, 0.45, 0.85)}, 5)
	Poppetje.alle.erase(kind)
	_hond = _plek(_baasje.position.x + 1.0, _baasje.position.z)
	var h := Bouwer.new()
	var vacht := [Color(0.5, 0.3, 0.15), 0, false]
	h.kussen(Vector3(0.3, 0.32, 0.72), Vector3(0, 0.48, 0), vacht, Vector3.ZERO, 0.14)
	h.kussen(Vector3(0.28, 0.28, 0.3), Vector3(0, 0.74, 0.42), vacht, Vector3.ZERO, 0.12)
	h.kussen(Vector3(0.15, 0.13, 0.2), Vector3(0, 0.69, 0.62), [Color(0.85, 0.75, 0.6), 0, false], Vector3.ZERO, 0.05)
	h.bol(0.04, Vector3(0, 0.74, 0.73), Bouwer.ZWART)
	for x: float in [-0.13, 0.13]:
		h.blok(Vector3(0.05, 0.2, 0.12), Vector3(x * 1.2, 0.74, 0.4), [Color(0.33, 0.18, 0.09), 0, false])
		for z: float in [-0.25, 0.25]:
			h.cil(0.055, 0.06, 0.36, Vector3(x * 0.75, 0, z), vacht, 6)
	h.cil(0.17, 0.17, 0.07, Vector3(0, 0.62, 0.3), [Color(0.85, 0.1, 0.1), 0, false], 10, Vector3(0.6, 0, 0))
	h.balk(Vector3(0, 0.58, -0.32), Vector3(0, 0.88, -0.52), 0.045, vacht)
	h.klaar(_hond)


## Laat iets op afstand achter iemand aan komen, als aan een touw.
func _volg(ding: Node3D, baas: Node3D, afstand: float, _delta: float) -> void:
	ding.visible = baas.visible
	var d := baas.position - ding.position
	d.y = 0
	ding.set_meta("loopt", d.length() > afstand + 0.004)
	if d.length() > 8.0:
		ding.position = baas.position - Vector3(0, 0, -afstand)
	elif d.length() > afstand:
		ding.position += d.normalized() * (d.length() - afstand)
		ding.rotation.y = lerp_angle(ding.rotation.y, atan2(d.x, d.z), 0.15)


## De arrenslee (kijkt naar +z) rijdt rondjes om de kerstboom.
func _maak_slee() -> void:
	_slee = Node3D.new()
	add_child(_slee)
	var b := Bouwer.new()
	var rood := [Color(0.78, 0.07, 0.06), Bouwer.METAAL, false]
	var zijkant := PackedVector2Array([Vector2(-1.25, 0.5), Vector2(0.9, 0.5), Vector2(1.35, 0.8), Vector2(1.5, 1.45), Vector2(1.3, 1.5), Vector2(1.0, 1.05), Vector2(0.2, 0.95), Vector2(-0.5, 1.15), Vector2(-1.0, 1.75), Vector2(-1.4, 1.8)])
	for x: float in [-0.68, 0.6]:
		b.plaat(zijkant, 0.08, Vector3(x, 0, 0), rood, Vector3(0, -PI / 2, 0))
		for i in range(4, 9):
			var p := zijkant[i]
			var q := zijkant[i + 1]
			b.balk(Vector3(x + 0.04, p.y, p.x), Vector3(x + 0.04, q.y, q.x), 0.06, Bouwer.GOUD)
	b.blok(Vector3(1.3, 0.1, 2.1), Vector3(0, 0.52, -0.15), rood)
	b.blok(Vector3(1.3, 1.25, 0.1), Vector3(0, 1.15, -1.25), rood, Vector3(-0.12, 0, 0))
	b.blok(Vector3(1.3, 0.7, 0.1), Vector3(0, 0.95, 1.25), rood, Vector3(0.35, 0, 0))
	b.kussen(Vector3(1.2, 0.3, 0.7), Vector3(0, 0.85, -0.75), [Color(0.93, 0.9, 0.84), 0, false], Vector3.ZERO, 0.12)
	b.kussen(Vector3(1.2, 0.25, 0.5), Vector3(0, 0.8, 0.4), [Color(0.93, 0.9, 0.84), 0, false], Vector3.ZERO, 0.1)
	for x: float in [-0.6, 0.6]:
		var punten := [Vector3(x, 0.07, -1.5), Vector3(x, 0.07, 1.5), Vector3(x, 0.25, 1.95), Vector3(x, 0.65, 2.1), Vector3(x, 0.85, 1.9)]
		for i in 4:
			b.balk(punten[i], punten[i + 1], 0.05, Bouwer.GOUD)
		for z: float in [-0.9, 0.8]:
			b.balk(Vector3(x, 0.07, z), Vector3(x, 0.52, z), 0.04, Bouwer.GOUD)
	for x: float in [-0.75, 0.75]:                           # lantaarntjes
		b.blok(Vector3(0.16, 0.26, 0.16), Vector3(x, 1.65, 1.3), [Color(1.0, 0.75, 0.35), Bouwer.LICHT, false])
		b.cil(0.15, 0.02, 0.12, Vector3(x, 1.78, 1.3), Bouwer.ZWART, 4)
	b.klaar(_slee)
	Huis.lamp(_slee, Vector3(0, 1.9, 1.6), Color(1.0, 0.72, 0.38), 2.4, 4.5)
	var zitters := [[-0.3, 1.0, -0.65, "vrouw", "kapje", Color(0.14, 0.42, 0.24)], [0.3, 1.0, -0.65, "man", "hoge", Color(0.14, 0.27, 0.58)], [0.0, 0.92, 0.42, "man", "pet", Color(0.45, 0.28, 0.14)]]
	for z: Array in zitters:
		var p := Poppetje.new()
		p.rol = "zit"
		p.maat = 1.1
		p.position = Vector3(z[0], float(z[1]) - 0.55, z[2])
		_slee.add_child(p)
		p.maak({"soort": z[3], "hoed": z[4], "jas": z[5]}, _rng.randi())
		Poppetje.alle.erase(p)

	_paard = Node3D.new()
	add_child(_paard)
	var doc := GLTFDocument.new()
	var staat := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path("res://modellen/paard.glb"), staat) != OK:
		push_warning("Paard niet geladen")
		return
	var model := doc.generate_scene(staat) as Node3D
	_paard.add_child(model)
	var kader := AABB()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		kader = kader.merge(mi.global_transform * mi.get_aabb())
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			var kleuren := {"Main": Color(0.55, 0.3, 0.14), "Main_Light": Color(0.66, 0.4, 0.2), "Main_Dark": Color(0.4, 0.2, 0.09), "Hair": Color(0.17, 0.09, 0.05), "Muzzle": Color(0.3, 0.17, 0.1)}
			if m and kleuren.has(m.resource_name):
				m.albedo_color = kleuren[m.resource_name]
				m.metallic = 0.0
				m.roughness = 0.8
	var s := 2.75 / maxf(kader.size.y, 0.01)
	model.scale *= s
	var t := Bouwer.new()                                    # dekkleed, haam en belletjes
	t.draai(PackedVector2Array([Vector2(0.47, -0.45), Vector2(0.47, 0.45)]), Vector3(0, 1.42, -0.25), [Color(0.8, 0.1, 0.08), 0, false], 14, false, Vector3(PI / 2, 0, 0))
	for z: float in [-0.7, 0.2]:
		t.draai(PackedVector2Array([Vector2(0.485, -0.04), Vector2(0.485, 0.04)]), Vector3(0, 1.42, z), Bouwer.GOUD, 14, false, Vector3(PI / 2, 0, 0))
	for x: float in [-0.62, 0.62]:
		t.balk(Vector3(x, 1.15, 0.7), Vector3(x, 0.8, -2.6), 0.045, Bouwer.HOUT)
	t.klaar(_paard)
	_paard_speler = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _paard_speler:
		for n in _paard_speler.get_animation_list():
			if String(n).ends_with("Walk"):
				_paard_speler.get_animation(n).loop_mode = Animation.LOOP_LINEAR
				_paard_speler.play(n)
				break


func _op_baan(t: float) -> Vector3:
	return Vector3(BAAN.x + cos(t) * BAAN.z, 0, BAAN.y + sin(t) * BAAN.w)


func _rijd(delta: float) -> void:
	var raak := Vector2(-sin(_slee_t) * BAAN.z, cos(_slee_t) * BAAN.w).length()
	_slee_t += 1.9 * delta / raak
	for d: Array in [[_slee, 0.0], [_paard, 4.1]]:
		var t := _slee_t + float(d[1]) / raak
		var p := _op_baan(t)
		var r := _op_baan(t + 0.05) - p
		(d[0] as Node3D).position = p
		(d[0] as Node3D).rotation.y = atan2(r.x, r.z)
	if _paard_speler:
		_paard_speler.speed_scale = 1.15 * float(Engine.get_meta("tempo", 1.0))
	Poppetje.slee = (_slee.position + _paard.position) / 2
	Poppetje.slee_richting = (_paard.position - _slee.position).normalized()


# --- sneeuw, rook en filter --------------------------------------------------------------------

func _vlok() -> GradientTexture2D:
	var v := GradientTexture2D.new()
	v.width = 32
	v.height = 32
	v.fill = GradientTexture2D.FILL_RADIAL
	v.fill_from = Vector2(0.5, 0.5)
	v.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	v.gradient = g
	return v


func _deeltjes_mat(kleur: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _vlok()
	m.albedo_color = kleur
	return m


func _maak_sneeuwval() -> void:
	var p := GPUParticles3D.new()
	p.amount = 2600
	p.lifetime = 13.0
	p.preprocess = 13.0
	p.visibility_aabb = AABB(Vector3(-40, -20, -30), Vector3(80, 24, 60))
	p.position = Vector3(0, 18, 9)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28, 1.0, 17)
	pm.direction = Vector3(0.1, -1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 1.1
	pm.initial_velocity_max = 1.9
	pm.gravity = Vector3(0.03, 0, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_scale = 5.0
	pm.turbulence_influence_min = 0.03
	pm.turbulence_influence_max = 0.08
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	q.material = _deeltjes_mat(Color(0.95, 0.97, 1.0, 0.95))
	p.draw_pass_1 = q
	add_child(p)


func _maak_rook(plek: Vector3, schaal: float) -> void:
	var p := GPUParticles3D.new()
	p.amount = 16
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.position = plek
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.25, 1, 0)
	pm.spread = 8.0
	pm.initial_velocity_min = 0.45 * schaal
	pm.initial_velocity_max = 0.7 * schaal
	pm.gravity = Vector3(0.06, 0.02, 0)
	pm.scale_min = 0.8 * schaal
	pm.scale_max = 1.3 * schaal
	var groei := Curve.new()
	groei.add_point(Vector2(0, 0.3))
	groei.add_point(Vector2(1, 1.0))
	var gt := CurveTexture.new()
	gt.curve = groei
	pm.scale_curve = gt
	var verloop := Gradient.new()
	verloop.set_color(0, Color(0.75, 0.76, 0.85, 0.0))
	verloop.add_point(0.15, Color(0.75, 0.76, 0.85, 0.32))
	verloop.set_color(verloop.get_point_count() - 1, Color(0.6, 0.65, 0.8, 0.0))
	var vt := GradientTexture1D.new()
	vt.gradient = verloop
	pm.color_ramp = vt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 1.7)
	q.material = _deeltjes_mat(Color(1, 1, 1, 1))
	p.draw_pass_1 = q
	add_child(p)


func _maak_filter() -> CanvasLayer:
	var laag := CanvasLayer.new()
	var vlak := ColorRect.new()
	vlak.size = Vector2(W, H)
	vlak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/schilder.gdshader")
	vlak.material = mat
	laag.add_child(vlak)
	add_child(laag)
	return laag


# --- venster, argumenten, schermafdrukken -------------------------------------------------------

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
