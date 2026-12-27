extends GdUnitTestSuite

## Massagem: o óleo pedido, as mãos, a toalha e o lençol (US-16).

const ROOM: Vector2i = Vector2i(Spa.Target.ROOM, 1)
const ROSEMARY: int = Thing.Kind.ROSEMARY
const LAVENDER: int = Thing.Kind.LAVENDER

var spa: Spa
var room: Massage


func before_test() -> void:
	spa = Bench.spa(1, 1)
	spa.arrivals.clear()
	room = Bench.add_room(spa, Room.Kind.MASSAGE, 1)
	Bench.put(spa, 1, spa.entry_of(room))


func test_the_right_oil_the_hands_and_the_towel_serve_the_client() -> void:
	assert_int(_need()).is_equal(Room.Need.READY)
	var client: Client = Bench.enter(spa, 1)
	assert_int(_need()).is_equal(Room.Need.LAVENDER)
	assert_bool(Bench.use(spa, LAVENDER, ROOM)).is_true()
	assert_int(_need()).is_equal(Room.Need.RUB)
	_hold_use(spa.balance.service_seconds[Room.Kind.MASSAGE] + 0.1)
	assert_int(_need()).is_equal(Room.Need.TOWEL)
	Bench.hold(spa, Thing.Kind.TOWEL)
	assert_bool(spa.act(1, Spa.Verb.GRAB, ROOM)).is_true()
	assert_int(spa.served).is_equal(1)
	assert_int(spa.money).is_greater_equal(spa.balance.prices[Room.Kind.MASSAGE])
	assert_int(client.phase).is_equal(Client.Phase.LEAVING)
	assert_int(_need()).is_equal(Room.Need.SHEET)
	_hold_use(spa.balance.tidy_seconds + 0.1)
	assert_int(_need()).is_equal(Room.Need.READY)


func test_the_wrong_oil_does_nothing() -> void:
	Bench.enter(spa, 1)
	assert_bool(Bench.use(spa, ROSEMARY, ROOM)).is_false()
	assert_int(_need()).is_equal(Room.Need.LAVENDER)
	assert_int(spa.held_by(1).kind).is_equal(ROSEMARY)
	assert_str(spa.problem()).is_empty()


func test_who_comes_next_asks_for_the_other_oil() -> void:
	room.client = 2
	room.is_inside = true
	assert_int(_need()).is_equal(Room.Need.ROSEMARY)


func test_letting_go_keeps_what_was_done_and_costs_patience() -> void:
	var client: Client = Bench.enter(spa, 1)
	Bench.use(spa, LAVENDER, ROOM)
	var patience: float = client.patience
	_hold_use(2.0)
	assert_float(client.patience).is_equal_approx(patience, 0.05)
	var left: float = client.wait
	assert_float(left).is_equal_approx(3.0, 0.1)
	Bench.run(spa, 4.0)
	assert_float(client.wait).is_equal_approx(left, 0.05)
	assert_float(client.patience).is_equal_approx(patience - 4.0, 0.1)
	_hold_use(left + 0.1)
	assert_int(_need()).is_equal(Room.Need.TOWEL)


## Quem ainda está a caminho não recebe óleo nem massagem.
func test_nothing_happens_before_the_client_lies_down() -> void:
	room.client = 1
	assert_int(_need()).is_equal(Room.Need.BUSY)
	assert_bool(Bench.use(spa, LAVENDER, ROOM)).is_false()
	assert_int(Reach.labor_of(spa, spa.people[0])).is_equal(-1)


func test_chilly_and_sleepy_clients_stop_the_hands() -> void:
	Bench.enter(spa, 1)
	Bench.use(spa, LAVENDER, ROOM)
	for wish: Room.Need in [Room.Need.HEAT, Room.Need.WAKE]:
		room.wish = wish
		assert_int(_need()).is_equal(wish)
		assert_int(Reach.labor_of(spa, spa.people[0])).is_equal(-1)
	assert_bool(spa.act(1, Spa.Verb.USE, ROOM)).is_true()
	assert_int(_need()).is_equal(Room.Need.RUB)


func test_the_oils_come_with_the_room_and_only_once() -> void:
	var bare: Spa = Bench.spa(1, 1)
	assert_int(_count(bare, ROSEMARY) + _count(bare, LAVENDER)).is_equal(0)
	Bench.add_room(bare, Room.Kind.MASSAGE, 1)
	Bench.add_room(bare, Room.Kind.MASSAGE, 2)
	bare.start_day(2)
	assert_int(_count(bare, ROSEMARY)).is_equal(1)
	assert_int(_count(bare, LAVENDER)).is_equal(1)
	assert_str(bare.problem()).is_empty()


## Com os balcões cheios, o óleo ainda tem onde ficar.
func test_supplies_never_land_on_a_full_counter() -> void:
	var full: Spa = Bench.spa(1, 1)
	var counter: int = full.station_of(Station.Kind.COUNTER)
	var towels: Array[Thing] = full.things.filter(
		func(one: Thing) -> bool: return one.kind == Thing.Kind.TOWEL
	)
	towels[0].give(Thing.Place.STATION, counter + 1)
	towels[1].give(Thing.Place.STATION, counter + 2)
	Bench.add_room(full, Room.Kind.MASSAGE, 1)
	assert_str(full.problem()).is_empty()
	assert_int(Bench.thing(full, ROSEMARY).place).is_equal(Thing.Place.FLOOR)


func _need() -> int:
	return room.need(spa.balance)


func _hold_use(seconds: float) -> void:
	Bench.hold_use(spa, seconds)


func _count(where: Spa, kind: int) -> int:
	return where.things.filter(func(one: Thing) -> bool: return one.kind == kind).size()
