extends Node3D
## Een kerstdorp in 3D: gebouwen, plein, mensen, slee en sneeuw. Wordt getoond en geschilderd door show.gd.
## Elk thema heeft een eigen bouwfunctie; het plein, de mensen en de verhaaltjes worden gedeeld.

const Bouwer := preload("res://bouwer.gd")
const Huis := preload("res://huis.gd")
const Gebouwen := preload("res://gebouwen.gd")
const Plein := preload("res://plein.gd")
const Streken := preload("res://streken.gd")
const Jaarsveld := preload("res://jaarsveld.gd")
const Utrecht := preload("res://utrecht.gd")
const Poppetje := preload("res://poppetje.gd")
const Verhaal := preload("res://verhaal.gd")
const Koppen := preload("res://koppen.gd")
const Plaat := preload("res://plaat.gd")
const KOP_PLEK := Vector3(0, 0.95, 0.72)        # waar de paardenkop op het lijf staat
const GEWEI_PLEK := Vector3(0, 2.45, 1.30)
const KOP_MAAT := 4.0
const KOP_KANTEL := 0.25
const MAAN := Vector3(0.09, 0.062, -0.994)       # waar de maan aan de lucht staat

const DORPEN := [
	["hollands", "Oud-Hollands dorp"],
	["giethoorn", "Giethoorn"],
	["alpen", "Alpendorp"],
	["breestraat", "De Breestraat, Beverwijk"],
	["kerstmarkt", "Kerstmarkt bij de kathedraal"],
	["lapland", "Lapland"],
	["victoriaans", "Victoriaans Engeland"],
	["peperkoek", "Peperkoekdorp"],
	["noordpool", "De Noordpool"],
	["scandinavisch", "Noors vissersdorp"],
	["avercamp", "IJspret van Avercamp"],
	["jaarsveld", "De Kerkstraat, Jaarsveld"],
	["slotgracht", "De slotgracht van Jaarsveld"],
	["domplein", "Het Domplein, Utrecht"],
	["neude", "De Neude, Utrecht"],
]

const EILANDEN := {                              # dorpen aan het water: het land, de rest is ijs
	"giethoorn": [Rect2(-44, -16, 34.4, 23.0), Rect2(-6.2, -16, 14.8, 23.0), Rect2(12.0, -16, 32.0, 23.0), Rect2(-44, 15.6, 88, 24)],
	"avercamp": [Rect2(-44, -16, 88, 21.8), Rect2(-44, 15.6, 88, 24)],
	"slotgracht": [Rect2(-44, -16, 50.0, 20.6), Rect2(11.0, -16, 33.0, 17.6), Rect2(13.0, 6.3, 8.6, 4.4), Rect2(-44, 15.4, 88, 24)],
	"scandinavisch": [Rect2(-44, -16, 29.0, 44), Rect2(-15.0, -16, 30.0, 23.4), Rect2(15.0, -16, 29.0, 44)],
}
const BANEN := {                                 # sleebaan: midden x, z, straal x, z en de halve lengte van het rechte stuk
	"alpen": [Vector4(10.0, 7.7, 7.2, 4.7), 0.0],
	"breestraat": [Vector4(-4.6, 10.0, 4.0, 2.9), 9.0],
	"kerstmarkt": [Vector4(0.0, 7.6, 6.2, 4.8), 0.0],
	"lapland": [Vector4(0.0, 8.2, 7.0, 4.9), 0.0],
	"victoriaans": [Vector4(0.0, 8.8, 4.8, 4.6), 7.0],
	"peperkoek": [Vector4(-12.2, 7.0, 6.4, 4.7), 0.0],
	"domplein": [Vector4(-1.4, 9.6, 4.2, 3.4), 6.0],
	"neude": [Vector4(-7.0, 8.6, 5.0, 3.9), 2.6],
	"noordpool": [Vector4(-1.4, 6.4, 4.0, 3.4), 3.2],
	"jaarsveld": [Vector4(6.0, 0.0, 4.6, 7.2), 3.8],          # door de Kerkstraat, om het verenigingsgebouw heen
}
const STRATEN := {                              # een straat de diepte in: x van, x tot, z van het eind; en tot waar de grond vlak is
	"jaarsveld": [Vector3(-5.2, 0.6, -32.0), 30.0],
}
const OPEN_WATER := ["scandinavisch"]            # hier ligt er geen ijs in de haven
const WAREN := [                                 # wat er op een kraam ligt: kleur van het zeil, kleuren van de waar
	[Color(0.55, 0.13, 0.10), [Color(0.72, 0.38, 0.12), Color(0.68, 0.52, 0.20)]],
	[Color(0.17, 0.32, 0.22), [Color(0.52, 0.12, 0.09), Color(0.32, 0.42, 0.16)]],
	[Color(0.20, 0.27, 0.43), [Color(0.55, 0.34, 0.18), Color(0.70, 0.56, 0.36)]],
	[Color(0.55, 0.13, 0.10), [Color(0.52, 0.13, 0.13), Color(0.66, 0.50, 0.20), Color(0.22, 0.33, 0.46)]],
	[Color(0.17, 0.32, 0.22), [Color(0.62, 0.40, 0.16), Color(0.45, 0.14, 0.10)]],
	[Color(0.20, 0.27, 0.43), [Color(0.66, 0.50, 0.20), Color(0.25, 0.36, 0.22)]],
]
const HELLING := [Vector2(-18.6, 7.2), Vector2(-7.0, 12.0), 3.1]     # sleehelling van het Alpendorp: van, naar, hoogte
const NOORDERLICHT := ["lapland", "noordpool", "scandinavisch"]

const STANDPUNTEN := [                           # van, naar, beeldhoek
	[Vector3(0, 15.0, 41.0), Vector3(0, 6.3, 3.0), 36.0],
	[Vector3(-1.5, 5.5, 25.0), Vector3(-0.5, 3.4, 3.0), 40.0],
	[Vector3(12.0, 5.5, 23.5), Vector3(12.5, 1.6, 7.0), 38.0],
	[Vector3(-9.0, 4.2, 18.5), Vector3(-12.5, 2.0, 4.0), 40.0],
	[Vector3(0, 30.0, 24.0), Vector3(0, 0, 5.0), 40.0],
	[Vector3(-2.5, 6.5, 26.0), Vector3(-2.5, 1.2, 12.0), 42.0],
]

signal zegt(wie: Node3D, tekst: String, seconden: float)
signal verhaal_begint(naam: String)
signal slee_gaat(rijdt: bool)

var thema := "hollands"
var licht := false
var met_plaat := true                            # het vooraf doorgerekende dorp gebruiken als dat er is
var plaat: Node3D
var zon: DirectionalLight3D
var vul: DirectionalLight3D
var env: Environment
var eerste_scene := ""
var camera: Camera3D
var voerman: Node3D
var baan := Vector4(-0.5, 7.7, 8.2, 4.7)         # sleebaan: midden x, z en straal x, z (straal 0 = geen)
var baan_recht := 0.0                            # halve lengte van het rechte stuk ertussen
var _lijn: Curve3D                               # de baan als lijn
var keien := 1.0                                 # hoeveel keien er door de sneeuw komen
var water := 0.0                                 # hoeveel lager het water ligt (Giethoorn)
var _grond_mat: ShaderMaterial
var _camera_doel := Vector3.ZERO
var _uit := {"ramen": [], "deuren": [], "lampjes": [], "schoorstenen": [], "gevels": [], "vuur": [], "rook": [], "vlam": [], "draai": [], "knik": []}
var _wieken: Node3D
var _wijzers := {}
var _kruk: Node3D
var _slee: Node3D
var _paard: Node3D
var _paard_speler: AnimationPlayer
var _paard_anim := {}
var _slee_s := 0.0                               # hoe ver de slee op de baan is, in meters
var _slee_snelheid := 0.0
var _slee_doel := 0.0
var _sleetje: Node3D
var _trekker: Node3D
var hond: Node3D
var hond_los := false                            # dan stuurt verhaal.gd de hond
var boom := Vector3.INF                          # voet van de grote kerstboom
var boom_hoogte := 0.0
var lantaarns: Array = []
var _slee_hinder := [[Vector2(-100, 0), 1.5], [Vector2(-100, 0), 1.3]]
var _baasje: Node3D
var _glijders: Array = []                        # kinderen op de sleehelling: {kind, slee, t, baan}
var regie: Node
var _verhaal: Node
var _klok := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2026
	Poppetje.hindernissen = []
	Poppetje.plekken = []
	Poppetje.deuren = []
	Poppetje.alle = []
	Poppetje.straat = STRATEN[thema][0] if STRATEN.has(thema) else Vector3.ZERO
	Poppetje.slee = Vector3(-100, 0, 0)
	_verhaal = Verhaal.new()
	_verhaal.dorp = self
	_verhaal.eerst = eerste_scene
	_verhaal.regie = regie
	_koppel_verhaal()
	if EILANDEN.has(thema):
		baan = Vector4.ZERO
		keien = 0.0
		water = 0.35
	Plein.vlak = STRATEN[thema][1] if STRATEN.has(thema) else 9.0
	if BANEN.has(thema):
		baan = BANEN[thema][0]
		baan_recht = BANEN[thema][1]
	_maak_omgeving()
	_maak_grond()
	call("_bouw_" + thema)
	Plein.bos(self, _rng)
	Poppetje.deuren = _uit["deuren"].filter(func(p: Vector3) -> bool: return p.z > -3.0)
	_maak_lampjes()
	_maak_gevellicht()
	if baan.z > 0.0:
		_maak_slee()
		Poppetje.hindernissen.append_array(_slee_hinder)
		_rijd(0.0)
	_maak_sneeuwval()
	var i := 0
	for p: Vector3 in _uit["schoorstenen"]:
		if i % 3 == 0:
			_maak_rook(p, 1.0)
		i += 1
	for p: Vector3 in _uit["rook"]:
		_maak_rook(p, 0.35)
	for p: Vector3 in _uit["vlam"]:
		_maak_vlam(p)
	camera = Camera3D.new()
	add_child(camera)
	kies_standpunt(0)
	if licht:
		for l: OmniLight3D in find_children("*", "OmniLight3D", true, false):
			l.shadow_enabled = false
	add_child(_verhaal)
	_verhaal.begin()
	if met_plaat and Plaat.bestaat(thema):
		for r: Dictionary in _uit["ramen"]:
			r["glas"] = (r["mesh"] as MeshInstance3D).material_override
			r["vast"] = r["aan"] < 0.5                    # donker doorgerekend: kan niet aan
		plaat = Plaat.new()
		add_child(plaat)
		plaat.maak(self)
		_plaat_of_live()


func _process(delta: float) -> void:
	_klok += delta
	var tempo := float(Engine.get_meta("tempo", 1.0))
	if _wieken:
		_wieken.rotate_object_local(Vector3.FORWARD, delta * 0.12 * tempo)
	if _kruk:
		_kruk.rotation.x += delta * 1.9 * tempo
	if not _wijzers.is_empty():
		var nu := Time.get_time_dict_from_system()
		_wijzers["minuut"].rotation.z = -TAU * float(nu["minute"]) / 60.0
		_wijzers["uur"].rotation.z = -TAU * (float(int(nu["hour"]) % 12) + float(nu["minute"]) / 60.0) / 12.0
	for d: Array in _uit["draai"]:
		(d[0] as Node3D).rotation.y += float(d[1]) * delta * tempo
	for i in _uit["knik"].size():                              # grazende en kijkende rendieren
		var kop: Node3D = _uit["knik"][i]
		kop.rotation = Vector3(0.18 + 0.75 * smoothstep(0.35, 0.8, sin(_klok * 0.16 + i * 2.1)), 0.35 * sin(_klok * 0.23 + i * 1.7), 0)
	for l: OmniLight3D in _uit["vuur"]:
		l.light_energy = float(l.get_meta("energie")) * (0.9 + 0.08 * sin(_klok * 5.0) + 0.06 * sin(_klok * 13.0))
	_ramen(delta)
	if _slee:
		_rijd(delta * tempo)
	_glijden(delta * tempo)
	if _sleetje:
		_volg(_sleetje, _trekker, 1.9, delta * tempo)
	if hond and not hond_los:
		_volg(hond, _baasje, 1.3, delta * tempo)
		hond.position.y = absf(sin(_klok * 7.0 * tempo)) * 0.05 if hond.get_meta("loopt", false) else 0.0
	var draai := Input.get_axis("ui_left", "ui_right")
	var hoog := float(Input.is_key_pressed(KEY_PAGEUP)) - float(Input.is_key_pressed(KEY_PAGEDOWN))
	var zoom := float(Input.is_key_pressed(KEY_MINUS)) - float(Input.is_key_pressed(KEY_EQUAL))
	if draai != 0.0 or hoog != 0.0 or zoom != 0.0:
		var v := (camera.position - _camera_doel).rotated(Vector3.UP, draai * delta * 0.6)
		v = v.rotated(camera.basis.x, -hoog * delta * 0.5) * (1.0 + zoom * delta * 0.8)
		if v.normalized().y > 0.03 and v.normalized().y < 0.97 and v.length() > 5.0 and v.length() < 70.0:
			camera.look_at_from_position(_camera_doel + v, _camera_doel)
			_plaat_of_live()


func _koppel_verhaal() -> void:
	_verhaal.zegt.connect(func(w: Node3D, t: String, s: float) -> void: zegt.emit(w, t, s))
	_verhaal.begint.connect(func(naam: String) -> void: verhaal_begint.emit(naam))


## Welke verhalen en rollen er in dit dorp zijn, voor de regisseur.
func kan() -> Dictionary:
	return _verhaal.kan()


## Breekt het lopende verhaal af en begint meteen een ander.
func nieuw_verhaal() -> void:
	var oud := _verhaal
	oud.stop()
	_verhaal = Verhaal.new()
	_verhaal.neem_over(oud)
	remove_child(oud)
	oud.free()
	_koppel_verhaal()
	add_child(_verhaal)
	_verhaal.begin(true)


func kies_standpunt(nr: int) -> void:
	var s: Array = STANDPUNTEN[clampi(nr, 0, STANDPUNTEN.size() - 1)]
	_camera_doel = s[1]
	camera.look_at_from_position(s[0], s[1])
	camera.fov = s[2]
	_plaat_of_live()


## De plaat klopt alleen vanaf standpunt 1; daarbuiten staat het dorp er live.
func _plaat_of_live() -> void:
	if plaat:
		var s: Array = STANDPUNTEN[0]
		var goed: bool = camera.position.distance_to(s[0]) < 0.02 and _camera_doel == s[1]
		if goed != plaat.aan:
			plaat.zet(goed)


## Licht en effecten voor de plaat (alleen de mensen worden nog belicht) of voor het live dorp.
func belicht(met: bool) -> void:
	env.ssao_enabled = not licht and not met
	env.ssil_enabled = not licht and not met
	env.ssr_enabled = not licht and not met and thema != "breestraat"
	env.volumetric_fog_enabled = not licht and not met
	env.fog_enabled = not met
	env.ambient_light_energy = 0.55 if met else 0.36
	zon.light_energy = 0.60 if met else 0.95
	zon.light_cull_mask = 1 if met else 0xFFFFF
	vul.light_energy = 0.12 if met else 0.20


# --- wereld ------------------------------------------------------------------------------------

func _maak_omgeving() -> void:
	var lucht_mat := ShaderMaterial.new()
	lucht_mat.shader = preload("res://shaders/lucht.gdshader")
	lucht_mat.set_shader_parameter("maan_plek", MAAN)
	lucht_mat.set_shader_parameter("noorderlicht", 1.0 if thema in NOORDERLICHT else 0.0)
	var lucht := Sky.new()
	lucht.sky_material = lucht_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = lucht
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.55, 0.86)
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.0
	for i in 7:                                      # een smalle kern en een brede, zachte waas
		env.set_glow_level(i, [0.0, 0.7, 0.8, 0.7, 0.6, 0.5, 0.0][i])
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.075, 0.115, 0.21)
	env.fog_depth_begin = 44.0
	env.fog_depth_end = 105.0
	env.fog_density = 0.85
	env.fog_sky_affect = 0.0
	env.ssao_enabled = not licht
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.4
	env.ssil_enabled = not licht                      # licht dat van sneeuw en muren terugkaatst
	env.ssil_radius = 4.0
	env.ssil_intensity = 1.1
	env.volumetric_fog_enabled = not licht            # nevel: een gloed om elke lantaarn
	env.volumetric_fog_density = 0.0028
	env.volumetric_fog_albedo = Color(0.85, 0.9, 1.0)
	env.volumetric_fog_length = 60.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	env.adjustment_contrast = 1.08
	env.ssr_enabled = not licht and thema != "breestraat"                       # lampjes en gevels spiegelen in het ijs
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 1.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# maanlicht van opzij en iets van achteren: sneeuwranden lichten op, schaduwen lopen over het plein
	zon = DirectionalLight3D.new()
	zon.light_color = Color(0.66, 0.78, 1.0)
	zon.light_energy = 0.95
	zon.light_volumetric_fog_energy = 0.3
	zon.light_angular_distance = 0.6
	zon.shadow_enabled = true
	zon.shadow_blur = 1.6
	zon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	zon.directional_shadow_max_distance = 75.0
	add_child(zon)
	zon.look_at_from_position(Vector3(20, 17, -7), Vector3.ZERO)
	vul = DirectionalLight3D.new()              # zwak licht van voren, anders verdwijnen de gevels
	vul.light_color = Color(0.72, 0.80, 1.0)
	vul.light_energy = 0.20
	vul.light_specular = 0.0
	vul.light_volumetric_fog_energy = 0.0
	add_child(vul)
	vul.look_at_from_position(Vector3(-14, 16, 24), Vector3.ZERO)


