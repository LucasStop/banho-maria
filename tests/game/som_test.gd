extends GdUnitTestSuite

## GDD, seções 6 e 9: toda ação importante responde uma vez em som, com o par na imagem,
## e cada mania se anuncia na porta, antes de pesar.

const HOLDER: int = 1

var _arena: Arena
var _spa: Spa
var _effects: SpaEffects


func before_test() -> void:
	NetworkTime.stop()
	_spa = Bench.spa(1, 2)
	_spa.arrivals.clear()
	Bench.add_room(_spa, Room.Kind.SAUNA, 1)
	_arena = auto_free(Arena.new(_spa))
	add_child(_arena)
	_arena.set_process(false)
	_effects = _arena.effects
	_effects.set_process(false)
	_look()


func _look(delta: float = 0.0) -> void:
	_effects.heard.clear()
	_arena._draw()
	_effects._process(delta)


func _come(habit: Client.Habit, id: int = 50) -> Client:
	var client: Client = Client.new(id)
	client.habit = habit
	client.wants = [Room.Kind.BATH]
	client.patience = 60.0
	client.patience_most = 60.0
	client.pos = Vector2(6, 5)
	_spa.clients.append(client)
	return client


func _enter(client: Client, room: int) -> void:
	client.phase = Client.Phase.BATHING
	client.room = room
	client.wait = 30.0
	_spa.rooms[room].client = client.id


func test_every_sound_exists_and_the_continuous_ones_repeat() -> void:
	for sound: StringName in SpaEffects.sounds():
		(
			assert_bool(ResourceLoader.exists(SpaEffects.DIR % sound))
			. override_failure_message(sound)
			. is_true()
		)
	for sound: StringName in SpaEffects.LOOPS:
		var stream: AudioStreamWAV = load(SpaEffects.DIR % sound)
		assert_int(stream.loop_mode).override_failure_message(sound).is_equal(
			AudioStreamWAV.LOOP_FORWARD
		)


func test_the_first_look_and_a_new_day_are_silent() -> void:
	Bench.thing(_spa, Thing.Kind.MOP).give(Thing.Place.HAND, HOLDER)
	_spa.wet[Vector2i(4, 4)] = 1.0
	_look()
	_spa.start_day(3)
	_look()
	assert_array(_effects.heard).is_empty()


func test_each_thing_sounds_when_taken_and_when_put() -> void:
	Bench.add_room(_spa, Room.Kind.MASSAGE, 1)
	Bench.add_room(_spa, Room.Kind.MUD, 2)
	_look()
	for kind: int in Thing.Kind.values():
		var thing: Thing = Bench.thing(_spa, kind)
		thing.give(Thing.Place.HAND, HOLDER)
		_look()
		assert_array(_effects.heard).is_equal([StringName("take_" + SpaEffects.THINGS[kind])])
		_look()
		assert_array(_effects.heard).is_empty()
		thing.drop(Vector2(6, 5))
		_look()
		assert_array(_effects.heard).is_equal([StringName("put_" + SpaEffects.THINGS[kind])])


func test_the_massage_sounds_at_each_step() -> void:
	var room: Massage = Bench.add_room(_spa, Room.Kind.MASSAGE, 1)
	room.client = 1
	room.is_inside = true
	_look()
	room.is_oiled = true
	_look()
	assert_array(_effects.heard).is_equal([&"oil"])
	room.hands = 0.1
	_look()
	assert_bool(_effects.is_humming(&"rub_loop")).is_true()
	room.leave(_spa.balance)
	room.is_used = true
	_look()
	room.mess -= 0.1
	_look()
	assert_bool(_effects.is_humming(&"sheet_loop")).is_true()


func test_the_mud_sounds_at_each_step() -> void:
	var room: Mud = Bench.add_room(_spa, Room.Kind.MUD, 1)
	_look()
	room.has_mud = true
	room.mix = 5.0
	_look()
	assert_array(_effects.heard).is_equal([&"mud_in"])
	room.mix = 4.9
	_look()
	assert_bool(_effects.is_humming(&"mix_loop")).is_true()
	room.client = 1
	room.wants_towel = true
	_look()
	room.wants_towel = false
	room.leave(_spa.balance)
	_look()
	assert_array(_effects.heard).is_equal([&"rinse"])


