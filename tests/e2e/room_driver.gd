extends Node

## Uma das três pessoas do `rooms.sh`: vai do menu à sala, ao spa e de volta pela
## interface de verdade, só com botões, sobre ENet. `host` usa o teclado; `guest` e
## `late`, o controle. Sai com 1 no primeiro passo que não acontecer.

const STEP_SECONDS: float = 30.0

var _main: Main
var _ui: Interface
var _role: String = ""
var _pad: bool = false
var _code: String = Main.ENET_CODE


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--role="):
			_role = argument.get_slice("=", 1)
	_pad = _role != "host"
	# Nunca ler nem gravar as opções e o spa de quem joga.
	Options.path = ""
	SpaFile.path = ""
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	_ui = _main.ui
	# Sem janela de verdade, a Godot começa com 64 x 64.
	get_window().size = Vector2i(1440, 1080)
	Options.current.reduce_motion = true
	_ui.go(&"menu")
	await call("_" + _role)
	print("SALA %s ok" % _role)
	# A thread de áudio solta o último som só depois de a cena sair.
	_main.queue_free()
	await _wait(0.5)
	get_tree().quit()


func _host() -> void:
	await _open_friends()
	await _accept()
	await _at(&"room")
	print("SALA aberta")
	await _until("o convidado pronto", func() -> bool: return _main.lobby.crew().size() == 2)
	await _until("o foco em escolher", func() -> bool: return _focus() == _room().pick_button)
	await _accept()
	await _at(&"pick")
	_check("abrir espera a escolha", _pick().start_button.disabled and _pick().note.visible)
	await _until("a escolha do convidado", _main.can_open)
	await _go_to(_pick().levels.get_child(2))
	await _accept()
	await _go_to(_pick().start_button)
	await _accept()
	await _at(&"story")
	_check("dois no spa", _main.arena.players.size() == 2)
	var before: float = _main.arena.spa.clock
	await _back()
	await _wait(1.0)
	_check("um voto não acaba a cena", _ui.screen_id == &"story")
	_check("o dia espera a cena", _main.arena.spa.clock == before)
	print("SALA cena")
	await _at(&"hud")
	_check("a dificuldade escolhida", _main.arena.spa.level == 2)
	print("SALA dia")
	await _until("a terceira pessoa", func() -> bool: return _main.arena.players.size() == 3)
	await _until("a saída da terceira", func() -> bool: return _main.arena.players.size() == 2)
	# Em grupo, o menu não para o dia.
	await _press(KEY_ESCAPE, JOY_BUTTON_START)
	var clock: float = _main.arena.spa.clock
	await _wait(1.0)
	_check("o dia segue com o menu aberto", _main.arena.spa.clock < clock)
	await _back()
	await _finish_day()
	await _leave_day("LEAVE_HOST")
	# Outra sala, com a rede já usada uma vez.
	await _open_friends()
	await _accept()
	await _at(&"room")
	print("SALA aberta de novo")
	await _until("o convidado de volta", func() -> bool: return _main.lobby.crew().size() == 2)
	await _back()
	await _at(&"menu")