func _maak_grond() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 240
	var nz := 180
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
	Bouwer.geef_fotos(mat)
	mat.set_shader_parameter("golf", _golf())
	mat.set_shader_parameter("baan", baan)
	mat.set_shader_parameter("baan_recht", baan_recht)
	mat.set_shader_parameter("keien", keien)
	if STRATEN.has(thema):
		mat.set_shader_parameter("straat", STRATEN[thema][0])
	mi.material_override = mat
	mi.position.y = -water
	_grond_mat = mat
	add_child(mi)


static var _golf_beeld: ImageTexture

## Naadloze ruis van 0 tot 1 voor de bulten in de sneeuw, een keer uitgerekend.
func _golf() -> ImageTexture:
	if _golf_beeld == null:
		var ruis := FastNoiseLite.new()
		ruis.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		ruis.frequency = 1.0
		ruis.fractal_octaves = 3
		var n := 256
		var data := PackedFloat32Array()
		data.resize(n * n)
		for j in n:
			for i in n:                                 # op een cilinder, en overvloeiend in de andere richting
				var b := TAU * i / n
				var y := 8.0 * j / n
				var c := Vector2(cos(b), sin(b)) * 8.0 / TAU
				var t := smoothstep(0.75, 1.0, float(j) / n)
				data[j * n + i] = 0.5 + 0.62 * lerpf(ruis.get_noise_3d(c.x, c.y, y), ruis.get_noise_3d(c.x, c.y, y - 8.0), t)
		var beeld := Image.create_from_data(n, n, false, Image.FORMAT_RF, data.to_byte_array())
		beeld.generate_mipmaps()
		_golf_beeld = ImageTexture.create_from_image(beeld)
	return _golf_beeld


