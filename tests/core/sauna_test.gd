extends GdUnitTestSuite

## Sauna: lenha, água nas pedras, toalha e cinza (US-08).

const SAUNA: Vector2i = Vector2i(Spa.Target.ROOM, 1)

var spa: Spa
var room: Sauna


func before_test() -> void:
	spa = Bench.spa(1, 1)
	spa.arrivals.clear()
	room = Bench.add_room(spa, Room.Kind.SAUNA, 1)
	Bench.put(spa, 1, spa.entry_of(room))


func test_wood_water_and_towel_serve_the_client() -> void:
	assert_int(_need()).is_equal(Room.Need.ADD_WOOD)
	assert_bool(_use(Thing.Kind.BUCKET)).is_false()
	assert_bool(_use(Thing.Kind.WOOD)).is_true()
	assert_int(_need()).is_equal(Room.Need.STEAM)
	assert_bool(_use(Thing.Kind.BUCKET)).is_true()
	assert_int(_need()).is_equal(Room.Need.READY)
	var client: Client = _enter()
	Bench.run(spa, spa.balance.service_seconds[Room.Kind.SAUNA] + 0.1)
	assert_int(_need()).is_equal(Room.Need.TOWEL)
	_hold(Thing.Kind.TOWEL)
	assert_bool(spa.act(1, Spa.Verb.GRAB, SAUNA)).is_true()
	assert_int(spa.served).is_equal(1)
	assert_int(spa.money).is_greater_equal(spa.balance.prices[Room.Kind.SAUNA])
	assert_int(client.phase).is_equal(Client.Phase.LEAVING)
	assert_int(_need()).is_equal(Room.Need.SWEEP)


func test_without_wood_it_cools_and_the_service_stops_where_it_was() -> void:
	room.fire = 5.0
	room.is_steamy = true
	var client: Client = _enter()
	Bench.run(spa, 5.1)
	var left: float = client.wait
	var patience: float = client.patience
	assert_float(left).is_equal_approx(7.0, 0.1)
	assert_int(_need()).is_equal(Room.Need.ADD_WOOD)
	Bench.run(spa, 10.0)
	assert_float(client.wait).is_equal(left)
	assert_float(client.patience).is_equal_approx(patience - 10.0, 0.1)
	assert_bool(_use(Thing.Kind.WOOD)).is_true()
	Bench.run(spa, left + 0.1)
	assert_int(_need()).is_equal(Room.Need.TOWEL)


func test_patience_does_not_run_out_during_a_warm_service() -> void:
	room.fire = 60.0
	room.is_steamy = true
	var client: Client = _enter()
	var patience: float = client.patience
	Bench.run(spa, 10.0)
	assert_float(client.patience).is_equal(patience)


func test_burnt_wood_goes_back_to_the_pile_and_never_overflows() -> void:
	var logs: int = _piled()
	assert_bool(_use(Thing.Kind.WOOD)).is_true()
	assert_bool(_use(Thing.Kind.WOOD)).is_true()
	assert_int(_piled()).is_equal(logs)
	assert_bool(_use(Thing.Kind.WOOD)).is_false()
	assert_float(room.fire).is_less_equal(spa.balance.fire_most)
	assert_str(spa.problem()).is_empty()


func test_sweeping_is_holding_use_and_keeps_what_was_done() -> void:
	room.leave(spa.balance)
	spa.people[0].use = true
	Bench.run(spa, 2.0)
	spa.people[0].use = false
	Bench.run(spa, 5.0)
	assert_float(room.ash).is_equal_approx(1.0, 0.05)
	spa.people[0].use = true
	Bench.run(spa, 1.1)
	assert_int(_need()).is_equal(Room.Need.ADD_WOOD)
	assert_bool(room.is_used).is_false()