func test_the_laundry_runs_and_ends() -> void:
	var towel: Thing = Bench.thing(_spa, Thing.Kind.TOWEL)
	towel.state = Thing.State.USED
	towel.give(Thing.Place.STATION, _spa.station_of(Station.Kind.WASHER))
	towel.wait = 5.0
	_look()
	assert_bool(_effects.is_humming(&"washer_loop")).is_true()
	towel.wait = 0.0
	towel.state = Thing.State.WASHED
	_look()
	assert_array(_effects.heard).is_equal([&"washed"])
	assert_bool(_effects.is_humming(&"washer_loop")).is_false()
	towel.state = Thing.State.CLEAN
	_look()
	assert_array(_effects.heard).is_equal([&"dried"])


func test_the_bath_warns_before_it_spills() -> void:
	var bath: Bath = _spa.rooms[0]
	bath.tap = true
	_look()
	assert_array(_effects.heard).is_equal([&"tap_loop"])
	bath.water = _spa.balance.fill_seconds
	_look()
	assert_array(_effects.heard).is_equal([&"bath_full"])
	assert_bool(News.is_spilling(_spa)).is_false()
	bath.over = _spa.balance.spill_grace
	_look()
	assert_array(_effects.heard).is_equal([&"spill_loop"])
	bath.tap = false
	bath.is_salted = true
	bath.is_draining = true
	_look()
	assert_array(_effects.heard).is_equal([&"salts", &"drain"])
	assert_bool(_effects.is_humming(&"spill_loop")).is_false()


func test_the_sauna_warns_before_it_gets_cold() -> void:
	var sauna: Sauna = _spa.rooms[1]
	sauna.fire = News.EMBERS + 5.0
	sauna.is_steamy = true
	_look()
	assert_array(_effects.heard).is_equal([&"steam", &"wood_in", &"fire_loop"])
	var client: Client = _come(Client.Habit.NONE)
	_enter(client, 1)
	_look()
	assert_array(_effects.heard).is_equal([&"arrive"])
	sauna.fire = News.EMBERS
	_look()
	assert_array(_effects.heard).is_equal([&"fire_low"])
	client.wait = 1.0
	assert_bool(News.is_fire_low(_spa, sauna)).is_false()
	sauna.fire = 0.0
	_look()
	assert_array(_effects.heard).is_equal([&"fire_out"])
	assert_bool(_effects.is_humming(&"fire_loop")).is_false()


## Pelo que diminui, e não por quem esfrega: o comando dos outros não chega ao convidado.
func test_mopping_and_sweeping_sound_while_the_dirt_goes_away() -> void:
	var sauna: Sauna = _spa.rooms[1]
	sauna.mess = 3.0
	_spa.wet[Vector2i(4, 4)] = 1.0
	_look()
	assert_array(_effects.heard).is_empty()
	sauna.mess = 2.9
	_spa.wet[Vector2i(4, 4)] = 0.9
	_look()
	assert_array(_effects.heard).is_equal([&"sweep_loop", &"mop_loop"])
	_look(SpaEffects.LINGER)
	assert_bool(_effects.is_humming(&"mop_loop")).is_false()
	assert_bool(_effects.is_humming(&"sweep_loop")).is_false()


func test_every_habit_is_announced_at_the_door() -> void:
	for habit: int in Client.Habit.values():
		_come(habit, 60 + habit)
		_look()
		var wanted: Array[StringName] = [&"arrive"]
		if habit != Client.Habit.NONE:
			wanted.append(StringName(SpaEffects.HELLOS[habit]))
			assert_str(HudSigns.HABITS[habit]).is_not_empty()
		assert_array(_effects.heard).is_equal(wanted)