func _guest() -> void:
	await _open_friends()
	await _type_code("22222")
	await _accept()
	await _until("o erro", func() -> bool: return _friends().error_key == "ROOM_ERROR_CODE")
	await _go_to(_friends().erase_button)
	for letter: int in EosRoom.CODE_LENGTH:
		await _accept()
	await _join()
	await _at(&"pick")
	_check("a escolha pedida", _pick().waiting.key == "PICK_CONFIRM")
	_check("a dificuldade é só de quem criou", _pick().levels.get_child(0).disabled)
	await _wait(1.0)
	await _accept()
	await _until("a escolha feita", func() -> bool: return _pick().waiting.key == "PICK_WAIT")
	# O cartão ocupado não aperta; um pedido que chegue mesmo assim é recusado.
	_check("cartão ocupado", _pick().cards[_main.lobby.find(1).cousin].disabled)
	_pick().choose(_main.lobby.find(1).cousin)
	await _until("a recusa", func() -> bool: return _pick().note.visible)
	await _skip_after_host()
	await _at(&"hud")
	_check("dois no spa", _main.arena.players.size() == 2)
	_check("a dificuldade de quem criou", _main.arena.spa.level == 2)
	await _build_and_wait_for_the_next_day()
	await _until("o fim da sala", func() -> bool: return _ui.dialog != null)
	_check("o aviso certo", _ui.dialog.title.key == "ENDED_HOST_TITLE")
	await _accept()
	_check("de volta ao menu", _ui.dialog == null and _ui.screen_id == &"menu")
	# A segunda sala só existe depois de quem cria sair da primeira.
	await _wait(4.0)
	await _open_friends()
	await _join()
	await _until("o fim da outra sala", func() -> bool: return _ui.dialog != null)


## O convidado pede a obra; quem hospeda fecha o dia e leva os dois ao dia seguinte.
func _finish_day() -> void:
	var spa: Spa = _main.arena.spa
	spa.money = 1000
	await _until("a obra do convidado", func() -> bool: return spa.work_plot >= 0)
	spa.phase = Spa.Phase.DONE
	await _at(&"result")
	await _wait(ResultScreen.SHIELD_SECONDS + 0.5)
	await _accept()
	await _at(&"office")
	var office: OfficeScreen = _ui.screen as OfficeScreen
	await _go_to(office.helpers[1])
	await _accept()
	_check("contratado", Office.has_helper(spa, Helper.Task.BATHS))
	await _wait(1.0)
	await _go_to(office.pay_button)
	await _accept()
	await _at(&"story")
	_check("a parcela paga", spa.paid == 1)
	await _back()
	await _at(&"office")
	office = _ui.screen as OfficeScreen
	await _go_to(office.open_button)
	await _accept()
	await _at(&"hud")
	_check("o dia 2", spa.day == 2)
	print("SALA dia 2")
	await _wait(1.0)


func _build_and_wait_for_the_next_day() -> void:
	var spa: Spa = _main.arena.spa
	await _until("o dinheiro da obra", func() -> bool: return spa.money >= 900)
	await _press(KEY_TAB, JOY_BUTTON_Y)
	await _at(&"build")
	var screen: BuildScreen = _ui.screen as BuildScreen
	_check("foco em construir", _focus() == screen.build_button)
	await _accept()
	await _until("a obra vista", func() -> bool: return spa.work_plot >= 0)
	await _at(&"result")
	_check("só quem hospeda continua", _focus().text == "ROOM_LEAVE")
	await _at(&"office")
	var office: OfficeScreen = _ui.screen as OfficeScreen
	_check("só quem hospeda abre", not office.open_button.visible)
	await _until("a contratação", func() -> bool: return Office.has_helper(spa, Helper.Task.BATHS))
	await _until("o ajudante na tela", func() -> bool: return office.helpers[1].mark.visible)
	await _skip_after_host()
	await _at(&"office")
	await _at(&"hud")
	_check("o dia 2 no convidado", spa.day == 2)


## Aceita pular só depois de quem hospeda: a cena tem de esperar pelos dois.
func _skip_after_host() -> void:
	await _at(&"story")
	await _until("o voto de quem criou", func() -> bool: return _main.lobby.count_skipping() == 1)
	await _wait(2.0)
	_check("a cena espera por mim", _ui.screen_id == &"story")
	await _back()


## Chega com o dia aberto e entra sem ninguém fazer nada.
func _late() -> void:
	await _open_friends()
	await _type_code(_code)
	await _accept()
	await _at(&"hud")
	_check("três no spa", _main.arena.players.size() == 3)
	_check("o dia já corria", _main.arena.spa.clock < _main.arena.spa.balance.seconds_on(1))
	var used: Array = _main.arena.players.map(func(one: Player) -> int: return one.cousin)
	for cousin: int in used:
		_check("primos diferentes", used.count(cousin) == 1)
	await _wait(1.0)
	await _leave_day("LEAVE_GUEST")