func _plek(x: float, z: float, graden := 0.0, y := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	n.rotation_degrees.y = graden
	add_child(n)
	return n


func _hinder(x: float, z: float, r: float) -> void:
	Poppetje.hindernissen.append([Vector2(x, z), r])


func _kijkplek(x: float, z: float, naar_x: float, naar_z: float) -> void:
	Poppetje.plekken.append([Vector3(x, 0, z), Vector3(naar_x, 0, naar_z)])


func _achterrij(lijst: Array) -> void:
	var i := 0
	for a: Array in lijst:
		var n := _plek(a[0], a[1], _rng.randf_range(-6, 6))
		var plan := {"soort": a[2], "breedte": 4.2 if a[2] != "laag" else 7.0, "hoogte": 3.0, "muur": a[3], "pleister": true, "lampjes": false, "verdiepingen": 2, "zaad": 200 + i, "riet": thema == "giethoorn"}
		match a[2]:
			"laag":
				Huis.laag(n, plan, _uit)
			"boerderij":
				plan["breedte"] = 6.5
				Gebouwen.boerderij(n, plan, _uit)
			"chalet":
				plan["breedte"] = 6.4
				Gebouwen.chalet(n, {"breedte": 6.4, "hout": a[3], "zaad": 200 + i}, _uit)
			"vakwerk":
				Streken.vakwerk(n, {"breedte": 5.0, "verdiepingen": 1, "muur": a[3], "zaad": 200 + i}, _uit)
			"blokhut":
				Streken.blokhut(n, {"breedte": 5.6, "hout": a[3], "zaad": 200 + i}, _uit)
			"rij":
				Streken.rijtjeshuis(n, {"breedte": 5.4, "muur": a[3], "zaad": 200 + i}, _uit)
			"peperkoek":
				Streken.peperkoek(n, {"breedte": 4.6, "koek": a[3], "zaad": 200 + i}, _uit)
			"elf":
				Streken.elfenhuis(n, {"dak": a[3], "zaad": 200 + i}, _uit)
			"hout":
				Streken.houten_huis(n, {"breedte": 5.6, "muur": a[3], "zaad": 200 + i}, _uit)
			_:
				Huis.pand(n, plan, _uit)
		i += 1


func _bouw_hollands() -> void:
	# van links naar rechts, de uiteinden draaien om het plein heen
	_wieken = Huis.molen(_plek(-20.4, 1.6, 22), _uit)
	Huis.laag(_plek(-17.6, -0.9, 9), {"breedte": 6.4, "hoogte": 2.6, "muur": Color(0.52, 0.31, 0.22), "riet": true, "lampjes": false, "deur": Color(0.14, 0.27, 0.20), "luik": Color(0.14, 0.30, 0.20), "zaad": 3}, _uit)
	Huis.pand(_plek(-11.1, -1.6, 2), {"soort": "trap", "breedte": 4.3, "verdiepingen": 2, "muur": Color(0.52, 0.26, 0.19), "deur": Color(0.14, 0.27, 0.20), "winkel": Color(0.17, 0.31, 0.22), "zaad": 11}, _uit)
	_wijzers = Huis.kerk(_plek(-6.6, -2.0), _uit)
	Huis.pand(_plek(4.9, -1.5), {"soort": "hals", "breedte": 4.0, "verdiepingen": 2, "planken": true, "muur": Color(0.23, 0.35, 0.27), "deur": Color(0.45, 0.13, 0.10), "zaad": 21}, _uit)
	Huis.pand(_plek(9.0, -1.4, -2), {"soort": "klok", "breedte": 4.0, "verdiepingen": 2, "muur": Color(0.62, 0.38, 0.24), "deur": Color(0.17, 0.23, 0.33), "winkel": Color(0.52, 0.13, 0.10), "zaad": 34}, _uit)
	Huis.pand(_plek(13.1, -1.2, -5), {"soort": "trap", "breedte": 4.2, "verdiepingen": 1, "muur": Color(0.45, 0.20, 0.15), "deur": Color(0.17, 0.25, 0.38), "zaad": 42}, _uit)
	Huis.pand(_plek(17.4, -0.7, -10), {"soort": "tuit", "breedte": 3.8, "verdiepingen": 1, "planken": true, "muur": Color(0.31, 0.37, 0.46), "deur": Color(0.55, 0.42, 0.20), "zaad": 55}, _uit)
	Huis.smederij(_plek(21.2, 0.4, -26), _uit)
	_achterrij([
		[-27.0, -8.0, "laag", Color(0.50, 0.38, 0.28)], [-16.0, -10.5, "trap", Color(0.40, 0.23, 0.18)],
		[-11.0, -11.5, "laag", Color(0.60, 0.54, 0.43)], [6.5, -12.0, "laag", Color(0.45, 0.27, 0.20)],
		[14.6, -11.0, "klok", Color(0.44, 0.28, 0.21)], [19.5, -10.5, "laag", Color(0.60, 0.55, 0.45)],
		[27.0, -7.0, "tuit", Color(0.26, 0.31, 0.28)],
	])
	_plein(false)


func _bouw_alpen() -> void:
	Gebouwen.chalet(_plek(-22.4, 3.4, 30), {"breedte": 6.6, "zaad": 1}, _uit)
	Gebouwen.chalet(_plek(-14.6, -1.4, 9), {"breedte": 6.6, "hout": Color(0.42, 0.26, 0.15), "luik": Color(0.38, 0.15, 0.11), "zaad": 2}, _uit)
	_wijzers = Gebouwen.uienkerk(_plek(-6.2, -2.0), _uit)
	Gebouwen.chalet(_plek(5.6, -1.7, -2), {"breedte": 6.6, "hout": Color(0.31, 0.19, 0.12), "zaad": 3}, _uit)
	Gebouwen.chalet(_plek(13.8, -0.9, -14), {"breedte": 6.2, "hout": Color(0.40, 0.25, 0.15), "luik": Color(0.18, 0.24, 0.34), "zaad": 4}, _uit)
	Gebouwen.chalet(_plek(21.2, 2.8, -36), {"breedte": 6.4, "zaad": 5}, _uit)
	_achterrij([[-27.0, -9.0, "chalet", Color(0.33, 0.21, 0.13)], [-15.5, -13.0, "chalet", Color(0.38, 0.24, 0.15)], [6.0, -14.0, "chalet", Color(0.36, 0.22, 0.14)], [17.0, -13.0, "chalet", Color(0.32, 0.20, 0.13)]])
	Gebouwen.bergen(self, _rng)
	Streken.helling(self, HELLING[0], HELLING[1], HELLING[2])      # sleehelling links, met kinderen die er live vanaf gaan
	for i in 6:
		var p: Vector2 = (HELLING[0] as Vector2).lerp(HELLING[1], -0.08 + i * 0.19)
		_hinder(p.x, p.y, 3.3 - i * 0.36)
	_maak_glijders()
	_plein(true, {
		"boom": [10.0, 7.0, 9.4], "kramen": [[-9.4, 2.4, 14.0, 0], [-4.2, 2.2, 5.0, 2], [19.8, 9.8, -52.0, 3]], "bij": 1,
		"orgel": [], "pomp": [], "vijver": [], "kaal": [[21.0, 14.6], [22.6, 5.0]],
		"sparren": [[-12.6, 1.4, 2.6], [5.2, 0.6, 2.4], [20.6, 5.6, 3.0], [-23.6, 10.6, 5.0], [-14.0, 15.2, 2.4], [-18.6, 14.0, 3.4], [-6.8, 0.6, 2.0]],
		"palen": [[-12.6, 4.4], [2.2, 3.4], [1.6, 12.0], [18.2, 13.4], [-6.8, 5.6], [17.8, 3.0]], "slingers": [1, 3],
		"spul": [["houtstapel", 11.6, 1.0], ["bank", -1.2, 5.4], ["ton", -1.6, 1.0], ["bank", 13.0, 14.4], ["kist", -7.0, 2.6]],
		"koor": [1.4, 0.2], "kinderen": [0.6, 13.8], "gevecht": [6.6, 15.0], "praat": [-0.4, 11.4], "pop": [-3.0, 8.6],
	})


func _bouw_breestraat() -> void:
	Gebouwen.koepelkerk(_plek(0.5, -13.0), _uit)
	Gebouwen.winkelpand(_plek(-24.4, 0.6, 9), {"breedte": 4.6, "muur": Color(0.46, 0.25, 0.18), "pui": Color(0.17, 0.22, 0.30), "zaad": 1}, _uit)
	Gebouwen.winkelpand(_plek(-19.8, -0.2, 6), {"breedte": 5.4, "muur": Color(0.52, 0.29, 0.21), "pui": Color(0.62, 0.55, 0.42), "kap": false, "zaad": 2}, _uit)
	Huis.pand(_plek(-14.4, -0.8, 3), {"soort": "hals", "breedte": 4.3, "verdiepingen": 2, "muur": Color(0.46, 0.21, 0.16), "deur": Color(0.14, 0.24, 0.19), "winkel": Color(0.17, 0.31, 0.22), "zaad": 13}, _uit)
	Gebouwen.winkelpand(_plek(-10.0, -1.1), {"breedte": 4.4, "muur": Color(0.68, 0.58, 0.42), "pleister": true, "pui": Color(0.14, 0.26, 0.20), "zaad": 4}, _uit)
	Huis.pand(_plek(-5.5, -1.1), {"soort": "trap", "breedte": 4.0, "verdiepingen": 1, "muur": Color(0.44, 0.22, 0.16), "deur": Color(0.35, 0.12, 0.10), "winkel": Color(0.52, 0.13, 0.10), "zaad": 15}, _uit)
	Gebouwen.winkelpand(_plek(3.0, -1.1), {"breedte": 4.4, "muur": Color(0.58, 0.48, 0.34), "pleister": true, "pui": Color(0.15, 0.25, 0.20), "zaad": 6}, _uit)
	Gebouwen.winkelpand(_plek(7.5, -1.1), {"breedte": 5.0, "muur": Color(0.55, 0.31, 0.22), "pui": Color(0.36, 0.12, 0.10), "zaad": 7}, _uit)
	Huis.pand(_plek(12.6, -1.0, -3), {"soort": "klok", "breedte": 4.2, "verdiepingen": 2, "muur": Color(0.50, 0.24, 0.17), "deur": Color(0.17, 0.23, 0.33), "winkel": Color(0.19, 0.27, 0.42), "zaad": 18}, _uit)
	Gebouwen.winkelpand(_plek(16.9, -0.7, -6), {"breedte": 4.6, "muur": Color(0.48, 0.27, 0.19), "pui": Color(0.15, 0.26, 0.20), "zaad": 9}, _uit)
	Gebouwen.winkelpand(_plek(21.6, -0.1, -9), {"breedte": 4.8, "muur": Color(0.62, 0.53, 0.39), "pleister": true, "pui": Color(0.28, 0.17, 0.11), "zaad": 10}, _uit)
	for i in 9:                                                # lichtslinger boven de straat
		var x := -20.0 + i * 5.0
		Huis.slinger(_uit, self, Vector3(x, 5.9, 0.9), Vector3(x + 5.0, 5.9, 0.9), 0.55, 0.33, Color(1.0, 0.76, 0.40))
	_plein(false, {                                            # een straat: kramen langs de stoep, de slee over de rijweg, boom aan het eind
		"boom": [15.2, 7.6, 9.4], "kramen": [[-20.0, 2.6, 5.0, 3], [-14.6, 2.4, 2.0, 1], [-9.2, 2.3, 0.0, 0], [-3.8, 2.3, 0.0, 5], [7.4, 2.4, -3.0, 4]], "bij": 3,
		"orgel": [10.6, 14.4, -32.0], "pomp": [], "vijver": [], "kaal": [[-19.6, 14.4], [-8.6, 15.2], [20.4, 14.6]],
		"sparren": [[5.0, 0.3, 2.0], [-6.5, 0.4, 1.8], [-11.9, 0.4, 1.8], [-17.3, 0.6, 1.8], [21.4, 9.6, 3.0]],
		"palen": [[-17.3, 5.0], [-6.5, 5.0], [4.4, 5.0], [-14.0, 14.4], [-3.4, 14.4], [6.8, 14.4]], "slingers": [2],
		"spul": [["bank", -11.6, 14.6], ["bank", -5.4, 14.8], ["kist", -22.6, 3.4], ["mand", 9.9, 3.2], ["ton", -11.9, 2.2]],
		"koor": [1.8, 0.3], "kinderen": [0.6, 14.8], "gevecht": [0.8, 14.8], "praat": [1.6, 10.2], "pop": [-9.0, 10.2],
	})
	for x: float in [-13.0, -4.0, 3.0]:                        # bankjes en groen op de middenstrook
		_kijkplek(x, 9.6, x, 0)


## Het land van een dorp aan het water, met beschoeiing langs de randen.
func _eilanden(b: Bouwer) -> void:
	for e: Rect2 in EILANDEN[thema]:
		var mi := MeshInstance3D.new()
		var v := PlaneMesh.new()
		v.size = e.size
		mi.mesh = v
		mi.position = Vector3(e.get_center().x, 0, e.get_center().y)
		mi.material_override = _grond_mat
		add_child(mi)
		if b == null:                                          # dit dorp legt zijn eigen kade
			continue
		var y := -0.2
		var hoeken := [Vector3(e.position.x, y, e.position.y), Vector3(e.end.x, y, e.position.y), Vector3(e.end.x, y, e.end.y), Vector3(e.position.x, y, e.end.y)]
		if e.position.y > 0:
			Gebouwen.wal(b, Vector3(-28, y, e.position.y), Vector3(28, y, e.position.y), _rng)
		else:
			Gebouwen.wal(b, Vector3(maxf(e.position.x, -28), y, e.end.y), Vector3(minf(e.end.x, 28), y, e.end.y), _rng)
			for k in [1, 3]:
				if absf(hoeken[k].x) < 40:
					Gebouwen.wal(b, Vector3(hoeken[k].x, y, -8), Vector3(hoeken[k].x, y, e.end.y), _rng)


func _ijsvlakte() -> void:
	var ijs := MeshInstance3D.new()
	var plaat := PlaneMesh.new()
	plaat.size = Vector2(90, 34)
	ijs.mesh = plaat
	ijs.position = Vector3(0, -0.27, 1.0)
	var im := ShaderMaterial.new()
	im.shader = preload("res://shaders/ijs.gdshader")
	im.set_shader_parameter("water", 1.0 if thema in OPEN_WATER else 0.0)
	ijs.material_override = im
	add_child(ijs)


## Giethoorn: drie eilanden met boerderijen, bevroren grachten, houten bruggen en punters.
func _bouw_giethoorn() -> void:
	var b := Bouwer.new()
	_eilanden(b)
	for h: Array in [[-22.0, 6.4, -17.5, 6.4], [-15.0, 6.4, -10.4, 6.4], [17.5, 6.4, 23.0, 6.4], [-10.0, -1.5, -10.0, 2.6], [12.4, -1.5, 12.4, 2.6]]:
		Gebouwen.hek(b, Vector3(h[0], 0, h[1]), Vector3(h[2], 0, h[3]))
	for i in 60:                                               # rietpluimen langs de oever vooraan
		var rx := _rng.randf_range(-21, 21)
		var hoog := _rng.randf_range(0.6, 1.1)
		if absf(rx) > 7.0:
			b.balk(Vector3(rx, 0, 15.5), Vector3(rx + _rng.randf_range(-0.2, 0.2), hoog, 15.5), 0.018, [Color(0.48, 0.38, 0.22), 0, false])
			b.bol(0.05, Vector3(rx, hoog, 15.5), [Color(0.35, 0.22, 0.13), 0, false], Vector3(0.7, 2.6, 0.7))
	b.klaar(self)
	_ijsvlakte()
	Gebouwen.boerderij(_plek(-21.6, 0.4, 16), {"breedte": 7.6, "zaad": 1}, _uit)
	Gebouwen.boerderij(_plek(-5.2, -1.0), {"breedte": 7.4, "muur": Color(0.55, 0.42, 0.30), "zaad": 2}, _uit)
	Huis.laag(_plek(3.0, -1.6), {"breedte": 5.0, "hoogte": 2.3, "muur": Color(0.50, 0.33, 0.23), "riet": true, "lampjes": false, "deur": Color(0.13, 0.28, 0.19), "luik": Color(0.13, 0.29, 0.19), "zaad": 5}, _uit)
	Gebouwen.boerderij(_plek(13.8, -1.2, -10), {"breedte": 7.6, "muur": Color(0.48, 0.32, 0.23), "zaad": 4}, _uit)
	Gebouwen.boerderij(_plek(22.6, 2.0, -28), {"breedte": 6.6, "zaad": 6}, _uit)
	_wijzers = Huis.kerk(_plek(-14.6, -13.5), _uit)
	_achterrij([[-29.0, -8.0, "boerderij", Color(0.45, 0.32, 0.23)], [-0.5, -13.0, "boerderij", Color(0.47, 0.35, 0.25)], [18.5, -13.0, "boerderij", Color(0.45, 0.30, 0.22)], [29.0, -9.0, "laag", Color(0.48, 0.36, 0.26)]])
	for x: float in [-7.9, 10.3]:
		Gebouwen.brug(_plek(x, 4.9), 4.8, _uit)
	for p: Array in [[-3.0, 7.9, 4], [1.6, 8.0, -7], [-13.0, 8.2, 12], [-16.5, 14.4, -6], [15.2, 8.3, -10], [12.5, 14.6, 8], [-7.8, -3.0, 86]]:
		Gebouwen.punter(_plek(p[0], p[1], p[2], -0.28), [Color(0.36, 0.23, 0.15), Color(0.27, 0.30, 0.25), Color(0.42, 0.28, 0.18)][int(absf(p[0])) % 3])
	boom = Vector3(6.9, 0, 3.6)
	boom_hoogte = 6.0
	Plein.kerstboom(_plek(6.9, 3.6), 6.0, _uit, _rng)
	_hinder(6.9, 3.6, 1.9)
	for p: Array in [[-19.6, 4.6, 2.8], [21.5, 5.4, 3.0], [-24.5, 5.0, 4.2]]:
		Plein.kerstboom(_plek(p[0], p[1]), p[2], _uit, _rng, false)
		_hinder(p[0], p[1], 1.0)
	for p: Array in [[-11.4, 3.0], [12.9, 5.6], [8.0, -3.4], [-22.5, 13.8]]:
		Plein.kale_boom(_plek(p[0], p[1]), _rng)
		_hinder(p[0], p[1], 0.35)
	var t := _plek(18.6, 4.0, -18)
	t.scale = Vector3.ONE * 1.15
	Plein.koek_en_zopie(t, _uit)
	_hinder(18.6, 4.0, 1.9)
	_verhaal.kraam = t
	_verhaal.koopman = _pop("sta", t.to_global(Vector3(0, 0, 0.4)), t.to_global(Vector3(0, 0, 5)), {"soort": "vrouw", "jas": Color(0.22, 0.28, 0.40), "hoed": "kapje", "sjaal": Color(0.55, 0.16, 0.12)})
	Plein.sneeuwpop(_plek(-16.6, 4.6, 12))
	_hinder(-16.6, 4.6, 0.8)
	for p: Array in [[-13.2, 4.6], [16.0, 5.6], [-0.9, 1.4]]:
		Plein.lantaarn(_plek(p[0], p[1]), true)
		_hinder(p[0], p[1], 0.25)
	# wie waar woont: elk eiland zijn eigen mensen
	var links := Rect2(-20.5, 1.3, 9.6, 4.6)
	var midden := Rect2(-5.4, 1.3, 13.0, 5.0)
	var rechts := Rect2(13.2, 2.0, 8.6, 4.2)
	for p: Array in [[-15.5, 5.6, -16.6, 4.6], [-12.4, 5.6, -10, 12], [-18.0, 3.0, -18.0, 0], [5.0, 5.8, 6.9, 3.6], [-4.6, 5.8, -6, 12], [0.5, 1.7, 0.5, -1], [17.8, 6.0, 18.6, 4.0], [14.4, 5.8, 10, 12], [15.0, 2.4, 15, 0]]:
		_kijkplek(p[0], p[1], p[2], p[3])
	_wandelaars(5, links)
	_wandelaars(4, midden)
	_wandelaars(5, rechts)
	_kinderen(6, Vector3(1.0, 0, 4.6), midden)
	_verhaal.gevecht = Vector3(1.0, 0, 4.4)
	_verhaal.praatplek = Vector3(1.0, 0, 4.9)
	_schaatsers(8, Vector3(0.0, -0.3, 11.2), 14.5, 2.5)
	for x: float in [-7.6, 10.6]:                              # iemand die vanaf de brug staat te kijken
		_pop("kijk", Vector3(x, 1.33, 5.2), Vector3(x + 1.5, 0, 14), _kleding(int(x) + 11))


## Kerstmarkt: vakwerkhuizen rond een kathedraal, met een draaimolen en een kerstpiramide.
func _bouw_kerstmarkt() -> void:
	Streken.vakwerk(_plek(-27.4, 3.0, 24), {"breedte": 5.0, "muur": Color(0.70, 0.55, 0.36), "zaad": 1}, _uit)
	Streken.vakwerk(_plek(-22.2, 0.4, 12), {"breedte": 5.4, "muur": Color(0.78, 0.71, 0.56), "winkel": Color(0.50, 0.12, 0.09), "zaad": 2}, _uit)
	Streken.vakwerk(_plek(-16.6, -0.9, 5), {"breedte": 5.0, "muur": Color(0.66, 0.36, 0.24), "dak": Color(0.36, 0.17, 0.12), "zaad": 3}, _uit)
	Streken.vakwerk(_plek(-11.2, -1.5, 1), {"breedte": 5.6, "muur": Color(0.76, 0.62, 0.36), "hout": Color(0.30, 0.10, 0.06), "winkel": Color(0.14, 0.30, 0.20), "zaad": 4}, _uit)
	_wijzers = Streken.kathedraal(_plek(-4.7, -2.4), _uit)
	Streken.vakwerk(_plek(5.6, -1.5, -1), {"breedte": 5.2, "muur": Color(0.78, 0.74, 0.64), "winkel": Color(0.18, 0.26, 0.42), "zaad": 5}, _uit)
	Streken.vakwerk(_plek(11.2, -1.1, -5), {"breedte": 5.0, "muur": Color(0.62, 0.44, 0.30), "zaad": 6}, _uit)
	Streken.vakwerk(_plek(16.6, -0.4, -12), {"breedte": 5.4, "muur": Color(0.78, 0.70, 0.52), "hout": Color(0.14, 0.17, 0.13), "winkel": Color(0.50, 0.12, 0.09), "zaad": 7}, _uit)
	Streken.vakwerk(_plek(22.2, 1.2, -24), {"breedte": 5.0, "muur": Color(0.68, 0.40, 0.28), "zaad": 8}, _uit)
	_achterrij([[-24.0, -9.0, "vakwerk", Color(0.62, 0.46, 0.32)], [-17.5, -11.5, "vakwerk", Color(0.70, 0.62, 0.48)], [-11.0, -12.5, "vakwerk", Color(0.60, 0.34, 0.24)], [6.4, -12.5, "vakwerk", Color(0.62, 0.42, 0.30)], [13.0, -11.5, "vakwerk", Color(0.70, 0.60, 0.44)], [20.5, -9.5, "vakwerk", Color(0.62, 0.42, 0.30)]])
	Streken.draaimolen(_plek(0.0, 7.6), _uit)
	_hinder(0.0, 7.6, 3.3)
	Streken.piramide(_plek(17.4, 9.0), _uit)
	_hinder(17.4, 9.0, 2.1)
	for p: Array in [[-2.4, 13.4, 0.0, 7.6], [2.4, 13.6, 0.0, 7.6], [-7.4, 8.0, 0.0, 7.6], [7.4, 8.4, 0.0, 7.6], [15.0, 10.6, 17.4, 9.0], [16.4, 12.0, 17.4, 9.0]]:
		_kijkplek(p[0], p[1], p[2], p[3])
	for z: float in [3.6, 8.2, 12.6]:                          # lichtjes over het marktstraatje
		var x := 9.2 + (z - 3.6) * 0.14
		Huis.slinger(_uit, self, Vector3(-x, 4.0, z), Vector3(-3.2, 5.2, z - 0.4), 0.6, 0.36, Color(1.0, 0.76, 0.40))
		Huis.slinger(_uit, self, Vector3(-3.2, 5.2, z - 0.4), Vector3(3.2, 5.2, z - 0.4), 0.3, 0.36, Color(1.0, 0.76, 0.40))
		Huis.slinger(_uit, self, Vector3(3.2, 5.2, z - 0.4), Vector3(x, 4.0, z), 0.6, 0.36, Color(1.0, 0.76, 0.40))
	_plein(true, {                                             # twee rijen huisjes naar de kathedraal, de draaimolen ertussen
		"boom": [-17.8, 7.6, 8.6], "kramen": [[-10.2, 3.6, 44.0, 0], [-11.0, 8.2, 56.0, 2], [-11.8, 12.8, 68.0, 1], [10.2, 3.6, -44.0, 3], [11.0, 8.2, -56.0, 4], [11.8, 12.8, -68.0, 5]], "bij": 5,
		"orgel": [], "pomp": [], "vijver": [], "kaal": [[-21.0, 13.6], [21.6, 13.8]],
		"sparren": [[-2.7, 0.0, 2.4], [2.7, 0.0, 2.4], [20.8, 5.0, 3.6], [-16.4, 14.2, 2.4], [15.8, 14.8, 2.4]],
		"palen": [[-7.8, 5.9], [7.8, 5.9], [-8.4, 10.6], [8.4, 10.6], [-14.6, 11.8], [14.2, 6.0]], "slingers": [4],
		"spul": [["ton", 14.6, 2.4], ["bank", -14.4, 3.6], ["kist", 9.4, 1.0], ["houtstapel", -9.4, 0.9]],
		"koor": [5.6, 0.4], "kinderen": [0.0, 14.4], "gevecht": [3.6, 15.0], "praat": [-1.2, 13.6], "pop": [-5.4, 14.6],
	})


## Lapland: blokhutten en een houten kapel onder het noorderlicht, met een iglo en rendieren.
func _bouw_lapland() -> void:
	Streken.blokhut(_plek(-24.2, 3.2, 28), {"breedte": 6.0, "zaad": 1}, _uit)
	Streken.blokhut(_plek(-16.8, -0.3, 11), {"breedte": 6.2, "hout": Color(0.50, 0.31, 0.17), "deur": Color(0.14, 0.27, 0.32), "zaad": 2}, _uit)
	Streken.blokhut(_plek(-9.2, -1.6, 3), {"breedte": 5.6, "zaad": 3}, _uit)
	Streken.blokhut(_plek(2.2, -1.8, -2), {"breedte": 5.6, "hout": Color(0.40, 0.25, 0.14), "deur": Color(0.14, 0.30, 0.18), "zaad": 4}, _uit)
	Streken.staafkerk(_plek(9.0, -1.8, -6), {"hout": Color(0.42, 0.26, 0.14), "zaad": 5}, _uit)
	Streken.blokhut(_plek(18.0, 0.2, -18), {"breedte": 6.0, "hout": Color(0.47, 0.29, 0.16), "zaad": 6}, _uit)
	Streken.blokhut(_plek(24.0, 4.4, -36), {"breedte": 5.6, "zaad": 7}, _uit)
	_achterrij([[-20.0, -10.0, "blokhut", Color(0.38, 0.24, 0.14)], [-4.0, -12.0, "blokhut", Color(0.42, 0.26, 0.15)], [19.0, -11.0, "blokhut", Color(0.38, 0.24, 0.14)]])
	Streken.iglo(_plek(14.6, 11.6, -24), _uit)
	_hinder(14.6, 11.6, 2.4)
	_hinder(13.6, 13.8, 1.0)
	_kampvuur(Vector3(0, 0, 8.2))
	_rendierwei(Vector3(-15.0, 0, 10.6), Vector2(5.6, 3.3), [[-3.2, 0.6, 60.0], [-1.0, -1.4, -40.0], [0.8, 0.9, 130.0], [2.9, -0.6, 200.0], [-3.6, -1.2, 100.0], [3.4, 1.3, -70.0]])
	for p: Array in [[10.8, 13.6, 14.2, 12.4], [11.6, 10.0, 14.6, 11.6], [-13.0, 14.8, -14.6, 11.0], [-17.0, 14.8, -15.0, 11.0], [-13.6, 6.2, -14.0, 10.0]]:
		_kijkplek(p[0], p[1], p[2], p[3])
	_plein(true, {                                             # iedereen om het vuur, de boom rechts achter en maar twee huisjes
		"boom": [11.8, 4.6, 7.8], "kramen": [[-6.4, 1.8, 6.0, 0], [6.0, 1.5, -6.0, 3]], "bij": 0,
		"orgel": [], "pomp": [], "vijver": [], "kaal": [[21.6, 14.6]],
		"sparren": [[-19.8, 5.4, 3.4], [-10.4, 0.6, 2.4], [19.6, 8.6, 4.4], [18.2, 14.4, 2.6], [15.8, 2.6, 3.4], [-21.8, 13.6, 4.0], [-9.0, 15.4, 1.8]],
		"palen": [[-9.2, 5.6], [8.8, 11.4], [3.2, 1.2], [-7.6, 13.4], [17.6, 6.0]], "slingers": [2],
		"spul": [["houtstapel", 8.4, 0.9], ["houtstapel", -11.6, 4.2], ["ton", -3.4, 1.0], ["kist", 8.6, 2.0]],
		"koor": [0.0, -0.1], "kinderen": [0.6, 14.6], "gevecht": [2.6, 15.0], "praat": [-0.2, 14.6], "pop": [-6.0, 15.0],
	})


## Kampvuur met boomstammen eromheen; de vlammen, de gloed en de mensen op de stammen zijn live.
func _kampvuur(m: Vector3) -> void:
	Streken.kampvuur(_plek(m.x, m.z), _uit)
	_hinder(m.x, m.z, 3.1)
	var i := 0
	for a: float in [0.35, 1.25, 2.79, 3.80, 4.71, 5.62]:      # aan de voorkant blijft het vuur in het zicht
		var p := m + Vector3(cos(a) * 2.45, 0, sin(a) * 2.35)
		var hoek := rad_to_deg(atan2(m.x - p.x, m.z - p.z))
		if a != 1.25:
			Streken.zitstam(_plek(p.x, p.z, hoek), 1.9)
			for x: float in ([-0.45, 0.45] if i % 2 == 0 else [0.1]):
				var n := _plek(p.x, p.z, hoek)
				var zit := n.to_global(Vector3(x, 0.02, 0.02))
				n.queue_free()
				var wie := _kleding(_verhaal.kampvuur.size() * 3 + 2, _verhaal.kampvuur.size() in [1, 4])
				if wie["soort"] == "kind":
					zit.y = 0.26
				_verhaal.kampvuur.append(_pop("zit", zit, m, wie))
		i += 1


## Omheinde wei met rendieren; dieren: [x, z, draai] vanaf het midden.
func _rendierwei(m: Vector3, r: Vector2, dieren: Array) -> void:
	var b := Bouwer.new()
	var ring := []
	for i in 17:
		var a := i * TAU / 16 + 0.2
		ring.append(m + Vector3(cos(a) * r.x, 0, sin(a) * r.y))
	Streken.stamhek(b, ring)
	b.blok(Vector3(1.5, 0.4, 0.5), m + Vector3(0.6, 0.35, -r.y + 0.8), Bouwer.HOUT)        # ruif met hooi
	b.bol(0.5, m + Vector3(0.6, 0.6, -r.y + 0.8), [Color(0.55, 0.42, 0.20), Bouwer.RIET, false], Vector3(1.4, 0.6, 0.5))
	b.klaar(self)
	for d: Array in dieren:
		var n := _plek(m.x + float(d[0]), m.z + float(d[1]), d[2])
		n.set_meta("live", true)
		Streken.rendier(n, _uit)
	for k in 5:
		_hinder(m.x + (k - 2) / 2.0 * (r.x - r.y), m.z, r.y + 0.15)


## Victoriaans Engeland: rijtjeshuizen met erkers, winkels, een muziektent en een rode brievenbus.
func _bouw_victoriaans() -> void:
	Streken.rijtjeshuis(_plek(-25.0, 2.6, 22), {"breedte": 5.4, "zaad": 1}, _uit)
	Streken.rijtjeshuis(_plek(-19.6, 0.2, 9), {"breedte": 5.4, "muur": Color(0.72, 0.67, 0.57), "pleister": true, "deur": Color(0.45, 0.08, 0.06), "links": false, "zaad": 2}, _uit)
	Gebouwen.winkelpand(_plek(-14.0, -0.8, 4), {"breedte": 5.0, "muur": Color(0.46, 0.25, 0.17), "pui": Color(0.09, 0.24, 0.16), "zaad": 23}, _uit)
	Gebouwen.winkelpand(_plek(-8.9, -1.1, 1), {"breedte": 4.8, "muur": Color(0.50, 0.28, 0.19), "pui": Color(0.36, 0.08, 0.06), "zaad": 24}, _uit)
	_wijzers = Streken.engelse_kerk(_plek(-6.6, -11.0), _uit)
	Streken.rijtjeshuis(_plek(-3.9, -1.2), {"breedte": 5.2, "muur": Color(0.40, 0.21, 0.15), "zaad": 5}, _uit)
	Streken.rijtjeshuis(_plek(1.5, -1.2), {"breedte": 5.2, "muur": Color(0.70, 0.65, 0.56), "pleister": true, "links": false, "deur": Color(0.12, 0.20, 0.36), "zaad": 6}, _uit)
	Gebouwen.winkelpand(_plek(6.9, -1.1, -2), {"breedte": 5.2, "muur": Color(0.44, 0.24, 0.17), "pui": Color(0.13, 0.18, 0.32), "zaad": 27}, _uit)
	Streken.rijtjeshuis(_plek(12.3, -0.9, -6), {"breedte": 5.4, "muur": Color(0.46, 0.25, 0.17), "deur": Color(0.45, 0.08, 0.06), "zaad": 8}, _uit)
	Streken.rijtjeshuis(_plek(17.9, -0.1, -13), {"breedte": 5.4, "muur": Color(0.60, 0.50, 0.38), "links": false, "zaad": 9}, _uit)
	Streken.rijtjeshuis(_plek(23.4, 1.6, -26), {"breedte": 5.4, "zaad": 10}, _uit)
	_achterrij([[-21.0, -10.0, "rij", Color(0.40, 0.22, 0.16)], [9.0, -12.0, "rij", Color(0.42, 0.23, 0.16)], [17.0, -11.0, "rij", Color(0.40, 0.22, 0.15)]])
	Streken.muziektent(_plek(0.0, 8.7), _uit)
	var b := Bouwer.new()
	for s: float in [-1.0, 1.0]:                               # parkje: hek, haagjes, bomen en bankjes links en rechts van de tent
		var lijn := []
		for i in 13:
			var a := lerpf(-1.25, 1.25, i / 12.0)
			lijn.append(Vector3(s * (6.6 + cos(a) * 3.4), 0, 8.8 + sin(a) * 3.3))
		lijn.push_front(Vector3(s * 3.3, 0, 5.62))
		lijn.append(Vector3(s * 3.3, 0, 11.98))
		Streken.parkhek(b, lijn)
		Streken.haag(b, Vector3(s * 3.5, 0, 6.3), Vector3(s * 7.0, 0, 6.3))
		Streken.haag(b, Vector3(s * 3.5, 0, 11.2), Vector3(s * 7.0, 0, 11.2))
		Plein.kale_boom(_plek(s * 8.5, 7.6), _rng)
		Plein.kerstboom(_plek(s * 8.7, 10.2), 2.2, _uit, _rng, false)
		Huis.spullen(b, "bank", Vector3(s * 5.4, 0, 7.6), _rng)
		for x: float in [4.4, 6.6, 7.4]:
			_hinder(s * x, 8.8, 3.1)
		var wie := _pop("zit", Vector3(s * 5.4 + 0.25, 0.10, 7.65), Vector3(s * 5.4, 0, 14), _kleding(3 + int(s)))
		wie.set_meta("bankje", true)
	b.klaar(self)
	_hinder(0.0, 8.7, 3.0)
	Streken.brievenbus(_plek(13.8, 14.0, -8))
	_hinder(13.8, 14.0, 0.5)
	var kar := _plek(-12.4, 2.7, 14)
	Streken.kastanjekar(kar, _uit)
	_hinder(-12.4, 2.7, 1.3)
	for p: Array in [[-1.6, 14.4, 0, 8.7], [2.0, 14.6, 0, 8.7], [-12.9, 5.0, -12.4, 2.7], [13.8, 15.2, 13.8, 14.0]]:
		_kijkplek(p[0], p[1], p[2], p[3])
	_plein(false, {                                            # de slee rijdt door de straat om het park heen
		"boom": [-17.0, 7.8, 9.4], "kramen": [[16.6, 4.8, -30.0, 3], [17.6, 10.2, -58.0, 1]], "bij": 0,
		"orgel": [-14.0, 14.2, 50.0], "pomp": [], "vijver": [], "kaal": [[-21.0, 13.0], [21.0, 14.6]],
		"sparren": [[-7.9, 0.5, 2.2], [10.6, 0.6, 2.2], [21.4, 7.6, 3.2]],
		"palen": [[-13.2, 5.4], [13.0, 6.6], [-10.0, 14.2], [10.4, 14.2], [-2.6, 2.4], [8.6, 2.6]], "slingers": [0],
		"spul": [["bank", 1.0, 1.0], ["bank", -5.4, 0.9], ["kist", 19.6, 6.4], ["ton", 14.0, 1.9]],
		"koor": [5.0, 0.2], "kinderen": [2.0, 14.8], "gevecht": [4.6, 15.1], "praat": [-1.0, 14.9], "pop": [-4.6, 15.1],
	})


## Peperkoekdorp: huizen van koek met glazuur, zuurstokken en lolly's.
func _bouw_peperkoek() -> void:
	Streken.peperkoek(_plek(-24.6, 3.0, 26), {"breedte": 5.4, "zaad": 1}, _uit)
	Streken.peperkoek(_plek(-18.4, 0.0, 11), {"breedte": 5.6, "koek": Color(0.54, 0.30, 0.13), "deur": Color(0.14, 0.34, 0.18), "zaad": 2}, _uit)
	Streken.peperkoek(_plek(-12.0, -1.3, 4), {"breedte": 5.2, "hoogte": 4.2, "zaad": 3}, _uit)
	_wijzers = _peperkerk(_plek(-6.0, -2.0))
	Streken.peperkoek(_plek(-0.6, -1.8), {"breedte": 5.0, "koek": Color(0.52, 0.28, 0.12), "zaad": 4}, _uit)
	Streken.peperkoek(_plek(5.2, -1.5, -2), {"breedte": 5.6, "hoogte": 4.0, "deur": Color(0.44, 0.08, 0.12), "zaad": 5}, _uit)
	Streken.peperkoek(_plek(11.6, -1.0, -7), {"breedte": 5.4, "koek": Color(0.56, 0.32, 0.15), "zaad": 6}, _uit)
	Streken.peperkoek(_plek(17.8, 0.2, -16), {"breedte": 5.4, "hoogte": 4.1, "deur": Color(0.16, 0.24, 0.42), "zaad": 7}, _uit)
	Streken.peperkoek(_plek(23.8, 3.2, -30), {"breedte": 5.2, "zaad": 8}, _uit)
	_achterrij([[-21.0, -9.5, "peperkoek", Color(0.44, 0.24, 0.11)], [-13.0, -11.5, "peperkoek", Color(0.48, 0.26, 0.12)], [3.0, -12.5, "peperkoek", Color(0.44, 0.24, 0.11)], [11.0, -12.0, "peperkoek", Color(0.50, 0.28, 0.13)], [19.0, -10.0, "peperkoek", Color(0.44, 0.24, 0.11)]])
	var b := Bouwer.new()
	var i := 0
	for p: Array in [[-20.4, 9.6, 2.6], [5.6, 0.8, 1.9], [21.6, 13.4, 2.6], [-10.6, 15.8, 1.5], [15.6, 1.2, 2.2], [-19.6, 14.4, 2.0]]:
		Streken.lolly(b, Vector3(p[0], 0, p[1]), p[2], 0.55, Streken.SNOEP[i % 5])
		_hinder(p[0], p[1], 0.35)
		i += 1
	_snoeppad(b)
	for k in 26:                                               # dropjes in de sneeuw
		var q := Vector3(_rng.randf_range(-22, 22), 0.1, _rng.randf_range(15.5, 18.5))
		b.bol(_rng.randf_range(0.14, 0.24), q, [Streken.SNOEP[k % 5], 0, true])
	b.klaar(self)
	Streken.zuurstokpoort(_plek(-1.3, 2.9, 12), 2.6)
	_hinder(-2.6, 3.2, 0.4)
	_hinder(0.0, 2.6, 0.4)
	_plein(false, {                                            # slingerpad van snoep naar het kerkje, boom linksachter
		"boom": [-12.2, 6.6, 9.4], "kramen": [[8.4, 2.8, -8.0, 0], [13.4, 3.4, -16.0, 1], [18.4, 4.8, -30.0, 5]], "bij": 0,
		"orgel": [], "pomp": [], "zopie": [20.0, 9.6, -50.0], "kaal": [[22.4, 6.0]],
		"sparren": [[-7.6, 0.6, 2.2], [22.6, 12.4, 3.6], [-22.6, 8.0, 4.0], [11.0, 0.8, 2.0]],
		"palen": [[-4.4, 5.6], [-4.0, 11.6], [5.4, 7.6], [6.4, 13.2], [-18.6, 12.6], [15.6, 7.2]], "slingers": [0],
		"spul": [["bank", 5.8, 9.4], ["kist", 6.0, 2.0], ["mand", 11.0, 4.8], ["ton", -15.6, 1.4]],
		"koor": [2.8, 0.1], "kinderen": [-5.4, 14.6], "gevecht": [-6.0, 14.8], "praat": [-4.6, 9.0], "pop": [-14.8, 14.6],
	})


## Slingerpad van platte snoepjes met dropjes langs de rand en om en om een zuurstok.
func _snoeppad(b: Bouwer) -> void:
	var lijn := Curve3D.new()
	var punten := [Vector3(1.6, 0, 18.5), Vector3(2.6, 0, 14.0), Vector3(-0.9, 0, 10.4), Vector3(2.0, 0, 6.8), Vector3(-1.2, 0, 3.0), Vector3(-4.0, 0, -0.6)]
	for i in punten.size():
		var raak: Vector3 = (punten[mini(i + 1, punten.size() - 1)] - punten[maxi(i - 1, 0)]) * 0.17
		if i in [1, 2, 3, 4]:
			raak = Vector3(0, 0, -1.7)
		lijn.add_point(punten[i], -raak, raak)
	var s := 0.0
	var k := 0
	while s < lijn.get_baked_length() - 0.3:
		var p := lijn.sample_baked(s)
		var v := (lijn.sample_baked(s + 0.2) - p).normalized()
		var dwars := Vector3(v.z, 0, -v.x)
		for j in 3:                                            # tegels: ronde zuurtjes, om en om verschoven
			var q := p + dwars * ((j - 1) * 0.64)
			b.cil(0.31, 0.27, 0.11, q + Vector3(0, 0.03, 0), [Streken._lichter(Streken.SNOEP[[0, 5, 1, 5, 2, 5, 4, 5][k % 8]], 1.15), 0, false], 14)
			b.cil(0.12, 0.10, 0.03, q + Vector3(0, 0.13, 0), Streken.GLAZUUR, 10)
		for kant: float in [-1.0, 1.0]:
			b.bol(0.17, p + dwars * kant * 1.18 + Vector3(0, 0.08, 0), Streken.GLAZUUR if k % 2 else [Streken.SNOEP[0], 0, false], Vector3(1, 0.8, 1))
		if k % 5 == 2 and s < 16.5 and s > 2.5:
			var kant := 1.0 if (k / 5) % 2 == 0 else -1.0
			var q := p + dwars * kant * 1.62
			Streken.zuurstok(b, q, 2.1, 0.13, -0.3 * kant * signf(dwars.x))
			_hinder(q.x, q.z, 0.3)
		s += 0.52
		k += 1


## Kerkje van koek met een spitse toren.
func _peperkerk(n: Node3D) -> Dictionary:
	var b := Bouwer.new()
	var koek := [Color(0.70, 0.38, 0.17), 0, false]
	b.blok(Vector3(3.6, 9.4, 3.6), Vector3(1.8, 4.7, -1.8), koek)
	for y: float in [3.4, 9.4]:
		b.blok(Vector3(3.9, 0.24, 3.9), Vector3(1.8, y, -1.8), Streken.GLAZUUR)
	b.cil(2.8, 0.05, 5.8, Vector3(1.8, 9.5, -1.8), [Color(0.52, 0.09, 0.08), Bouwer.PANNEN, false], 4, Vector3(0, PI / 4, 0))
	for i in 13:
		b.bol(0.17, Vector3(-0.1 + i * 0.317, 9.45 - 0.08 * (i % 2), 0.12), Streken.GLAZUUR, Vector3(1, 1.4, 0.8))
	for s: float in [-1.0, 1.0]:
		b.balk(Vector3(1.8 + s * 1.98, 9.55, 0.18), Vector3(1.8, 15.2, -1.8), 0.15, Bouwer.VERS, 0.05)
		for i in 8:
			b.bol(0.14, Vector3(1.8 + s * 1.98, 9.7, 0.25).lerp(Vector3(1.8, 15.2, -1.7), i / 8.0), [Streken.SNOEP[i % 5], Bouwer.METAAL, false])
		Streken.zuurstok(b, Vector3(1.8 + s * 1.85, 0, 0.1), 9.2, 0.17)
	b.bol(0.34, Vector3(1.8, 15.5, -1.8), [Color(0.70, 0.06, 0.05), Bouwer.METAAL, false])
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	Huis.boograam(n, b, Vector3(1.8, 3.9, 0), 0.95, 1.9, _uit, rng)
	b.plaat(Huis.boog(1.9, 2.9), 0.12, Vector3(0.85, 0, 0.08), Streken.GLAZUUR)
	b.plaat(Huis.boog(1.5, 2.6), 0.1, Vector3(1.05, 0, 0.14), [Color(0.30, 0.12, 0.06), Bouwer.PLANKEN, false])
	_uit["deuren"].append(n.to_global(Vector3(1.8, 0, 0.5)))
	var w := Gebouwen._wijzerplaat(n, b, Vector3(1.8, 7.5, 0.02), 0.95)
	b.klaar(n)
	_uit["gevels"].append([n, Vector3(1.8, 7.2, 2.4), 4.0])
	return w


## De Noordpool: de werkplaats van de Kerstman met elfenhuisjes, cadeaus en rendieren.
func _bouw_noordpool() -> void:
	Streken.elfenhuis(_plek(-24.6, 3.6, 30), {"zaad": 1}, _uit)
	Streken.elfenhuis(_plek(-20.0, 0.8, 16), {"dak": Color(0.52, 0.10, 0.07), "muur": Color(0.66, 0.58, 0.44), "zaad": 2}, _uit)
	Streken.elfenhuis(_plek(-14.9, -0.8, 7), {"breedte": 4.6, "dak": Color(0.16, 0.26, 0.42), "deur": Color(0.14, 0.32, 0.18), "zaad": 3}, _uit)
	_wijzers = Streken.werkplaats(_plek(-9.2, -2.2), _uit)
	Streken.elfenhuis(_plek(5.6, -1.4, -2), {"breedte": 4.6, "zaad": 4}, _uit)
	Streken.elfenhuis(_plek(11.0, -1.0, -7), {"dak": Color(0.52, 0.10, 0.07), "muur": Color(0.70, 0.62, 0.48), "deur": Color(0.14, 0.32, 0.18), "zaad": 5}, _uit)
	Streken.elfenhuis(_plek(16.2, 0.0, -16), {"breedte": 4.4, "dak": Color(0.40, 0.26, 0.10), "zaad": 6}, _uit)
	Streken.elfenhuis(_plek(21.4, 2.2, -28), {"zaad": 7}, _uit)
	_achterrij([[-21.0, -9.0, "elf", Color(0.44, 0.10, 0.07)], [-15.0, -11.0, "elf", Color(0.14, 0.30, 0.17)], [7.0, -11.5, "elf", Color(0.16, 0.24, 0.38)], [13.0, -11.5, "elf", Color(0.44, 0.10, 0.07)], [20.0, -9.0, "elf", Color(0.14, 0.30, 0.17)]])
	var b := Bouwer.new()
	for p: Array in [[-20.6, 6.4], [21.6, 8.4], [-10.6, 1.8], [8.0, 1.6]]:
		Streken.zuurstok(b, Vector3(p[0], 0, p[1]), 2.4, 0.17)
		_hinder(p[0], p[1], 0.35)
	Streken.poolpaal(_plek(-1.4, 6.4), _uit)
	_hinder(-1.4, 6.4, 1.2)
	# de slee van de Kerstman vooraan, met twee span rendieren en Rudolf voorop
	var span := _plek(7.0, 13.5, -86.0)
	Streken.kerstslee(span)
	for d: Array in [[0.55, 4.0], [-0.55, 4.0], [0.55, 6.5], [-0.55, 6.5], [0.0, 8.9]]:
		var n := Node3D.new()
		n.position = Vector3(d[0], 0, d[1])
		n.set_meta("live", true)
		span.add_child(n)
		Streken.rendier(n, _uit, d[1] > 8.0)
	var man := _pop("zit", span.to_global(Vector3(0, 1.05, -0.35)), span.to_global(Vector3(0, 0, 9)), {"soort": "man", "hoed": "muts", "jas": Color(0.62, 0.05, 0.04), "broek": Color(0.55, 0.05, 0.04), "sjaal": Color(0.90, 0.88, 0.84), "muts": Color(0.64, 0.05, 0.04)})
	man.scale *= 1.25
	var tuig := Bouwer.new()
	for x: float in [-0.22, 0.22]:
		tuig.balk(Vector3(x, 0.95, 2.2), Vector3(x * 0.5, 0.95, 8.4), 0.03, [Color(0.30, 0.12, 0.07), 0, false])
	for z: float in [4.0, 6.5]:
		for x: float in [-0.55, 0.55]:
			tuig.cil(0.345, 0.345, 0.10, Vector3(x, 1.08, z - 0.1), [Color(0.55, 0.08, 0.06), 0, false], 14, Vector3(PI / 2, 0, 0))
			tuig.bol(0.06, Vector3(x, 1.44, z - 0.05), Bouwer.GOUD)
	tuig.klaar(span)
	for k in 6:
		var q := span.to_global(Vector3(0, 0, -1.0 + k * 2.0))
		_hinder(q.x, q.z, 1.3)
	b.klaar(self)
	for p: Array in [[-0.1, 6.9, 8, 4], [-2.6, 5.9, 6, 5], [9.9, 14.9, 8, 7], [14.2, 6.8, 7, 10], [7.4, 6.0, 9, 6]]:
		Streken.cadeaus(_plek(p[0], p[1]), p[2], p[3])
		_hinder(p[0], p[1], 0.9)
	for p: Array in [[1.6, 11.0, 2.0, 13.4], [-2.6, 11.2, -1.8, 13.8], [6.2, 10.8, 6.6, 13.5]]:
		_kijkplek(p[0], p[1], p[2], p[3])
	_plein(true, {                                             # boom naast de werkplaats, vijver links
		"boom": [10.8, 4.4, 9.4], "kramen": [[-14.8, 3.4, 18.0, 0], [18.4, 6.6, -38.0, 3]], "bij": 1,
		"orgel": [], "pomp": [], "vijver": [-13.6, 12.0], "zopie": [-19.4, 7.4, 48.0], "kaal": [],
		"sparren": [[-21.8, 11.6, 3.6], [21.6, 11.0, 4.0], [7.0, 0.4, 2.0], [-9.0, 15.8, 1.8], [19.0, 15.0, 2.4]],
		"palen": [[-9.6, 5.0], [6.8, 3.0], [4.4, 11.0], [-7.6, 9.8], [15.2, 9.4]], "slingers": [1],
		"spul": [["kist", 13.8, 1.4], ["houtstapel", -11.8, 1.2], ["ton", -17.4, 4.6], ["bank", 5.4, 1.0]],
		"koor": [2.9, 0.0], "kinderen": [14.8, 12.8], "gevecht": [15.0, 12.8], "praat": [2.4, 10.9], "pop": [8.8, 8.9],
	})


## Noors vissersdorp: geverfde houten huizen, een staafkerk en stokvis aan de rekken.
func _bouw_scandinavisch() -> void:
	Streken.houten_huis(_plek(-25.0, 2.8, 24), {"breedte": 6.0, "zaad": 1}, _uit)
	Streken.houten_huis(_plek(-18.2, -0.2, 9), {"breedte": 6.6, "muur": Color(0.66, 0.44, 0.13), "deur": Color(0.42, 0.10, 0.07), "zaad": 2}, _uit)
	Streken.houten_huis(_plek(-10.8, -1.4, 2), {"breedte": 7.0, "muur": Color(0.72, 0.70, 0.63), "verdiepingen": 2, "zaad": 3}, _uit)
	Streken.houten_huis(_plek(-3.0, -1.8), {"breedte": 5.6, "muur": Color(0.48, 0.11, 0.08), "deur": Color(0.70, 0.62, 0.42), "zaad": 4}, _uit)
	Streken.staafkerk(_plek(4.4, -2.0, -3), {"hout": Color(0.25, 0.15, 0.09), "zaad": 5}, _uit)
	Streken.houten_huis(_plek(12.6, -0.9, -9), {"breedte": 6.0, "muur": Color(0.20, 0.32, 0.42), "zaad": 6}, _uit)
	Streken.houten_huis(_plek(19.4, 0.8, -20), {"breedte": 6.2, "muur": Color(0.50, 0.12, 0.08), "zaad": 7}, _uit)
	_achterrij([[-22.0, -9.5, "hout", Color(0.46, 0.11, 0.08)], [-14.0, -12.0, "hout", Color(0.62, 0.42, 0.14)], [-5.0, -12.5, "hout", Color(0.68, 0.66, 0.60)], [14.0, -12.0, "hout", Color(0.48, 0.11, 0.08)], [22.0, -9.0, "hout", Color(0.62, 0.42, 0.14)]])
	Gebouwen.bergen(self, _rng)
	_eilanden(null)
	var b := Bouwer.new()
	for w: Array in [[Vector3(-15, -0.2, 7.4), Vector3(15, -0.2, 7.4)], [Vector3(-15, -0.2, 7.4), Vector3(-15, -0.2, 17.0)], [Vector3(15, -0.2, 7.4), Vector3(15, -0.2, 17.0)]]:
		Gebouwen.wal(b, w[0], w[1], _rng)
	for p: Array in [[-10.6, 7.0], [-6.8, 7.0], [5.8, 7.0], [9.4, 7.0], [13.2, 7.0]]:       # bolders
		b.cil(0.16, 0.2, 0.55, Vector3(p[0], 0, p[1]), Bouwer.ZWART, 10)
		b.kussen(Vector3(0.4, 0.14, 0.4), Vector3(p[0], 0.58, p[1]), Bouwer.VERS, Vector3.ZERO, 0.06)
	for p: Array in [[Vector3(-10.6, 0.45, 7.0), Vector3(-7.6, 0.8, 9.6)], [Vector3(-6.8, 0.45, 7.0), Vector3(-1.9, 0.8, 9.6)], [Vector3(13.2, 0.45, 7.0), Vector3(12.0, 0.9, 9.4)]]:
		for k in 6:                                            # landvasten
			var q: Vector3 = (p[0] as Vector3).lerp(p[1], k / 6.0) - Vector3(0, sin(k / 6.0 * PI) * 0.3, 0)
			var z: Vector3 = (p[0] as Vector3).lerp(p[1], (k + 1) / 6.0) - Vector3(0, sin((k + 1) / 6.0 * PI) * 0.3, 0)
			b.balk(q, z, 0.025, [Color(0.50, 0.42, 0.30), 0, false])
	b.klaar(self)
	_ijsvlakte()
	Streken.steiger(_plek(1.4, 7.2), 7.4, 2.3, 0.34)
	Streken.vissersboot(_plek(-5.0, 10.4, 5, -0.38), Color(0.52, 0.13, 0.09), _uit)
	Streken.vissersboot(_plek(9.0, 10.4, 172, -0.38), Color(0.14, 0.28, 0.40), _uit)
	Gebouwen.punter(_plek(3.9, 12.4, 80, -0.34), Color(0.52, 0.36, 0.18))
	Gebouwen.punter(_plek(-11.4, 13.6, 28, -0.34), Color(0.20, 0.34, 0.28))
	Gebouwen.punter(_plek(-1.0, 13.8, 100, -0.34), Color(0.46, 0.14, 0.10))
	Streken.vuurtoren(_plek(-17.0, 9.6), _uit)
	_hinder(-17.0, 9.6, 1.7)
	Streken.droogrek(_plek(17.0, 9.0, 70))
	Streken.droogrek(_plek(17.6, 12.4, 74))
	_hinder(17.0, 10.0, 2.2)
	Streken.droogrek(_plek(-7.8, 0.9, 4))
	_hinder(-7.8, 0.9, 1.4)
	for p: Array in [[-8.6, 6.4, -6, 12], [-0.6, 6.4, -2, 12], [3.6, 6.4, 5, 12], [6.6, 6.4, 9, 12], [12.6, 6.4, 10, 12], [-14.0, 6.2, -17, 9.6], [2.6, 1.6, 2.6, -2], [-10.0, 2.6, -8, 0]]:
		_kijkplek(p[0], p[1], p[2], p[3])
	for p: Array in [[0.6, 11.2, -4.0, 11.0, 5], [2.0, 13.8, 3.4, 20.0, 9]]:                # op de steiger
		_pop("kijk", Vector3(p[0], 0.40, p[1]), Vector3(p[2], 0, p[3]), _kleding(p[4]))
	_pop("kijk", Vector3(-3.6, 0.42, 10.7), Vector3(1.0, 0, 11.4), _kleding(4))
	_pop("kijk", Vector3(8.2, 0.42, 10.8), Vector3(6.0, 0, 16.0), _kleding(7))
	_plein(true, {                                             # smalle kade, met de haven ervoor
		"boom": [11.0, 3.4, 6.8], "kramen": [[-12.6, 2.8, 8.0, 0], [-3.2, 2.2, 0.0, 2]], "bij": 1,
		"orgel": [], "pomp": [], "vijver": [], "kaal": [],
		"sparren": [[-18.6, 4.8, 3.2], [18.4, 4.8, 3.4], [4.0, 0.2, 2.0], [-19.6, 13.4, 3.0], [19.6, 15.0, 2.6]],
		"palen": [[-9.4, 5.4], [0.2, 5.6], [8.0, 5.6], [-15.9, 6.6], [15.9, 6.8], [-15.9, 13.0]], "slingers": [2],
		"spul": [["ton", 14.4, 5.6], ["kist", -15.4, 4.4], ["mand", -0.6, 1.8], ["kist", 16.2, 14.2], ["ton", -16.6, 12.2]],
		"koor": [2.4, -0.2], "gebied": Rect2(-19.5, 0.9, 39.0, 5.7), "kinderen": [4.4, 4.6], "gevecht": [4.4, 4.7], "praat": [-0.6, 5.2], "pop": [], "sneeuwpop": [[17.4, 6.2, -20.0]],
	})


## Hendrick Avercamp: een Hollandse stad aan een bevroren rivier, met tjalken, een ophaalbrug en veel schaatsers.
func _bouw_avercamp() -> void:
	var b := Bouwer.new()
	_eilanden(b)
	for i in 70:
		var rx := _rng.randf_range(-21, 21)
		var hoog := _rng.randf_range(0.6, 1.2)
		if absf(rx - 14.0) > 2.0:
			b.balk(Vector3(rx, 0, 15.5), Vector3(rx + _rng.randf_range(-0.2, 0.2), hoog, 15.5), 0.018, [Color(0.48, 0.38, 0.22), 0, false])
			b.bol(0.05, Vector3(rx, hoog, 15.5), [Color(0.35, 0.22, 0.13), 0, false], Vector3(0.7, 2.6, 0.7))
	b.klaar(self)
	_ijsvlakte()
	_wieken = Huis.molen(_plek(-21.6, 1.0, 20), _uit)
	var rij := [["trap", 4.4, 2, Color(0.46, 0.21, 0.15)], ["hals", 4.0, 2, Color(0.40, 0.24, 0.17)], ["", 0.0, 0, Color.BLACK], ["klok", 4.2, 2, Color(0.52, 0.27, 0.18)], ["trap", 4.6, 1, Color(0.42, 0.20, 0.15)], ["tuit", 3.8, 2, Color(0.55, 0.34, 0.22)], ["trap", 4.4, 2, Color(0.48, 0.23, 0.16)], ["hals", 4.2, 1, Color(0.38, 0.22, 0.16)]]
	var x := -17.4
	for i in rij.size():
		var r: Array = rij[i]
		if r[0] == "":
			_wijzers = Huis.kerk(_plek(x + 0.1, -3.0), _uit)
			x += 11.5
			continue
		var plan := {"soort": r[0], "breedte": r[1], "verdiepingen": r[2], "muur": r[3], "deur": [Color(0.14, 0.27, 0.20), Color(0.42, 0.12, 0.09), Color(0.16, 0.22, 0.34)][i % 3], "zaad": 60 + i}
		if i % 3 == 0:
			plan["winkel"] = [Color(0.50, 0.13, 0.10), Color(0.16, 0.30, 0.21)][i % 2]
		Huis.pand(_plek(x, -2.0 + maxf(0.0, x - 12.0) * 0.12, -maxf(0.0, x - 10.0) * 0.8), plan, _uit)
		x += float(r[1]) + 0.05
	_achterrij([[-20.0, -10.0, "trap", Color(0.42, 0.24, 0.18)], [-14.0, -11.5, "klok", Color(0.44, 0.26, 0.19)], [7.0, -11.5, "hals", Color(0.42, 0.24, 0.18)], [13.0, -11.0, "trap", Color(0.46, 0.28, 0.20)], [20.0, -10.0, "laag", Color(0.55, 0.48, 0.38)]])
	Streken.ophaalbrug(_plek(14.0, 16.0), 10.8)
	Streken.tjalk(_plek(-13.4, 7.7, 4, -0.35), Color(0.34, 0.20, 0.12))
	Streken.tjalk(_plek(5.6, 7.5, -5, -0.35), Color(0.24, 0.24, 0.20))
	Gebouwen.punter(_plek(-3.0, 7.0, 6, -0.28), Color(0.36, 0.23, 0.15))
	Gebouwen.punter(_plek(18.6, 13.6, 20, -0.28), Color(0.27, 0.30, 0.25))
	boom = Vector3(0.6, 0, 2.6)
	boom_hoogte = 5.6
	Plein.kerstboom(_plek(0.6, 2.6), 5.6, _uit, _rng)
	_hinder(0.6, 2.6, 1.7)
	for p: Array in [[-17.6, 4.4], [-7.4, 4.8], [10.4, 4.6], [19.4, 4.4], [-20.6, 16.9], [20.6, 17.0]]:
		Plein.kale_boom(_plek(p[0], p[1]), _rng)
		_hinder(p[0], p[1], 0.35)
	var t := _plek(-11.6, 3.0, 8)
	t.scale = Vector3.ONE * 1.15
	Plein.koek_en_zopie(t, _uit)
	_hinder(-11.6, 3.0, 1.9)
	_verhaal.kraam = t
	_verhaal.koopman = _pop("sta", t.to_global(Vector3(0, 0, 0.4)), t.to_global(Vector3(0, 0, 5)), {"soort": "vrouw", "jas": Color(0.22, 0.28, 0.40), "hoed": "kapje", "sjaal": Color(0.55, 0.16, 0.12)})
	for p: Array in [[-14.8, 4.6], [-4.2, 4.6], [5.4, 4.6], [16.8, 3.6]]:
		var paal := _plek(p[0], p[1])
		lantaarns.append(paal)
		Plein.lantaarn(paal, true)
		_hinder(p[0], p[1], 0.25)
	for q: float in [-14.8, 5.4]:
		Huis.slinger(_uit, self, Vector3(q, 3.7, 4.6), Vector3(q + 10.6, 3.7, 4.6), 0.6, 0.36, Color(1.0, 0.76, 0.40))
	for p: Array in [[-9.0, 5.0, -9, 12], [-6.0, 5.0, -5, 12], [-2.4, 5.0, 0, 12], [3.0, 5.0, 3, 12], [7.6, 5.0, 8, 12], [11.8, 4.8, 12, 12], [-13.6, 5.2, -14, 12], [-3.0, 1.0, -3, -2], [4.4, 1.2, 0.6, 2.6], [8.6, 1.0, 8.6, -2], [-8.0, 2.0, -11.6, 3.0]]:
		_kijkplek(p[0], p[1], p[2], p[3])
	var kade := Rect2(-15.0, 0.9, 30.0, 4.2)
	_wandelaars(12, kade)
	_kinderen(6, Vector3(6.4, 0, 2.8), Rect2(3.0, 0.9, 11.0, 4.2))
	_verhaal.gevecht = Vector3(6.4, 0, 2.8)
	_verhaal.praatplek = Vector3(-5.6, 0, 3.6)
	_schaatsers(14, Vector3(-1.5, -0.3, 11.6), 14.0, 2.7)


## De Kerkstraat in Jaarsveld, vanaf de Lekdijk, in de volgorde van het echt: links de lange rij huizen de diepte in, rechts het
## gele verenigingsgebouw met zijn zaal, dan de kerk en dan de School met den Bijbel. Dieptes zijn ongeveer gehalveerd.
func _bouw_jaarsveld() -> void:
	var rij := func(z: float) -> Node3D: return _plek(-5.4, z, 90, Plein.heuvel(-6.0, z - 3.0) * 0.8)
	Jaarsveld.dorpshuis(rij.call(6.0), {"breedte": 5.0, "pleister": true, "zij": -1, "sneeuw": 0.6, "boven": 1, "deur": Color(0.10, 0.20, 0.30), "zaad": 2}, _uit)
	Jaarsveld.dorpshuis(rij.call(0.9), {"breedte": 4.2, "nok": 6.0, "pleister": true, "muur": Color(0.76, 0.73, 0.66), "dak": Color(0.28, 0.25, 0.24), "boven": 1, "zaad": 3}, _uit)
	Jaarsveld.dorpshuis(rij.call(-3.4), {"breedte": 4.6, "muur": Color(0.44, 0.27, 0.20), "dak": Color(0.30, 0.20, 0.16), "boven": 1, "luik": Color(0.12, 0.27, 0.19), "zaad": 4}, _uit)
	Jaarsveld.lijsthuis(rij.call(-8.2), {"breedte": 6.2, "pleister": true, "zaad": 5}, _uit)
	Huis.laag(rij.call(-14.7), {"breedte": 5.0, "muur": Color(0.48, 0.29, 0.21), "lampjes": false, "deur": Color(0.14, 0.27, 0.20), "luik": Color(0.13, 0.28, 0.19), "zaad": 6}, _uit)
	Huis.laag(rij.call(-20.0), {"breedte": 5.0, "muur": Color(0.74, 0.70, 0.62), "pleister": true, "lampjes": false, "deur": Color(0.35, 0.12, 0.10), "luik": Color(0.13, 0.22, 0.32), "zaad": 7}, _uit)
	Jaarsveld.lijsthuis(rij.call(-26.0), {"breedte": 5.4, "muur": Color(0.50, 0.30, 0.22), "zaad": 8}, _uit)
	Huis.laag(rij.call(-31.8), {"breedte": 6.0, "muur": Color(0.52, 0.32, 0.23), "lampjes": false, "zaad": 9}, _uit)
	var geel := Color(0.88, 0.66, 0.42)
	Jaarsveld.dorpshuis(_plek(0.9, 4.0), {"breedte": 5.2, "diep": 7.0, "hoogte": 3.1, "nok": 5.9, "muur": geel, "dak": Color(0.25, 0.25, 0.28), "zonder_deur": true, "zij": -1, "sneeuw": 0.8, "zaad": 11}, _uit)
	Jaarsveld.zaal(_plek(6.1, 1.2), 5.2, geel, _uit)
	_wijzers = Jaarsveld.kerk(_plek(2.7, -15.8), _uit)
	Jaarsveld.school(_plek(14.9, -9.2, -8), _uit)
	Jaarsveld.dorpshuis(_plek(0.9, -30.5, -90, 0.2), {"breedte": 5.0, "diep": 6.0, "muur": Color(0.48, 0.28, 0.21), "zij": 1, "zaad": 13}, _uit)
	Huis.laag(_plek(-5.4, -39.0, 0, 2.6), {"breedte": 6.4, "muur": Color(0.58, 0.52, 0.42), "pleister": true, "lampjes": false, "zaad": 17}, _uit)
	_achterrij([[-21.5, -7.5, "laag", Color(0.45, 0.27, 0.20)], [-24.0, -17.0, "laag", Color(0.62, 0.56, 0.46)], [-31.0, -9.0, "laag", Color(0.50, 0.30, 0.22)]])
	for h: Array in [[2.0, 3.0, 1.5], [-11.4, 3.6, 2.8], [-9.2, 3.4, 2.9], [-7.8, 3.5, 2.8], [3.5, 1.6, 2.8], [3.5, -0.6, 2.6], [8.6, -1.5, 2.9], [6.6, -1.5, 2.9], [17.6, -11.4, 2.9], [22.6, -10.6, 3.0]]:
		_hinder(h[0], h[1], h[2])
	var b := Bouwer.new()
	Streken.haag(b, Vector3(-13.2, 0, 7.2), Vector3(-6.2, 0, 7.2))         # tuintje van het eerste huis
	Streken.parkhek(b, [Vector3(15.6, 0, -5.8), Vector3(19.6, 0, -5.3)])
	Streken.parkhek(b, [Vector3(21.6, 0, -5.0), Vector3(25.6, 0, -4.4)])     # hek van de school
	Streken.haag(b, Vector3(0.9, 0, -20.0), Vector3(0.9, 0, -28.0))         # langs het schoolplein aan de straat
	b.klaar(self)
	for x: float in [-12.4, -10.4, -8.4, -6.8]:
		_hinder(x, 7.2, 0.7)
	Jaarsveld.dijk(self, -3.0, 13.9, _uit, _rng)
	for z: float in [1.6, -5.2, -10.8, -17.0, -23.0]:                       # lichtjes boven de straat, van gevel tot gevel of paal
		Huis.slinger(_uit, self, Vector3(-5.3, 4.2, z), Vector3(0.9 if z > -3.0 or z < -11.0 else 0.6, 4.2, z), 0.5, 0.33, Color(1.0, 0.76, 0.40))
	for z: float in [-5.2, -10.8, -17.0, -23.0]:                             # lantaarns langs de straat dragen de slingers
		var lp := _plek(0.7, z)
		lantaarns.append(lp)
		Plein.lantaarn(lp, false)
	for z: float in [4.0, -2.0, -7.0, -12.0, -18.0]:
		_kijkplek(-4.2, z, -6.0, z - 0.5)
	_plein(false, {                                            # de slee rijdt door de straat en om het verenigingsgebouw heen
		"boom": [-17.0, 5.0, 9.0], "kramen": [[18.0, 6.2, -14.0, 0], [21.6, 1.6, -30.0, 1], [-15.0, 11.2, 28.0, 2]], "bij": 0,
		"orgel": [13.4, 11.2, -26.0], "pomp": [-8.6, 9.2], "vijver": [], "kaal": [[9.4, -11.4], [12.6, -11.8], [-14.6, -3.4], [-19.2, -1.6], [22.8, 5.4]],
		"sparren": [[16.8, -0.4, 2.4], [-13.9, 0.6, 2.2], [-22.6, 1.0, 3.2]],
		"palen": [[-4.7, 7.6], [15.8, 8.9], [-4.7, -4.6], [7.4, 9.0], [-11.4, 9.4], [-4.7, -14.0]], "slingers": [4],
		"spul": [["bank", -10.6, 8.2], ["houtstapel", -13.7, 4.4], ["kruiwagen", -13.4, 2.4], ["mand", -12.7, 11.6], ["ton", 20.6, 5.6]],
		"koor": [8.8, 3.0], "gebied": Rect2(-19.5, 1.0, 40.5, 11.8), "kinderen": [1.6, 10.8], "gevecht": [1.6, 10.6], "praat": [3.6, 9.6], "pop": [-7.4, 11.6],
		"sneeuwpop": [[9.9, 11.4, -12.0]],
	})
	var tel: int = _verhaal.wandelaars.size()
	_wandelaars(2, Rect2(-5.0, -20.0, 1.5, 26.0))              # deze vier blijven in de straat en doen niet mee in de verhalen
	_wandelaars(2, Rect2(-5.0, -19.0, 1.4, 25.0))
	_verhaal.wandelaars.resize(tel)
	var paal := _plek(6.4, 15.0, 0, 0.6)                      # de grote lantaarn boven aan de dijk
	paal.scale = Vector3.ONE * 1.35
	lantaarns.append(paal)
	Plein.lantaarn(paal, false)


## De dubbele gracht rond het verdwenen kasteel van Jaarsveld: jachthuis en rieten schuur, de boogbrug, Huis te Jaarsveld,
## een theekoepel op een eilandje en de dorpskerk erachter. Iedereen schaatst.
func _bouw_slotgracht() -> void:
	var b := Bouwer.new()
	_eilanden(null)
	for w: Array in [[-28, 4.6, 6, 4.6], [6, 4.6, 6, -14], [11, 1.6, 28, 1.6], [11, 1.6, 11, -14], [13, 10.7, 21.6, 10.7], [13, 6.3, 21.6, 6.3], [13, 6.3, 13, 10.7], [21.6, 6.3, 21.6, 10.7], [-28, 15.4, 28, 15.4]]:
		Gebouwen.wal(b, Vector3(w[0], -0.2, w[1]), Vector3(w[2], -0.2, w[3]), _rng)
	for i in 110:                                              # riet langs de oever vooraan en om het eilandje
		var rx := _rng.randf_range(-21, 21)
		var rz := 15.3
		if i > 80:
			rx = _rng.randf_range(12.7, 21.9)
			rz = 6.0 if i % 3 else 10.95
		elif absf(rx + 1.5) < 5.0:
			continue
		var hoog := _rng.randf_range(0.6, 1.25)
		b.balk(Vector3(rx, -0.2, rz), Vector3(rx + _rng.randf_range(-0.25, 0.25), hoog, rz), 0.018, [Color(0.48, 0.38, 0.22), 0, false])
		b.bol(0.05, Vector3(rx, hoog, rz), [Color(0.35, 0.22, 0.13), 0, false], Vector3(0.7, 2.6, 0.7))
	Streken.parkhek(b, [Vector3(1.2, 0, -4.6), Vector3(5.4, 0, -4.6)])
	Streken.haag(b, Vector3(23.4, 0, 0.6), Vector3(12.6, 0, 0.6))
	b.klaar(self)
	_ijsvlakte()
	Jaarsveld.rietschuur(_plek(-20.6, -2.4, 4), _uit)
	Jaarsveld.jachthuis(_plek(-4.6, -2.2), _uit)
	Jaarsveld.herenhuis(_plek(12.6, -3.2, -4), _uit)
	_wijzers = Jaarsveld.kerk(_plek(-12.6, -11.4, 0, 0.3), _uit)
	Jaarsveld.boogbrug(_plek(8.5, -1.6), 7.4, 2.6, _uit)
	Jaarsveld.plankbrug(_plek(8.5, -8.4), 6.6)
	var koepel := _plek(17.5, 8.5)
	koepel.scale = Vector3.ONE * 0.86
	Jaarsveld.theekoepel(koepel, _uit)
	Jaarsveld.leilinden(_plek(-20.4, 0.4), 5, 2.1, _uit, _rng)
	Jaarsveld.toegangshek(_plek(12.9, -1.2, 28), _uit)
	_achterrij([[-30.0, -8.0, "laag", Color(0.45, 0.27, 0.20)]])
	Gebouwen.punter(_plek(-13.6, 5.5, 4, -0.28), Color(0.36, 0.23, 0.15))
	Gebouwen.punter(_plek(8.4, 3.0, 68, -0.28), Color(0.27, 0.30, 0.25))
	boom = Vector3(-10.0, 0, 0.8)
	boom_hoogte = 6.8
	Plein.kerstboom(_plek(boom.x, boom.z), boom_hoogte, _uit, _rng)
	_hinder(boom.x, boom.z, 2.0)
	for p: Array in [[14.4, 8.6, 2.0], [5.0, -2.6, 2.2], [25.0, -0.6, 3.4]]:
		Plein.kerstboom(_plek(p[0], p[1]), p[2], _uit, _rng, false)
		_hinder(p[0], p[1], 0.8)
	for p: Array in [[3.2, -6.6], [13.6, -11.5], [24.6, -4.6], [-23.0, 2.2], [-19.8, 16.8], [20.8, 16.6]]:
		var kb := _plek(p[0], p[1])
		kb.scale = Vector3.ONE * (1.5 if p[1] < -4.0 else 1.0)
		Plein.kale_boom(kb, _rng)
		_hinder(p[0], p[1], 0.4)
	var t := _plek(-15.4, 2.2, 6)
	t.scale = Vector3.ONE * 1.15
	Plein.koek_en_zopie(t, _uit)
	_hinder(-15.4, 2.2, 1.9)
	_verhaal.kraam = t
	_verhaal.koopman = _pop("sta", t.to_global(Vector3(0, 0, 0.4)), t.to_global(Vector3(0, 0, 5)), {"soort": "vrouw", "jas": Color(0.22, 0.28, 0.40), "hoed": "kapje", "sjaal": Color(0.55, 0.16, 0.12)})
	Plein.sneeuwpop(_plek(-19.6, 3.4, 14))
	_hinder(-19.6, 3.4, 0.8)
	for p: Array in [[-12.4, 4.0], [-6.2, 4.0], [5.2, 4.0], [11.8, 1.0], [-18.0, 4.0]]:
		var paal := _plek(p[0], p[1])
		if p[0] < 6.0:                                         # die bij het herenhuis brandt altijd: de opsteker blijft aan zijn kant
			lantaarns.append(paal)
		Plein.lantaarn(paal, true)
		_hinder(p[0], p[1], 0.25)
	Huis.slinger(_uit, self, Vector3(-12.4, 3.7, 4.0), Vector3(-6.2, 3.7, 4.0), 0.5, 0.36, Color(1.0, 0.76, 0.40))
	Huis.slinger(_uit, self, Vector3(-6.2, 3.7, 4.0), Vector3(5.2, 3.7, 4.0), 0.8, 0.36, Color(1.0, 0.76, 0.40))
	for h: Array in [[-6.0, -3.4, 2.2], [-1.7, -4.4, 2.9], [0.0, -4.0, 2.4]]:
		_hinder(h[0], h[1], h[2])
	for p: Array in [[-16.6, 3.9, -16, 12], [-13.8, 4.0, -12, 12], [-9.0, 4.0, -8, 12], [-7.6, 2.2, -10, 0.8], [-4.4, 3.9, -4, 12], [-1.0, 3.9, 0, 12], [1.8, 3.9, 3, 12], [4.0, 3.4, 8, 12], [-12.8, 2.6, -15.4, 2.2], [-3.2, 0.2, -3.4, -2], [14.6, -0.8, 17, 8], [18.4, -0.9, 18.4, -4], [21.6, -0.8, 17, 8], [16.4, -0.6, 17, 8]]:
		_kijkplek(p[0], p[1], p[2], p[3])
	var kade := Rect2(-19.0, -0.6, 24.4, 4.7)
	_wandelaars(11, kade)
	_wandelaars(4, Rect2(14.0, -1.6, 9.0, 1.4))
	_verhaal.wandelaars.resize(_verhaal.wandelaars.size() - 3)        # die bij het herenhuis blijven daar
	_kinderen(6, Vector3(-1.6, 0, 2.6), kade)
	_koor(Vector3(2.8, 0, -0.2))
	_verhaal.gevecht = Vector3(-1.4, 0, 2.7)
	_verhaal.praatplek = Vector3(-4.2, 0, 3.0)
	_schaatsers(11, Vector3(-5.0, -0.3, 10.2), 14.5, 4.0)
	for i in 4:                                                # deze rijden een rondje om de theekoepel
		var p := _pop("schaats", Vector3(17, 0, 8.5), Vector3.INF, _kleding(i * 5 + 2, i == 2))
		p.vijver = [Vector3(17.3, -0.3, 8.5), 7.6, 5.0]
		p.begin_op_ijs(i * TAU / 4 + 0.4, 0.95)
	_pop("kijk", Vector3(8.0, 1.05, -1.2), Vector3(3, 0, 12), _kleding(11))      # op de brug
	_pop("kijk", Vector3(9.0, 1.05, -1.2), Vector3(12, 0, 12), _kleding(6))


## Het Domplein vanaf de zuidkant: links de Domtoren, dan het gat waar het schip in 1674 omwaaide (daar staat de kerstboom),
## dan het transept en het koor van de Domkerk en rechts het Academiegebouw met Jan van Nassau ervoor.
func _bouw_domplein() -> void:
	var dom := _plek(-11.6, -2.6)
	dom.scale = Vector3.ONE * 0.97                             # zo past het kruis er nog net op
	_wijzers = Utrecht.domtoren(dom, _uit)
	Utrecht.domkerk(_plek(0.6, -4.4), _uit)
	Utrecht.academiegebouw(_plek(16.8, -3.6), _uit)
	Huis.pand(_plek(-24.4, 0.6, 10), {"soort": "klok", "breedte": 4.6, "verdiepingen": 2, "muur": Color(0.46, 0.23, 0.17), "deur": Color(0.14, 0.24, 0.19), "zaad": 71}, _uit)
	Huis.pand(_plek(-19.5, -0.6, 4), {"soort": "hals", "breedte": 4.4, "verdiepingen": 2, "muur": Color(0.52, 0.30, 0.21), "deur": Color(0.35, 0.12, 0.10), "winkel": Color(0.17, 0.31, 0.22), "zaad": 72}, _uit)
	_achterrij([[-20.0, -11.0, "trap", Color(0.44, 0.26, 0.19)], [-8.0, -12.0, "hals", Color(0.48, 0.30, 0.22)], [-3.6, -12.4, "trap", Color(0.42, 0.24, 0.18)], [23.0, -11.0, "klok", Color(0.46, 0.28, 0.20)]])
	var jan := _plek(8.6, 3.4, -8)
	jan.scale = Vector3.ONE * 1.15
	Utrecht.jan_van_nassau(jan)
	_hinder(8.6, 3.4, 1.6)
	Utrecht.runensteen(_plek(-8.0, 1.0, 14))
	_hinder(-8.0, 1.0, 1.1)
	_kijkplek(7.2, 5.0, 8.6, 3.4)
	_kijkplek(-7.2, 2.6, -8.0, 1.0)
	_plein(false, {
		"boom": [-3.6, 1.0, 9.0], "kramen": [[-18.4, 4.8, 26.0, 0], [-13.4, 3.4, 8.0, 3], [13.4, 4.4, -10.0, 2], [18.8, 6.4, -34.0, 4]], "bij": 0,
		"orgel": [15.6, 12.4, -40.0], "pomp": [], "vijver": [], "kaal": [[-7.6, -4.6], [-15.6, 0.4], [-20.8, 12.8], [21.4, 13.4]],
		"sparren": [[-22.4, 6.8, 3.0], [22.6, 9.6, 3.2], [0.0, 0.0, 2.0], [6.2, -0.6, 2.0]],
		"palen": [[-10.4, 4.6], [1.6, 4.2], [11.0, 5.4], [-15.4, 8.6], [15.0, 8.0], [-14.0, 14.4]], "slingers": [0, 1],
		"spul": [["bank", 5.4, 1.6], ["bank", -15.8, 11.4], ["kist", -21.0, 3.4], ["mand", 16.2, 3.2], ["ton", 21.0, 4.6]],
		"koor": [3.2, -1.0], "kinderen": [-2.6, 9.2], "gevecht": [-1.4, 9.6], "praat": [4.2, 9.4], "pop": [-6.4, 9.6],
	})


## De Neude: links de cafégevels met lichtjes en de Domtoren erachter, rechts het oude hoofdpostkantoor. In het echt staan die
## aan verschillende kanten van het plein. De haas op zijn rots staat in het midden; de ijsbaan is verzonnen.
func _bouw_neude() -> void:
	Utrecht.boogpand(_plek(-23.0, 0.6, 8), _uit)
	var x := -17.5
	for c: Dictionary in [
		{"breedte": 4.4, "hoogte": 5.9, "muur": Color(0.52, 0.10, 0.08), "pui": Color(0.70, 0.66, 0.56), "zeil": Color(0.16, 0.24, 0.42), "zaad": 81},
		{"breedte": 4.6, "hoogte": 7.0, "soort": "punt", "muur": Color(0.50, 0.08, 0.07), "pui": Color(0.36, 0.07, 0.06), "zeil": Color(0.16, 0.24, 0.42), "zaad": 82},
		{"breedte": 4.8, "hoogte": 7.8, "muur": Color(0.45, 0.10, 0.08), "pui": Color(0.08, 0.17, 0.13), "zeil": Color(0.12, 0.27, 0.19), "zaad": 83},
		{"breedte": 5.0, "hoogte": 6.6, "muur": Color(0.36, 0.22, 0.16), "pui": Color(0.76, 0.73, 0.65), "zeil": Color(0.62, 0.57, 0.48), "deur": Color(0.40, 0.08, 0.07), "zaad": 84}]:
		Utrecht.cafe(_plek(x, -1.0), c, _uit)
		x += float(c["breedte"]) + 0.05
	_wijzers = Utrecht.domtoren(_plek(-3.2, -15.0, 0, 0.4), _uit)
	Utrecht.postkantoor(_plek(2.6, -2.2, -3), _uit)
	Huis.pand(_plek(20.0, -0.6, -14), {"soort": "trap", "breedte": 4.6, "verdiepingen": 2, "muur": Color(0.48, 0.25, 0.18), "deur": Color(0.14, 0.24, 0.19), "winkel": Color(0.50, 0.13, 0.10), "zaad": 85}, _uit)
	_achterrij([[-22.0, -11.0, "trap", Color(0.44, 0.26, 0.19)], [-14.0, -11.5, "hals", Color(0.48, 0.30, 0.22)], [22.5, -11.0, "klok", Color(0.46, 0.28, 0.20)]])
	for p: Array in [[-16.4, 1.9, 2, Color(0.16, 0.24, 0.42)], [-11.8, 2.0, 2, Color(0.50, 0.10, 0.08)], [-3.6, 2.0, 2, Color(0.12, 0.27, 0.19)]]:
		Utrecht.terras(_plek(p[0], p[1]), p[2], p[3], _uit, _rng)
		_hinder(p[0], p[1], 1.0)
		_hinder(p[0] + 2.3, p[1], 1.0)
	Utrecht.haas(_plek(1.7, 3.6, 0))
	_hinder(1.7, 3.6, 1.1)
	_kijkplek(3.4, 4.6, 1.7, 3.6)
	_kijkplek(-0.2, 3.6, 1.7, 3.6)
	for i in 6:                                                # lichtjes kriskras over het plein, van café naar postkantoor
		var a := Vector3(-15.4 + i * 3.2, 6.0, -0.4)
		Huis.slinger(_uit, self, a, a + Vector3(3.2, 0.0, 0.0), 0.5, 0.34, Color(1.0, 0.76, 0.40))
	_plein(false, {
		"boom": [-7.0, 8.0, 8.6], "kramen": [[-20.4, 6.0, 38.0, 0], [7.6, 1.9, 0.0, 3], [14.8, 1.9, -6.0, 5], [19.0, 4.2, -26.0, 1]], "bij": 3,
		"orgel": [-18.0, 12.6, 58.0], "pomp": [], "vijver": [11.8, 11.4], "zopie": [19.0, 9.4, -44.0],
		"kaal": [[-7.2, 1.2], [20.8, 14.6], [-21.6, 9.6]], "sparren": [[8.8, 0.6, 1.9], [12.6, 0.4, 1.9], [22.8, 7.0, 3.4]],
		"palen": [[-15.6, 4.6], [5.0, 3.0], [9.4, 5.4], [16.4, 6.6], [-14.6, 13.6], [6.2, 15.2]], "slingers": [0, 1],
		"spul": [["bank", 6.6, 7.6], ["bank", 12.0, 6.4], ["kist", 17.0, 2.0], ["mand", 4.4, 1.6], ["ton", -21.4, 3.2]],
		"koor": [10.4, 1.4], "kinderen": [1.0, 14.0], "gevecht": [2.6, 13.8], "praat": [4.2, 9.4], "pop": [-3.0, 15.4],
	})


## Het plein. Zonder keuzes is dat het klassieke plein van het Hollandse dorp; elk ander dorp geeft in anders zijn eigen
## plekken op. Een lege lijst ([]) betekent: hier niet. Wat er kan: boom [x, z, hoogte], kramen [[x, z, draai, soort], ...] en
## bij (bij welke kraam de oliebollenrij staat), orgel, pomp, vijver, zopie, kaal (kale bomen), sparren, palen, slingers
## (van welke palen er lichtjes naar de boom gaan), spul, koor, kinderen, gevecht, praat, pop en sneeuwpop.
func _plein(huisjes: bool, anders := {}) -> void:
	var midden := Vector3(baan.x, 0, baan.y)
	var bm: Array = anders.get("boom", [baan.x, 6.6, 9.4])
	if anders.has("boom"):
		midden = Vector3(bm[0], 0, bm[1])
	boom = Vector3(bm[0], 0, bm[1])
	boom_hoogte = bm[2]
	Plein.kerstboom(_plek(boom.x, boom.z), boom_hoogte, _uit, _rng)
	_hinder(boom.x, boom.z, 2.7 * boom_hoogte / 9.4)
	for a: float in [0.6, 1.4, 2.3, 3.3]:
		_kijkplek(boom.x + cos(a) * 4.4, boom.z + 0.2 + sin(a) * 2.7, boom.x, boom.z)
	var kramen: Array = anders.get("kramen", [[-14.6, 4.2, 24.0, 0], [-12.4, 9.6, 52.0, 1], [11.2, 4.0, -14.0, 2], [16.2, 5.0, -26.0, 3]])
	for i in kramen.size():
		var k: Array = kramen[i]
		var waar: Array = WAREN[k[3]]
		var n := _plek(k[0], k[1], k[2])
		n.scale = Vector3.ONE * 1.2
		if huisjes:
			Gebouwen.hut(n, waar[1], _uit, _rng)
		else:
			Plein.kraam(n, waar[0], waar[1], _uit, _rng)
		_hinder(k[0], k[1], 2.0)
		for x: float in [-0.9, 0.9]:
			Poppetje.plekken.append([n.to_global(Vector3(x, 0, 2.2)), n.to_global(Vector3(x, 0, 0))])
		var koopman := _pop("sta", n.to_global(Vector3(0.1, 0, -0.3)), n.to_global(Vector3(0.1, 0, 3)), {"soort": "man", "jas": Color(0.62, 0.57, 0.48), "sjaal": waar[0], "hoed": "pet"})
		if i == int(anders.get("bij", 2)):                     # hier komt de oliebollenrij
			_verhaal.kraam = n
			_verhaal.koopman = koopman
	var og: Array = anders.get("orgel", [-13.6, 14.0, 58.0])
	if not og.is_empty():
		var o := _plek(og[0], og[1], og[2])
		_kruk = Plein.orgel(o, _uit)
		_hinder(og[0], og[1], 1.8)
		_pop("draai", o.to_global(Vector3(2.15, 0, 0.0)), o.to_global(Vector3(1.0, 0, 6)), {"soort": "man", "jas": Color(0.19, 0.22, 0.33), "hoed": "hoge", "sjaal": Color(0.62, 0.47, 0.20)})
		_hinder(o.to_global(Vector3(2.15, 0, 0)).x, o.to_global(Vector3(2.15, 0, 0)).z, 0.5)
		for x: float in [-1.0, 0.4]:
			Poppetje.plekken.append([o.to_global(Vector3(x, 0, 2.7)), o.position])
	var pm: Array = anders.get("pomp", [9.3, 7.9])
	if not pm.is_empty():
		Plein.pomp(_plek(pm[0], pm[1], 20))
		_hinder(pm[0], pm[1], 0.9)
		_kijkplek(pm[0] + 1.1, pm[1] + 0.9, pm[0], pm[1])
	var vv: Array = anders.get("vijver", [13.6, 12.2])
	if not vv.is_empty():
		var v := Vector3(vv[0], 0, vv[1])
		Plein.vijver(_plek(v.x, v.z), 4.6, 2.5, _rng)
		for x: float in [-2.6, 0.0, 2.6]:
			_hinder(v.x + x, v.z, 2.8 - absf(x) * 0.15)
		for x: float in [-2.5, 0.5]:
			_kijkplek(v.x + x, v.z - 3.5, v.x, v.z)
		_schaatsers(6, v, 4.6, 2.5)
		var z: Array = anders.get("zopie", [19.8, 9.2, -40.0])
		var t := _plek(z[0], z[1], z[2])
		t.scale = Vector3.ONE * 1.2
		Plein.koek_en_zopie(t, _uit)
		_hinder(z[0], z[1], 2.0)
		Poppetje.plekken.append([t.to_global(Vector3(0, 0, 2.6)), t.position])
		_pop("sta", t.to_global(Vector3(0, 0, 0.4)), t.to_global(Vector3(0, 0, 5)), {"soort": "vrouw", "jas": Color(0.24, 0.30, 0.42), "hoed": "kapje", "sjaal": Color(0.55, 0.16, 0.12)})
	for p: Array in anders.get("kaal", [[-20.6, 11.0], [20.8, 15.2], [22.4, 4.6]]):
		Plein.kale_boom(_plek(p[0], p[1]), _rng)
		_hinder(p[0], p[1], 0.35)
	for p: Array in anders.get("sparren", [[-19.4, 6.2, 3.2], [-9.6, 0.6, 2.6], [22.6, 12.4, 4.0], [4.6, 0.4, 2.3], [-23.5, 8.5, 4.6]]):
		Plein.kerstboom(_plek(p[0], p[1]), p[2], _uit, _rng, false)
		_hinder(p[0], p[1], float(p[2]) * 0.3)
	var palen: Array = anders.get("palen", [[-9.9, 4.4], [-9.6, 11.9], [8.6, 3.3], [8.0, 11.4], [-17.2, 10.2], [18.8, 6.8]])
	for i in palen.size():
		var paal := _plek(palen[i][0], palen[i][1])
		lantaarns.append(paal)
		Plein.lantaarn(paal, i < 4)
		_hinder(palen[i][0], palen[i][1], 0.25)
	var boomtop := Vector3(boom.x, 6.4 * boom_hoogte / 9.4, boom.z)
	for i: int in anders.get("slingers", [0, 2]):              # lichtslingers naar de grote boom
		var p := Vector3(palen[i][0], 0, palen[i][1])
		Huis.slinger(_uit, self, p + Vector3(0, 3.7, 0), boomtop + (p - midden).normalized() * 0.9, 0.5, 0.36, Color(1.0, 0.76, 0.40))
	var los := Bouwer.new()                                    # klein spul her en der
	for p: Array in anders.get("spul", [["houtstapel", -8.2, 1.4], ["kruiwagen", 9.6, 1.2], ["ton", -17.0, 5.9], ["bank", 7.0, 1.0], ["kist", 13.8, 2.2], ["bank", -6.9, 0.9], ["mand", -10.6, 7.6]]):
		Huis.spullen(los, p[0], Vector3(p[1], 0, p[2]), _rng)
		_hinder(p[1], p[2], 0.6)
	los.klaar(self)
	var ko: Array = anders.get("koor", [1.0, 0.3])
	_koor(Vector3(ko[0], 0, ko[1]))
	var gebied: Rect2 = anders.get("gebied", Rect2())
	_wandelaars(12, gebied)
	var ki: Array = anders.get("kinderen", [-2.0, 13.8])
	_kinderen(6, Vector3(ki[0], 0, ki[1]), gebied)
	var ge: Array = anders.get("gevecht", [2.2, 14.7])
	_verhaal.gevecht = Vector3(ge[0], 0, ge[1])
	var pr: Array = anders.get("praat", [0.6, 12.6])
	_verhaal.praatplek = Vector3(pr[0], 0, pr[1])
	var pp: Array = anders.get("pop", [-7.2, 14.0])
	if not pp.is_empty():
		_verhaal.poppenplek = Vector3(pp[0], 0, pp[1])
		_hinder(pp[0], pp[1], 0.7)
	for p: Array in anders.get("sneeuwpop", []):
		Plein.sneeuwpop(_plek(p[0], p[1], p[2]))
		_hinder(p[0], p[1], 0.8)
	_huisdieren()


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
		mi.set_meta("lampjes", true)
		ouder.add_child(mi)


## Alles wat nooit beweegt: dat rekent render_dorp.py vooraf door.
func stilstaand() -> Array[GeometryInstance3D]:
	var levend: Array = [_wieken, _kruk, _slee, _paard, _sleetje, hond, _verhaal, _wijzers.get("uur"), _wijzers.get("minuut")]
	levend.append_array(_uit["draai"].map(func(d: Array) -> Node3D: return d[0]))
	levend.append_array(_uit["knik"])
	levend.append_array(_glijders.map(func(g: Dictionary) -> Node3D: return g["slee"]))
	var lijst: Array[GeometryInstance3D] = []
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var n: Node = g
		while n != self and not (n is Poppetje) and not n in levend:
			n = n.get_parent()
		if n == self and not g is GPUParticles3D and not g.is_queued_for_deletion():
			lijst.append(g)
	return lijst


func _maak_gevellicht() -> void:
	for r: Dictionary in _uit["ramen"]:
		var aan := 1.0 if r["groot"] or _rng.randf() < 0.8 else 0.0
		r["aan"] = aan
		r["doel"] = aan
		(r["mesh"] as MeshInstance3D).set_instance_shader_parameter("aan", aan)
	for g: Array in _uit["gevels"]:
		var n: Node3D = g[0]
		if n.global_position.z > -5.0:                        # de achterste rij heeft geen lampen nodig
			Huis.lamp(n, g[1] + Vector3(0, 0, 0.5), Color(1.0, 0.62, 0.26), 3.8, 8.0)


func _ramen(delta: float) -> void:
	# af en toe gaat er ergens een raam aan of uit
	if _rng.randf() < delta * 0.12:
		var r: Dictionary = _uit["ramen"][_rng.randi() % _uit["ramen"].size()]
		if not r["groot"]:
			r["doel"] = 1.0 - float(r["doel"])
	for r: Dictionary in _uit["ramen"]:
		if r["aan"] != r["doel"] and not (plaat and plaat.aan and r["vast"]):
			r["aan"] = move_toward(r["aan"], r["doel"], delta * 0.7)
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


func _kleding(i: int, kind := false) -> Dictionary:
	var jassen := [Color(0.46, 0.15, 0.12), Color(0.18, 0.23, 0.34), Color(0.20, 0.29, 0.20), Color(0.42, 0.30, 0.18), Color(0.31, 0.19, 0.25), Color(0.23, 0.31, 0.33), Color(0.55, 0.40, 0.20), Color(0.27, 0.23, 0.20)]
	if thema == "noordpool":                                   # elfen: groen en rood
		jassen = [Color(0.12, 0.34, 0.16), Color(0.50, 0.08, 0.06), Color(0.16, 0.40, 0.20), Color(0.44, 0.10, 0.08), Color(0.10, 0.28, 0.14), Color(0.55, 0.40, 0.16), Color(0.18, 0.38, 0.18), Color(0.50, 0.08, 0.06)]
	var sjaals := [Color(0.55, 0.15, 0.11), Color(0.62, 0.48, 0.21), Color(0.68, 0.63, 0.54), Color(0.26, 0.35, 0.44), Color(0.29, 0.37, 0.23)]
	var soort: String = "kind" if kind else ["man", "vrouw", "vrouw", "man"][i % 4]
	var hoed: String = {"man": ["pet", "muts", "pet"], "vrouw": ["kapje", "muts", "kapje"], "kind": ["muts", "muts", "pet"]}[soort][(i / 4 + i) % 3]
	return {"soort": soort, "hoed": hoed, "jas": jassen[(i * 3) % jassen.size()], "sjaal": sjaals[(i * 2 + 1) % sjaals.size()], "muts": sjaals[(i + 3) % sjaals.size()]}


func _wandelaars(aantal: int, gebied: Rect2) -> void:
	var plekken := Poppetje.plekken.filter(func(p: Array) -> bool: return gebied.size.x <= 0.0 or gebied.grow(0.5).has_point(Vector2(p[0].x, p[0].z)))
	for i in aantal:
		var start: Array = plekken[(i * 5) % plekken.size()]
		var p := _pop("wandel", start[0] + Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.5, 0.5)), start[1], _kleding(i + int(absf(gebied.position.x))))
		p.gebied = gebied
		p.snelheid = _rng.randf_range(0.62, 0.9)
		if i != 2 and i != 4:                                  # die met de slee en de hond doen niet mee
			_verhaal.wandelaars.append(p)
		if i == 2:
			_trekker = p
		elif i == 4:
			_baasje = p


