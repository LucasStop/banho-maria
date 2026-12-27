extends GdUnitTestSuite

## Jogar sozinho, sem internet, sem addon da Epic e sem credencial (US-06).


func test_the_game_opens_in_a_day_with_a_helper_in_the_laundry() -> void:
	var main: Main = auto_free(load("res://game/main.tscn").instantiate())
	add_child(main)
	var spa: Spa = main.arena.spa
	assert_int(spa.phase).is_equal(Spa.Phase.OPEN)
	assert_int(spa.people.size()).is_equal(1)
	assert_int(spa.helpers.size()).is_equal(1)
	assert_int(spa.helpers[0].task).is_equal(Helper.Task.LAUNDRY)
	assert_int(main.multiplayer.get_peers().size()).is_equal(0)


func test_every_day_can_be_played_alone_to_the_end() -> void:
	var spa: Spa = Bench.spa()
	spa.add_helper(Helper.Task.LAUNDRY)
	for day: int in range(1, 11):
		assert_str(Bench.play_day(spa, day)).is_empty()
		assert_int(spa.phase).is_equal(Spa.Phase.DONE)
		assert_int(spa.served).is_greater(0)
