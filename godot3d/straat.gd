extends Node3D
## Kerstdorp in 3D (proefversie): een Hollands straatje bij nacht, met sneeuw en licht uit de ramen.
##
## Starten (vanuit de repo):
##   godot --path godot3d -- --venster              in een venster van 1280x720
##   godot --path godot3d -- --foto uitvoer/3d.png  schermafdruk(ken), met --reeks N --elke S
##   godot --path godot3d -- --geen-filter          zonder het geschilderde filter
##   godot --path godot3d -- --demo                 alles 3x zo snel
##   godot --path godot3d -- --camera 2             ander standpunt (1 plein, 2 laag, 3 hoog)
## Toetsen: Escape stopt, F12 bewaart een schermafdruk, 1-3 wisselt het standpunt, F schakelt het filter.

const Huis := preload("res://huis.gd")
const Figuur := preload("res://figuur.gd")
const MAAN := Vector3(0.3, 0.36, -0.88)   # richting van de maan (lucht en maanlicht)
const W := 1280
const H := 720

const STANDPUNTEN := [
	[Vector3(-1.0, 3.6, 25.0), Vector3(-1.5, 6.2, 0.0), 42.0],
	[Vector3(-3.0, 1.6, 10.0), Vector3(2.0, 4.0, 0.0), 55.0],
	[Vector3(0.0, 11.0, 22.0), Vector3(0.0, 2.5, 2.0), 40.0],
]

var _args := {}
var _wortel := ""
var _foto := ""
var _foto_nr := 0
var _klok := 0.0
var _camera: Camera3D
var _filter: CanvasLayer
var _ramen: Array = []       # {mesh, licht (OmniLight3D of null), aan, doel}
var _wieken: Node3D
var _slee: Node3D
var _paard_speler: AnimationPlayer
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2026
	_wortel = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	_args = _lees_args()
	Engine.set_meta("tempo", float(_args.get("tempo", 3.0 if _args.has("demo") else 1.0)))
	_zet_venster()
	_maak_omgeving()
	_maak_grond()
	_maak_straat()
	_maak_kerk(Vector3(-6.0, 0, -14.0))
	_maak_molen(Vector3(15.0, 0, -5.0))
	_maak_boom(Vector3(-7.5, 0, 10.0))
	Figuur.hindernissen = [[Vector2(-7.5, 10.0), 2.7], [Vector2(15.0, -5.0), 7.0]]
	for p in [Vector3(-13.0, 0, 4.2), Vector3(-3.5, 0, 4.2), Vector3(5.5, 0, 4.4)]:
		_maak_lantaarn(p)
		Figuur.hindernissen.append([Vector2(p.x, p.z), 0.3])
	_maak_figuren()
	_maak_slee()
	_maak_sneeuwval()
	_camera = Camera3D.new()
	add_child(_camera)
	_kies_standpunt(int(_args.get("camera", 1)) - 1)
	_filter = _maak_filter()
	_filter.visible = not _args.has("geen-filter")
	_foto = str(_args.get("foto", ""))


func _process(delta: float) -> void:
	_klok += delta
	if _wieken:
		_wieken.rotate_object_local(Vector3.FORWARD, delta * 0.35)
	# af en toe gaat er ergens een raam aan of uit; licht dooft en gloeit langzaam
	if _rng.randf() < delta * 0.35:
		var r: Dictionary = _ramen[_rng.randi() % _ramen.size()]
		r["doel"] = 0.0 if r["doel"] > 0.5 else 1.0
	for r in _ramen:
		var aan: float = move_toward(r["aan"], r["doel"], delta * 1.5)
		r["aan"] = aan
		(r["mesh"] as MeshInstance3D).set_instance_shader_parameter("aan", aan)
		if r["licht"]:
			(r["licht"] as OmniLight3D).light_energy = aan * float(r["sterkte"])
	_rijd(delta * float(Engine.get_meta("tempo", 1.0)))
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
	if _foto != "" or not (event is InputEventKey and event.pressed):
		return
	var k: Key = event.keycode
	if k == KEY_ESCAPE:
		get_tree().quit()
	elif k == KEY_F12:
		_bewaar(_wortel.path_join("uitvoer/3d_%s.png" % Time.get_time_string_from_system().replace(":", "")))
	elif k == KEY_F:
		_filter.visible = not _filter.visible
	elif k >= KEY_1 and k <= KEY_3:
		_kies_standpunt(k - KEY_1)


