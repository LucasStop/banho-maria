extends GdUnitTestSuite

## GDD §5: apontar um lugar. O pedido do convidado vem da rede e não é confiável.

const NEAR: Vector2 = Vector2(6, 5)

var _main: Main


func before_test() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	_main = auto_free(load(path).instantiate())
	add_child(_main)
	_main.play_alone()
	NetworkTime.stop()


func after_test() -> void:
	PlayerInput.blocked = false


func test_a_place_shows_and_goes_away_without_touching_the_spa() -> void:
	var before: Dictionary = _main.arena.spa.pack()
	_main.pings.point(NEAR)
	assert_vector(_main.pings.spots[1]).is_equal(NEAR)
	_main.pings._process(_main.arena.spa.balance.ping_seconds + 0.1)
	assert_dict(_main.pings.spots).is_empty()
	assert_dict(_main.arena.spa.pack()).is_equal(before)


func test_strange_places_and_strangers_are_refused() -> void:
	for at: Vector2 in [Vector2(NAN, 1), Vector2(1, NAN), Vector2.INF, Vector2(-1, 1), NEAR * 99]:
		_main.pings._accept(1, at)
	_main.pings._accept(99, NEAR)
	assert_dict(_main.pings.spots).is_empty()


func test_no_one_floods_the_screen() -> void:
	_main.pings.point(NEAR)
	_main.pings.point(NEAR + Vector2.RIGHT)
	assert_vector(_main.pings.spots[1]).is_equal(NEAR)


func test_the_mark_of_who_left_goes_away() -> void:
	_main.arena.add_player(7, 1)
	_main.pings._show(7, NEAR)
	_main.arena.remove_player(7)
	_main.pings._process(0.0)
	assert_dict(_main.pings.spots).is_empty()


func test_the_mouse_points_at_the_floor_it_sees() -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_MIDDLE
	click.pressed = true
	click.position = _main.view.on_screen(Blocks.at(NEAR))
	_main.pings._unhandled_input(click)
	assert_vector(_main.pings.spots[1]).is_equal_approx(NEAR, Vector2(0.2, 0.2))


func test_the_controller_points_ahead_and_a_menu_blocks_it() -> void:
	var push: InputEventJoypadButton = InputEventJoypadButton.new()
	push.button_index = JOY_BUTTON_DPAD_UP
	push.pressed = true
	PlayerInput.blocked = true
	_main.pings._unhandled_input(push)
	assert_dict(_main.pings.spots).is_empty()
	PlayerInput.blocked = false
	var me: Person = _main.arena.mine().person
	me.pos = NEAR
	me.facing = Vector2.RIGHT
	_main.pings._unhandled_input(push)
	var ahead: float = _main.arena.spa.balance.ping_distance
	assert_vector(_main.pings.spots[1]).is_equal(NEAR + Vector2.RIGHT * ahead)
