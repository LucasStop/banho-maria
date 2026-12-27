extends GdUnitTestSuite

## Banheira quente e toalhas (US-03).

const BATH: Vector2i = Vector2i(Spa.Target.ROOM, 0)

var spa: Spa
var room: Room


func before_test() -> void:
	spa = Bench.spa()
	room = spa.rooms[0]
	Bench.put(spa, 1, spa.entry_of(room))


func test_the_tap_fills_alone_and_keeps_what_was_done() -> void:
	assert_bool(_use()).is_true()
	Bench.run(spa, 2.0)
	assert_bool(_use()).is_true()
	Bench.run(spa, 5.0)
	assert_float(room.water).is_equal_approx(2.0, 0.05)
	_use()
	Bench.run(spa, 4.1)
	assert_int(_need()).is_equal(Room.Need.CLOSE_TAP)
	_use()
	assert_int(_need()).is_equal(Room.Need.SALTS)


func test_salts_only_go_in_a_full_bath() -> void:
	Bench.thing(spa, Thing.Kind.SALTS).give(Thing.Place.HAND, 1)
	_use()
	assert_bool(room.is_salted).is_false()
	Bench.run(spa, 6.1)
	_use()
	assert_bool(room.is_salted).is_true()
	assert_bool(room.is_ready(spa.balance)).is_true()
	_use()
	assert_int(_need()).is_equal(Room.Need.READY)


func test_a_forgotten_tap_wets_the_floor_until_someone_mops() -> void:
	_use()
	Bench.run(spa, 7.5)
	assert_dict(spa.wet).is_empty()
	Bench.run(spa, 60.0)
	assert_int(spa.wet.size()).is_equal(spa.balance.spill_cells)
	assert_int(spa.worst_spill).is_equal(spa.balance.spill_cells)
	_use()
	Bench.thing(spa, Thing.Kind.MOP).give(Thing.Place.HAND, 1)
	spa.people[0].use = true
	Bench.run(spa, spa.balance.mop_seconds + 0.1)
	assert_int(spa.wet.size()).is_equal(spa.balance.spill_cells - 1)


func test_the_wet_floor_is_slippery() -> void:
	var person: Person = spa.people[0]
	person.move = Vector2.LEFT
	spa.step(Bench.STEP)
	var dry: float = person.speed.length()
	person.speed = Vector2.ZERO
	spa.wet[FloorGrid.cell_at(person.pos)] = 1.0
	spa.step(Bench.STEP)
	assert_float(person.speed.length()).is_less(dry / 5.0)


func test_used_water_has_to_go_before_the_next_bath() -> void:
	room.water = 6.0
	room.is_salted = true
	room.is_used = true
	assert_int(_need()).is_equal(Room.Need.EMPTY)
	_use()
	Bench.run(spa, 3.1)
	assert_int(_need()).is_equal(Room.Need.OPEN_TAP)
	assert_bool(room.is_salted).is_false()


func test_a_towel_goes_from_used_to_washed_to_dry() -> void:
	var towel: Thing = Bench.thing(spa, Thing.Kind.TOWEL)
	towel.state = Thing.State.USED
	towel.give(Thing.Place.HAND, 1)
	assert_bool(_put_in(Station.Kind.SHELF)).is_false()
	assert_bool(_put_in(Station.Kind.LINE)).is_false()
	assert_bool(_put_in(Station.Kind.WASHER)).is_true()
	assert_bool(_put_in(Station.Kind.WASHER)).is_false()
	Bench.run(spa, 5.1)
	assert_int(towel.state).is_equal(Thing.State.WASHED)
	assert_bool(_put_in(Station.Kind.WASHER)).is_true()
	assert_bool(_put_in(Station.Kind.SHELF)).is_false()
	assert_bool(_put_in(Station.Kind.LINE)).is_true()
	Bench.run(spa, 8.1)
	assert_int(towel.state).is_equal(Thing.State.CLEAN)
	assert_bool(_put_in(Station.Kind.LINE)).is_true()
	assert_bool(_put_in(Station.Kind.SHELF)).is_true()


func test_the_washer_has_two_places() -> void:
	for thing: Thing in spa.things.slice(0, 2):
		thing.state = Thing.State.USED
		thing.give(Thing.Place.HAND, 1)
		assert_bool(_put_in(Station.Kind.WASHER)).is_true()
	spa.things[2].state = Thing.State.USED
	spa.things[2].give(Thing.Place.HAND, 1)
	assert_bool(_put_in(Station.Kind.WASHER)).is_false()


## O mesmo botão põe e tira.
func _put_in(kind: Station.Kind) -> bool:
	var index: int = spa._station_of(kind)
	Bench.put(spa, 1, spa.stations[index].cells[0] + Vector2i.UP)
	return spa.act(1, Spa.Verb.GRAB, Vector2i(Spa.Target.STATION, index))


func _use() -> bool:
	Bench.put(spa, 1, spa.entry_of(room))
	return spa.act(1, Spa.Verb.USE, BATH)


func _need() -> int:
	return room.need(spa.balance)
