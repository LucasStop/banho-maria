extends GdUnitTestSuite

## US-03 e US-04: o que o HUD conta sai só da diferença entre dois estados, e quem entrou
## pela rede conta o mesmo que quem hospeda.

var _spa: Spa
var _news: News


func before_test() -> void:
	_spa = Bench.spa(1, 1)
	_news = News.new()
	_news.look(_spa)


func _client(phase: Client.Phase, id: int = 50) -> Client:
	var client: Client = Client.new(id)
	client.phase = phase
	client.wants = [Room.Kind.BATH]
	client.patience = 40.0
	client.pos = Vector2(6, 5)
	client.room = 0 if phase == Client.Phase.WANTS_TOWEL else -1
	_spa.clients.append(client)
	return client


func test_the_first_look_of_a_day_tells_nothing() -> void:
	_client(Client.Phase.WAITING).patience = 3.0
	_spa.clock = 30.0
	_spa.earned = 90
	assert_array(News.new().look(_spa)).is_empty()


func test_a_payment_splits_price_and_tip_once() -> void:
	var client: Client = _client(Client.Phase.WANTS_TOWEL)
	_news.look(_spa)
	client.phase = Client.Phase.LEAVING
	_spa.earned += _spa.balance.prices[Room.Kind.BATH] + 8
	var paid: Array = [News.Kind.PAID, _spa.balance.prices[Room.Kind.BATH], 8]
	assert_array(_news.look(_spa)).is_equal([paid])
	assert_array(_news.look(_spa)).is_empty()


func test_a_payment_with_a_lost_state_has_no_invented_tip() -> void:
	_spa.earned += 28
	assert_array(_news.look(_spa)).is_equal([[News.Kind.PAID, 28, 0]])


func test_who_storms_out_is_told_once_with_the_habit() -> void:
	var client: Client = _client(Client.Phase.LEAVING)
	client.is_angry = true
	client.habit = Client.Habit.HASTY
	var gone: Array = [News.Kind.STORMED_OUT, Client.Habit.HASTY]
	assert_array(_news.look(_spa)).is_equal([gone])
	assert_array(_news.look(_spa)).is_empty()


func test_the_end_of_the_day_comes_in_two_steps() -> void:
	_spa.clock = News.LAST
	assert_array(_news.look(_spa)).is_equal([[News.Kind.LAST_MINUTE]])
	_spa.phase = Spa.Phase.CLOSING
	assert_array(_news.look(_spa)).is_equal([[News.Kind.CLOSED]])


func test_impatience_flood_and_a_finished_room() -> void:
	_client(Client.Phase.WAITING).patience = News.LOW
	assert_array(_news.look(_spa)).is_equal([[News.Kind.IMPATIENT]])
	var bath: Bath = _spa.rooms[0]
	bath.tap = true
	bath.over = _spa.balance.spill_grace
	assert_array(_news.look(_spa)).is_equal([[News.Kind.SPILLING]])
	_spa.work_plot = 1
	_news.look(_spa)
	Bench.add_room(_spa, Room.Kind.SAUNA, 1)
	_spa.work_plot = -1
	assert_array(_news.look(_spa)).is_equal([[News.Kind.WORK_DONE, Room.Kind.SAUNA]])


## Um dia inteiro do robô: o convidado vê o estado depois de empacotado, dez vezes por
## segundo, e conta o mesmo dinheiro e as mesmas saídas.
func test_guest_and_host_tell_the_same_day() -> void:
	var host: Spa = Bench.spa(1)
	var guest: Spa = Bench.spa(1)
	var news: Array[News] = [News.new(), News.new()]
	var told: Array[Array] = [[], []]
	var steps: Array[int] = [0]
	var watch: Callable = func() -> void:
		steps[0] += 1
		if steps[0] % 3 != 0:
			return
		assert_bool(guest.unpack(host.pack())).is_true()
		told[0].append_array(news[0].look(host))
		told[1].append_array(news[1].look(guest))
	assert_str(Bench.play_day(host, 3, watch)).is_empty()
	assert_array(told[1]).is_equal(told[0])
	var paid: int = 0
	for event: Array in told[0]:
		if event[0] == News.Kind.PAID:
			paid += event[1] + event[2]
	assert_int(paid).is_equal(host.earned)
	assert_int(paid).is_greater(0)
