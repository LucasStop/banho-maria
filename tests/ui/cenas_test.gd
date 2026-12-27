extends GdUnitTestSuite

## T07 e US-18: a história sozinho, do primeiro dia à última parcela. Em grupo, a
## votação está em `lobby_test.gd` e em `rooms.sh`.

var _file: String = "user://cenas_test_%d.json" % OS.get_process_id()
var _main: Main
var _spa: Spa


func before_test() -> void:
	SpaFile.path = _file
	SpaFile.erase()
	_main = auto_free(load("res://game/main.tscn").instantiate())
	add_child(_main)


func after_test() -> void:
	SpaFile.erase()
	SpaFile.path = ""
	Options.current.load_file()


func _start() -> void:
	_main.start_over(0, Office.MEDIUM)
	NetworkTime.stop()
	_spa = _main.arena.spa


func _office(day: int, money: int, paid: int) -> void:
	_start()
	_main.lobby.end_tale()
	_spa.day = day
	_spa.money = money
	_spa.paid = paid
	_spa.phase = Spa.Phase.DONE
	_main.ui.go(&"office")


func _id() -> StringName:
	return _main.ui.screen_id


func _story() -> StoryScreen:
	return _main.ui.screen as StoryScreen


func _press(key: Key, button: JoyButton, pad: bool) -> void:
	await get_tree().process_frame
	for pressed: bool in [true, false]:
		if pad:
			var push: InputEventJoypadButton = InputEventJoypadButton.new()
			push.button_index = button
			push.pressed = pressed
			get_viewport().push_input(push)
		else:
			var tap: InputEventKey = InputEventKey.new()
			tap.keycode = key
			tap.pressed = pressed
			get_viewport().push_input(tap)


func test_every_page_has_its_text() -> void:
	assert_int(StoryScreen.PAGES.size()).is_equal(Bench.spa().balance.debts.size() + 1)
	for tale: int in StoryScreen.PAGES.size():
		assert_str(tr("TALE_%d" % tale)).is_not_equal("TALE_%d" % tale)
		for page: int in StoryScreen.PAGES[tale]:
			var key: String = StoryScreen.text_key(tale, page)
			assert_str(tr(key)).is_not_equal(key)


func test_the_first_day_waits_for_the_story(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	_start()
	assert_str(_id()).is_equal("story")
	var clock: float = _spa.clock
	_main.arena._on_tick(1.0, 1)
	assert_float(_spa.clock).is_equal(clock)
	for page: int in 3:
		assert_int(_story().page).is_equal(page)
		await _press(KEY_ENTER, JOY_BUTTON_A, pad)
	assert_str(_id()).is_equal("hud")
	_main.arena._on_tick(1.0, 2)
	assert_float(_spa.clock).is_less(clock)


func test_alone_the_scene_is_skipped_at_once(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	_start()
	await _press(KEY_ESCAPE, JOY_BUTTON_B, pad)
	assert_str(_id()).is_equal("hud")
	assert_object(_main.ui.dialog).is_null()


func test_no_scene_lasts_more_than_twenty_seconds() -> void:
	for tale: int in StoryScreen.PAGES.size():
		_start()
		_main.lobby.end_tale()
		_main.lobby.tell(tale)
		var screen: StoryScreen = _story()
		var seen: Array[int] = []
		for second: int in 19:
			screen._process(1.0)
			if not seen.has(screen.page):
				seen.append(screen.page)
		assert_str(_id()).is_equal("story")
		assert_int(seen.size()).is_equal(StoryScreen.PAGES[tale])
		screen._process(1.1)
		assert_str(_id()).is_equal("hud")


func test_each_payment_tells_its_scene_and_goes_back_to_the_office() -> void:
	_office(12, 1900, 0)
	for paid: int in range(1, 6):
		(_main.ui.screen as OfficeScreen).pay_button.pressed.emit()
		assert_str(_id()).is_equal("story")
		assert_int(_story()._tale).is_equal(paid)
		# A parcela já está guardada: fechar o jogo na cena não a perde.
		assert_int(SpaFile.read()["paid"]).is_equal(paid)
		_story().back()
		assert_str(_id()).is_equal("office")


## Sem quitar no dia 10, os dias extras vão até a última parcela.
func test_the_extra_days_end_with_the_last_scene() -> void:
	_office(12, 100, 4)
	assert_str((_main.ui.screen as OfficeScreen).head.title.key).is_equal("OFFICE_EXTRA_TITLE")
	_main.pay()
	assert_str(_id()).is_equal("office")
	_spa.money = 700
	_main.pay()
	assert_int(_story()._tale).is_equal(5)
	_story().back()
	assert_str((_main.ui.screen as OfficeScreen).head.title.key).is_equal("OFFICE_FREE_TITLE")


## US-19: com a dívida quitada, o spa guardado abre um dia livre com tudo que se construiu.
func test_the_spa_goes_on_after_the_story() -> void:
	_office(11, 900, 5)
	for kind: int in [Room.Kind.SAUNA, Room.Kind.MASSAGE, Room.Kind.MUD]:
		Bench.add_room(_spa, kind, kind)
	_spa.add_helper(Helper.Task.BATHS)
	_main._keep()
	_main.leave_day()
	_main.play_alone()
	NetworkTime.stop()
	assert_str(_id()).is_equal("office")
	(_main.ui.screen as OfficeScreen).open_button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(_id()).is_equal("hud")
	var spa: Spa = _main.arena.spa
	assert_int(spa.day).is_equal(12)
	assert_array(spa.kinds()).contains_exactly_in_any_order([0, 1, 2, 3])
	assert_int(spa.helpers.size()).is_equal(2)
	assert_int(spa.clients.size() + spa.arrivals.size()).is_equal(spa.balance.clients_on(10, 1, 1))
	assert_float(spa.clock).is_equal_approx(spa.balance.seconds_on(10), 0.5)
	var later: Spa = Bench.spa(1)
	for kind: int in [Room.Kind.SAUNA, Room.Kind.MASSAGE, Room.Kind.MUD]:
		Bench.add_room(later, kind, kind)
	assert_str(Bench.play_day(later, 30)).is_empty()