func _kies_standpunt(nr: int) -> void:
	var s: Array = STANDPUNTEN[clampi(nr, 0, STANDPUNTEN.size() - 1)]
	_camera.position = s[0]
	_camera.look_at_from_position(s[0], s[1])
	_camera.fov = s[2]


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
	env.ambient_light_color = Color(0.32, 0.38, 0.6)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.2, 0.32)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(0.85, 0.88, 1.0)
	env.volumetric_fog_length = 40.0
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.5
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var maan := DirectionalLight3D.new()
	maan.light_color = Color(0.62, 0.7, 1.0)
	maan.light_energy = 0.35
	maan.shadow_enabled = true
	maan.shadow_blur = 1.5
	maan.directional_shadow_max_distance = 60.0
	add_child(maan)
	maan.look_at_from_position(MAAN * 30.0, Vector3.ZERO)


func _maak_grond() -> void:
	var mi := MeshInstance3D.new()
	var vlak := PlaneMesh.new()
	vlak.size = Vector2(160, 120)
	mi.mesh = vlak
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/grond.gdshader")
	mi.material_override = mat
	add_child(mi)


func _maak_straat() -> void:
	var kleuren := [
		Color(0.48, 0.2, 0.14), Color(0.34, 0.15, 0.11), Color(0.55, 0.27, 0.17),
		Color(0.42, 0.24, 0.18), Color(0.6, 0.3, 0.2),
	]
	var plannen := [
		{"soort": "hals", "breedte": 4.2, "verdiepingen": 2, "pleister": true, "muur": Color(0.9, 0.88, 0.82)},
		{"soort": "trap", "breedte": 4.8, "verdiepingen": 3},
		{"soort": "hals", "breedte": 3.9, "verdiepingen": 3},
		{"soort": "lijst", "breedte": 5.0, "verdiepingen": 2, "pleister": true, "muur": Color(0.86, 0.82, 0.72)},
		{"soort": "klok", "breedte": 4.1, "verdiepingen": 2},
		{"soort": "trap", "breedte": 4.4, "verdiepingen": 2},
		{"soort": "tuit", "breedte": 3.8, "verdiepingen": 1, "pleister": true, "muur": Color(0.3, 0.42, 0.34)},
	]
	var deuren := [Color(0.1, 0.25, 0.15), Color(0.45, 0.08, 0.06), Color(0.08, 0.12, 0.25), Color(0.25, 0.14, 0.07)]
	var luiken := [Color(0.1, 0.3, 0.15), Color(0.5, 0.08, 0.06), Color(0.08, 0.16, 0.35)]
	var x := -19.5
	var i := 0
	for p: Dictionary in plannen:
		var plan := p.duplicate()
		plan["zaad"] = 100 + i
		if not plan.has("muur"):
			plan["muur"] = kleuren[i % kleuren.size()]
		plan["deur"] = deuren[i % deuren.size()]
		plan["luik"] = luiken[(i * 2) % luiken.size()]
		var huis := Node3D.new()
		huis.position = Vector3(x, 0, _rng.randf_range(-0.35, 0.2))
		add_child(huis)
		for r: Dictionary in Huis.bouw(huis, plan):
			_voeg_raam_toe(r)
		x += float(plan["breedte"]) + 0.02
		i += 1


func _voeg_raam_toe(r: Dictionary) -> void:
	var aan := 1.0 if _rng.randf() < 0.65 else 0.0
	r["aan"] = aan
	r["doel"] = aan
	r["licht"] = null
	var mi: MeshInstance3D = r["mesh"]
	mi.set_instance_shader_parameter("aan", aan)
	# licht dat uit het raam op de sneeuw en de gevel valt (alleen de grotere ramen)
	if r["groot"] or mi.global_position.y < 9.0:
		var l := OmniLight3D.new()
		l.light_color = r["kleur"]
		var groot: bool = r["groot"]
		r["sterkte"] = 1.8 if groot else 0.7
		l.omni_range = 5.5 if groot else 3.2
		l.omni_attenuation = 1.4
		l.light_volumetric_fog_energy = 0.6
		l.light_energy = aan * float(r["sterkte"])
		l.position = mi.global_position + Vector3(0, -0.2, 0.7)
		add_child(l)
		r["licht"] = l
	_ramen.append(r)