func test_each_habit_sounds_when_it_weighs() -> void:
	var singer: Client = _come(Client.Habit.SINGER)
	var fickle: Client = _come(Client.Habit.FICKLE, 51)
	var hasty: Client = _come(Client.Habit.HASTY, 52)
	var thrifty: Client = _come(Client.Habit.THRIFTY, 53)
	_look()
	_enter(singer, 1)
	_look()
	assert_array(_effects.heard).is_equal([&"sing_loop"])
	fickle.is_done = true
	_look()
	assert_array(_effects.heard).is_equal([&"fickle"])
	hasty.phase = Client.Phase.WAITING
	hasty.patience = News.LOW
	_look()
	assert_array(_effects.heard).is_equal([&"foot_tap"])
	Bench.thing(_spa, Thing.Kind.TOWEL).give(Thing.Place.CLIENT, thrifty.id)
	_look()
	assert_array(_effects.heard).is_equal([&"whistle_loop"])


func test_the_chilly_and_the_sleepy_sound_in_the_room() -> void:
	var client: Client = _come(Client.Habit.CHILLY)
	_enter(client, 0)
	_look()
	_spa.rooms[0].wish = Room.Need.HEAT
	_look()
	assert_array(_effects.heard).is_equal([&"chilly"])
	_spa.rooms[0].wish = Room.Need.BUSY
	_look()
	assert_array(_effects.heard).is_equal([&"steam"])
	_spa.rooms[0].wish = Room.Need.WAKE
	_look()
	assert_array(_effects.heard).is_equal([&"snore_loop"])
	_spa.rooms[0].wish = Room.Need.BUSY
	_look()
	assert_array(_effects.heard).is_equal([&"wake"])
	assert_bool(_effects.is_humming(&"snore_loop")).is_false()


func test_the_day_tells_its_end() -> void:
	_spa.clock = News.LAST
	_look()
	assert_array(_effects.heard).is_equal([&"last_minute"])
	_spa.phase = Spa.Phase.CLOSING
	_look()
	assert_array(_effects.heard).is_equal([&"closed"])


func test_steps_follow_what_is_seen_and_a_jump_of_place_has_none() -> void:
	var me: Player = _arena.players[0]
	for _step: int in 10:
		me.position.x += 0.2
		_effects._process(0.0)
	assert_int(_effects.heard.size()).is_equal(2)
	assert_str(_effects.heard[0]).starts_with("step_")
	_effects.heard.clear()
	me.position.x += Arena.LEAP + 1.0
	_effects._process(0.0)
	assert_array(_effects.heard).is_empty()


## Atrás do menu, na pausa de quem joga sozinho e no fim do dia.
func test_a_stopped_spa_is_silent() -> void:
	(_spa.rooms[0] as Bath).tap = true
	_look()
	assert_bool(_effects.is_humming(&"tap_loop")).is_true()
	_arena.halted = true
	_look()
	assert_bool(_effects.is_humming(&"tap_loop")).is_false()
	_arena.halted = false
	_spa.phase = Spa.Phase.DONE
	_look()
	assert_bool(_effects.is_humming(&"tap_loop")).is_false()


func test_work_raises_dust_without_noise() -> void:
	_spa.work_plot = 2
	_spa.work_is_up = true
	var before: Dictionary = _spa.pack()
	_look(SpaEffects.PUFF_EVERY)
	assert_int(_effects.find_children("*", "CPUParticles3D", false, false).size()).is_equal(1)
	assert_array(_effects.heard).is_empty()
	assert_dict(_spa.pack()).is_equal(before)


## Um dia inteiro jogado pelo robô: cada fato soa uma vez, sem repetir a cada passo.
func test_a_whole_day_sounds_once_per_fact() -> void:
	var totals: Dictionary[StringName, int] = {}
	var problem: String = Bench.play_day(
		_spa,
		3,
		func() -> void:
			_effects.heard.clear()
			_effects._process(Bench.STEP)
			for sound: StringName in _effects.heard:
				totals[sound] = totals.get(sound, 0) + 1
	)
	assert_str(problem).is_empty()
	print("sons do dia: ", totals)
	assert_int(totals[&"arrive"]).is_equal(_spa.next_client - 1)
	assert_int(totals[&"paid"]).is_equal(_spa.served)
	assert_int(totals.get(&"stormed", 0)).is_equal(_spa.angry)
	assert_int(totals[&"last_minute"]).is_equal(1)
	assert_int(totals[&"closed"]).is_equal(1)
