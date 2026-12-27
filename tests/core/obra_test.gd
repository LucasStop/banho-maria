extends GdUnitTestSuite

## Construir com o spa aberto (US-05).

const BATH: int = Room.Kind.BATH


## Toda combinação de salas prontas, sem obra e com obra em cada terreno livre: 256.
func test_no_work_ever_blocks_a_way() -> void:
	var spa: Spa = Bench.spa()
	var tried: int = 0
	for mask: int in 1 << Spa.PLOTS:
		spa.rooms.clear()
		for plot: int in Spa.PLOTS:
			if mask & (1 << plot):
				spa.rooms.append(Room.make(BATH, plot))
		for work: int in range(-1, Spa.PLOTS):
			if work >= 0 and mask & (1 << work):
				continue
			spa.work_plot = work
			spa.work_is_up = work >= 0
			spa.refresh_grid()
			tried += 1
			var lost: String = _unreachable(spa)
			(
				assert_str(lost)
				. override_failure_message("salas %d, obra %d: %s" % [mask, work, lost])
				. is_empty()
			)
	assert_int(tried).is_equal(256)


## O teste de cima precisa saber reprovar: fechar dos dois lados tranca.
func test_the_way_check_can_fail() -> void:
	var spa: Spa = Bench.spa()
	spa.grid.open(Vector2i(8, 2), false)
	spa.grid.open(Vector2i(8, 5), false)
	assert_str(_unreachable(spa)).is_not_empty()


func test_work_costs_waits_for_the_spot_and_ends_in_a_room() -> void:
	var spa: Spa = _open_spa(60)
	var front: Vector2i = spa.plan.front_of(1)
	Bench.put(spa, 1, front)
	assert_bool(spa.act(1, Spa.Verb.BUILD, Vector2i(BATH, 1))).is_true()
	assert_int(spa.money).is_equal(0)
	Bench.run(spa, 2.0)
	assert_bool(spa.work_is_up).is_false()
	assert_float(spa.work_left).is_equal(spa.balance.build_seconds)
	Bench.put(spa, 1, spa.desk())
	spa.step(Bench.STEP)
	assert_bool(spa.grid.is_open(front)).is_false()
	spa.work_left = 0.01
	spa.step(Bench.STEP)
	assert_bool(spa.grid.is_open(front)).is_true()
	assert_int(spa.rooms.size()).is_equal(2)
	assert_int(spa.rooms[1].plot).is_equal(1)
	assert_str(spa.problem()).is_empty()


func test_refuses_what_cannot_be_built() -> void:
	var spa: Spa = _open_spa(59)
	assert_bool(Works.start(spa, BATH, 1)).is_false()
	spa.money = 500
	for plot: int in [-1, 0, Spa.PLOTS]:
		assert_bool(Works.start(spa, BATH, plot)).is_false()
	assert_bool(Works.start(spa, Room.Kind.MASSAGE, 1)).is_false()
	assert_bool(Works.start(spa, 99, 1)).is_false()
	assert_bool(Works.start(spa, BATH, 1)).is_true()
	assert_bool(Works.start(spa, BATH, 2)).is_false()
	assert_int(spa.money).is_equal(440)


## Nada some debaixo do material, nem objeto nem água.
func test_material_pushes_what_is_on_the_floor() -> void:
	for plot: int in range(1, Spa.PLOTS):
		var spa: Spa = _open_spa(60)
		var front: Vector2i = spa.plan.front_of(plot)
		var jar: Thing = Bench.thing(spa, Thing.Kind.SALTS)
		jar.drop(FloorGrid.middle(front))
		spa.wet[front] = 1.0
		Works.start(spa, BATH, plot)
		spa.step(Bench.STEP)
		assert_bool(spa.work_is_up).is_true()
		assert_str(spa.problem()).is_empty()
		assert_bool(spa.wet.has(front)).is_false()


func test_work_only_advances_while_open_and_goes_on_the_next_day() -> void:
	var spa: Spa = _open_spa(60)
	Works.start(spa, BATH, 3)
	Bench.run(spa, 10.0)
	var left: float = spa.work_left
	assert_float(left).is_equal_approx(spa.balance.build_seconds - 10.0, 0.1)
	spa.phase = Spa.Phase.CLOSING
	Bench.run(spa, 5.0)
	spa.phase = Spa.Phase.DONE
	Bench.run(spa, 5.0)
	assert_float(spa.work_left).is_equal(left)
	assert_bool(spa.work_is_up).is_true()
	spa.start_day(2)
	Bench.run(spa, 5.0)
	assert_float(spa.work_left).is_equal_approx(left - 5.0, 0.1)


func test_work_does_not_change_anyones_patience() -> void:
	var plain: Spa = _open_spa(60)
	var building: Spa = _open_spa(60)
	Works.start(building, BATH, 2)
	for _second: int in 60:
		Bench.run(plain, 1.0)
		Bench.run(building, 1.0)
		var left: Array = plain.clients.map(func(one: Client) -> float: return one.patience)
		var here: Array = building.clients.map(func(one: Client) -> float: return one.patience)
		assert_array(here).is_equal(left)
	assert_array(plain.clients).is_not_empty()


func test_work_survives_the_packed_state() -> void:
	var spa: Spa = _open_spa(60)
	Works.start(spa, BATH, 4)
	Bench.run(spa, 1.0)
	var copy: Spa = Bench.spa()
	assert_bool(copy.unpack(spa.pack())).is_true()
	assert_dict(copy.pack()).is_equal(spa.pack())
	assert_bool(copy.grid.is_open(spa.plan.front_of(4))).is_false()