func _maak_kerk(plek: Vector3) -> void:
	var kerk := Node3D.new()
	kerk.position = plek
	add_child(kerk)
	var steen := Huis._mat(Color(0.4, 0.36, 0.32), 0)
	var dak := Huis._mat(Color(0.18, 0.2, 0.24), 2)
	dak.set_shader_parameter("sneeuw_grens", 0.2)
	Huis._blok(kerk, Vector3(5.0, 22.0, 5.0), Vector3(0, 11.0, 0), steen)
	Huis._blok(kerk, Vector3(4.0, 5.0, 4.0), Vector3(0, 24.5, 0), steen)
	var spits := MeshInstance3D.new()
	var kegel := CylinderMesh.new()
	kegel.top_radius = 0.0
	kegel.bottom_radius = 2.9
	kegel.height = 11.0
	kegel.radial_segments = 8
	spits.mesh = kegel
	spits.material_override = dak
	spits.position = Vector3(0, 32.5, 0)
	kerk.add_child(spits)
	Huis._stuk(kerk, Huis._prisma(PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(5, 9), Vector2(0, 15), Vector2(-5, 9)]), 20.0), steen, Vector3(0, 0, -2.5))
	# verlichte wijzerplaat
	var klok := MeshInstance3D.new()
	var schijf := CylinderMesh.new()
	schijf.top_radius = 1.1
	schijf.bottom_radius = 1.1
	schijf.height = 0.1
	klok.mesh = schijf
	klok.rotation_degrees = Vector3(90, 0, 0)
	klok.position = Vector3(0, 18.5, 2.55)
	klok.scale = Vector3(0.6, 1, 0.6)
	var km := StandardMaterial3D.new()
	km.albedo_color = Color(0.95, 0.85, 0.55)
	km.emission_enabled = true
	km.emission = Color(1.0, 0.8, 0.45)
	km.emission_energy_multiplier = 0.5
	klok.material_override = km
	kerk.add_child(klok)
	var spot := SpotLight3D.new()           # schijnwerper op de toren
	spot.light_color = Color(1.0, 0.78, 0.5)
	spot.light_energy = 6.0
	spot.spot_range = 30.0
	spot.spot_angle = 14.0
	spot.light_volumetric_fog_energy = 0.3
	kerk.add_child(spot)
	spot.look_at_from_position(plek + Vector3(0, 6.0, 9.0), plek + Vector3(0, 20.0, 0))


func _maak_molen(plek: Vector3) -> void:
	var molen := Node3D.new()
	molen.position = plek
	molen.rotation_degrees.y = -25
	add_child(molen)
	var heuvel := MeshInstance3D.new()
	var bol := SphereMesh.new()
	bol.radius = 7.0
	bol.height = 4.0
	heuvel.mesh = bol
	heuvel.position = Vector3(0, -0.6, 0)
	heuvel.material_override = Huis._mat(Color(0.85, 0.88, 0.95), 1)
	molen.add_child(heuvel)
	var romp := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.5
	c.bottom_radius = 2.6
	c.height = 9.0
	c.radial_segments = 8
	romp.mesh = c
	romp.position = Vector3(0, 5.5, 0)
	romp.material_override = Huis._mat(Color(0.25, 0.22, 0.2), 3)
	molen.add_child(romp)
	var kap := MeshInstance3D.new()
	var kc := CylinderMesh.new()
	kc.top_radius = 0.2
	kc.bottom_radius = 1.8
	kc.height = 2.0
	kap.mesh = kc
	kap.position = Vector3(0, 11.0, 0)
	kap.material_override = Huis._mat(Color(0.2, 0.18, 0.16), 2)
	molen.add_child(kap)
	_wieken = Node3D.new()
	_wieken.position = Vector3(0, 10.4, 1.9)
	molen.add_child(_wieken)
	var hout := Huis._mat(Color(0.75, 0.7, 0.6), 3)
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.z = i * PI / 2
		_wieken.add_child(arm)
		Huis._blok(arm, Vector3(0.2, 8.0, 0.15), Vector3(0, 4.0, 0), hout)
		Huis._blok(arm, Vector3(1.2, 6.2, 0.05), Vector3(0.7, 4.6, -0.05), Huis._mat(Color(0.45, 0.42, 0.38), 3))
	var raam := OmniLight3D.new()
	raam.light_color = Color(1.0, 0.6, 0.3)
	raam.light_energy = 1.5
	raam.omni_range = 4.0
	raam.position = Vector3(0, 3.0, 2.6)
	molen.add_child(raam)


