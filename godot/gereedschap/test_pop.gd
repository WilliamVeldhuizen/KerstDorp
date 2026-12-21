extends SceneTree
## Test van een skeletpop: laat hem lopen en legt een reeks beelden vast.
##   godot --path godot -s gereedschap/test_pop.gd -- bakker uitvoer/test_pop.png

const Pop := preload("res://pop.gd")

var _pop: Node2D
var _beelden: Array[Image] = []
var _klok := 0.0
var _volgende := 0.6
var _uit := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var naam: String = args[0] if args.size() > 0 else "bakker"
	_uit = ProjectSettings.globalize_path("res://").path_join("..").simplify_path().path_join(args[1] if args.size() > 1 else "uitvoer/test_pop.png")
	root.size = Vector2i(900, 260)
	var bg := ColorRect.new()
	bg.color = Color(0.92, 0.94, 0.98)
	bg.size = Vector2(900, 260)
	root.add_child(bg)
	_pop = Pop.new()
	_pop.map = ProjectSettings.globalize_path("res://beeld/skelet/%s/" % naam)
	_pop.hoogte = [200.0, 200.0]
	_pop.position = Vector2(120, 720)          # VLOER-schaal: onderaan het plein = volle hoogte
	root.add_child(_pop)


func _process(delta: float) -> bool:
	_klok += delta
	if _klok < 0.3:
		_pop.position = Vector2(120, 720)
		_pop.set("_richting", 1.0)
		_pop.set("_draai", 1.0)
		_pop.set("_doel", 880.0)
		_pop.set("_snelheid", 60.0)
		_pop.set("_toestand", "lopen")
		return false
	# de pop tekenen op een vaste plek in beeld: het canvas schuift mee
	root.canvas_transform = Transform2D(0, Vector2(450 - _pop.position.x, 240 - _pop.position.y))
	if _klok >= _volgende and _beelden.size() < 8:
		_volgende += 0.12
		var img := root.get_texture().get_image()
		_beelden.append(img.get_region(Rect2i(330, 0, 240, 260)))
	if _beelden.size() == 8:
		var strook := Image.create(240 * 8, 260, false, _beelden[0].get_format())
		for i in 8:
			strook.blit_rect(_beelden[i], Rect2i(0, 0, 240, 260), Vector2i(i * 240, 0))
		strook.save_png(_uit)
		print("opgeslagen: ", _uit)
		return true
	return false