func _kinderen(aantal: int, rond: Vector3, gebied: Rect2) -> void:
	for i in aantal:
		var p := _pop("wandel", rond + Vector3((i - 2.5) * 1.1, 0, _rng.randf_range(-0.7, 0.7)), rond, _kleding(i, true))
		p.gebied = gebied
		p.snelheid = _rng.randf_range(0.9, 1.15)
		_verhaal.kinderen.append(p)
	var m := _pop("wandel", rond + Vector3(2.0, 0, -1.8), rond, {"soort": "man", "hoed": "hoge", "jas": Color(0.17, 0.17, 0.21), "sjaal": Color(0.55, 0.15, 0.11)})
	m.gebied = gebied
	m.snelheid = 0.85
	_verhaal.meneer = m


func _schaatsers(aantal: int, midden: Vector3, rx: float, rz: float) -> void:
	for i in aantal:
		var p := _pop("schaats", midden, Vector3.INF, _kleding(i * 3 + 1, i % 4 == 3))
		p.vijver = [midden, rx, rz]
		p.begin_op_ijs(i * TAU / aantal, 0.55 + 0.17 * (i % 3))
		_verhaal.schaatsers.append(p)


func _koor(voor: Vector3) -> void:
	var d := _pop("dirigeer", voor + Vector3(0, 0, 2.0), voor, {"soort": "man", "jas": Color(0.14, 0.14, 0.17), "hoed": "hoge", "sjaal": Color(0.55, 0.13, 0.10)})
	d.rol = "stil"
	_verhaal.koor.append(d)
	for i in 8:
		var rij := i / 4
		var plek := voor + Vector3(((i % 4) - 1.5) * 1.0 + rij * 0.35, 0, -0.1 - rij * 0.95 + 0.14 * absf((i % 4) - 1.5))
		var p := _pop("zing", plek, voor + Vector3(0, 0, 9.0), {"soort": ["vrouw", "man"][(i + rij) % 2], "hoed": ["muts", "pet"][(i + rij) % 2], "jas": Color(0.42, 0.11, 0.10) if (i + rij) % 2 == 0 else Color(0.17, 0.26, 0.20), "sjaal": Color(0.68, 0.63, 0.54), "muts": Color(0.48, 0.13, 0.10)})
		p.rol = "stil"
		_verhaal.koor.append(p)
	for x: float in [-1.6, 0.0, 1.6]:
		_hinder(voor.x + x, voor.z + 0.3, 1.1)


