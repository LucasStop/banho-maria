extends GdUnitTestSuite

## Carregar na cena (US-02): o toque vira pedido e o objeto aparece na mão.

var main: Main
var spa: Spa


func before_test() -> void:
	main = auto_free(load("res://game/main.tscn").instantiate())
	add_child(main)
	main.play_alone()
	spa = main.arena.spa


func test_tap_grabs_the_marked_thing_and_shows_it_in_hand() -> void:
	var player: Player = main.arena.players[0]
	var jar: Thing = Bench.thing(spa, Thing.Kind.SALTS)
	jar.drop(player.person.pos + Vector2(0, -0.6))
	player.input.tapped.emit(Spa.Verb.GRAB)
	spa.step_world(Bench.STEP)
	assert_object(spa.held_by(1)).is_same(jar)
	player.input.tapped.emit(Spa.Verb.GRAB)
	spa.step_world(Bench.STEP)
	assert_object(spa.held_by(1)).is_null()
	assert_str(spa.problem()).is_empty()


## O relógio da rede anda sozinho com uma pessoa só: a partida corre de verdade.
func test_the_day_runs_in_the_scene() -> void:
	var worker: Worker = Worker.new(spa, 1)
	var player: Player = main.arena.players[0]
	NetworkTime.before_tick_loop.disconnect(player.input.gather)
	var play: Callable = func(_delta: float, _tick: int) -> void:
		var plan: Array = worker.think()
		player.input.move = plan[0]
		if plan[1] >= 0:
			spa.asks.append([1, plan[1], plan[2]])
	NetworkTime.before_tick.connect(play)
	var before: float = spa.clock
	var start: Vector2 = player.person.pos
	await get_tree().create_timer(6.0).timeout
	NetworkTime.before_tick.disconnect(play)
	assert_float(before - spa.clock).is_between(3.0, 7.0)
	assert_float(player.person.pos.distance_to(start)).is_greater(3.0)
	assert_int(spa.rooms[0].need(spa.balance)).is_not_equal(Room.Need.OPEN_TAP)


## A tecla de depuração abre obra no terreno vazio mais perto (US-05).
func test_build_key_starts_work_on_the_nearest_plot() -> void:
	var player: Player = main.arena.players[0]
	spa.money = 60
	Bench.put(spa, 1, spa.plan.front_of(4) + Vector2i.LEFT)
	player.input.tapped.emit(Spa.Verb.BUILD)
	spa.step_world(Bench.STEP)
	assert_int(spa.work_plot).is_equal(4)
	assert_bool(spa.work_is_up).is_true()
