extends GdUnitTestSuite

## Máscara de lama: buscar, misturar, aplicar, enxaguar e lavar a bacia (US-17).

const ROOM: Vector2i = Vector2i(Spa.Target.ROOM, 1)

var spa: Spa
var room: Mud


func before_test() -> void:
	spa = Bench.spa(1, 1)
	spa.arrivals.clear()
	room = Bench.add_room(spa, Room.Kind.MUD, 1)
	Bench.put(spa, 1, spa.entry_of(room))


func test_every_step_in_order_serves_the_client_without_a_towel() -> void:
	assert_int(_need()).is_equal(Room.Need.MUD)
	assert_bool(Bench.use(spa, Thing.Kind.MUD, ROOM)).is_true()
	assert_int(_need()).is_equal(Room.Need.MIX)
	Bench.hold_use(spa, spa.balance.mix_seconds + 0.1)
	assert_int(_need()).is_equal(Room.Need.READY)
	var client: Client = Bench.enter(spa, 1)
	assert_int(_need()).is_equal(Room.Need.SPREAD)
	Bench.hold_use(spa, spa.balance.spread_seconds + 0.1)
	assert_int(_need()).is_equal(Room.Need.BUSY)
	Bench.run(spa, spa.balance.service_seconds[Room.Kind.MUD] + 0.1)
	assert_int(_need()).is_equal(Room.Need.RINSE)
	assert_bool(Bench.use(spa, Thing.Kind.BUCKET, ROOM)).is_true()
	assert_int(spa.served).is_equal(1)
	assert_int(spa.money).is_greater_equal(spa.balance.prices[Room.Kind.MUD])
	assert_int(client.phase).is_equal(Client.Phase.LEAVING)
	assert_int(_need()).is_equal(Room.Need.BASIN)
	Bench.hold_use(spa, spa.balance.tidy_seconds + 0.1)
	assert_int(_need()).is_equal(Room.Need.MUD)
	assert_str(spa.problem()).is_empty()


## Passo fora de ordem não é aceito, e nada se perde.
func test_a_step_out_of_order_changes_nothing() -> void:
	_refuses([Thing.Kind.BUCKET, Thing.Kind.TOWEL, Thing.Kind.SALTS])
	assert_int(Reach.labor_of(spa, spa.people[0])).is_equal(-1)
	Bench.use(spa, Thing.Kind.MUD, ROOM)
	_refuses([Thing.Kind.MUD, Thing.Kind.BUCKET])
	Bench.hold_use(spa, spa.balance.mix_seconds + 0.1)
	_refuses([Thing.Kind.MUD, Thing.Kind.BUCKET])
	assert_int(Reach.labor_of(spa, spa.people[0])).is_equal(-1)
	Bench.enter(spa, 1)
	_refuses([Thing.Kind.MUD, Thing.Kind.BUCKET])
	Bench.hold_use(spa, spa.balance.spread_seconds + 0.1)
	_refuses([Thing.Kind.MUD, Thing.Kind.BUCKET])
	Bench.run(spa, spa.balance.service_seconds[Room.Kind.MUD])
	_refuses([Thing.Kind.MUD])
	# A toalha não termina este serviço.
	Bench.hold(spa, Thing.Kind.TOWEL)
	assert_bool(spa.act(1, Spa.Verb.GRAB, ROOM)).is_false()


func test_letting_go_keeps_what_was_done() -> void:
	Bench.use(spa, Thing.Kind.MUD, ROOM)
	Bench.hold_use(spa, 2.0)
	Bench.run(spa, 5.0)
	assert_float(room.mix).is_equal_approx(3.0, 0.1)


func test_patience_runs_until_the_mask_is_on() -> void:
	room.has_mud = true
	room.spread = 3.0
	var client: Client = Bench.enter(spa, 1)
	var patience: float = client.patience
	Bench.run(spa, 2.0)
	assert_float(client.patience).is_equal_approx(patience - 2.0, 0.1)
	patience = client.patience
	Bench.hold_use(spa, 3.1)
	Bench.run(spa, 5.0)
	assert_float(client.patience).is_equal_approx(patience, 0.05)


func test_mud_goes_back_to_the_tub_and_never_ends() -> void:
	assert_int(_stored()).is_equal(spa.balance.clays)
	Bench.use(spa, Thing.Kind.MUD, ROOM)
	assert_int(_stored()).is_equal(spa.balance.clays)
	assert_object(spa.held_by(1)).is_null()


## Sem toalha para levar, o economista não vem para a lama.
func test_the_thrifty_client_needs_a_towel() -> void:
	var client: Client = Client.new(spa.balance.habits.find(Client.Habit.THRIFTY))
	spa.day = 5
	client.wants = [Room.Kind.MUD]
	Habits.give(spa, client)
	assert_int(client.habit).is_equal(Client.Habit.NONE)
	client.wants = [Room.Kind.MUD, Room.Kind.BATH]
	Habits.give(spa, client)
	assert_int(client.habit).is_equal(Client.Habit.THRIFTY)


func test_both_rooms_survive_the_packed_state() -> void:
	Bench.add_room(spa, Room.Kind.MASSAGE, 2)
	Bench.use(spa, Thing.Kind.MUD, ROOM)
	Bench.hold_use(spa, 1.0)
	var copy: Spa = Bench.spa()
	assert_bool(copy.unpack(bytes_to_var(var_to_bytes(spa.pack())))).is_true()
	assert_object(copy.rooms[1]).is_instanceof(Mud)
	assert_object(copy.rooms[2]).is_instanceof(Massage)
	assert_dict(copy.pack()).is_equal(spa.pack())


## Dias com as quatro salas, só com os botões de uma pessoa ou de duas.
func test_days_with_the_four_rooms_can_be_played(
	people: int, day: int, _test_parameters: Array = [[1, 7], [1, 10], [2, 8], [2, 10], [4, 10]]
) -> void:
	var whole: Spa = Bench.spa(people)
	for kind: int in range(1, 4):
		Bench.add_room(whole, kind, kind)
	whole.add_helper(Helper.Task.LAUNDRY)
	var paid: Dictionary[int, bool] = {}
	var watch: Callable = func() -> void:
		for one: Room in whole.rooms:
			if one.wants_towel:
				paid[one.kind] = true
	assert_str(Bench.play_day(whole, day, watch)).is_empty()
	print(
		"dia %d, %d pessoas: %d atendidos, %d irritados" % [day, people, whole.served, whole.angry]
	)
	assert_int(paid.size()).is_equal(4)
	assert_int(whole.served).is_greater(whole.angry)


func _need() -> int:
	return room.need(spa.balance)


func _refuses(kinds: Array) -> void:
	var before: Array = room.pack()
	for kind: int in kinds:
		assert_bool(Bench.use(spa, kind, ROOM)).is_false()
	assert_array(room.pack()).is_equal(before)
	assert_str(spa.problem()).is_empty()


func _stored() -> int:
	return spa.things_in(Thing.Place.STATION, spa.station_of(Station.Kind.CLAY)).size()