func _huisdieren() -> void:
	_sleetje = _plek(_trekker.position.x - 1.5, _trekker.position.z)
	var b := Bouwer.new()
	b.blok(Vector3(0.6, 0.07, 1.1), Vector3(0, 0.3, 0), [Color(0.65, 0.4, 0.2), 0, false])
	for x: float in [-0.25, 0.25]:
		b.blok(Vector3(0.06, 0.06, 1.3), Vector3(x, 0.06, 0.05), [Color(0.48, 0.12, 0.09), 0, false])
		b.blok(Vector3(0.05, 0.24, 0.05), Vector3(x, 0.18, 0.35), Bouwer.HOUT)
		b.blok(Vector3(0.05, 0.24, 0.05), Vector3(x, 0.18, -0.35), Bouwer.HOUT)
	b.balk(Vector3(0, 0.3, 0.6), Vector3(0, 0.85, 1.8), 0.02, Bouwer.HOUT)
	b.klaar(_sleetje)
	var kind := Poppetje.new()
	kind.rol = "zit"
	kind.position = Vector3(0, -0.05, -0.1)
	_sleetje.add_child(kind)
	kind.maak({"soort": "kind", "jas": Color(0.58, 0.42, 0.18), "muts": Color(0.24, 0.33, 0.46)}, 5)
	Poppetje.alle.erase(kind)
	hond = _plek(_baasje.position.x + 1.0, _baasje.position.z)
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
	h.cil(0.17, 0.17, 0.07, Vector3(0, 0.62, 0.3), [Color(0.52, 0.10, 0.08), 0, false], 10, Vector3(0.6, 0, 0))
	h.balk(Vector3(0, 0.58, -0.32), Vector3(0, 0.88, -0.52), 0.045, vacht)
	h.klaar(hond)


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


