extends GdUnitTestSuite

## Carregar e entregar (US-02): uma coisa por vez, e nada some nem se duplica.

const FLOOR: Vector2i = Vector2i(Spa.Target.FLOOR, 0)
const CORRIDOR: Vector2i = Vector2i(5, 2)

var spa: Spa
var jar: Thing


func before_test() -> void:
	spa = Bench.spa(2)
	jar = Bench.thing(spa, Thing.Kind.SALTS)
	jar.drop(FloorGrid.middle(CORRIDOR))
	Bench.put(spa, 1, CORRIDOR)
	Bench.put(spa, 2, CORRIDOR + Vector2i.RIGHT * 3)


func test_grabs_what_is_near() -> void:
	assert_vector(Reach.target_of(spa, spa.people[0], Spa.Verb.GRAB)).is_equal(_jar_target())
	assert_bool(spa.act(1, Spa.Verb.GRAB, _jar_target())).is_true()
	assert_object(spa.held_by(1)).is_same(jar)


func test_a_full_hand_cannot_grab_another_thing() -> void:
	spa.act(1, Spa.Verb.GRAB, _jar_target())
	var mop: Thing = Bench.thing(spa, Thing.Kind.MOP)
	mop.drop(FloorGrid.middle(CORRIDOR))
	assert_bool(spa.act(1, Spa.Verb.GRAB, Vector2i(Spa.Target.THING, mop.id))).is_false()
	assert_object(spa.held_by(1)).is_same(jar)


func test_drops_on_the_floor_where_someone_can_reach() -> void:
	spa.act(1, Spa.Verb.GRAB, _jar_target())
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		spa.people[0].facing = way
		assert_bool(spa.act(1, Spa.Verb.GRAB, FLOOR)).is_true()
		assert_str(spa.problem()).is_empty()
		assert_bool(spa.act(1, Spa.Verb.GRAB, _jar_target())).is_true()


func test_hands_over_to_a_colleague_with_a_free_hand() -> void:
	Bench.put(spa, 2, CORRIDOR + Vector2i.RIGHT)
	spa.people[1].pos.x -= 0.6
	spa.act(1, Spa.Verb.GRAB, _jar_target())
	var friend: Vector2i = Vector2i(Spa.Target.PERSON, 2)
	assert_vector(Reach.target_of(spa, spa.people[0], Spa.Verb.GRAB)).is_equal(friend)
	Bench.thing(spa, Thing.Kind.MOP).give(Thing.Place.HAND, 2)
	assert_bool(spa.act(1, Spa.Verb.GRAB, friend)).is_false()
	Bench.thing(spa, Thing.Kind.MOP).drop(FloorGrid.middle(CORRIDOR))
	assert_bool(spa.act(1, Spa.Verb.GRAB, friend)).is_true()
	assert_object(spa.held_by(2)).is_same(jar)
	assert_object(spa.held_by(1)).is_null()


func test_two_people_at_once_the_first_keeps_it() -> void:
	Bench.put(spa, 2, CORRIDOR)
	spa.asks = [[2, Spa.Verb.GRAB, _jar_target()], [1, Spa.Verb.GRAB, _jar_target()]]
	spa.step(Bench.STEP)
	assert_object(spa.held_by(2)).is_same(jar)
	assert_object(spa.held_by(1)).is_null()


## Com atraso, o segundo toque sai antes de a mão mudar na tela.
func test_pressing_twice_does_not_put_it_back() -> void:
	var mop: Thing = Bench.thing(spa, Thing.Kind.MOP)
	var counter: Vector2i = Vector2i(Spa.Target.STATION, mop.holder)
	Bench.put(spa, 1, spa.stations[mop.holder].cells[0] + Vector2i.UP)
	spa.asks = [[1, Spa.Verb.GRAB, counter, 0], [1, Spa.Verb.GRAB, counter, 0]]
	spa.step(Bench.STEP)
	assert_object(spa.held_by(1)).is_same(mop)
	spa.asks = [[1, Spa.Verb.GRAB, counter, mop.id]]
	spa.step(Bench.STEP)
	assert_object(spa.held_by(1)).is_null()


func test_a_counter_holds_one_thing() -> void:
	var counter: int = Bench.thing(spa, Thing.Kind.MOP).holder
	Bench.put(spa, 1, Vector2i(6, 5))
	jar.give(Thing.Place.HAND, 1)
	var target: Vector2i = Vector2i(Spa.Target.STATION, counter)
	Bench.put(spa, 1, spa.stations[counter].cells[0] + Vector2i.UP)
	assert_bool(spa.act(1, Spa.Verb.GRAB, target)).is_false()
	Bench.thing(spa, Thing.Kind.MOP).give(Thing.Place.HAND, 2)
	assert_bool(spa.act(1, Spa.Verb.GRAB, target)).is_true()


## Quem hospeda não confia no pedido: longe, alvo inventado ou verbo que não existe.
func test_impossible_requests_are_refused() -> void:
	var before: Dictionary = spa.pack()
	for target: Vector2i in [
		Spa.NOTHING, FLOOR, Vector2i(1, 999), Vector2i(2, -1), Vector2i(3, 7), Vector2i(4, 1)
	]:
		assert_bool(spa.act(1, Spa.Verb.GRAB, target)).is_false()
	assert_bool(spa.act(2, Spa.Verb.GRAB, _jar_target())).is_false()
	assert_bool(spa.act(9, Spa.Verb.GRAB, _jar_target())).is_false()
	assert_bool(spa.act(1, 7, _jar_target())).is_false()
	assert_dict(spa.pack()).is_equal(before)


func test_what_a_lost_person_carried_stays_on_the_floor() -> void:
	spa.act(1, Spa.Verb.GRAB, _jar_target())
	spa.remove_person(1)
	assert_int(jar.place).is_equal(Thing.Place.FLOOR)
	assert_str(spa.problem()).is_empty()


func test_problem_sees_a_lost_and_a_repeated_thing() -> void:
	jar.give(Thing.Place.HAND, 7)
	assert_str(spa.problem()).is_not_empty()
	jar.drop(Vector2.ZERO)
	assert_str(spa.problem()).is_not_empty()
	jar.give(Thing.Place.HAND, 1)
	assert_str(spa.problem()).is_empty()
	spa.things.append(jar)
	assert_str(spa.problem()).is_not_empty()


func _jar_target() -> Vector2i:
	return Vector2i(Spa.Target.THING, jar.id)
