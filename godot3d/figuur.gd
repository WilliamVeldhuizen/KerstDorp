extends Node3D
## Een dorpeling (of paard) uit een glTF-model met animaties: wandelt naar een doel, blijft even staan,
## zwaait soms, en loopt om de kerstboom en de lantaarns heen.

## Hindernissen op het plein: [Vector2 (x, z), straal]
static var hindernissen: Array = []
## Alle figuren, om elkaar niet omver te lopen
static var alle: Array = []
## Waar gewandeld mag worden (x van, z van, breedte, diepte)
static var plein := Rect2(-18.0, 1.6, 30.0, 11.0)
## Waar de arrenslee nu is (midden van slee en paard): niemand loopt ervoor
static var slee := Vector3(-100, 0, 0)

var snelheid := 1.1           # meter per seconde
var stap := 1.0               # meter per loopcyclus, om de voeten niet te laten glijden
var _model: Node3D
var _speler: AnimationPlayer
var _anim := {}               # "lopen", "staan", "zwaaien" -> naam in de speler
var _doel := Vector3.ZERO
var _wacht := 0.0
var _rng := RandomNumberGenerator.new()


## Laadt een .glb-bestand; geeft null terug als het niet lukt.
static func laad_model(pad: String) -> Node3D:
	var doc := GLTFDocument.new()
	var staat := GLTFState.new()
	if doc.append_from_file(pad, staat) != OK:
		push_warning("Kan model niet laden: " + pad)
		return null
	return doc.generate_scene(staat) as Node3D


## pad: glb; hoogte: gewenste hoogte in meter; kleuren: materiaalnaam -> Color (kleren van deze dorpeling)
func maak(pad: String, hoogte: float, kleuren: Dictionary, zaad: int) -> bool:
	_rng.seed = zaad
	_model = laad_model(pad)
	if _model == null:
		return false
	add_child(_model)
	var kader := _omvang(_model)
	if kader.size.y > 0.0:
		var s := hoogte / kader.size.y
		_model.scale = Vector3.ONE * s
		_model.position.y = -kader.position.y * s
	_kleed_aan(_model, kleuren)
	_speler = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _speler:
		_anim["lopen"] = _zoek("Walk")
		_anim["staan"] = _zoek("Idle_Neutral") if _zoek("Idle_Neutral") != "" else _zoek("Idle")
		_anim["zwaaien"] = _zoek("Wave")
		_anim["werken"] = _zoek("Interact")
		for k in ["lopen", "staan"]:
			var a: Animation = _speler.get_animation(_anim[k]) if _anim[k] != "" else null
			if a:
				a.loop_mode = Animation.LOOP_LINEAR
	alle.append(self)
	_kies_doel()
	_wacht = _rng.randf_range(0.0, 3.0)
	_speel("staan")
	return true


func _zoek(eind: String) -> String:
	var beste := ""
	for n in _speler.get_animation_list():
		if String(n).ends_with(eind) and (beste == "" or String(n).length() < beste.length()):
			beste = n
	return beste


func _speel(wat: String, tempo := 1.0) -> void:
	if _speler and _anim.get(wat, "") != "":
		if _speler.current_animation != _anim[wat]:
			_speler.play(_anim[wat], 0.3)
		_speler.speed_scale = tempo


func _physics_process(delta: float) -> void:
	var tempo := float(Engine.get_meta("tempo", 1.0))
	delta *= tempo
	if _wacht > 0.0:
		_wacht -= delta
		if _wacht <= 0.0:
			_kies_doel()
		return
	var naar := _doel - position
	naar.y = 0
	if naar.length() < 0.15:
		_wacht = _rng.randf_range(2.0, 8.0)
		var r := _rng.randf()
		if r < 0.3 and _anim.get("zwaaien", "") != "":
			_speel("zwaaien")
		elif r < 0.45 and _anim.get("werken", "") != "":
			_speel("werken")
		else:
			_speel("staan")
		return
	var richting := naar.normalized()
	richting = _ontwijk(richting)
	# wacht even als iemand vlak voor je loopt
	for f in alle:
		if f != self and (f.position - position).length() < 0.9 and (f.position - position).dot(richting) > 0.3:
			_speel("staan")
			return
	var tot_slee := slee - position
	tot_slee.y = 0
	if absf(tot_slee.z) < 1.6 and tot_slee.x > -2.5 and tot_slee.x < 4.5 and tot_slee.dot(richting) > -0.5:
		_speel("staan")
		return
	var v := snelheid * delta
	position += richting * minf(v, naar.length())
	var hoek := atan2(richting.x, richting.z)
	rotation.y = lerp_angle(rotation.y, hoek, minf(1.0, delta * 6.0))
	_speel("lopen", snelheid / stap * tempo)


## Duwt de looprichting weg van hindernissen die dichtbij zijn.
func _ontwijk(richting: Vector3) -> Vector3:
	var p := Vector2(position.x, position.z)
	var r := Vector2(richting.x, richting.z)
	for h in hindernissen:
		var m: Vector2 = h[0]
		var straal: float = h[1] + 0.5
		var weg := p - m
		var d := weg.length()
		if d < straal + 1.2 and r.dot(-weg) > 0.0:
			var zij := Vector2(-weg.y, weg.x).normalized()
			if zij.dot(r) < 0:
				zij = -zij
			r = r.lerp(zij, clampf((straal + 1.2 - d) / 1.2, 0.0, 1.0)).normalized()
	return Vector3(r.x, 0, r.y)


func _kies_doel() -> void:
	for poging in 30:
		var d := Vector3(_rng.randf_range(plein.position.x, plein.end.x), 0, _rng.randf_range(plein.position.y, plein.end.y))
		var vrij := true
		for h in hindernissen:
			if Vector2(d.x, d.z).distance_to(h[0]) < float(h[1]) + 0.8:
				vrij = false
		if vrij and d.distance_to(position) > 3.0:
			_doel = d
			return
	_doel = position


static func _omvang(n: Node) -> AABB:
	var kader := AABB()
	var eerste := true
	for k in n.find_children("*", "MeshInstance3D", true, false):
		var mi := k as MeshInstance3D
		var a: AABB = mi.get_aabb()
		var t: Transform3D = _relatief(mi, n)
		a = t * a
		kader = a if eerste else kader.merge(a)
		eerste = false
	return kader


static func _relatief(k: Node3D, wortel: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = k
	while n != wortel and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


static func _kleed_aan(n: Node, kleuren: Dictionary) -> void:
	for k in n.find_children("*", "MeshInstance3D", true, false):
		var mi := k as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m and kleuren.has(m.resource_name):
				var nieuw := m.duplicate() as StandardMaterial3D
				nieuw.albedo_color = kleuren[m.resource_name]
				mi.set_surface_override_material(i, nieuw)