func _open_friends() -> void:
	await _press(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
	await _accept()
	await _at(&"friends")


func _join() -> void:
	await _type_code(_code)
	_check("foco em entrar", _focus() == _friends().join_button)
	await _accept()
	await _at(&"room")


func _type_code(code: String) -> void:
	for letter: String in code:
		await _go_to(_friends().letters.get_child(EosRoom.ALPHABET.find(letter)))
		await _accept()


func _leave_day(warning: String) -> void:
	await _press(KEY_ESCAPE, JOY_BUTTON_START)
	_check("a pausa", _ui.dialog is PauseDialog)
	# Sair é o último dos quatro botões.
	for step: int in 3:
		await _press(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
	await _accept()
	_check("a pergunta", _ui.dialog != null and _ui.dialog.body.key == warning)
	await _press(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT)
	await _accept()
	await _at(&"menu")


func _friends() -> FriendsScreen:
	return _ui.screen as FriendsScreen


func _room() -> RoomScreen:
	return _ui.screen as RoomScreen


func _pick() -> PickScreen:
	return _ui.screen as PickScreen


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


## Anda com as setas até o botão, uma direção por vez.
func _go_to(target: Control) -> void:
	for step: int in 40:
		if _focus() == target:
			return
		var from: Vector2 = _focus().get_global_rect().get_center()
		var way: Vector2 = target.get_global_rect().get_center() - from
		var before: Control = _focus()
		if absf(way.y) > 30.0:
			await _step_y(way.y)
		if _focus() == before:
			await _step_x(way.x)
		if _focus() == before:
			await _step_y(way.y)
	await _fail("foco em '%s', parou em '%s'" % [target.get("text"), _focus().get("text")])


func _step_x(way: float) -> void:
	if way > 0.0:
		await _press(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT)
	else:
		await _press(KEY_LEFT, JOY_BUTTON_DPAD_LEFT)


func _step_y(way: float) -> void:
	if way > 0.0:
		await _press(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
	else:
		await _press(KEY_UP, JOY_BUTTON_DPAD_UP)


func _accept() -> void:
	await _press(KEY_ENTER, JOY_BUTTON_A)


func _back() -> void:
	await _press(KEY_ESCAPE, JOY_BUTTON_B)


func _press(key: Key, button: JoyButton) -> void:
	# O foco anda pela posição dos botões, que só existe depois de um quadro.
	await _frames(2)
	for pressed: bool in [true, false]:
		var event: InputEvent
		if _pad:
			var push: InputEventJoypadButton = InputEventJoypadButton.new()
			push.button_index = button
			push.pressed = pressed
			event = push
		else:
			var tap: InputEventKey = InputEventKey.new()
			tap.keycode = key
			tap.physical_keycode = key
			tap.pressed = pressed
			event = tap
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _at(id: StringName) -> void:
	await _until("a tela %s" % id, func() -> bool: return _ui.screen_id == id)


func _until(what: String, condition: Callable) -> void:
	var limit: int = Time.get_ticks_msec() + int(STEP_SECONDS * 1000)
	while not condition.call():
		if Time.get_ticks_msec() > limit:
			await _fail(what)
		await get_tree().process_frame


func _check(what: String, is_right: bool) -> void:
	if not is_right:
		_fail(what)


func _fail(what: String) -> void:
	var dialog: String = _ui.dialog.title.key if _ui.dialog != null else "nenhum"
	print("SALA %s FALHOU: %s (tela %s, diálogo %s)" % [_role, what, _ui.screen_id, dialog])
	get_tree().quit(1)
	# Parado até o processo sair.
	await _wait(STEP_SECONDS)
