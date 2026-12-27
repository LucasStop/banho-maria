extends GdUnitTestSuite

## Clientes com manias (US-10).

const BATH: int = Room.Kind.BATH
const SAUNA: int = Room.Kind.SAUNA

var spa: Spa


func before_test() -> void:
	spa = Bench.spa(1, 1)
	spa.arrivals.clear()
	Bench.add_room(spa, SAUNA, 2)


func test_song_makes_only_who_is_near_lose_patience_slower() -> void:
	var singer: Client = _bathing(Client.Habit.SINGER, 1)
	var near: Client = _waiting(Client.Habit.NONE)
	var far: Client = _waiting(Client.Habit.NONE)
	near.pos = singer.pos + Vector2(6.9, 0)
	far.pos = singer.pos + Vector2(7.1, 0)
	Bench.run(spa, 2.0)
	assert_float(near.patience).is_equal_approx(59.0, 0.1)
	assert_float(far.patience).is_equal_approx(58.0, 0.1)


func test_singer_only_comes_for_the_sauna() -> void:
	assert_array(_arrive(Client.Habit.SINGER, BATH).wants).contains([SAUNA])
	assert_bool(Works.demolish(spa, 2)).is_true()
	assert_int(_arrive(Client.Habit.SINGER, BATH).habit).is_equal(Client.Habit.NONE)


func test_hasty_has_less_patience_and_tips_double() -> void:
	var client: Client = _arrive(Client.Habit.HASTY, BATH)
	assert_float(client.patience).is_equal(36.0)
	_send_to(client, 0)
	_finish(client)
	# 20 de preço e gorjeta de 100%, porque ainda tinha toda a paciência.
	assert_int(spa.money).is_equal(40)


func test_chilly_stops_halfway_until_a_bucket_comes() -> void:
	for index: int in 2:
		var client: Client = _bathing(Client.Habit.CHILLY, index)
		Bench.run(spa, 7.0)
		assert_int(_need(index)).is_equal(Room.Need.HEAT)
		var left: float = client.wait
		Bench.run(spa, 2.0)
		assert_float(client.wait).is_equal(left)
		assert_float(client.patience).is_less(59.0)
		assert_bool(spa.rooms[index].use(null, spa.balance)).is_false()
		var bucket: Thing = Bench.thing(spa, Thing.Kind.BUCKET)
		assert_bool(spa.rooms[index].use(bucket, spa.balance)).is_true()
		Bench.run(spa, 7.0)
		assert_int(_need(index)).is_equal(Room.Need.TOWEL)


func test_wood_also_warms_the_chilly_one_in_the_sauna() -> void:
	_bathing(Client.Habit.CHILLY, 1)
	Bench.run(spa, 7.0)
	assert_bool(spa.rooms[1].use(Bench.thing(spa, Thing.Kind.WOOD), spa.balance)).is_true()
	assert_int(_need(1)).is_equal(Room.Need.BUSY)


func test_fickle_changes_the_order_once_and_only_the_second_counts() -> void:
	(spa.rooms[0] as Bath).water = spa.balance.fill_seconds
	(spa.rooms[0] as Bath).is_salted = true
	var client: Client = _arrive(Client.Habit.FICKLE, BATH)
	client.phase = Client.Phase.WAITING
	Bench.run(spa, 5.9)
	# A banheira está pronta, mas o pedido ainda não vale, nem gasta paciência.
	assert_array(client.wants).is_equal([BATH])
	assert_int(client.phase).is_equal(Client.Phase.WAITING)
	assert_float(client.patience).is_equal(60.0)
	Bench.run(spa, 10.0)
	assert_array(client.wants).is_equal([SAUNA])
	assert_float(client.patience).is_less(60.0)


func test_fickle_with_two_services_swaps_them() -> void:
	var client: Client = _arrive(Client.Habit.FICKLE, BATH)
	client.wants = [BATH, SAUNA]
	client.phase = Client.Phase.WAITING
	Bench.run(spa, 6.1)
	assert_array(client.wants).is_equal([SAUNA, BATH])


func test_thrifty_can_be_stopped_at_the_door() -> void:
	var client: Client = _bathing(Client.Habit.THRIFTY, 0)
	_finish(client)
	var towel: Thing = spa.first_in(Thing.Place.CLIENT, client.id)
	assert_object(towel).is_not_null()
	client.pos = FloorGrid.middle(spa.door())
	Bench.put(spa, 1, spa.door())
	Bench.run(spa, 3.0)
	assert_str(spa.problem()).is_empty()
	var target: Vector2i = Reach.target_of(spa, spa.people[0], Spa.Verb.GRAB)
	assert_vector(target).is_equal(Vector2i(Spa.Target.CLIENT, client.id))
	assert_bool(spa.act(1, Spa.Verb.GRAB, target)).is_true()
	assert_bool(towel.is_in(Thing.Place.HAND, 1)).is_true()
	assert_bool(towel.is_towel(Thing.State.USED)).is_true()
	Bench.run(spa, 0.1)
	assert_array(spa.clients).is_empty()


