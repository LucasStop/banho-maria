extends GdUnitTestSuite

## T05 e T06: escolher obra, ver o resultado e abrir o dia, só com o teclado ou só com
## o controle.

var _file: String = "user://escritorio_test_%d.json" % OS.get_process_id()
var _main: Main
var _spa: Spa
var _pad: bool


func before_test() -> void:
	SpaFile.path = _file
	SpaFile.erase()
	Options.current.cousin = 0


func after_test() -> void:
	SpaFile.erase()
	SpaFile.path = ""
	HudScreen.learned.clear()
	Options.current.load_file()


func _open(pad: bool) -> void:
	_pad = pad
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	_main = auto_free(load(path).instantiate())
	add_child(_main)
	_main.play_alone()
	NetworkTime.stop()
	_spa = _main.arena.spa
	_spa.clients.clear()


func _press(key: Key, button: JoyButton) -> void:
	await get_tree().process_frame
	for pressed: bool in [true, false]:
		if _pad:
			var push: InputEventJoypadButton = InputEventJoypadButton.new()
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


func _build_key() -> void:
	await _press(KEY_TAB, JOY_BUTTON_Y)


func _down() -> void:
	await _press(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)


func _up() -> void:
	await _press(KEY_UP, JOY_BUTTON_DPAD_UP)


func _id() -> StringName:
	return _main.ui.screen_id


func _screen() -> BuildScreen:
	return _main.ui.screen as BuildScreen


func _office() -> OfficeScreen:
	return _main.ui.screen as OfficeScreen