# --- de sleehelling ------------------------------------------------------------------------------

func _maak_glijders() -> void:
	for i in 4:
		var kind := _pop("zit", Vector3.ZERO, Vector3.INF, _kleding(i * 2 + 1, true))
		var s := _plek(0, 0)
		var b := Bouwer.new()
		Streken.sleetje(b, [Color(0.50, 0.10, 0.08), Color(0.16, 0.28, 0.42), Color(0.16, 0.34, 0.20), Color(0.60, 0.42, 0.14)][i])
		b.klaar(s)
		s.set_meta("sleetje", true)
		_glijders.append({"kind": kind, "slee": s, "t": i * 8.5, "baan": [-0.85, 0.05, 0.95, 0.05][i]})


func _op_helling(u: float, v: float) -> Vector3:
	var van: Vector2 = HELLING[0]
	var d: Vector2 = (HELLING[1] as Vector2) - van
	var p := van + d * u + d.orthogonal().normalized() * v
	return Vector3(p.x, Streken.helling_hoogte(p, van, HELLING[1], HELLING[2]) + 0.02, p.y)


## Wie er boven klaarzit om naar beneden te gaan (of er net vanaf suist).
func glijder() -> Node3D:
	var beste: Dictionary = _glijders[0]
	for g: Dictionary in _glijders:
		if absf(float(g["t"]) - 2.0) < absf(float(beste["t"]) - 2.0):
			beste = g
	return beste["kind"]


