extends GdUnitTestSuite

## Ajudantes com uma tarefa (US-09).

const LAUNDRY: int = Helper.Task.LAUNDRY
const BATHS: int = Helper.Task.BATHS
const CLEANING: int = Helper.Task.CLEANING


func test_laundry_takes_a_towel_from_the_room_to_the_shelf() -> void:
	var spa: Spa = _with([LAUNDRY])
	var towel: Thing = Bench.thing(spa, Thing.Kind.TOWEL)
	towel.state = Thing.State.USED
	towel.give(Thing.Place.ROOM, 0)
	assert_str(_watch(spa, 60.0)).is_empty()
	assert_int(towel.state).is_equal(Thing.State.CLEAN)
	assert_bool(towel.is_in(Thing.Place.STATION, spa.station_of(Station.Kind.SHELF))).is_true()


## Tudo sujo de uma vez: mais toalhas do que cabe no tanque.
func test_laundry_gets_through_a_pile_on_the_floor() -> void:
	var spa: Spa = _with([LAUNDRY])
	for thing: Thing in spa.things:
		if thing.kind == Thing.Kind.TOWEL:
			thing.state = Thing.State.USED
			thing.drop(FloorGrid.middle(spa.desk()))
	assert_str(_watch(spa, 150.0)).is_empty()
	for thing: Thing in spa.things:
		if thing.kind == Thing.Kind.TOWEL:
			assert_int(thing.state).is_equal(Thing.State.CLEAN)


func test_baths_empties_fills_and_closes_without_spilling() -> void:
	var spa: Spa = _with([BATHS])
	for plot: int in [2, 5]:
		spa.rooms.append(Room.new(Room.Kind.BATH, plot))
		for _count: int in spa.balance.towels_per_room:
			spa._add_thing(Thing.Kind.TOWEL).give(Thing.Place.STATION, 2)
	spa.refresh_grid()
	spa.rooms[0].is_used = true
	spa.rooms[0].water = 6.0
	assert_str(_watch(spa, 90.0)).is_empty()
	for room: Room in spa.rooms:
		assert_int(room.need(spa.balance)).is_equal(Room.Need.SALTS)
	assert_int(spa.worst_spill).is_equal(0)


func test_cleaning_dries_the_floor_and_returns_the_mop() -> void:
	var spa: Spa = _with([CLEANING])
	for cell: Vector2i in [Vector2i(1, 2), Vector2i(2, 2), Vector2i(9, 5)]:
		spa.wet[cell] = spa.balance.mop_seconds
	assert_str(_watch(spa, 60.0)).is_empty()
	assert_dict(spa.wet).is_empty()
	assert_int(Bench.thing(spa, Thing.Kind.MOP).place).is_equal(Thing.Place.STATION)


## Cada um só mexe no que é dele.
func test_nobody_does_the_job_of_another(
	task: int, _test_parameters: Array = [[LAUNDRY], [BATHS], [CLEANING]]
) -> void:
	var spa: Spa = _with([task])
	var towel: Thing = Bench.thing(spa, Thing.Kind.TOWEL)
	towel.state = Thing.State.USED
	towel.give(Thing.Place.ROOM, 0)
	spa.wet[Vector2i(4, 5)] = spa.balance.mop_seconds
	Bench.run(spa, 60.0)
	assert_bool(towel.state == Thing.State.CLEAN).is_equal(task == LAUNDRY)
	assert_bool(spa.rooms[0].water > 0.0).is_equal(task == BATHS)
	assert_bool(spa.wet.is_empty()).is_equal(task == CLEANING)
	assert_bool(spa.rooms[0].is_salted).is_false()


## O tanque encheu no caminho: larga em vez de segurar.
func test_lets_go_of_what_cannot_be_stored() -> void:
	var spa: Spa = _with([LAUNDRY])
	var towels: Array[Thing] = spa.things.slice(0, 3)
	for towel: Thing in towels:
		towel.state = Thing.State.USED
	towels[0].give(Thing.Place.HAND, spa.helpers[0].id)
	for towel: Thing in towels.slice(1):
		towel.give(Thing.Place.STATION, spa.station_of(Station.Kind.WASHER))
		towel.wait = 60.0
	assert_str(_watch(spa, 9.0)).is_empty()
	assert_int(towels[0].place).is_equal(Thing.Place.FLOOR)


## Parado, nenhum deles segura a obra: a casa em frente a um terreno fica livre.
func test_waiting_helpers_never_hold_the_work_back() -> void:
	var spa: Spa = _with(Spa.HIRABLE)
	Bench.run(spa, 30.0)
	for plot: int in Spa.PLOTS:
		assert_bool(spa._is_occupied(spa.plan.front_of(plot))).is_false()


func test_hiring_costs_and_is_one_per_task() -> void:
	var spa: Spa = Bench.spa(1, 1)
	spa.money = 170
	assert_bool(spa.act(1, Spa.Verb.HIRE, Vector2i(0, CLEANING))).is_true()
	assert_bool(spa.hire(CLEANING)).is_false()
	assert_bool(spa.hire(Helper.Task.WOOD)).is_false()
	assert_bool(spa.hire(99)).is_false()
	assert_int(spa.money).is_equal(90)
	assert_bool(spa.hire(BATHS)).is_true()
	assert_bool(spa.hire(LAUNDRY)).is_false()
	assert_int(spa.helpers.size()).is_equal(2)


func test_helpers_survive_the_packed_state() -> void:
	var spa: Spa = _with(Spa.HIRABLE)
	Bench.run(spa, 3.0)
	var copy: Spa = Bench.spa()
	assert_bool(copy.unpack(spa.pack())).is_true()
	assert_dict(copy.pack()).is_equal(spa.pack())


## Dia cheio com todos, uma obra e uma pessoa: ninguém se atrapalha.
func test_a_busy_day_with_everyone_can_be_played() -> void:
	var spa: Spa = _with(Spa.HIRABLE)
	spa.money = 60
	spa.start_work(Room.Kind.BATH, 1)
	var held: Dictionary[int, float] = {}
	var worst: Array[float] = [0.0]
	var watch: Callable = func() -> void:
		for helper: Helper in spa.helpers:
			held[helper.id] = helper.still
			worst[0] = maxf(worst[0], helper.still)
	assert_str(Bench.play_day(spa, 10, watch)).is_empty()
	assert_int(spa.angry).is_equal(0)
	assert_float(worst[0]).is_less(10.0)


func _with(tasks: Array[int]) -> Spa:
	var spa: Spa = Bench.spa()
	for task: int in tasks:
		spa.add_helper(task)
	return spa


## Roda conferindo os objetos e o limite de 10 s parado com algo na mão.
func _watch(spa: Spa, seconds: float) -> String:
	for _step: int in roundi(seconds / Bench.STEP):
		spa.step(Bench.STEP)
		var wrong: String = spa.problem()
		if wrong != "":
			return wrong
		for helper: Helper in spa.helpers:
			if helper.still >= 10.0:
				return "ajudante %d parado com objeto" % helper.id
	return ""