func test_wood_and_bucket_slow_whoever_carries_them(
	kind: int,
	expected: float,
	_test_parameters: Array = [
		[Thing.Kind.WOOD, 3.5], [Thing.Kind.BUCKET, 3.5], [Thing.Kind.SALTS, 4.5]
	]
) -> void:
	_hold(kind)
	Bench.put(spa, 1, Vector2i(9, 2))
	spa.people[0].move = Vector2.LEFT
	Bench.run(spa, 0.5)
	assert_float(spa.people[0].speed.length()).is_equal_approx(expected, 0.05)


func test_wood_helper_keeps_the_fire_and_only_the_fire() -> void:
	spa.add_helper(Helper.Task.WOOD)
	room.is_used = true
	room.ash = 1.0
	Bench.run(spa, 60.0)
	assert_float(room.fire).is_greater(0.0)
	assert_bool(room.is_used).is_true()
	assert_bool(room.is_steamy).is_false()
	for _second: int in 120:
		Bench.run(spa, 1.0)
		assert_float(room.fire).is_greater(0.0)
	assert_str(spa.problem()).is_empty()


func test_wood_helper_needs_a_sauna() -> void:
	spa.money = 160
	assert_bool(spa.hire(Helper.Task.WOOD)).is_true()
	var bare: Spa = Bench.spa(1, 1)
	bare.money = 160
	assert_bool(bare.hire(Helper.Task.WOOD)).is_false()
	assert_int(bare.money).is_equal(160)


func test_a_sauna_survives_the_packed_state_as_a_sauna() -> void:
	room.fire = 12.5
	room.is_steamy = true
	var copy: Spa = Bench.spa()
	assert_bool(copy.unpack(bytes_to_var(var_to_bytes(spa.pack())))).is_true()
	assert_object(copy.rooms[1]).is_instanceof(Sauna)
	assert_dict(copy.pack()).is_equal(spa.pack())
	var wrong: Dictionary = spa.pack()
	wrong["rooms"][1][0] = Room.Kind.BATH
	assert_bool(copy.unpack(wrong)).is_false()


## Dias com banheira e sauna, só com os botões de uma pessoa ou de duas.
func test_days_with_a_sauna_can_be_played(
	people: int, day: int, _test_parameters: Array = [[1, 2], [1, 5], [2, 5], [2, 10]]
) -> void:
	var mixed: Spa = Bench.spa(people)
	Bench.add_room(mixed, Room.Kind.SAUNA, 1)
	mixed.add_helper(Helper.Task.LAUNDRY)
	var steamed: Array[bool] = [false]
	var watch: Callable = func() -> void:
		if (mixed.rooms[1] as Sauna).wants_towel:
			steamed[0] = true
	assert_str(Bench.play_day(mixed, day, watch)).is_empty()
	assert_bool(steamed[0]).is_true()
	print(
		"dia %d, %d pessoas: %d atendidos, %d irritados" % [day, people, mixed.served, mixed.angry]
	)
	assert_int(mixed.served).is_greater(mixed.angry)


func _use(kind: Thing.Kind) -> bool:
	_hold(kind)
	return spa.act(1, Spa.Verb.USE, SAUNA)


func _hold(kind: Thing.Kind) -> void:
	var held: Thing = spa.held_by(1)
	if held != null and held.kind == kind:
		return
	if held != null:
		held.drop(spa.people[0].pos)
	Bench.thing(spa, kind).give(Thing.Place.HAND, 1)


func _piled() -> int:
	return spa.things_in(Thing.Place.STATION, spa.station_of(Station.Kind.WOODPILE)).size()


func _enter() -> Client:
	var client: Client = Client.new(1)
	client.phase = Client.Phase.BATHING
	client.patience = 40.0
	client.wants = [Room.Kind.SAUNA]
	client.room = 1
	client.wait = room.seconds(spa.balance)
	client.pos = FloorGrid.middle(spa.gear_of(room)[1])
	room.client = client.id
	spa.clients.append(client)
	return client


func _need() -> Room.Need:
	return room.need(spa.balance)
