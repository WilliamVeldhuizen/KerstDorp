extends SceneTree
## Leest een dorp uit voor render_dorp.py: alle stilstaande vormen, ramen en lampen naar <uit>.json en <uit>.bin.
## godot --path godot3d -s uitlezen.gd -- <thema> <uit>

const Dorp := preload("res://dorp.gd")
const Bouwer := preload("res://bouwer.gd")

var _bin: FileAccess
var _vormen := {}                # mesh -> plek in het bestand
var _data := {"vormen": [], "dingen": [], "ramen": [], "spullen": [], "lampen": [], "lampjes": []}
var _beeld := 0
var _dorp: Node3D


func _initialize() -> void:
	Bouwer.uitlezen = true
	_dorp = Dorp.new()
	_dorp.thema = OS.get_cmdline_user_args()[0]
	_dorp.met_plaat = false
	root.add_child(_dorp)


func _process(_d: float) -> bool:
	_beeld += 1
	if _beeld < 3:
		return false
	var uit: String = OS.get_cmdline_user_args()[1]
	_bin = FileAccess.open(uit + ".bin", FileAccess.WRITE)
	for g in _dorp.stilstaand():
		_lees(g)
	for l: OmniLight3D in _dorp.find_children("*", "OmniLight3D", true, false):
		if _dorp._slee and _dorp._slee.is_ancestor_of(l):
			continue
		var lantaarn: int = _dorp.lantaarns.find(l.get_parent())
		if lantaarn < 0 and l.get_parent().has_meta("lamp"):
			lantaarn = 99
		var lamp := {"plek": _v(l.global_position), "kleur": [l.light_color.r, l.light_color.g, l.light_color.b],
			"energie": l.get_meta("energie"), "bereik": l.omni_range, "lantaarn": lantaarn}
		if l.has_meta("watt"):
			lamp["watt"] = l.get_meta("watt")
		_data["lampen"].append(lamp)
	var cam: Camera3D = _dorp.camera
	var standen := []
	for s: Array in Dorp.STANDPUNTEN:
		standen.append([_v(s[0]), _v(s[1]), s[2]])
	_data["standen"] = standen
	_data["thema"] = _dorp.thema
	_data["baan"] = [_dorp.baan.x, _dorp.baan.y, _dorp.baan.z, _dorp.baan.w]
	if _dorp.baan_recht > 0.0:
		_data["baan_recht"] = _dorp.baan_recht
	if _dorp.thema in Dorp.OPEN_WATER:
		_data["open_water"] = true
	if Dorp.STRATEN.has(_dorp.thema):
		var s: Array = Dorp.STRATEN[_dorp.thema]
		_data["straat"] = [s[0].x, s[0].y, s[0].z]
		_data["vlak"] = s[1]
	_data["keien"] = _dorp.keien
	_data["water"] = _dorp.water
	_data["eilanden"] = Dorp.EILANDEN.get(_dorp.thema, []).map(func(e: Rect2) -> Array: return [e.position.x, e.position.y, e.size.x, e.size.y])
	_data["hindernissen"] = load("res://poppetje.gd").hindernissen.map(func(h: Array) -> Array: return [h[0].x, h[0].y, h[1]])
	var pl := {}
	for q: Array in [["gevecht", "gevecht"], ["pop", "poppenplek"], ["praat", "praatplek"]]:
		var v: Vector3 = _dorp._verhaal.get(q[1])
		if v != Vector3.INF:
			pl[q[0]] = [v.x, v.z]
	_data["plekken"] = pl
	_data["deuren"] = _dorp._uit["deuren"].map(func(p: Vector3) -> Array: return _v(p))
	var f := FileAccess.open(uit + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_data))
	print("uitgelezen: ", _data["dingen"].size(), " dingen, ", _data["ramen"].size(), " ramen, ", _data["lampen"].size(), " lampen, ", _data["lampjes"].size(), " lampjes, ", cam.fov)
	return true


func _v(p: Vector3) -> Array:
	return [p.x, p.y, p.z]


func _xf(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z]


func _lees(g: GeometryInstance3D) -> void:
	var t := g.global_transform
	for d: Array in g.get_meta("dingen", []):
		_data["spullen"].append([d[0], _xf(t * (d[1] as Transform3D))])
	if g.has_meta("lampjes"):
		var lm: MultiMesh = (g as MultiMeshInstance3D).multimesh
		for i in lm.instance_count:
			var k := lm.get_instance_color(i)
			_data["lampjes"].append([_v(t * lm.get_instance_transform(i).origin), [k.r, k.g, k.b]])
		return
	if g.has_meta("bos"):
		var bm: MultiMesh = (g as MultiMeshInstance3D).multimesh
		for i in bm.instance_count:
			_data["dingen"].append({"soort": "bos", "xf": _xf(t * bm.get_instance_transform(i))})
		return
	if g.has_meta("spar"):
		_data["dingen"].append({"soort": "kerstboom", "xf": _xf(t), "maat": g.get_meta("spar")})
		return
	var mi := g as MeshInstance3D
	if mi.mesh.get_surface_count() == 0:                       # alleen losse spullen, die zijn hierboven al genoteerd
		return
	var mat := (mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)) as ShaderMaterial
	var soort := mat.shader.resource_path.get_file().get_basename() if mat else "?"
	if soort == "raam":
		_data["ramen"].append({"xf": _xf(t), "vorm": _vorm(mi.mesh) if not mi.mesh is QuadMesh else -1,
			"ruiten": _twee(mi, "ruiten"), "inhoud": mi.get_instance_shader_parameter("inhoud"), "zaad": mi.get_instance_shader_parameter("zaad"),
			"licht": [mi.get_instance_shader_parameter("licht").r, mi.get_instance_shader_parameter("licht").g, mi.get_instance_shader_parameter("licht").b],
			"aan": mi.get_instance_shader_parameter("aan"), "huis": str(mi.get_parent().get_path())})
		return
	if mi.get_parent().has_meta("glas") and mi.get_parent().get_meta("glas") is bool:
		soort = "lantaarnglas"
	if mi.has_meta("ballen"):
		soort = "ballen"
	_data["dingen"].append({"soort": soort, "xf": _xf(t), "vorm": _vorm(mi.mesh), "huis": str(mi.get_parent().get_path())})


func _twee(mi: MeshInstance3D, naam: String) -> Array:
	var v: Vector2 = mi.get_instance_shader_parameter(naam)
	return [v.x, v.y]


## Punten, normalen, kleur en soort als losse driehoeken; geeft het nummer van de vorm.
func _vorm(m: Mesh) -> int:
	if _vormen.has(m):
		return _vormen[m]
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
	var info := {"begin": _bin.get_position(), "punten": v.size(), "indexen": idx.size(), "kleur": a[Mesh.ARRAY_COLOR] != null}
	_bin.store_buffer(v.to_byte_array())
	_bin.store_buffer(n.to_byte_array())
	_bin.store_buffer(idx.to_byte_array())
	if info["kleur"]:
		_bin.store_buffer(a[Mesh.ARRAY_COLOR].to_byte_array())
		_bin.store_buffer(a[Mesh.ARRAY_TEX_UV2].to_byte_array())
	_data["vormen"].append(info)
	_vormen[m] = _data["vormen"].size() - 1
	return _vormen[m]
