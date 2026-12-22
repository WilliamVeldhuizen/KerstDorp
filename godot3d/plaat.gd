extends Node3D
## Het vooraf doorgerekende dorp (platen/<thema>/, gemaakt met render_dorp.py) als achtergrond met diepte.
## Zolang de camera op standpunt 1 staat zie je de plaat; draai je weg, dan komt het live gebouwde dorp terug.

const MENSEN := 1                                # laag van alles wat beweegt
const PLAAT := 2                                 # laag van de plaat zelf
const DECOR := 4                                 # laag van het stilstaande dorp: geeft alleen nog schaduw op de mensen
const SPIEGEL := 8                               # wie er in het ijs te zien is
const Poppetje := preload("res://poppetje.gd")

var dorp: Node3D
var aan := false
var _ijs := INF
var _ijs_vorm := Vector4(0, 0, 1000, 1000)       # midden x, z en straal x, z
var _mat: ShaderMaterial
var _vlak: MeshInstance3D
var _decor: Array[GeometryInstance3D] = []
var _lampen: Array[OmniLight3D] = []             # in de volgorde van de shader
var _paren: Array = []                           # [lamp van het dorp, met schaduw, zonder schaduw]
var _oud := {}                                   # lamp -> stand in het live dorp
var _raam_uit: ShaderMaterial
var _spiegel: SubViewport                        # de mensen van onder het ijs gezien
var _oog: Camera3D


static func pad(thema: String) -> String:
	return ProjectSettings.globalize_path("res://platen/%s" % thema)


static func bestaat(thema: String) -> bool:
	return FileAccess.file_exists(pad(thema).path_join("diepte.png"))


func maak(d: Node3D) -> void:
	dorp = d
	for g in dorp.stilstaand():
		var m := g.material_override as ShaderMaterial
		if m and m.shader.resource_path.ends_with("ijs.gdshader") and not dorp.licht:
			_ijs = g.global_position.y
			if not dorp.EILANDEN.has(dorp.thema):
				_ijs_vorm = Vector4(g.global_position.x, g.global_position.z, g.global_basis.x.length(), g.global_basis.z.length())
	_decor = dorp.stilstaand()                   # voordat het vlak er zelf bij staat
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/plaat.gdshader")
	for wat: Array in [["l_maan", "maan.jpg"], ["l_ramen", "ramen.jpg"], ["l_lantaarns", "lantaarns.jpg"], ["l_lampjes", "lampjes.jpg"], ["normaal", "normaal.jpg"], ["diepte", "diepte.png"]]:
		_mat.set_shader_parameter(wat[0], ImageTexture.create_from_image(Image.load_from_file(pad(dorp.thema).path_join(wat[1]))))
	_mat.set_shader_parameter("maan_plek", dorp.MAAN)
	_mat.set_shader_parameter("noorderlicht", 1.0 if dorp.thema in dorp.NOORDERLICHT else 0.0)
	_mat.set_shader_parameter("open_water", 1.0 if dorp.thema in dorp.OPEN_WATER else 0.0)
	_mat.render_priority = -100
	_vlak = MeshInstance3D.new()
	_vlak.mesh = QuadMesh.new()
	_vlak.material_override = _mat
	_vlak.layers = PLAAT
	_vlak.extra_cull_margin = 16384.0
	_vlak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vlak)
	_raam_uit = ShaderMaterial.new()
	_raam_uit.shader = preload("res://shaders/raam_uit.gdshader")
	# dezelfde lampen als in render/scene.py, zodat de mensen hetzelfde licht krijgen
	var plekken := PackedVector4Array()
	for l: OmniLight3D in dorp.find_children("*", "OmniLight3D", true, false):
		if dorp._slee and dorp._slee.is_ancestor_of(l):
			continue
		var e := float(l.get_meta("energie"))
		var lantaarn: bool = l.get_parent().has_meta("lamp")
		var kraam := e < 3.0 and e != 1.8 and l.omni_range != 5.0
		_oud[l] = [e, l.omni_range, l.omni_attenuation]
		if lantaarn or kraam:
			var p := l.global_position
			plekken.append(Vector4(p.x, p.y, p.z, 20.3 if lantaarn else float(l.get_meta("watt", 90.0)) * 0.0254))
			_lampen.append(l)
		if lantaarn and not dorp.licht:
			_paren.append([l, _lamp(l, false), _lamp(l, true)])
	_mat.set_shader_parameter("lampen", plekken.size())
	plekken.resize(24)
	_mat.set_shader_parameter("lamp", plekken)
	if _ijs != INF:
		maak_spiegel(_ijs)
	var zon: DirectionalLight3D = dorp.zon
	for min_: bool in [false, true]:              # maanschaduw van de mensen op de plaat
		var z := zon.duplicate() as DirectionalLight3D
		z.light_energy = 0.48
		z.light_color = Color(0.77, 0.87, 1.0)
		z.light_cull_mask = PLAAT
		z.shadow_enabled = not min_
		z.shadow_caster_mask = MENSEN
		z.light_negative = min_
		z.light_angular_distance = 0.0
		z.shadow_blur = 1.0
		z.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		z.directional_shadow_max_distance = 62.0
		add_child(z)
		z.global_transform = zon.global_transform