func _maak_boom(plek: Vector3) -> void:
	var boom := Node3D.new()
	boom.position = plek
	add_child(boom)
	var groen := Huis._mat(Color(0.05, 0.26, 0.13), 1)
	groen.set_shader_parameter("sneeuw_grens", 0.62)
	Huis._blok(boom, Vector3(0.4, 1.2, 0.4), Vector3(0, 0.6, 0), Huis._mat(Color(0.25, 0.15, 0.08), 3))
	var lagen := 7
	var punten: Array[Vector3] = []
	for i in lagen:
		var t := float(i) / (lagen - 1)
		var mi := MeshInstance3D.new()
		mi.mesh = _sparlaag(lerpf(2.7, 0.7, t), lerpf(2.0, 1.3, t), 18, _rng.randf() * TAU)
		mi.material_override = groen
		mi.position = Vector3(0, 1.0 + i * 1.02, 0)
		boom.add_child(mi)
	for j in 140:                       # lampjes in een spiraal
		var t := j / 140.0
		var y := 1.2 + t * 7.0
		var straal := lerpf(2.5, 0.25, t) * 0.92
		var a := t * TAU * 7.0
		punten.append(Vector3(cos(a) * straal, y, sin(a) * straal))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bol := SphereMesh.new()
	bol.radius = 0.055
	bol.height = 0.11
	bol.radial_segments = 8
	bol.rings = 4
	mm.mesh = bol
	mm.instance_count = punten.size()
	var kleuren := [Color(1.0, 0.7, 0.3), Color(1.0, 0.2, 0.15), Color(0.3, 0.5, 1.0), Color(1.0, 0.85, 0.4), Color(0.3, 1.0, 0.4)]
	for k in punten.size():
		mm.set_instance_transform(k, Transform3D(Basis(), punten[k]))
		var kl: Color = kleuren[k % kleuren.size()]
		kl.a = _rng.randf()
		mm.set_instance_color(k, kl)
	var lampjes := MultiMeshInstance3D.new()
	lampjes.multimesh = mm
	var lm := ShaderMaterial.new()
	lm.shader = preload("res://shaders/lampjes.gdshader")
	lampjes.material_override = lm
	boom.add_child(lampjes)
	var ster := MeshInstance3D.new()
	var sb := SphereMesh.new()
	sb.radius = 0.25
	sb.height = 0.5
	ster.mesh = sb
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(4.0, 3.2, 1.6)
	ster.material_override = sm
	ster.position = Vector3(0, 8.6, 0)
	boom.add_child(ster)
	var gloed := OmniLight3D.new()
	gloed.light_color = Color(1.0, 0.75, 0.45)
	gloed.light_energy = 2.0
	gloed.omni_range = 7.0
	gloed.position = Vector3(0, 2.0, 3.2)
	gloed.shadow_enabled = true
	boom.add_child(gloed)


