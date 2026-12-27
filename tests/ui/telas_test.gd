extends GdUnitTestSuite

## US-06, US-13 e US-14: do menu ao dia e de volta, sozinho, só com o teclado ou só
## com o controle, sempre pelos botões.

var _file: String = "user://telas_test_%d.json" % OS.get_process_id()
var _options: String = "user://telas_test_%d.cfg" % OS.get_process_id()
var _main: Main
var _pad: bool


func before_test() -> void:
	SpaFile.path = _file
	SpaFile.erase()
	Options.current.cousin = 0
	# O jogo relê as opções ao abrir: a licença aceita precisa estar no arquivo.
	Options.path = _options
	Options.current.license = LicenseScreen.VERSION
	Options.current.save()


func after_test() -> void:
	DirAccess.remove_absolute(_options)
	Options.path = ""
	SpaFile.erase()
	SpaFile.path = ""
	Options.current.load_file()


func _open(pad: bool) -> void:
	_pad = pad
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	_main = auto_free(load(path).instantiate())
	add_child(_main)
	# O teste anda o jogo à mão, sem esperar o relógio.
	NetworkTime.stop()


## Um spa no fim do dia 4, com R$ 340 e uma parcela paga.
func _save_spa() -> void:
	var spa: Spa = Bench.spa()
	spa.day = 4
	spa.money = 340
	spa.paid = 1
	SpaFile.save(SpaFile.describe(spa))


## Aperta e solta, como a pessoa faria, no aparelho deste teste.
func _press(key: Key, button: JoyButton) -> void:
	# O foco anda pela posição dos botões, que só existe depois de um quadro.
	await get_tree().process_frame
	for pressed: bool in [true, false]:
		if _pad:
			var push: InputEventJoypadButton = InputEventJoypadButton.new()
			push.device = 0
			push.button_index = button
			push.pressed = pressed
			get_viewport().push_input(push)
		else:
			var tap: InputEventKey = InputEventKey.new()
			tap.keycode = key
			tap.physical_keycode = key
			tap.pressed = pressed
			get_viewport().push_input(tap)


func _accept() -> void:
	await _press(KEY_ENTER, JOY_BUTTON_A)


func _back() -> void:
	await _press(KEY_ESCAPE, JOY_BUTTON_B)


func _pause() -> void:
	await _press(KEY_ESCAPE, JOY_BUTTON_START)


func _down() -> void:
	await _press(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)


## Sair é o último dos quatro botões da pausa.
func _to_leave() -> void:
	for step: int in 3:
		await _down()


func _right() -> void:
	await _press(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT)


func _id() -> StringName:
	return _main.ui.screen_id