## O robô atende com a obra em cada terreno, do começo ao fim, e usa a sala nova.
func test_days_with_work_in_every_plot_can_be_played(
	plot: int, _test_parameters: Array = [[1], [2], [3], [4], [5]]
) -> void:
	var spa: Spa = Bench.spa()
	spa.money = 60
	Works.start(spa, BATH, plot)
	assert_str(Bench.play_day(spa, 1)).is_empty()
	assert_int(spa.rooms.size()).is_equal(2)
	assert_int(spa.angry).is_equal(0)
	assert_str(Bench.play_day(spa, 2)).is_empty()
	assert_int(spa.angry).is_equal(0)
	assert_bool(spa.rooms[1].is_used or spa.rooms[1].water > 0.0).is_true()


## O primeiro lugar que não se alcança a pé a partir da porta, ou "".
func _unreachable(spa: Spa) -> String:
	if not spa.grid.has_way(spa.door(), spa.desk()):
		return "recepção"
	for room: Room in spa.rooms:
		if not spa.grid.has_way(spa.door(), spa.entry_of(room)):
			return "sala no terreno %d" % room.plot
	for index: int in spa.stations.size():
		if not _is_reached(spa, spa.stations[index].cells):
			return "posto %d" % index
	return ""


func _is_reached(spa: Spa, cells: Array[Vector2i]) -> bool:
	for cell: Vector2i in cells:
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if spa.grid.has_way(spa.door(), cell + side):
				return true
	return false


func _open_spa(money: int) -> Spa:
	var spa: Spa = Bench.spa(1, 1)
	spa.money = money
	return spa


func test_demolishing_gives_half_back_and_loses_nothing() -> void:
	var spa: Spa = _open_spa(0)
	Bench.add_room(spa, BATH, 1)
	Bench.add_room(spa, Room.Kind.SAUNA, 2)
	var towels: Array[Thing] = spa.things.slice(0, 3)
	for index: int in 3:
		towels[index].give(Thing.Place.ROOM, index)
	Bench.thing(spa, Thing.Kind.SALTS).drop(FloorGrid.middle(spa.plan.porch_of(1)[0]))
	spa.wet[spa.plan.porch_of(1)[2]] = 1.0
	var client: Client = Client.new(9)
	client.room = 2
	client.phase = Client.Phase.BATHING
	client.wait = 5.0
	spa.rooms[2].client = 9
	spa.clients.append(client)
	assert_bool(spa.act(1, Spa.Verb.DEMOLISH, Vector2i(0, 1))).is_true()
	assert_int(spa.money).is_equal(30)
	assert_int(client.room).is_equal(1)
	assert_int(spa.rooms[client.room].client).is_equal(9)
	assert_int(towels[1].place).is_equal(Thing.Place.FLOOR)
	assert_int(towels[2].holder).is_equal(1)
	assert_dict(spa.wet).is_empty()
	assert_str(spa.problem()).is_empty()
	assert_bool(Works.is_free(spa, 1)).is_true()


func test_never_demolishes_with_a_client_nor_the_last_room() -> void:
	var spa: Spa = _open_spa(0)
	assert_bool(Works.demolish(spa, 0)).is_false()
	Bench.add_room(spa, BATH, 1)
	spa.rooms[1].client = 5
	assert_bool(Works.demolish(spa, 1)).is_false()
	for plot: int in [-1, 4, 99]:
		assert_bool(Works.demolish(spa, plot)).is_false()
	assert_int(spa.money).is_equal(0)


## Refazer a sala não pode ser um jeito barato de comprar toalhas.
func test_rebuilding_does_not_bring_towels_again() -> void:
	var spa: Spa = _open_spa(300)
	for _time: int in 2:
		assert_bool(Works.start(spa, BATH, 1)).is_true()
		Bench.run(spa, 0.1)
		spa.work_left = 0.01
		Bench.run(spa, 0.1)
		assert_int(spa.rooms.size()).is_equal(2)
		assert_int(_towels(spa)).is_equal(6)
		assert_bool(Works.demolish(spa, 1)).is_true()
	assert_str(spa.problem()).is_empty()


func test_who_wanted_the_lost_kind_takes_another() -> void:
	var spa: Spa = _open_spa(0)
	Bench.add_room(spa, Room.Kind.SAUNA, 1)
	var client: Client = Client.new(9)
	client.wants = [Room.Kind.SAUNA, BATH]
	spa.clients.append(client)
	assert_bool(Works.demolish(spa, 1)).is_true()
	assert_array(client.wants).is_equal([BATH, BATH])


func test_whoever_was_inside_walks_out() -> void:
	for corner: int in 3:
		var spa: Spa = _open_spa(0)
		Bench.add_room(spa, BATH, 4)
		spa.add_helper(Helper.Task.LAUNDRY)
		var inside: Vector2i = spa.plan.porch_of(4)[corner]
		Bench.put(spa, 1, inside)
		spa.helpers[0].pos = FloorGrid.middle(inside)
		assert_bool(Works.demolish(spa, 4)).is_true()
		spa.people[0].move = Vector2.DOWN
		Bench.run(spa, 2.0)
		for body: Person in [spa.people[0], spa.helpers[0]]:
			assert_bool(spa.grid.is_open(FloorGrid.cell_at(body.pos))).is_true()


func _towels(spa: Spa) -> int:
	return spa.things.filter(func(one: Thing) -> bool: return one.kind == Thing.Kind.TOWEL).size()
