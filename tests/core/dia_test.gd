extends GdUnitTestSuite

## Dia com começo e fim (US-04) e estado que se guarda e se manda.


func test_every_day_can_be_played_to_the_end() -> void:
	var spa: Spa = Bench.spa()
	for day: int in range(1, 11):
		var expected: int = spa.balance.clients_on(day, 1, Office.MEDIUM)
		assert_str(Bench.play_day(spa, day)).is_empty()
		assert_int(spa.served + spa.angry).is_equal(expected)
		assert_int(spa.served).is_greater(0)


func test_two_people_get_more_clients() -> void:
	var spa: Spa = Bench.spa(2)
	assert_str(Bench.play_day(spa, 2)).is_empty()
	assert_int(spa.served + spa.angry).is_equal(9)
	assert_int(spa.served).is_greater(spa.angry)


func test_door_closes_and_whoever_is_inside_can_still_be_served() -> void:
	var spa: Spa = Bench.spa(1, 1)
	Bench.run(spa, spa.clock - 1.0)
	spa.clients.clear()
	var late: Client = _seat(spa)
	Bench.run(spa, 2.0)
	assert_int(spa.phase).is_equal(Spa.Phase.CLOSING)
	assert_array(spa.arrivals).is_empty()
	var left: float = late.patience
	Bench.run(spa, 30.0)
	assert_float(late.patience).is_equal(left)
	assert_int(spa.phase).is_equal(Spa.Phase.CLOSING)
	Bench.run(spa, 31.0)
	assert_int(spa.phase).is_equal(Spa.Phase.DONE)
	assert_array(spa.clients).is_empty()


func test_who_is_left_after_the_deadline_counts_as_angry() -> void:
	var spa: Spa = Bench.spa(1, 1)
	Bench.run(spa, spa.clock - 0.1)
	spa.clients.clear()
	var before: int = spa.angry
	_seat(spa)
	Bench.run(spa, 61.0)
	assert_int(spa.phase).is_equal(Spa.Phase.DONE)
	assert_int(spa.angry).is_equal(before + 1)
	assert_int(spa.earned).is_equal(0)


func test_empty_spa_ends_the_day_at_closing_time() -> void:
	var spa: Spa = Bench.spa(1, 1)
	spa.arrivals.clear()
	Bench.run(spa, spa.clock + 0.1)
	assert_int(spa.phase).is_equal(Spa.Phase.DONE)


## O mesmo estado grava, viaja e testa: de volta, o dia continua igual.
func test_state_goes_and_comes_back_whole() -> void:
	var spa: Spa = Bench.spa(2, 4)
	var worker: Worker = Worker.new(spa, 1)
	spa.wet[Vector2i(2, 2)] = 1.0
	for _step: int in 900:
		Bench.follow(spa, worker)
		spa.step(Bench.STEP)
	var sent: Variant = bytes_to_var(var_to_bytes(spa.pack()))
	var copy: Spa = Bench.spa()
	assert_bool(copy.unpack(sent)).is_true()
	assert_dict(copy.pack()).is_equal(spa.pack())
	# O que a pessoa aperta é comando, não estado.
	spa.people[0].move = Vector2.ZERO
	spa.people[0].use = false
	Bench.run(spa, 20.0)
	Bench.run(copy, 20.0)
	assert_dict(copy.pack()).is_equal(spa.pack())


func test_broken_state_is_refused_whole() -> void:
	var spa: Spa = Bench.spa(1, 1)
	var good: Dictionary = spa.pack()
	for field: String in good:
		var bad: Dictionary = good.duplicate(true)
		bad[field] = "x"
		assert_bool(spa.unpack(bad)).is_false()
		bad.erase(field)
		assert_bool(spa.unpack(bad)).is_false()
	var short: Dictionary = good.duplicate(true)
	short["things"][0].pop_back()
	assert_bool(spa.unpack(short)).is_false()
	assert_dict(spa.pack()).is_equal(good)


func _seat(spa: Spa) -> Client:
	var client: Client = Client.new(99)
	client.phase = Client.Phase.WAITING
	client.patience = 40.0
	client.wants = [Room.Kind.BATH]
	spa.clients.append(client)
	return client
