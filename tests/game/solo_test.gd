extends GdUnitTestSuite

## Jogar sozinho, sem internet, sem addon da Epic e sem credencial (US-06).

const MAIN: PackedScene = preload("res://game/main.tscn")


func test_playing_alone_opens_a_day_with_a_helper_in_the_laundry() -> void:
	var main: Main = auto_free(MAIN.instantiate())
	add_child(main)
	main.play_alone()
	var spa: Spa = main.arena.spa
	assert_int(spa.phase).is_equal(Spa.Phase.OPEN)
	assert_int(spa.people.size()).is_equal(1)
	assert_int(spa.helpers.size()).is_equal(1)
	assert_int(spa.helpers[0].task).is_equal(Helper.Task.LAUNDRY)
	assert_int(main.multiplayer.get_peers().size()).is_equal(0)


## Sem chave ou sem internet, pedir uma sala não pode deixar a pessoa presa.
func test_a_room_that_cannot_open_leaves_you_free_to_play_alone() -> void:
	var main: Main = auto_free(MAIN.instantiate())
	add_child(main)
	main.ui.go(&"friends")
	var form: FriendsScreen = main.ui.screen as FriendsScreen
	form._wait(false)
	main.session = Session.new()
	main.add_child(main.session)
	main._give_up_room(EosRoom.Failure.NO_INTERNET)
	assert_str(form.error_key).is_equal("ROOM_ERROR_INTERNET")
	assert_object(main.session).is_null()
	main.play_alone()
	assert_int(main.arena.spa.phase).is_equal(Spa.Phase.OPEN)
	assert_bool(main.arena.halted).is_false()


func test_every_day_can_be_played_alone_to_the_end() -> void:
	var spa: Spa = Bench.spa()
	spa.add_helper(Helper.Task.LAUNDRY)
	for day: int in range(1, 11):
		assert_str(Bench.play_day(spa, day)).is_empty()
		assert_int(spa.phase).is_equal(Spa.Phase.DONE)
		assert_int(spa.served).is_greater(0)
