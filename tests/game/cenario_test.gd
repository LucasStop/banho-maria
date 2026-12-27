extends GdUnitTestSuite

## O desenho acompanha o estado: cada coisa com o modelo certo, no lugar certo.

var spa: Spa
var arena: Arena


func before_test() -> void:
	spa = Bench.spa(1, 1)
	arena = auto_free(Arena.new(spa))
	add_child(arena)


func test_every_kind_and_habit_has_a_model() -> void:
	assert_int(Arena.CLIENTS.size()).is_equal(Client.Habit.size())
	assert_int(Arena.TOWELS.size()).is_equal(Thing.State.size())
	assert_int(Arena.TOOLS.size()).is_equal(Thing.Kind.size())
	assert_int(Arena.TABLES.size()).is_equal(Station.Kind.size())
	assert_int(Player.COUSINS.size()).is_equal(4)


func test_the_towel_changes_with_its_state() -> void:
	var towel: Thing = Bench.thing(spa, Thing.Kind.TOWEL)
	towel.state = Thing.State.USED
	arena._draw()
	assert_str(arena._things[towel.id].get_meta("model")).is_equal("toalha_usada")


func test_the_water_rises_and_the_foam_comes_with_the_salts() -> void:
	var bath: Bath = spa.rooms[0]
	arena._draw()
	assert_bool(arena._rooms[0]._level.visible).is_false()
	bath.water = spa.balance.fill_seconds
	arena._draw()
	assert_float(arena._rooms[0]._level.position.y).is_equal_approx(RoomView.FULL, 0.01)
	assert_bool(arena._rooms[0]._extra.visible).is_false()
	bath.is_salted = true
	arena._draw()
	assert_bool(arena._rooms[0]._extra.visible).is_true()


func test_a_room_torn_down_leaves_the_scene() -> void:
	Bench.add_room(spa, Room.Kind.SAUNA, 2)
	arena._draw()
	assert_int(arena._rooms[1].kind).is_equal(Room.Kind.SAUNA)
	spa.rooms.remove_at(0)
	arena._draw()
	assert_int(arena._rooms.size()).is_equal(1)
	assert_int(arena._rooms[0].kind).is_equal(Room.Kind.SAUNA)


func test_a_puddle_dries_and_the_work_ends() -> void:
	spa.wet[Vector2i(3, 5)] = 1.0
	spa.work_plot = 1
	arena._draw()
	assert_int(arena._puddles.size()).is_equal(1)
	assert_int(arena._work.get_child_count()).is_greater(0)
	spa.wet.clear()
	spa.work_plot = -1
	arena._draw()
	await get_tree().process_frame
	assert_int(arena._puddles.size()).is_equal(0)
	assert_int(arena._work.get_child_count()).is_equal(0)


func test_the_robe_stays_out_of_the_water() -> void:
	var client: Client = Client.new(1)
	client.phase = Client.Phase.BATHING
	client.room = 0
	client.pos = FloorGrid.middle(spa.gear_of(spa.rooms[0])[1])
	spa.clients.append(client)
	arena._draw()
	var body: Body = arena._clients[1]
	assert_int(body._robes.size()).is_greater(0)
	assert_bool(body._robes[0].visible).is_false()


func test_who_gets_a_massage_lies_covered_and_gets_up_after() -> void:
	var room: Room = Bench.add_room(spa, Room.Kind.MASSAGE, 1)
	var client: Client = Bench.enter(spa, 1)
	client.pos = FloorGrid.middle(spa.gear_of(room)[1])
	arena._draw()
	var body: Body = arena._clients[1]
	assert_float((body.basis * Vector3.UP).y).is_equal_approx(0.0, 0.01)
	assert_bool(body._robes[0].visible).is_true()
	assert_bool(arena._rooms[1]._cover.visible).is_true()
	room.leave(spa.balance)
	client.phase = Client.Phase.LEAVING
	arena._draw()
	assert_float((body.basis * Vector3.UP).y).is_equal_approx(1.0, 0.01)


func test_the_mask_shows_from_the_hands_to_the_bucket() -> void:
	var room: Mud = Bench.add_room(spa, Room.Kind.MUD, 1)
	room.has_mud = true
	room.spread = 1.0
	var client: Client = Bench.enter(spa, 1)
	client.pos = FloorGrid.middle(spa.gear_of(room)[1])
	arena._draw()
	var body: Body = arena._clients[1]
	assert_object(body._mask).is_null()
	room.spread = 0.0
	arena._draw()
	assert_bool(body._mask.visible).is_true()
	room.leave(spa.balance)
	client.phase = Client.Phase.LEAVING
	arena._draw()
	assert_bool(body._mask.visible).is_false()


func test_the_model_faces_where_the_person_walks() -> void:
	var body: Body = auto_free(Body.new("cliente"))
	for way: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		body.look(way)
		var ahead: Vector3 = body.basis * Vector3.FORWARD
		assert_vector(Vector2(ahead.x, ahead.z)).is_equal_approx(way, Vector2.ONE * 0.01)
