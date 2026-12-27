extends GdUnitTestSuite

## Atender um cliente (US-01).

const BATH: Vector2i = Vector2i(Spa.Target.ROOM, 0)

var spa: Spa


func before_test() -> void:
	spa = Bench.spa(1, 1)
	spa.arrivals.assign([0.0])


func test_client_walks_in_and_waits_at_the_desk() -> void:
	Bench.run(spa, 0.1)
	assert_int(spa.clients[0].phase).is_equal(Client.Phase.ARRIVING)
	assert_float(spa.clients[0].patience).is_equal(60.0)
	Bench.run(spa, 3.0)
	assert_int(spa.clients[0].phase).is_equal(Client.Phase.WAITING)


func test_client_pays_the_price_plus_a_tip_for_the_patience_left() -> void:
	var client: Client = _in_bath()
	client.patience = 30.0
	_give_towel()
	# 20 de preço e um quarto de gorjeta: metade da paciência, de até 50%.
	assert_int(spa.money).is_equal(25)
	assert_int(spa.served).is_equal(1)
	assert_int(client.phase).is_equal(Client.Phase.LEAVING)
	Bench.run(spa, 10.0)
	assert_array(spa.clients).is_empty()


func test_being_served_gives_back_half_of_the_patience() -> void:
	Bench.run(spa, 3.0)
	spa.clients[0].patience = 20.0
	_make_ready()
	Bench.run(spa, 12.0)
	assert_int(spa.clients[0].phase).is_equal(Client.Phase.BATHING)
	assert_float(spa.clients[0].patience).is_equal_approx(50.0, 0.1)


func test_out_of_patience_leaves_without_paying_and_nothing_else_is_lost() -> void:
	Bench.run(spa, 3.0)
	Bench.run(spa, 60.0)
	assert_int(spa.angry).is_equal(1)
	assert_int(spa.money).is_equal(0)
	assert_str(spa.problem()).is_empty()
	Bench.run(spa, 10.0)
	assert_array(spa.clients).is_empty()
	assert_int(spa.phase).is_equal(Spa.Phase.OPEN)


func test_giving_up_in_the_bath_leaves_used_water_and_no_used_towel() -> void:
	var client: Client = _in_bath()
	client.patience = 0.01
	Bench.run(spa, 0.1)
	assert_int(spa.angry).is_equal(1)
	assert_int(spa.rooms[0].need(spa.balance)).is_equal(Room.Need.EMPTY)
	for thing: Thing in spa.things:
		assert_int(thing.state).is_equal(Thing.State.CLEAN)


func test_two_services_are_done_one_at_a_time() -> void:
	var client: Client = _in_bath()
	client.wants = [Room.Kind.BATH, Room.Kind.BATH]
	_give_towel()
	assert_int(spa.served).is_equal(0)
	assert_int(spa.money).is_greater(0)
	assert_int(client.phase).is_equal(Client.Phase.ARRIVING)
	Bench.run(spa, 8.0)
	assert_int(client.phase).is_equal(Client.Phase.WAITING)


## Do pedido ao pagamento, só com os botões de uma pessoa.
func test_robot_serves_someone_with_the_same_buttons() -> void:
	var worker: Worker = Worker.new(spa, 1)
	for _step: int in 1500:
		Bench.follow(spa, worker)
		spa.step(Bench.STEP)
	assert_int(spa.served).is_equal(1)


func _make_ready() -> void:
	spa.rooms[0].water = spa.balance.fill_seconds
	spa.rooms[0].is_salted = true


func _in_bath() -> Client:
	_make_ready()
	Bench.run(spa, 30.0)
	assert_int(spa.clients[0].phase).is_equal(Client.Phase.WANTS_TOWEL)
	return spa.clients[0]


func _give_towel() -> void:
	Bench.thing(spa, Thing.Kind.TOWEL).give(Thing.Place.HAND, 1)
	Bench.put(spa, 1, spa.entry_of(spa.rooms[0]))
	assert_bool(spa.act(1, Spa.Verb.GRAB, BATH)).is_true()
