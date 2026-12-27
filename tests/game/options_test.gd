extends GdUnitTestSuite

## US-15: as opções persistem, e o que estiver estragado volta ao padrão.

var _real: String = Options.path
## Por processo: `create_temp_dir` é da máquina toda, e outra parte da suíte a apaga.
var _folder: String = OS.get_temp_dir().path_join("banho_options_%d" % OS.get_process_id())
var _options: Options


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(_folder)
	Options.path = _folder + "/options.cfg"
	DirAccess.remove_absolute(Options.path)
	_options = Options.new()


func after_test() -> void:
	Options.path = _options_missing()
	Options.current.load_file()
	Options.path = _real


func after() -> void:
	DirAccess.remove_absolute(_folder + "/options.cfg")
	DirAccess.remove_absolute(_folder)


func _options_missing() -> String:
	return _folder + "/nenhum.cfg"


func _write(text: String) -> void:
	var file: FileAccess = FileAccess.open(Options.path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	return event


func _volume(bus: StringName) -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))


func test_loading_without_a_file_keeps_defaults_and_writes_nothing() -> void:
	_options.volume_music = 0.2
	_options.load_file()
	assert_float(_options.volume_music).is_equal(1.0)
	assert_bool(FileAccess.file_exists(Options.path)).is_false()


func test_every_option_survives_reopening() -> void:
	var chosen: Dictionary[StringName, Variant] = {
		&"volume_master": 0.5,
		&"volume_music": 0.0,
		&"volume_sfx": 0.25,
		&"text_scale": 1.5,
		&"reduce_motion": true,
		&"captions": false,
		&"fullscreen": true,
		&"cousin": 3,
		&"toggle_use": true,
		&"license": "1",
	}
	assert_array(chosen.keys()).contains_exactly_in_any_order(Options.NAMES)
	for option: StringName in chosen:
		_options.set(option, chosen[option])
	assert_int(_options.save()).is_equal(OK)
	var reopened: Options = Options.new()
	reopened.load_file()
	for option: StringName in chosen:
		assert_that(reopened.get(option)).override_failure_message(option).is_equal(chosen[option])
	assert_float(_volume(&"Master")).is_equal_approx(0.5, 0.001)
	assert_float(_volume(&"Music")).is_equal(0.0)
	assert_float(_volume(&"Sfx")).is_equal_approx(0.25, 0.001)


func test_an_invalid_value_falls_back_alone() -> void:
	_write(
		"""[options]
volume_master="alto"
volume_music=7.0
volume_sfx=nan
text_scale=0.5
reduce_motion=1
captions="sim"
fullscreen="sim"
cousin=4
"""
	)
	_options.load_file()
	var defaults: Options = Options.new()
	for option: StringName in Options.NAMES:
		assert_that(_options.get(option)).override_failure_message(option).is_equal(
			defaults.get(option)
		)


func test_a_broken_file_gives_defaults() -> void:
	_write("[options\nvolume_master=((( \u0001")
	_options.load_file()
	assert_float(_options.volume_master).is_equal(1.0)


func test_values_set_by_the_interface_stay_in_range() -> void:
	_options.volume_sfx = -1.0
	_options.text_scale = 9.0
	assert_float(_options.volume_sfx).is_equal(0.0)
	assert_float(_options.text_scale).is_equal(1.5)


func test_rebound_keys_survive_reopening() -> void:
	_options.load_file()
	assert_str(Controls.rebind(&"use", _key(KEY_E), true)).is_empty()
	_options.save()
	_options.load_file()
	assert_array(Controls.codes_of(&"use", false)).contains_exactly(["key:%d" % KEY_E])
	assert_array(Controls.codes_of(&"grab", false)).contains_exactly(["key:%d" % KEY_SPACE])


func test_resetting_after_a_swap_survives_reopening() -> void:
	_options.load_file()
	Controls.rebind(&"use", _key(KEY_E), true)
	Controls.reset(&"use")
	var before: Array = Controls.KEYS.keys().map(Controls.codes_of.bind(false))
	_options.save()
	_options.load_file()
	assert_array(Controls.KEYS.keys().map(Controls.codes_of.bind(false))).is_equal(before)


## Voltar o Usar atrás só depois de o Pegar ter sido conferido cria o conflito do Pegar.
func test_reverting_one_binding_rechecks_the_others() -> void:
	_write(
		(
			"""[keyboard]
grab=PackedStringArray("key:%d")
use=PackedStringArray("key:%d")
"""
			% [KEY_SPACE, KEY_SHIFT]
		)
	)
	_options.load_file()
	for action: StringName in [&"use", &"grab", &"dash"]:
		assert_array(Controls.codes_of(action, false)).override_failure_message(action).is_equal(
			Array(Controls.default_codes(action, false))
		)


func test_rebound_buttons_survive_reopening_and_bad_ones_do_not() -> void:
	_options.load_file()
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_X
	Controls.rebind(&"grab", event, true)
	_options.save()
	_options.load_file()
	assert_array(Controls.codes_of(&"grab", true)).contains_exactly(["button:%d" % JOY_BUTTON_X])
	assert_array(Controls.codes_of(&"use", true)).contains_exactly(["button:%d" % JOY_BUTTON_A])
	_write(
		'''[gamepad]
grab=PackedStringArray("key:74")
use=PackedStringArray("button:9999")
'''
	)
	_options.load_file()
	assert_array(Controls.codes_of(&"grab", true)).contains_exactly(["button:%d" % JOY_BUTTON_A])
	assert_array(Controls.codes_of(&"use", true)).contains_exactly(["button:%d" % JOY_BUTTON_X])


## A cópia sobraria na troca, e duas ações ficariam com a mesma tecla.
func test_a_key_written_twice_counts_once() -> void:
	_write('[keyboard]\nuse=PackedStringArray("key:74", "key:74")\n')
	_options.load_file()
	assert_array(Controls.codes_of(&"use", false)).contains_exactly(["key:74"])
	Controls.rebind(&"grab", _key(KEY_J), true)
	assert_array(Controls.codes_of(&"use", false)).contains_exactly(["key:%d" % KEY_E])


func test_loading_tells_the_interface() -> void:
	var told: Array[bool] = []
	_options.changed.connect(func() -> void: told.append(true))
	_options.load_file()
	assert_array(told).has_size(1)


func test_a_bad_binding_in_the_file_keeps_the_default() -> void:
	# Entrada que não existe, botão na seção do teclado e tecla de outra ação.
	_write(
		(
			"""[keyboard]
use=PackedStringArray("key:abc")
crouch=PackedStringArray("button:1")
grab=PackedStringArray("key:%d")
up="W"
down=PackedStringArray()
dash=PackedStringArray("key:5")
build=PackedStringArray("key:999999999")
pause=PackedStringArray("key:99999999999999999999")
"""
			% KEY_A
		)
	)
	_options.load_file()
	for action: StringName in Controls.KEYS:
		assert_array(Controls.codes_of(action, false)).override_failure_message(action).is_equal(
			Array(Controls.default_codes(action, false))
		)