## Boven wachten (3 s), naar beneden (4,5 s), uitglijden (2 s), en over de zijkant weer omhoog (24 s).
func _glijden(delta: float) -> void:
	for g: Dictionary in _glijders:
		g["t"] = fposmod(float(g["t"]) + delta, 34.0)
		var t: float = g["t"]
		var u := 0.0
		var v: float = g["baan"]
		var kind: Node3D = g["kind"]
		var s: Node3D = g["slee"]
		var omlaag := t < 10.0
		if t < 3.0:
			u = 0.0
		elif t < 7.5:
			u = 0.86 * pow((t - 3.0) / 4.5, 1.7)
		elif t < 10.0:
			var q := (t - 7.5) / 2.5
			u = 0.86 + 0.22 * q * (2.0 - q)
		elif t < 11.5:
			u = 1.08
			v = lerpf(v, 2.1, smoothstep(10.0, 11.5, t))
		elif t < 32.0:
			u = lerpf(1.08, -0.02, (t - 11.5) / 20.5)
			v = 2.1
		else:
			u = -0.02
			v = lerpf(2.1, v, smoothstep(32.0, 34.0, t))
		var p := _op_helling(u, v)
		if omlaag:
			kind.rol = "zit"
			var w := _op_helling(u + 0.05, v) - _op_helling(u - 0.03, v)
			s.position = p
			s.look_at(p - w, Vector3.UP)                       # de voorkant is +z
			kind.transform = s.transform * Transform3D(Basis.from_scale(Vector3.ONE * kind.maat), Vector3(0, 0.05, -0.12))
		else:
			var stap: Vector3 = p - kind.position
			stap.y = 0.0
			kind.rol = "trek"
			kind.position = p
			if stap.length() > 0.0005:
				kind.rotation = Vector3(0, lerp_angle(kind.rotation.y, atan2(stap.x, stap.z), minf(1.0, delta * 6.0)), 0)
			var achter := s.position - p
			achter.y = 0.0
			if achter.length() > 1.25:
				s.position = p + achter.normalized() * 1.25
				var van2 := Vector2(s.position.x, s.position.z)
				s.position.y = Streken.helling_hoogte(van2, HELLING[0], HELLING[1], HELLING[2]) + 0.02
				s.look_at(s.position * 2.0 - p, Vector3.UP)