## T00: a licença vem antes do menu, uma vez só, e fica guardada.
func test_the_licence_is_asked_only_once(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	DirAccess.remove_absolute(_options)
	_open(pad)
	assert_str(_id()).is_equal("license")
	await _back()
	assert_str(_id()).is_equal("license")
	await _accept()
	assert_str(_id()).is_equal("menu")
	Options.current.license = ""
	Options.current.load_file()
	assert_str(Options.current.license).is_equal(LicenseScreen.VERSION)


func test_from_the_menu_to_the_day_with_one_device(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	_open(pad)
	assert_str(_id()).is_equal("menu")
	assert_int(_main.arena.players.size()).is_zero()
	assert_bool(_main.arena.halted).is_true()
	await _accept()
	assert_str(_id()).is_equal("pick")
	# De "Começar" até o cartão do Otávio, que fica logo acima.
	await _press(KEY_UP, JOY_BUTTON_DPAD_UP)
	await _accept()
	(_main.ui.screen as PickScreen).levels.get_child(2).grab_focus()
	await _accept()
	(_main.ui.screen as PickScreen).start_button.grab_focus()
	await _accept()
	assert_str(_id()).is_equal("story")
	await _back()
	assert_str(_id()).is_equal("hud")
	assert_int(Options.current.cousin).is_equal(3)
	assert_int(_main.arena.spa.level).is_equal(2)
	assert_int(_main.arena.spa.phase).is_equal(Spa.Phase.OPEN)
	assert_int(_main.arena.spa.helpers.size()).is_equal(1)
	assert_bool(_main.arena.halted).is_false()


func test_the_pause_stops_the_day_and_leaving_asks_first(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	_open(pad)
	_main.play_alone()
	await _pause()
	assert_bool(_main.arena.halted).is_true()
	assert_bool(PlayerInput.blocked).is_true()
	var clock: float = _main.arena.spa.clock
	_main.arena._on_tick(1.0, 1)
	assert_float(_main.arena.spa.clock).is_equal(clock)
	await _back()
	assert_object(_main.ui.dialog).is_null()
	_main.arena._on_tick(1.0, 2)
	assert_float(_main.arena.spa.clock).is_less(clock)
	await _pause()
	await _to_leave()
	await _accept()
	# A confirmação começa no botão que não perde nada.
	assert_str(_main.ui.dialog.title.key).is_equal("LEAVE_TITLE")
	await _accept()
	assert_str(_id()).is_equal("hud")
	await _pause()
	await _to_leave()
	await _accept()
	await _right()
	await _accept()
	assert_str(_id()).is_equal("menu")
	assert_int(_main.arena.players.size()).is_zero()


func test_the_saved_spa_continues(pad: bool, _test_parameters: Array = [[false], [true]]) -> void:
	_save_spa()
	_open(pad)
	var words: Array = _main.ui.screen.find_children("*", "UiLabel", true, false)
	var texts: Array = words.map(func(label: UiLabel) -> String: return label.text)
	assert_array(texts).contains(["Dia 5 · R$ 340 · 1 de 5 parcelas"])
	await _accept()
	assert_str(_id()).is_equal("office")
	assert_int(_main.arena.spa.day).is_equal(4)
	assert_int(_main.arena.spa.money).is_equal(340)


## O spa antigo só some quando o novo começa: desistir na escolha não perde nada.
func test_starting_over_asks_and_erases_only_at_the_start(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	_save_spa()
	_open(pad)
	await _down()
	await _accept()
	assert_str(_main.ui.dialog.title.key).is_equal("RESTART_TITLE")
	assert_str(_main.ui.dialog.body.text).contains("dia 5")
	await _accept()
	assert_object(_main.ui.dialog).is_null()
	(_main.ui.screen as MenuScreen).ask_restart()
	await _right()
	await _accept()
	assert_str(_id()).is_equal("pick")
	await _back()
	assert_str(_id()).is_equal("menu")
	assert_dict(SpaFile.read()).is_not_empty()
	_main.start_over(1, 0)
	assert_dict(SpaFile.read()).is_empty()
	assert_int(_main.arena.spa.day).is_equal(1)


## Só a aparência muda, e o primo escolhido é o que aparece.
func test_the_chosen_cousin_is_the_one_drawn() -> void:
	_open(false)
	for cousin: int in Player.COUSINS.size():
		_main.start_over(cousin, 1)
		assert_str(_main.arena.players[0]._body.who).is_equal(Player.COUSINS[cousin])


## O botão que fecha a pausa também é o de pegar: não pode agir no spa.
func test_the_button_that_closes_a_menu_does_not_act() -> void:
	_open(false)
	_main.play_alone()
	var input: PlayerInput = _main.arena.players[0].input
	var taps: Array[int] = []
	input.tapped.connect(func(verb: int) -> void: taps.append(verb))
	PauseDialog.open(_main.ui)
	Input.action_press(&"grab")
	Input.action_press(&"use")
	input._process(0.0)
	_main.ui.close_dialog()
	input._process(0.0)
	input.gather()
	assert_array(taps).is_empty()
	assert_bool(input.use).is_false()
	Input.action_release(&"grab")
	Input.action_release(&"use")
	input._process(0.0)
	Input.action_press(&"use")
	input._process(0.0)
	input.gather()
	assert_array(taps).contains_exactly([Spa.Verb.USE])
	assert_bool(input.use).is_true()
	Input.action_release(&"use")


## US-07: o código entra só pelo teclado, sem mouse e sem as letras da tela.
func test_a_room_code_is_typed_with_the_keyboard_alone() -> void:
	_open(false)
	_main._enet = "127.0.0.1"
	_main.ui.go(&"friends")
	var form: FriendsScreen = _main.ui.screen as FriendsScreen
	await _right()
	await _press(KEY_UP, JOY_BUTTON_DPAD_UP)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(form.field)
	for letter: String in "k7m2q":
		await _type(letter)
	assert_str(form.field.text).is_equal("K7M2Q")
	await _accept()
	assert_bool(form.waiting).is_true()
	await _back()
	assert_bool(form.waiting).is_false()


## US-07: toda falha da Epic tem uma frase, no próprio formulário.
func test_every_room_failure_has_a_text() -> void:
	_open(false)
	for failure: EosRoom.Failure in EosRoom.Failure.values():
		if failure == EosRoom.Failure.NONE:
			continue
		_main.ui.go(&"friends")
		var form: FriendsScreen = _main.ui.screen as FriendsScreen
		form._wait(true)
		_main.ui.room_ended(failure, Session.Reason.CONNECT_FAILED)
		assert_str(tr(form.error_key)).is_not_equal(form.error_key)
		assert_object(_main.ui.dialog).is_null()


## US-07: a sala acabou. Volta ao menu, com o motivo, e dá para jogar sozinho.
func test_the_end_of_a_room_goes_back_to_the_menu(
	reason: Session.Reason,
	title: String,
	_test_parameters: Array = [
		[Session.Reason.HOST_LEFT, "ENDED_HOST_TITLE"], [Session.Reason.DROPPED, "ENDED_DROP_TITLE"]
	]
) -> void:
	_save_spa()
	_open(false)
	_main.play_alone()
	_main.session = Session.new()
	_main.add_child(_main.session)
	_main._on_ended(reason)
	assert_str(_id()).is_equal("menu")
	assert_str(_main.ui.dialog.title.key).is_equal(title)
	assert_bool(_main.arena.players.is_empty()).is_true()
	assert_bool(_main.arena.halted).is_true()
	await _accept()
	assert_object(_main.ui.dialog).is_null()
	await _accept()
	assert_str(_id()).is_equal("office")
	assert_int(_main.arena.spa.day).is_equal(4)


func _type(letter: String) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		event.physical_keycode = event.keycode
		event.unicode = letter.unicode_at(0)
		event.pressed = pressed
		get_viewport().push_input(event)
		await get_tree().process_frame


## Toda chave usada nas telas tem texto.
func test_every_text_exists() -> void:
	var used: RegEx = RegEx.create_from_string('"([A-Z]+(?:_[A-Z]+)+)"')
	for folder: String in ["res://ui/", "res://ui/screens/", "res://ui/components/"]:
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			for found: RegExMatch in used.search_all(FileAccess.get_file_as_string(folder + file)):
				var key: String = found.get_string(1)
				assert_str(tr(key)).override_failure_message(key + " em " + file).is_not_equal(key)


func test_every_object_has_a_name_in_the_hud() -> void:
	for part: String in HudSigns.TOWELS + HudSigns.TOOLS.slice(1):
		for key: String in ["ITEM" + part, "HAND" + part]:
			assert_str(tr(key)).is_not_equal(key)


func test_money_is_written_the_brazilian_way() -> void:
	assert_str(UiKit.cash(0)).is_equal("R$ 0")
	assert_str(UiKit.cash(340)).is_equal("R$ 340")
	assert_str(UiKit.cash(1234567)).is_equal("R$ 1.234.567")
