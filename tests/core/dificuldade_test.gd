extends GdUnitTestSuite

## Três dificuldades (US-12).


func test_only_patience_and_the_number_of_clients_change() -> void:
	var states: Array[Dictionary] = []
	var clients: Array[Array] = []
	for level: int in 3:
		var spa: Spa = _open(level, 5)
		var state: Dictionary = spa.pack()
		assert_int(spa.arrivals.size()).is_equal([7, 9, 11][level])
		Bench.run(spa, 6.0)
		assert_float(spa.clients[0].patience_most).is_equal([90.0, 60.0, 45.0][level])
		clients.append(spa.clients[0].pack())
		state.erase("arrivals")
		state.erase("level")
		states.append(state)
	for level: int in 2:
		assert_dict(states[level]).is_equal(states[2])
	var names: PackedStringArray = Client.new().fields()
	for index: int in names.size():
		if not names[index].begins_with("patience"):
			assert_that(clients[0][index]).is_equal(clients[2][index])


func test_level_only_changes_between_days() -> void:
	var spa: Spa = Bench.spa(1, 1)
	assert_bool(Office.set_level(spa, 2)).is_false()
	spa.phase = Spa.Phase.DONE
	for wrong: int in [-1, 3]:
		assert_bool(Office.set_level(spa, wrong)).is_false()
	assert_bool(Office.set_level(spa, 2)).is_true()


## A gorjeta e o alívio são parte da paciência do dia, nunca mais do que o combinado.
func test_the_tip_never_passes_half_of_the_price(
	level: int, _test_parameters: Array = [[0], [1], [2]]
) -> void:
	var spa: Spa = _open(level, 1)
	Bench.run(spa, 5.1)
	var client: Client = spa.clients[0]
	client.phase = Client.Phase.WANTS_TOWEL
	client.room = 0
	spa.rooms[0].client = client.id
	spa.rooms[0].wants_towel = true
	spa._deliver_towel(Bench.thing(spa, Thing.Kind.TOWEL), 0)
	assert_int(spa.earned).is_equal(30)


func _open(level: int, day: int) -> Spa:
	var spa: Spa = Bench.spa()
	Office.set_level(spa, level)
	# O primeiro a chegar não tem mania, que também mexe na paciência.
	spa.next_client = 2
	spa.start_day(day)
	return spa
