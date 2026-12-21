extends Node
## Het geluid van de show: muziek per periode, een kerkklok die elk heel uur slaat, wind op de achtergrond.
## Bestanden: godot/geluid/ (python geluid_maken.py) en de nummers met een bron in scene.json.
## Huisregels uit scene.json: maximaal volume, en stilte na het stiltetijdstip (niet in het voorbeeld).

var wortel := ""
var _muziek := AudioStreamPlayer.new()
var _klok := AudioStreamPlayer.new()
var _wind := AudioStreamPlayer.new()
var _bel := AudioStreamPlayer.new()
var _bel_doel := 0.0
var _nummers := {}                 # titel -> pad van een afspeelbaar bestand
var _titel := ""
var _max_volume := 0.6
var _stilte_na := 23 * 60
var _slagen := 0                   # nog te slaan klokslagen
var _slag_klok := 0.0
var _laatste_uur := -1


func _ready() -> void:
	add_to_group("geluid")
	var scene: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(wortel.path_join("scene.json")))
	var regels: Dictionary = scene.get("huisregels", {})
	_max_volume = float(regels.get("max_volume", 0.6))
	var stil: PackedStringArray = str(regels.get("stilte_na", "23:00")).split(":")
	_stilte_na = int(stil[0]) * 60 + int(stil[1])
	for n in scene.get("muziek", {}).get("nummers", []):
		if n.get("bron") and str(n["bron"]).to_lower().ends_with(".wav"):
			var pad := wortel.path_join(str(n["bron"]))
			if FileAccess.file_exists(pad):
				_nummers[n["titel"]] = pad
	for p in [_muziek, _klok, _wind, _bel]:
		add_child(p)
	_muziek.finished.connect(func(): _muziek.play())            # het nummer herhaalt tot de volgende periode
	var wind := laad_wav(wortel.path_join("godot/geluid/wind.wav"), true)
	if wind:
		_wind.stream = wind
		_wind.volume_db = linear_to_db(_max_volume * 0.35)
		_wind.play()
	var bel := laad_wav(wortel.path_join("godot/geluid/belletjes.wav"), true)
	if bel:
		_bel.stream = bel
		_bel.volume_db = -60.0
	var k := laad_wav(wortel.path_join("godot/geluid/klok.wav"), false)
	if k:
		_klok.stream = k
	if _nummers.is_empty():
		push_warning("Geen muziek gevonden: draai python geluid_maken.py")


## Welke nummers er echt te horen zijn.
func beschikbaar() -> Array:
	return _nummers.keys()


## Speel een nummer; geeft de titel die echt klinkt (een ander als deze er niet is), of "".
func speel(titel: String) -> String:
	if not _nummers.has(titel):
		if _nummers.is_empty():
			return ""
		titel = _nummers.keys().pick_random()
	if titel != _titel or not _muziek.playing:
		_titel = titel
		_muziek.stream = laad_wav(_nummers[titel], false)
		_muziek.volume_db = linear_to_db(_max_volume)
		_muziek.play()
	return titel


## Sleebelletjes zacht aan of uit (de arrenslee rijdt).
func belletjes(aan: bool) -> void:
	_bel_doel = _max_volume * 0.7 if aan else 0.0
	if aan and _bel.stream and not _bel.playing:
		_bel.play()


func luid(slagen: int) -> void:
	_slagen = slagen
	_slag_klok = 0.0


func _process(delta: float) -> void:
	var nu := Time.get_time_dict_from_system()
	var minuut: int = nu["hour"] * 60 + nu["minute"]
	var demo: bool = Engine.get_meta("tempo", 1.0) > 1.0
	# Huisregel: stilte na het stiltetijdstip (tot 's ochtends), behalve in het voorbeeld.
	var stil := not demo and (minuut >= _stilte_na or minuut < 7 * 60)
	AudioServer.set_bus_mute(0, stil)
	# Elk heel uur slaat de klok het aantal uren.
	if nu["minute"] == 0 and nu["hour"] != _laatste_uur:
		_laatste_uur = nu["hour"]
		luid(12 if nu["hour"] % 12 == 0 else nu["hour"] % 12)
	if _bel.playing:
		var huidig := db_to_linear(_bel.volume_db)
		huidig = move_toward(huidig, _bel_doel, delta * 0.5)
		_bel.volume_db = linear_to_db(maxf(huidig, 0.0001))
		if _bel_doel == 0.0 and huidig <= 0.001:
			_bel.stop()
	if _slagen > 0 and _klok.stream:
		_slag_klok -= delta
		if _slag_klok <= 0.0:
			_klok.volume_db = linear_to_db(_max_volume * 0.9)
			_klok.play()
			_slagen -= 1
			_slag_klok = 1.6


## Een WAV-bestand inlezen zonder Godot-import (zoals de beelden): PCM 16 bit.
static func laad_wav(pad: String, lus: bool) -> AudioStreamWAV:
	if not FileAccess.file_exists(pad):
		return null
	var b := FileAccess.get_file_as_bytes(pad)
	var i := 12
	var rate := 44100
	var kanalen := 1
	var data := PackedByteArray()
	while i + 8 <= b.size():
		var id := b.slice(i, i + 4).get_string_from_ascii()
		var lengte := b.decode_u32(i + 4)
		if id == "fmt ":
			kanalen = b.decode_u16(i + 10)
			rate = b.decode_u32(i + 12)
		elif id == "data":
			data = b.slice(i + 8, i + 8 + lengte)
		i += 8 + lengte + (lengte % 2)
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = kanalen == 2
	s.data = data
	if lus:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = data.size() / (2 * kanalen)
	return s