## US-05: abre, escolhe o terreno, começa a obra e o dia volta a correr.
func test_building_from_the_day_with_one_device(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	_open(pad)
	_spa.money = 60
	await _build_key()
	assert_str(_id()).is_equal("build")
	assert_bool(_main.arena.halted).is_true()
	assert_bool(_screen().build_button.has_focus()).is_true()
	# Do botão até o mapa, que fica logo acima.
	await _up()
	var card: ItemCard = get_viewport().gui_get_focus_owner() as ItemCard
	assert_array(_screen().plots).contains([card])
	await _accept()
	var picked: int = _screen().plots.find(card)
	assert_int(_screen().plot).is_equal(picked)
	_screen().build_button.grab_focus()
	await _accept()
	assert_str(_id()).is_equal("hud")
	assert_int(_spa.work_plot).is_equal(picked)
	assert_int(_spa.money).is_zero()
	assert_bool(_main.arena.halted).is_false()


## O botão que abre também fecha, e não anda o foco nem age no spa.
func test_the_build_button_also_closes(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	_open(pad)
	await _build_key()
	await _build_key()
	assert_str(_id()).is_equal("hud")
	assert_int(_spa.work_plot).is_equal(-1)


## Cada estado diz por que não dá.
func test_a_room_that_cannot_be_built_says_why() -> void:
	_open(false)
	_spa.money = 70
	_main.ui.go(&"build")
	var screen: BuildScreen = _screen()
	assert_int(screen.kinds.size()).is_equal(Works.BUILDABLE.size())
	assert_str(screen.kinds[1].note.text).is_equal("Abre com a 1ª parcela")
	assert_bool(screen.kinds[1].disabled).is_true()
	_spa.paid = 1
	screen.refresh()
	assert_str(screen.kinds[1].note.text).is_equal("R$ 80. Faltam R$ 10")
	assert_str(screen.kinds[0].note.text).is_equal("R$ 60 · 4 min de obra")
	screen.build_button.grab_focus()
	Works.start(_spa, Room.Kind.BATH, 3)
	_spa.work_left = 110.0
	screen.refresh()
	assert_bool(screen.build_button.disabled).is_true()
	assert_bool(screen.back_button.has_focus()).is_true()
	assert_str(screen.note.label.text).contains("A banheira fica pronta em 1:50")


## Demolir pergunta antes, devolve metade e nunca tira a última sala nem a ocupada.
func test_demolishing_asks_first(pad: bool, _test_parameters: Array = [[false], [true]]) -> void:
	_open(pad)
	_main.ui.go(&"build")
	var screen: BuildScreen = _screen()
	screen.plot = _spa.rooms[0].plot
	screen.refresh()
	assert_bool(screen.demolish_button.disabled).is_true()
	assert_str(screen.why.key).is_equal("BUILD_ONLY")
	Bench.add_room(_spa, Room.Kind.SAUNA, 4)
	_spa.rooms[0].client = 9
	screen.refresh()
	assert_str(screen.why.key).is_equal("BUILD_INSIDE")
	screen.plot = 4
	screen.refresh()
	assert_bool(screen.demolish_button.disabled).is_false()
	screen.demolish_button.grab_focus()
	await _accept()
	assert_str(_main.ui.dialog.title.key).is_equal("DEMOLISH_SAUNA")
	# Começa no botão que não perde nada.
	await _accept()
	assert_int(_spa.rooms.size()).is_equal(2)
	var before: int = _spa.money
	screen.demolish_button.grab_focus()
	await _accept()
	await _press(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT)
	await _accept()
	assert_int(_spa.rooms.size()).is_equal(1)
	assert_int(_spa.money).is_equal(before + 40)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen.main_focus())
	assert_str(_id()).is_equal("build")


## US-04 e US-11: do fim do dia ao dia seguinte, com cada escolha guardada.
func test_from_the_end_of_the_day_to_the_next(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	_open(pad)
	_spa.money = 300
	_spa.served = 3
	_spa.phase = Spa.Phase.DONE
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(_id()).is_equal("result")
	# Quem ainda apertava pegar não pula o resultado.
	await _accept()
	await get_tree().process_frame
	assert_str(_id()).is_equal("result")
	await get_tree().create_timer(ResultScreen.SHIELD_SECONDS + 0.1).timeout
	await _accept()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(_id()).is_equal("office")
	_office().pay_button.grab_focus()
	await _accept()
	assert_int(_spa.paid).is_equal(1)
	assert_int(_spa.money).is_equal(200)
	assert_str(_id()).is_equal("story")
	await _press(KEY_ESCAPE, JOY_BUTTON_B)
	await get_tree().process_frame
	await get_tree().process_frame
	# A segunda parcela só vale no dia 4: o foco sai do botão que se apagou.
	assert_bool(_office().open_button.has_focus()).is_true()
	_office().helpers[1].grab_focus()
	await _accept()
	assert_bool(Office.has_helper(_spa, Helper.Task.BATHS)).is_true()
	_office().levels.get_child(2).grab_focus()
	await _accept()
	await get_tree().process_frame
	await get_tree().process_frame
	var kept: Dictionary = SpaFile.read()
	assert_int(kept["money"]).is_equal(120)
	assert_int(kept["paid"]).is_equal(1)
	assert_int(kept["level"]).is_equal(2)
	_office().open_button.grab_focus()
	await _accept()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(_id()).is_equal("hud")
	assert_int(_spa.day).is_equal(2)
	assert_bool(_main.office_open).is_false()
	assert_bool(_main.arena.halted).is_false()


## Guardar e sair não pergunta, e o mesmo escritório volta.
func test_saving_and_leaving_comes_back_to_the_same_office() -> void:
	_open(false)
	_spa.money = 230
	_spa.phase = Spa.Phase.DONE
	_main._keep()
	_main.ui.go(&"office")
	Office.pay(_spa)
	_main._keep()
	_office().leave_button.grab_focus()
	await _accept()
	assert_str(_id()).is_equal("menu")
	assert_object(_main.ui.dialog).is_null()
	_main.play_alone()
	assert_str(_id()).is_equal("office")
	assert_int(_main.arena.spa.money).is_equal(130)
	assert_int(_main.arena.spa.paid).is_equal(1)
	assert_str(_office().open_button.text).is_equal("Abrir o dia 2")


func test_the_office_says_why_a_payment_waits() -> void:
	_open(false)
	_spa.phase = Spa.Phase.DONE
	_spa.day = 2
	_spa.paid = 1
	_spa.money = 60
	_main.ui.go(&"office")
	assert_str(_office().why.text).is_equal("A 2ª parcela pode ser paga a partir do dia 4.")
	_spa.day = 3
	_office().refresh()
	assert_str(_office().why.text).contains("Faltam R$ 140 para a 2ª parcela")
	assert_str(_office().helpers[1].note.text).is_equal("R$ 80. Faltam R$ 20")
	assert_str(_office().helpers[3].note.key).is_equal("HELPER_LOCKED")
	_spa.day = 10
	_office().refresh()
	assert_bool(_office().extra.visible).is_true()
	_spa.paid = 5
	_office().refresh()
	assert_str(_office().head.title.key).is_equal("OFFICE_FREE_TITLE")
	assert_bool(_office().pay_button.visible).is_false()
	assert_bool(_office().extra.visible).is_false()


func test_the_result_has_a_line_for_every_day() -> void:
	var spa: Spa = Bench.spa()
	for day: Array in [
		[9, 2, 99, "RESULT_JOKE", "MESS_FLOOD"],
		[1, 0, 0, "RESULT_JOKE_PERFECT", "MESS_NONE"],
		[1, 1, 1, "RESULT_JOKE_ONE", "MESS_SPILL"],
		[0, 3, 0, "RESULT_JOKE_BAD", "MESS_ANGRY"],
	]:
		spa.served = day[0]
		spa.angry = day[1]
		spa.worst_spill = day[2]
		assert_str(ResultScreen.joke_of(spa)[0]).is_equal(day[3])
		assert_str(ResultScreen.mess_of(spa)[0]).is_equal(day[4])