## Een laag van een spar: een kegel met een gekartelde, iets hangende onderrand.
func _sparlaag(straal: float, hoogte: float, takken: int, draai: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0, hoogte, 0)
	var rand: Array[Vector3] = []
	for k in takken * 2:
		var a := draai + k * PI / takken
		var r := straal * (1.0 if k % 2 == 0 else 0.68)
		rand.append(Vector3(cos(a) * r, -0.25 if k % 2 == 0 else 0.15, sin(a) * r))
	for k in rand.size():
		var a := rand[k]
		var b := rand[(k + 1) % rand.size()]
		var n := (b - a).cross(top - a).normalized()
		if n.y < 0:
			n = -n
		Huis._drie(st, top, a, b, n)
		Huis._drie(st, a, b, Vector3(0, 0.2, 0), Vector3.DOWN)
	return st.commit()


# --- dorpelingen en arrenslee -------------------------------------------------------------------

func _model(naam: String) -> String:
	return ProjectSettings.globalize_path("res://modellen/%s.glb" % naam)


func _maak_figuren() -> void:
	var jassen := [Color(0.5, 0.08, 0.07), Color(0.1, 0.2, 0.4), Color(0.15, 0.3, 0.18), Color(0.35, 0.22, 0.12), Color(0.55, 0.45, 0.3)]
	var lijst := [
		["vrouw", 1.68], ["man", 1.8], ["figuur", 1.75], ["vrouw", 1.62], ["man", 1.75],
		["figuur", 1.15], ["vrouw", 1.7], ["figuur", 1.8],
	]
	var i := 0
	for d: Array in lijst:
		var f := Figuur.new()
		f.position = Vector3(_rng.randf_range(-16, 10), 0, _rng.randf_range(2.0, 12.0))
		add_child(f)
		var jas: Color = jassen[i % jassen.size()]
		var kleren := {
			"Shirt": jas, "UnderShirt": jas.darkened(0.3), "Pants": Color(0.12, 0.12, 0.15),
			"Orange": jas, "Grey": Color(0.2, 0.2, 0.24), "Brown": jas.darkened(0.4),
			"Texture": jas.lightened(0.35),
		}
		var hoogte: float = d[1]
		if not f.maak(_model(d[0]), hoogte, kleren, 7 + i):
			f.queue_free()
		f.snelheid = _rng.randf_range(0.8, 1.25) * hoogte / 1.75
		f.stap = 1.35 * hoogte / 1.75
		i += 1


## De arrenslee rijdt over de straat van links naar rechts, voor de huizen langs.
func _maak_slee() -> void:
	_slee = Node3D.new()
	_slee.position = Vector3(-14.0, 0, 7.2)
	add_child(_slee)
	var rood := Huis._mat(Color(0.55, 0.06, 0.05), 4)
	var goud := Huis._mat(Color(0.85, 0.65, 0.25), 4)
	var hout := Huis._mat(Color(0.2, 0.12, 0.07), 3)
	Huis._blok(_slee, Vector3(2.2, 0.55, 1.3), Vector3(0, 0.75, 0), rood)
	Huis._blok(_slee, Vector3(0.25, 1.0, 1.3), Vector3(-1.0, 1.2, 0), rood)
	Huis._blok(_slee, Vector3(0.6, 0.12, 1.2), Vector3(-0.55, 1.08, 0), hout)
	Huis._blok(_slee, Vector3(2.25, 0.07, 1.36), Vector3(0, 1.04, 0), goud)
	for z in [-0.6, 0.6]:
		Huis._blok(_slee, Vector3(2.6, 0.07, 0.08), Vector3(0.1, 0.22, z), goud)
		var punt := Huis._blok(_slee, Vector3(0.6, 0.07, 0.08), Vector3(1.5, 0.42, z), goud)
		punt.rotation.z = 0.8
		for x in [-0.7, 0.6]:
			Huis._blok(_slee, Vector3(0.06, 0.3, 0.06), Vector3(x, 0.38, z), goud)
		Huis._blok(_slee, Vector3(2.2, 0.06, 0.06), Vector3(2.1, 0.95, z * 0.75), hout)  # disselboom
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.35)
	lamp.light_energy = 1.2
	lamp.omni_range = 4.0
	lamp.position = Vector3(1.1, 1.5, 0.75)
	_slee.add_child(lamp)
	var lampje := Huis._blok(_slee, Vector3(0.16, 0.22, 0.16), Vector3(1.1, 1.3, 0.72), StandardMaterial3D.new())
	var lm := lampje.material_override as StandardMaterial3D
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(3.0, 2.0, 0.9)
	lampje.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# voerman op de bank
	var man := Figuur.laad_model(_model("man"))
	if man:
		var k := Figuur._omvang(man)
		man.scale = Vector3.ONE * (1.7 / maxf(k.size.y, 0.01))
		man.position = Vector3(-0.55, 0.45, 0)
		man.rotation.y = PI / 2
		_slee.add_child(man)
		var sp := man.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if sp:
			for n in sp.get_animation_list():
				if String(n).ends_with("Idle"):
					sp.get_animation(n).loop_mode = Animation.LOOP_LINEAR
					sp.play(n)
	var paard := Figuur.laad_model(_model("paard_wit"))
	if paard:
		var k := Figuur._omvang(paard)
		var s := 2.1 / maxf(k.size.y, 0.01)
		paard.scale = Vector3.ONE * s
		paard.position = Vector3(3.3, -k.position.y * s, 0)
		paard.rotation.y = PI / 2
		_slee.add_child(paard)
		_paard_speler = paard.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if _paard_speler:
			for n in _paard_speler.get_animation_list():
				if String(n).ends_with("|Walk"):
					_paard_speler.get_animation(n).loop_mode = Animation.LOOP_LINEAR
					_paard_speler.play(n)


