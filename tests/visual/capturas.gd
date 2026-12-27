extends Node

## Fotografa os estados das telas numa janela de verdade, com o jogo de verdade, e
## acusa texto ou botão fora da tela. Rodar por `tests/visual/capturas.sh`.
## `--out=PASTA --size=LxA --text=100|150 [--only=PARTE DO NOME]`.

## Até a entrada do painel terminar e as peças assentarem.
const SETTLE_SECONDS: float = 0.5
## Um por processo: os tamanhos são fotografados ao mesmo tempo.
const SAVE: String = "user://captura_%d.json"

var _main: Main
var _failures: int = 0


## Nome do estado, o mesmo de `design/prototypes/telas.html`, e como chegar nele.
func _states() -> Dictionary[String, Callable]:
	return {
		"t01-novo": func() -> void: _main.leave_day(),
		"t01-salvo": _menu_saved,
		"t01-apagar":
		func() -> void:
			_menu_saved()
			(_main.ui.screen as MenuScreen).ask_restart(),
		"t02-sozinho": func() -> void: _main.ui.go(&"pick"),
		"t02-dificil":
		func() -> void:
			_main.ui.go(&"pick")
			var hard: Button = (_main.ui.screen as PickScreen).levels.get_child(2)
			hard.button_pressed = true
			hard.pressed.emit(),
		"t09-sozinho":
		func() -> void:
			_main.play_alone()
			PauseDialog.open(_main.ui),
		"t09-sair-sozinho":
		func() -> void:
			_main.play_alone()
			PauseDialog.ask_leave(_main.ui),
	}


func _ready() -> void:
	var args: Dictionary[String, String] = {"size": "1920x1080", "text": "100", "only": ""}
	for argument: String in OS.get_cmdline_user_args():
		args[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1)
	# Nunca ler nem gravar as opções e o spa de quem joga.
	Options.path = ""
	SpaFile.path = SAVE % OS.get_process_id()
	_main = load("res://game/main.tscn").instantiate()
	add_child(_main)
	Options.current.text_scale = args["text"].to_float() / 100.0
	Options.current.reduce_motion = true
	Options.current.apply()
	var parts: PackedStringArray = args["size"].split("x")
	var wanted: Vector2i = Vector2i(parts[0].to_int(), parts[1].to_int())
	# Sem borda, para o sistema não encolher a janela do tamanho da tela.
	get_window().borderless = true
	get_window().position = DisplayServer.screen_get_position()
	get_window().size = wanted
	var states: Dictionary[String, Callable] = _states()
	for id: String in states:
		if args["only"] == "" or id.contains(args["only"]):
			await _shoot(id, states[id], args["out"], wanted)
	SpaFile.erase()
	# A thread de áudio solta o último som só depois de a cena sair.
	_main.queue_free()
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	get_tree().quit(mini(_failures, 1))


func _shoot(id: String, prepare: Callable, folder: String, wanted: Vector2i) -> void:
	SpaFile.erase()
	prepare.call()
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	# O macOS não desenha janela coberta por outra: esperar o quadro travaria aqui.
	RenderingServer.force_draw(false)
	var image: Image = get_window().get_texture().get_image()
	image.save_png(folder.path_join(id + ".png"))
	if image.get_size() != wanted:
		_fail(id, "imagem de %s, pedido %s" % [image.get_size(), wanted])
	_check(id, Rect2(Vector2.ZERO, wanted))


func _check(id: String, window: Rect2) -> void:
	for control: Control in _main.ui.find_children("*", "Control", true, false):
		if not (control is Label or control is Button) or not control.is_visible_in_tree():
			continue
		var box: Rect2 = (
			control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		)
		if not window.grow(1.0).encloses(box):
			_fail(id, "fora da tela: %s %s" % [control.get("text"), box])
		var label: Label = control as Label
		if label == null or label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			continue
		for word: String in label.text.split(" "):
			var font: Font = label.get_theme_font(&"font")
			var wide: float = (
				font
				. get_string_size(
					word, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")
				)
				. x
			)
			if wide > label.size.x + 1.0:
				_fail(id, "palavra cortada: %s" % word)


func _fail(id: String, why: String) -> void:
	_failures += 1
	printerr("FALHOU %s: %s" % [id, why])


func _menu_saved() -> void:
	var spa: Spa = Bench.spa()
	spa.day = 4
	spa.money = 340
	spa.paid = 1
	Bench.add_room(spa, Room.Kind.SAUNA, 1)
	SpaFile.save(SpaFile.describe(spa))
	_main.leave_day()