func test_the_towel_that_left_comes_back_the_next_day() -> void:
	# Sai pela porta, ou ainda está lá quando o dia acaba.
	for is_late: bool in [false, true]:
		var client: Client = _bathing(Client.Habit.THRIFTY, 0)
		_finish(client)
		var towel: Thing = spa.first_in(Thing.Place.CLIENT, client.id)
		if is_late:
			spa.phase = Spa.Phase.CLOSING
			spa.clock = 0.01
		Bench.run(spa, 0.1 if is_late else 20.0)
		assert_array(spa.clients).is_empty()
		assert_int(towel.place).is_equal(Thing.Place.AWAY)
		assert_str(spa.problem()).is_empty()
		spa.start_day(1)
		spa.arrivals.clear()
		assert_int(towel.place).is_equal(Thing.Place.STATION)
		assert_bool(towel.is_towel(Thing.State.CLEAN)).is_true()
		assert_str(spa.problem()).is_empty()


func test_helpers_never_reach_for_a_towel_that_is_leaving() -> void:
	spa.add_helper(Helper.Task.LAUNDRY)
	var client: Client = _bathing(Client.Habit.THRIFTY, 0)
	_finish(client)
	Bench.run(spa, 20.0)
	assert_str(spa.problem()).is_empty()
	assert_object(spa.held_by(spa.helpers[0].id)).is_null()


func test_sleepy_keeps_the_room_until_someone_wakes_them() -> void:
	var client: Client = _bathing(Client.Habit.SLEEPY, 0)
	Bench.run(spa, 30.0)
	assert_int(_need(0)).is_equal(Room.Need.WAKE)
	assert_float(client.patience).is_equal(60.0)
	Bench.put(spa, 1, spa.entry_of(spa.rooms[0]))
	assert_bool(spa.act(1, Spa.Verb.USE, Vector2i(Spa.Target.ROOM, 0))).is_true()
	Bench.run(spa, 0.1)
	assert_int(_need(0)).is_equal(Room.Need.TOWEL)


func test_day_one_has_no_habits_and_the_rest_of_the_story_has_all() -> void:
	var seen: Dictionary[int, int] = {}
	var count: int = 0
	for day: int in range(1, 11):
		spa.start_day(day)
		var worst: int = 0
		for index: int in spa.arrivals.size():
			spa.arrivals[index] = 0.0
		spa.step(0.0)
		for client: Client in spa.clients:
			assert_bool(day == 1 and client.habit != Client.Habit.NONE).is_false()
			seen[client.habit] = seen.get(client.habit, 0) + 1
			worst += int(client.habit == Client.Habit.THRIFTY)
			count += 1
		assert_int(worst).is_less(spa.balance.towels)
	print("manias na história: %s de %d" % [seen, count])
	assert_int(seen.size()).is_equal(7)


## No pior dia, com quatro pessoas no difícil, ainda sobra toalha.
func test_thrifty_ones_never_take_every_towel() -> void:
	var most: int = spa.balance.clients_on(10, 4, 2)
	var line: PackedInt32Array = spa.balance.habits
	var takers: int = ceili(float(most) / line.size()) * line.count(Client.Habit.THRIFTY)
	assert_int(takers).is_less(spa.balance.towels)


func _need(index: int) -> int:
	return spa.rooms[index].need(spa.balance)


func _waiting(habit: int) -> Client:
	var client: Client = Client.new(spa.next_client)
	spa.next_client += 1
	client.habit = habit
	client.patience = 60.0
	client.patience_most = 60.0
	client.wants = [BATH]
	client.phase = Client.Phase.WAITING
	spa.clients.append(client)
	return client


func _bathing(habit: int, index: int) -> Client:
	var client: Client = _waiting(habit)
	_send_to(client, index)
	return client


func _send_to(client: Client, index: int) -> void:
	var room: Room = spa.rooms[index]
	client.wants.assign([room.kind])
	client.phase = Client.Phase.BATHING
	client.room = index
	client.wait = room.seconds(spa.balance)
	client.pos = FloorGrid.middle(spa.gear_of(room)[1])
	room.client = client.id
	if room is Sauna:
		room.fire = 45.0
	else:
		(room as Bath).water = spa.balance.fill_seconds
		(room as Bath).is_salted = true


func _finish(client: Client) -> void:
	var index: int = client.room
	client.phase = Client.Phase.WANTS_TOWEL
	spa.rooms[index].wants_towel = true
	spa._deliver_towel(Bench.thing(spa, Thing.Kind.TOWEL), index)


## Chega pela porta, com a mania escolhida.
func _arrive(habit: int, kind: int) -> Client:
	spa.balance = spa.balance.duplicate()
	spa.balance.habits = [habit]
	spa.balance.habits_from = 1
	var client: Client = Client.new(spa.next_client)
	spa.next_client += 1
	client.patience_most = 60.0
	client.patience = 60.0
	client.wants = [kind]
	Habits.give(spa, client)
	spa.clients.append(client)
	return client