func _rijd(delta: float) -> void:
	if _slee == null:
		return
	_slee.position.x += 1.5 * delta
	if _slee.position.x > 30.0:
		_slee.position.x = -30.0
	if _paard_speler:
		_paard_speler.speed_scale = float(Engine.get_meta("tempo", 1.0))
	Figuur.slee = _slee.position + Vector3(2.0, 0, 0)


func _maak_lantaarn(plek: Vector3) -> void:
	var l := Node3D.new()
	l.position = plek
	add_child(l)
	var zwart := Huis._mat(Color(0.05, 0.06, 0.06), 4)
	Huis._blok(l, Vector3(0.14, 3.2, 0.14), Vector3(0, 1.6, 0), zwart)
	Huis._blok(l, Vector3(0.36, 0.2, 0.36), Vector3(0, 0.1, 0), zwart)
	Huis._blok(l, Vector3(0.5, 0.08, 0.5), Vector3(0, 3.95, 0), zwart)
	var kap := MeshInstance3D.new()
	var kc := CylinderMesh.new()
	kc.top_radius = 0.02
	kc.bottom_radius = 0.38
	kc.height = 0.3
	kc.radial_segments = 4
	kap.mesh = kc
	kap.material_override = zwart
	kap.position = Vector3(0, 4.12, 0)
	l.add_child(kap)
	var glas := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(0.34, 0.55, 0.34)
	glas.mesh = gb
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(3.0, 2.0, 0.9)
	glas.material_override = gm
	glas.position = Vector3(0, 3.6, 0)
	glas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(glas)
	for k in l.get_children():
		if k is MeshInstance3D:
			(k as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var licht := OmniLight3D.new()
	licht.light_color = Color(1.0, 0.72, 0.4)
	licht.light_energy = 3.0
	licht.omni_range = 9.0
	licht.omni_attenuation = 1.2
	licht.shadow_enabled = true
	licht.light_volumetric_fog_energy = 1.5
	licht.position = Vector3(0, 3.35, 0)
	l.add_child(licht)


func _maak_sneeuwval() -> void:
	var p := GPUParticles3D.new()
	p.amount = 6000
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.visibility_aabb = AABB(Vector3(-30, -16, -20), Vector3(60, 20, 45))
	p.position = Vector3(0, 15, 4)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28, 0.5, 16)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 15.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.2
	pm.gravity = Vector3(0.15, -0.25, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 6.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var vlok := GradientTexture2D.new()
	vlok.fill = GradientTexture2D.FILL_RADIAL
	vlok.fill_from = Vector2(0.5, 0.5)
	vlok.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.95))
	g.set_color(1, Color(1, 1, 1, 0))
	vlok.gradient = g
	m.albedo_texture = vlok
	m.albedo_color = Color(0.9, 0.93, 1.0)
	q.material = m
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
