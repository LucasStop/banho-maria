extends GdUnitTestSuite

## Teclado e controle chegam iguais aos comandos (GDD, seção 5).

var input: PlayerInput
var taps: Array[int] = []


func before_test() -> void:
	taps.clear()
	input = auto_free(PlayerInput.new())
	input.tapped.connect(func(verb: int) -> void: taps.append(verb))
	add_child(input)
	# Aqui quem chama é `_read`; a engine contaria o mesmo toque outra vez.
	input.set_process(false)


func after_test() -> void:
	Options.current.toggle_use = false
	PlayerInput.blocked = false
	for action: StringName in Controls.KEYS:
		Input.action_release(action)


func test_keyboard() -> void:
	for code: Key in [KEY_D, KEY_E, KEY_SPACE, KEY_SHIFT]:
		_key(code, true)
	_read()
	assert_vector(input.move).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.01)
	_check_buttons()
	for code: Key in [KEY_D, KEY_E, KEY_SPACE, KEY_SHIFT]:
		_key(code, false)
	await _check_released()


func test_gamepad() -> void:
	_stick(JOY_AXIS_LEFT_Y, -1.0)
	for code: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B]:
		_button(code, true)
	_read()
	assert_vector(input.move).is_equal_approx(Vector2.UP, Vector2.ONE * 0.01)
	_check_buttons()
	_stick(JOY_AXIS_LEFT_Y, 0.0)
	for code: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B]:
		_button(code, false)
	await _check_released()


## Segurar o botão pede uma vez só.
func test_holding_asks_once() -> void:
	_key(KEY_E, true)
	_read()
	await _next_frame()
	_read()
	assert_array(taps).is_equal([Spa.Verb.GRAB])


func test_stick_at_rest_does_not_walk() -> void:
	_stick(JOY_AXIS_LEFT_X, 0.1)
	_read()
	assert_vector(input.move).is_equal(Vector2.ZERO)


## A tela é mais rápida que a rede: um toque curto não pode sumir entre dois passos.
func test_short_tap_is_not_lost() -> void:
	_key(KEY_E, true)
	input._process(0.0)
	_key(KEY_E, false)
	input.gather()
	assert_array(taps).is_equal([Spa.Verb.GRAB])


## Com "um toque liga", usar fica valendo sem segurar; outro toque, pegar ou largar e
## um menu desligam.
func test_use_can_be_a_switch() -> void:
	Options.current.toggle_use = true
	await _tap_key(KEY_SPACE)
	assert_bool(input.use).is_true()
	await _tap_key(KEY_SPACE)
	assert_bool(input.use).is_false()
	await _tap_key(KEY_SPACE)
	await _tap_key(KEY_E)
	assert_bool(input.use).is_false()
	await _tap_key(KEY_SPACE)
	PlayerInput.blocked = true
	_read()
	PlayerInput.blocked = false
	_read()
	assert_bool(input.use).is_false()


func _tap_key(code: Key) -> void:
	_key(code, true)
	_read()
	_key(code, false)
	await _next_frame()
	_read()


## O botão que fechou o menu só volta a valer depois de solto.
func test_a_menu_on_top_stops_the_character() -> void:
	_key(KEY_D, true)
	_key(KEY_E, true)
	_key(KEY_SPACE, true)
	PlayerInput.blocked = true
	_read()
	assert_vector(input.move).is_equal(Vector2.ZERO)
	assert_bool(input.use).is_false()
	PlayerInput.blocked = false
	_read()
	assert_vector(input.move).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.01)
	assert_bool(input.use).is_false()
	assert_array(taps).is_empty()
	for code: Key in [KEY_D, KEY_E, KEY_SPACE]:
		_key(code, false)
	_read()
	await _next_frame()
	_key(KEY_SPACE, true)
	_read()
	assert_bool(input.use).is_true()
	assert_array(taps).contains_exactly([Spa.Verb.USE])
	_key(KEY_SPACE, false)


func _check_buttons() -> void:
	assert_array(taps).contains_exactly_in_any_order([Spa.Verb.GRAB, Spa.Verb.USE])
	assert_bool(input.use).is_true()
	assert_bool(input.dash).is_true()


func _check_released() -> void:
	taps.clear()
	await _next_frame()
	_read()
	assert_array(taps).is_empty()
	assert_vector(input.move).is_equal(Vector2.ZERO)
	assert_bool(input.use).is_false()
	assert_bool(input.dash).is_false()


## "Acabou de apertar" vale pelo quadro inteiro, então espera ele virar.
func _next_frame() -> void:
	var now: int = Engine.get_process_frames()
	while Engine.get_process_frames() <= now + 1:
		await get_tree().process_frame


func _read() -> void:
	input._process(0.0)
	input.gather()


func _key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	_send(event)


func _button(code: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = pressed
	_send(event)


func _stick(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	_send(event)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