## De arrenslee (kijkt naar +z) rijdt rondjes over zijn baan.
func _maak_slee() -> void:
	_maak_lijn()
	_slee = Node3D.new()
	add_child(_slee)
	var b := Bouwer.new()
	Streken.arrenslee(b)
	b.klaar(_slee)
	Huis.lamp(_slee, Vector3(0, 1.9, 1.6), Color(1.0, 0.72, 0.38), 2.4, 4.5)
	var zitters := [[-0.3, 1.0, -0.65, "vrouw", "kapje", Color(0.17, 0.29, 0.21)], [0.3, 1.0, -0.65, "man", "hoge", Color(0.17, 0.22, 0.36)], [0.0, 0.92, 0.42, "man", "pet", Color(0.45, 0.28, 0.14)]]
	for z: Array in zitters:
		var p := Poppetje.new()
		p.rol = "zit"
		p.maat = 1.1
		p.position = Vector3(z[0], float(z[1]) - 0.55, z[2])
		_slee.add_child(p)
		p.maak({"soort": z[3], "hoed": z[4], "jas": z[5]}, _rng.randi())
		Poppetje.alle.erase(p)
		voerman = p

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
	var s := 2.75 / maxf(kader.size.y, 0.01)
	model.scale *= s
	var vacht := Color(0.40, 0.21, 0.11)
	var manen := Color(0.075, 0.05, 0.04)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var kleuren := []
		for i in mi.mesh.get_surface_count():
			var naam := mi.mesh.surface_get_material(i).resource_name
			kleuren.append(manen if naam in ["Hair", "Hooves"] else vacht)
		# donkere benen: hoogte in het model, z wijst daar omhoog
		var hoog := mi.get_aabb().end.z
		mi.mesh = Koppen.gladder(mi.mesh, mi.skin, ["Neck2", "Neck3", "Head", "Ear1.L", "Ear2.L", "Ear3.L", "Ear4.L", "Ear1.R", "Ear2.R", "Ear3.R", "Ear4.R"], kleuren,
			func(p: Vector3, k: Color) -> Color: return manen.lerp(k, smoothstep(0.16, 0.36, p.z / hoog)))
		mi.material_override = Bouwer.materiaal()
	var skelet := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var nek := BoneAttachment3D.new()
	nek.bone_name = "Neck1"
	skelet.add_child(nek)
	var kop := MeshInstance3D.new()
	kop.mesh = Koppen.paard(vacht, manen)
	kop.material_override = Bouwer.materiaal()
	nek.add_child(kop)
	kop.global_transform = _paard.global_transform * Transform3D(Basis(Vector3.RIGHT, KOP_KANTEL).scaled(Vector3.ONE * KOP_MAAT), KOP_PLEK)
	if thema in ["lapland", "noordpool"]:                    # hier trekt een rendier de slee
		var gb := Bouwer.new()
		Streken.gewei(gb, Vector3.ZERO, 1.15)
		var g := gb.klaar(nek)
		g.global_transform = _paard.global_transform * Transform3D(Basis(), GEWEI_PLEK)
	var t := Bouwer.new()                                    # dekkleed, haam en belletjes
	t.draai(PackedVector2Array([Vector2(0.47, -0.45), Vector2(0.47, 0.45)]), Vector3(0, 1.42, -0.25), [Color(0.52, 0.10, 0.08), 0, false], 14, false, Vector3(PI / 2, 0, 0))
	for z: float in [-0.7, 0.2]:
		t.draai(PackedVector2Array([Vector2(0.485, -0.04), Vector2(0.485, 0.04)]), Vector3(0, 1.42, z), Bouwer.GOUD, 14, false, Vector3(PI / 2, 0, 0))
	for x: float in [-0.62, 0.62]:
		t.balk(Vector3(x, 1.15, 0.7), Vector3(x, 0.8, -2.6), 0.045, Bouwer.HOUT)
	t.klaar(_paard)
	_paard_speler = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _paard_speler:
		for n in _paard_speler.get_animation_list():
			for wat: String in ["Walk", "Idle_2"]:
				if String(n).ends_with(wat) and not _paard_anim.has(wat):
					_paard_speler.get_animation(n).loop_mode = Animation.LOOP_LINEAR
					_paard_anim[wat] = n


func heeft_slee() -> bool:
	return _slee != null


func slee_staat() -> bool:
	return _slee_snelheid < 0.05


func slee_rijdt(aan: bool) -> void:
	_slee_doel = 1.45 if aan else 0.0
	slee_gaat.emit(aan)


## De baan als lijn: een ovaal, met rechte stukken ertussen als baan_recht groter is dan nul.
func _maak_lijn() -> void:
	_lijn = Curve3D.new()
	for i in 129:
		var t := i * TAU / 128
		if i in [32, 96]:                                      # begin en eind van een recht stuk
			_lijn.add_point(Vector3(baan.x + (baan_recht if i == 32 else -baan_recht), 0, baan.y + sin(t) * baan.w))
			_lijn.add_point(Vector3(baan.x - (baan_recht if i == 32 else -baan_recht), 0, baan.y + sin(t) * baan.w))
		else:
			_lijn.add_point(Vector3(baan.x + cos(t) * baan.z + (baan_recht if i < 32 or i > 96 else -baan_recht), 0, baan.y + sin(t) * baan.w))
	_slee_s = _lijn.get_closest_offset(Vector3(baan.x + cos(2.75) * baan.z - baan_recht, 0, baan.y + sin(2.75) * baan.w))


func _rijd(delta: float) -> void:
	_slee_snelheid = move_toward(_slee_snelheid, _slee_doel, delta * 0.5)
	var rond := _lijn.get_baked_length()
	_slee_s = fposmod(_slee_s + _slee_snelheid * delta, rond)
	for d: Array in [[_slee, 0.0], [_paard, 4.1]]:
		var s := _slee_s + float(d[1])
		var p := _lijn.sample_baked(fposmod(s, rond))
		var v := _lijn.sample_baked(fposmod(s + 0.35, rond)) - _lijn.sample_baked(fposmod(s - 0.35, rond))
		(d[0] as Node3D).position = p
		(d[0] as Node3D).rotation.y = atan2(v.x, v.z)
	if _paard_speler and _paard_anim.has("Walk"):
		var loopt := _slee_snelheid > 0.05
		var wat: String = _paard_anim["Walk"] if loopt else _paard_anim.get("Idle_2", _paard_anim["Walk"])
		if _paard_speler.current_animation != wat:
			_paard_speler.play(wat, 0.5)
		_paard_speler.speed_scale = (_slee_snelheid / 1.65 if loopt else 0.6) * float(Engine.get_meta("tempo", 1.0))
	_slee_hinder[0][0] = Vector2(_slee.position.x, _slee.position.z) if slee_staat() else Vector2(-100, 0)
	_slee_hinder[1][0] = Vector2(_paard.position.x, _paard.position.z) if slee_staat() else Vector2(-100, 0)
	Poppetje.slee = (_slee.position + _paard.position) / 2 if _slee_snelheid > 0.05 else Vector3(-100, 0, 0)
	Poppetje.slee_richting = (_paard.position - _slee.position).normalized()


# --- sneeuw en rook -------- --------------------------------------------------------------------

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
	p.lifetime = 20.0
	p.preprocess = 20.0
	p.visibility_aabb = AABB(Vector3(-40, -20, -30), Vector3(80, 24, 60))
	p.position = Vector3(0, 18, 9)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28, 1.0, 17)
	pm.direction = Vector3(0.1, -1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.2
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
	q.size = Vector2(0.058, 0.058)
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


## Vlammen van het kampvuur, met een paar vonken.
func _maak_vlam(plek: Vector3) -> void:
	for vonk: bool in [false, true]:
		var p := GPUParticles3D.new()
		p.amount = 14 if vonk else 46
		p.lifetime = 2.2 if vonk else 0.95
		p.preprocess = 2.0
		p.position = plek
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.34
		pm.direction = Vector3.UP
		pm.spread = 14.0 if vonk else 5.0
		pm.initial_velocity_min = 0.8
		pm.initial_velocity_max = 1.9 if vonk else 1.6
		pm.gravity = Vector3(0.1, 0.5, 0)
		pm.turbulence_enabled = vonk
		pm.scale_min = 0.6
		pm.scale_max = 1.2
		var krimp := Curve.new()
		krimp.add_point(Vector2(0, 0.7))
		krimp.add_point(Vector2(0.25, 1.0))
		krimp.add_point(Vector2(1, 0.12))
		var kt := CurveTexture.new()
		kt.curve = krimp
		pm.scale_curve = kt
		var verloop := Gradient.new()
		verloop.set_color(0, Color(1.0, 0.72, 0.30, 0.0))
		verloop.add_point(0.12, Color(1.0, 0.62, 0.20, 0.55))
		verloop.add_point(0.55, Color(1.0, 0.30, 0.06, 0.38))
		verloop.set_color(verloop.get_point_count() - 1, Color(0.7, 0.10, 0.02, 0.0))
		var vt := GradientTexture1D.new()
		vt.gradient = verloop
		pm.color_ramp = vt
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.05, 0.05) if vonk else Vector2(0.62, 0.85)
		var m := _deeltjes_mat(Color(2.2, 1.8, 1.4) if vonk else Color(1.5, 1.25, 1.0))
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		q.material = m
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