## Schaatsers spiegelen in het ijs: een tweede, kleine camera onder het ijsvlak die alleen de mensen ziet.
func maak_spiegel(hoogte: float) -> void:
	var beeld := dorp.get_viewport()
	_spiegel = SubViewport.new()
	_spiegel.size = Vector2i(960, 540)
	_spiegel.world_3d = beeld.find_world_3d()
	_spiegel.transparent_bg = true
	_spiegel.msaa_3d = Viewport.MSAA_2X
	_spiegel.positional_shadow_atlas_size = 0
	_oog = Camera3D.new()
	_oog.cull_mask = SPIEGEL
	var kaal := Environment.new()                 # geen lucht, geen gloed
	kaal.background_mode = Environment.BG_COLOR
	kaal.background_color = Color(0, 0, 0, 0)
	kaal.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	kaal.ambient_light_color = dorp.env.ambient_light_color
	kaal.ambient_light_energy = 0.4
	_oog.environment = kaal
	_spiegel.add_child(_oog)
	add_child(_spiegel)
	var c: Camera3D = dorp.camera
	var t := c.global_transform
	var om := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	_oog.global_transform = Transform3D(Basis(om.call(t.basis.x), -om.call(t.basis.y), om.call(t.basis.z)), Vector3(t.origin.x, 2.0 * hoogte - t.origin.y, t.origin.z))
	_oog.fov = c.fov
	_mat.set_shader_parameter("spiegel", _spiegel.get_texture())
	_mat.set_shader_parameter("ijs_hoogte", hoogte)
	_mat.set_shader_parameter("ijs_vorm", _ijs_vorm)


func _lamp(l: OmniLight3D, min_: bool) -> OmniLight3D:
	var k := l.duplicate(0) as OmniLight3D
	k.light_cull_mask = PLAAT
	k.shadow_enabled = not min_
	k.shadow_caster_mask = MENSEN
	k.light_negative = min_
	k.omni_attenuation = 2.0
	k.omni_range = 11.0
	add_child(k)
	k.global_transform = l.global_transform
	return k


## Wisselt tussen de plaat en het live dorp.
func zet(nieuw: bool) -> void:
	aan = nieuw
	visible = aan
	if _spiegel:
		_spiegel.render_target_update_mode = SubViewport.UPDATE_ALWAYS if aan else SubViewport.UPDATE_DISABLED
	for g in _decor:
		if g.has_meta("lampjes"):
			continue
		g.visible = not aan or not (g is MultiMeshInstance3D)
		g.layers = DECOR if aan else MENSEN
		if not g.has_meta("schaduw"):
			g.set_meta("schaduw", g.cast_shadow)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if aan else int(g.get_meta("schaduw"))
		if aan and (int(g.get_meta("schaduw")) == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or dorp.licht):
			g.visible = false
	for r: Dictionary in dorp._uit["ramen"]:
		var m: MeshInstance3D = r["mesh"]
		m.visible = not aan or not r["vast"]
		m.layers = MENSEN
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = _raam_uit if aan else r["glas"]
	for l: OmniLight3D in _oud:                   # in de plaat rekenen de lampen in echte watts
		var deel := l.light_energy / float(l.get_meta("energie"))
		var e: float = _oud[l][0]
		if aan:
			e = 11.0 if l.get_parent().has_meta("lamp") else (2.3 if _lampen.has(l) else e * 0.8)
		l.set_meta("energie", e)
		l.light_energy = e * deel
		l.light_cull_mask = MENSEN if aan else 0xFFFFF
		l.omni_attenuation = 2.0 if aan else float(_oud[l][2])
		l.omni_range = (14.0 if l.get_parent().has_meta("lamp") else 7.0) if aan else float(_oud[l][1])
	for p in Poppetje.alle:
		for g: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false):
			g.layers = MENSEN | SPIEGEL
	dorp.belicht(aan)
	_process(0.0)


func _process(_delta: float) -> void:
	if not aan:
		return
	var standen := PackedFloat32Array()
	for l in _lampen:
		standen.append(l.light_energy / float(l.get_meta("energie")))
	for p: Array in _paren:
		for k in 2:
			(p[k + 1] as OmniLight3D).light_energy = 20.3 * (p[0] as OmniLight3D).light_energy / float(p[0].get_meta("energie"))
	standen.resize(24)
	_mat.set_shader_parameter("lamp_aan", standen)
	var voeten := PackedVector4Array()
	for p in Poppetje.alle:
		if is_instance_valid(p) and p.is_visible_in_tree() and voeten.size() < 56:
			voeten.append(Vector4(p.global_position.x, p.global_position.y, p.global_position.z, 0.30 * p.maat))
	for d: Node3D in [dorp._slee, dorp._paard, dorp._sleetje, dorp.hond]:
		if d and d.is_visible_in_tree():
			var v := d.global_basis.z.normalized()
			for s: float in ([-0.8, 0.8] if d in [dorp._slee, dorp._paard] else [0.0]):
				var q := d.global_position + v * s
				voeten.append(Vector4(q.x, q.y, q.z, 0.75 if d in [dorp._slee, dorp._paard] else 0.4))
	_mat.set_shader_parameter("voeten", voeten.size())
	voeten.resize(64)
	_mat.set_shader_parameter("voet", voeten)
