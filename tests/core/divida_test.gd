extends GdUnitTestSuite

## Dívida por parcelas (US-11).

var spa: Spa
## Sala nova e o dia em que ela começou a ser construída.
var _open: Dictionary[int, int] = {}


func before_test() -> void:
	spa = Bench.spa()
	_open.clear()


func test_a_payment_needs_the_day_the_money_and_a_closed_door() -> void:
	spa.money = 1000
	assert_bool(Office.pay(spa)).is_false()
	spa.day = 1
	spa.money = 99
	assert_bool(Office.pay(spa)).is_false()
	spa.money = 100
	spa.phase = Spa.Phase.OPEN
	assert_bool(Office.pay(spa)).is_false()
	spa.phase = Spa.Phase.DONE
	assert_bool(Office.pay(spa)).is_true()
	assert_int(spa.money).is_equal(0)
	assert_int(spa.paid).is_equal(1)
	spa.money = 1000
	assert_bool(Office.pay(spa)).is_false()


func test_each_payment_opens_the_next_room() -> void:
	spa.money = 1000
	assert_bool(Works.can_build(spa, Room.Kind.BATH, 1)).is_true()
	assert_bool(Works.can_build(spa, Room.Kind.SAUNA, 1)).is_false()
	spa.paid = 1
	assert_bool(Works.can_build(spa, Room.Kind.SAUNA, 1)).is_true()


func test_not_paying_loses_nothing_and_the_days_go_on() -> void:
	Bench.add_room(spa, Room.Kind.BATH, 1)
	spa.add_helper(Helper.Task.LAUNDRY)
	spa.money = 50
	for day: int in range(1, 13):
		assert_int(Office.next_day(spa)).is_equal(day)
		Office.open_day(spa)
		spa.arrivals.clear()
		spa.phase = Spa.Phase.DONE
	assert_int(spa.money).is_equal(50)
	assert_int(spa.rooms.size()).is_equal(2)
	assert_int(spa.helpers.size()).is_equal(1)
	assert_bool(Office.is_due(spa)).is_true()
	assert_int(spa.balance.clients_on(12, 1, 1)).is_equal(spa.balance.clients_on(10, 1, 1))


func test_the_last_payment_ends_the_debt() -> void:
	spa.day = 10
	spa.money = 1900
	for count: int in 5:
		assert_bool(Office.is_free_of_debt(spa)).is_false()
		assert_bool(Office.pay(spa)).is_true()
	assert_bool(Office.is_free_of_debt(spa)).is_true()
	assert_int(spa.money).is_equal(0)
	spa.money = 1000
	assert_bool(Office.pay(spa)).is_false()


## A conta do GDD (seção 4), com as regras e os preços de verdade.
func test_the_story_can_be_paid_in_ten_days(
	level: int,
	share: float,
	last_day: int,
	_test_parameters: Array = [[0, 0.85, 10], [1, 0.7, 10], [2, 0.55, 10], [1, 0.4, 20]]
) -> void:
	assert_bool(Office.set_level(spa, level)).is_true()
	var ends: PackedStringArray = []
	while not Office.is_free_of_debt(spa) and spa.day <= last_day:
		_plan()
		Office.open_day(spa)
		spa.money += _income(share)
		spa.phase = Spa.Phase.DONE
		ends.append(str(spa.money))
		_plan()
	print("nível %d, atende %d%%: %s" % [level, share * 100.0, " | ".join(ends)])
	assert_bool(Office.is_free_of_debt(spa)).is_true()
	assert_int(spa.day).is_less_equal(last_day)


## Paga assim que pode e faz cada obra assim que abre.
func _plan() -> void:
	Office.pay(spa)
	for kind: int in range(1, 4):
		var has: bool = _open.has(kind)
		if not has and spa.paid >= kind and spa.money >= spa.balance.build_prices[kind]:
			# Só o dinheiro importa aqui; massagem e lama ainda não existem como regra.
			spa.money -= spa.balance.build_prices[kind]
			_open[kind] = spa.day + 1


## Mistura suposta: os serviços se dividem por igual entre as salas prontas. A obra
## leva 4 minutos, então no dia dela a sala nova só atende no tempo que sobra.
func _income(share: float) -> int:
	var today: float = spa.balance.seconds_on(spa.day)
	var mean: float = _mean_price(spa.day - 1)
	if _open.values().has(spa.day):
		var ready: float = 1.0 - spa.balance.build_seconds / today
		mean = lerpf(mean, _mean_price(spa.day), ready)
	var count: float = spa.arrivals.size() * spa.balance.services_on(spa.day) * share
	return roundi(count * mean * (1.0 + spa.balance.tip / 2.0))


func _mean_price(day: int) -> float:
	var prices: Array[int] = [spa.balance.prices[Room.Kind.BATH]]
	for kind: int in _open:
		if _open[kind] <= day:
			prices.append(spa.balance.prices[kind])
	return float(prices.reduce(func(sum: int, one: int) -> int: return sum + one)) / prices.size()
