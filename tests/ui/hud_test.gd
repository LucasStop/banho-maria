extends GdUnitTestSuite

## T04: o HUD diz o que o estado diz, e o que cada botão faz agora.

var _main: Main
var _hud: HudScreen
var _spa: Spa


func before_test() -> void:
	HudScreen.learned.clear()
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	_main = auto_free(load(path).instantiate())
	add_child(_main)
	_main.play_alone()
	NetworkTime.stop()
	_hud = _main.ui.screen
	_spa = _main.arena.spa
	_spa.clients.clear()


func after_test() -> void:
	HudScreen.learned.clear()
	Options.current.captions = true
	Options.current.load_file()


func _seat(patience: float) -> Client:
	var client: Client = Client.new(50)
	client.phase = Client.Phase.WAITING
	client.wants = [Room.Kind.BATH]
	client.patience = patience
	client.pos = FloorGrid.middle(_spa.plan.cells_of("R")[0])
	_spa.clients.append(client)
	return client


## Tudo o que está escrito nos balões e nos painéis, pela ordem.
func _texts() -> PackedStringArray:
	var found: PackedStringArray = []
	for label: Label in _hud.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			found.append(label.text)
	return found


func test_the_panels_follow_the_state() -> void:
	_spa.clock = 61.0
	_spa.money = 1234
	_hud._process(0.0)
	assert_str(_hud.clock.text).is_equal("1:01")
	assert_str(_hud.money.text).is_equal("R$ 1.234")
	assert_str(_hud.held.key).is_equal("HAND_FREE")
	Bench.thing(_spa, Thing.Kind.MOP).give(Thing.Place.HAND, 1)
	_spa.clock = 60.0
	_hud._process(0.0)
	assert_str(_hud.held.key).is_equal("HAND_MOP")
	assert_str(_hud.day_panel.theme_type_variation).is_equal("HudAlarm")
	assert_bool(_hud.notices.has(&"last")).is_true()
	_spa.phase = Spa.Phase.CLOSING
	_hud._process(0.0)
	assert_bool(_hud.closed.visible).is_true()
	assert_str(_hud.day_panel.theme_type_variation).is_equal("HudPanel")


func test_the_guest_reads_what_the_host_reads() -> void:
	_seat(8.0)
	Bench.add_room(_spa, Room.Kind.SAUNA, 1)
	(_spa.rooms[0] as Bath).tap = true
	_hud._process(0.0)
	var host: PackedStringArray = _texts()
	var guest: Spa = Bench.spa(1)
	assert_bool(guest.unpack(_spa.pack())).is_true()
	_main.arena.spa = guest
	_main.arena.players[0].person = guest.person_with(1)
	for id: String in _hud.signs.balloons.keys():
		_hud.signs.balloons[id].free()
	_hud.signs.balloons.clear()
	_hud._process(0.0)
	assert_array(_texts()).contains_exactly_in_any_order(host)
	assert_array(host).contains(["8", "Enchendo", "Pôr lenha"])


func test_patience_has_a_shape_besides_the_color() -> void:
	assert_str(Balloon.face_for(31)).is_equal("feliz")
	assert_str(Balloon.face_for(30)).is_equal("neutro")
	assert_str(Balloon.face_for(10)).is_equal("bravo")
	_seat(9.5)
	_hud._process(0.0)
	var balloon: Balloon = _hud.signs.balloons["client:50"]
	assert_str(balloon.number.text).is_equal("10")
	assert_str(balloon.theme_type_variation).is_equal("SignBad")


func test_the_buttons_say_what_they_do_and_do_it() -> void:
	var me: Person = _main.arena.mine().person
	var gear: Vector2i = _spa.gear_of(_spa.rooms[0])[0]
	me.pos = FloorGrid.middle(gear) + Vector2(0, 1.4)
	assert_array(HudSigns.words_for(_spa, me, Spa.Verb.USE)).is_equal(["ACT_OPEN_TAP", []])
	var bath: Bath = _spa.rooms[0]
	bath.use(null, _spa.balance)
	assert_bool(bath.tap).is_true()
	assert_array(HudSigns.words_for(_spa, me, Spa.Verb.USE)).is_equal(["ACT_CLOSE_TAP", []])
	bath.tap = false
	bath.water = _spa.balance.fill_seconds
	# Sem os sais na mão o botão não faz nada, e por isso não aparece.
	assert_array(HudSigns.words_for(_spa, me, Spa.Verb.USE)).is_empty()
	Bench.thing(_spa, Thing.Kind.SALTS).give(Thing.Place.HAND, 1)
	assert_array(HudSigns.words_for(_spa, me, Spa.Verb.USE)).is_equal(["STEP_SALTS", []])


## Em toda situação de um dia, botão com efeito tem texto e texto tem botão com efeito.
func test_no_button_is_silent_or_lies_through_a_day(
	kinds: Array, day: int, _test_parameters: Array = [[[1], 4], [[1, 2, 3], 8]]
) -> void:
	var spa: Spa = Bench.spa(1)
	for kind: int in kinds:
		Bench.add_room(spa, kind, kind)
	var wrong: Dictionary[String, bool] = {}
	var watch: Callable = func() -> void:
		for verb: Spa.Verb in [Spa.Verb.GRAB, Spa.Verb.USE]:
			var me: Person = spa.people[0]
			var target: Vector2i = Reach.target_of(spa, me, verb)
			var acts: bool = not target.x in [Spa.Target.NONE, Spa.Target.FLOOR]
			if verb == Spa.Verb.USE:
				acts = acts or Reach.puddle_of(spa, me).x >= 0 or Reach.labor_of(spa, me) >= 0
			var words: Array = HudSigns.words_for(spa, me, verb)
			if acts == words.is_empty():
				wrong["%d %s %s" % [verb, target, words]] = true
			elif acts and tr(words[0]) == words[0]:
				wrong[words[0]] = true
	assert_str(Bench.play_day(spa, day, watch)).is_empty()
	assert_array(wrong.keys()).is_empty()


func test_a_tip_goes_away_after_doing_it_once() -> void:
	_hud._process(0.0)
	assert_bool(_hud.notices.has(&"tip_grab")).is_true()
	Bench.thing(_spa, Thing.Kind.MOP).give(Thing.Place.HAND, 1)
	_hud._process(0.0)
	assert_bool(_hud.notices.has(&"tip_grab")).is_false()
	assert_bool(_hud.notices.has(&"tip_use")).is_true()
	_main.arena.mine().input.use = true
	_hud._process(0.0)
	assert_bool(_hud.notices.has(&"tip_use")).is_false()


func test_captions_can_be_turned_off() -> void:
	_seat(5.0)
	_hud._process(0.0)
	assert_bool(_hud.caption.visible).is_true()
	assert_str(_hud.caption_text.text).is_equal("[Cliente batendo o pé]")
	_hud._expire(HudScreen.CAPTION_SECONDS)
	assert_bool(_hud.caption.visible).is_false()
	Options.current.captions = false
	_hud.show_caption("CAPTION_SPILLING")
	assert_bool(_hud.caption.visible).is_false()


func test_who_comes_and_who_drops_is_named() -> void:
	_main.arena.add_player(7, 2)
	_hud._process(0.0)
	assert_str(_hud.notices[&"joined"].label.text).is_equal("Dalva entrou pela porta.")
	_main.arena.remove_player(7)
	_hud._process(0.0)
	assert_str(_hud.notices[&"left"].label.text).is_equal("Dalva caiu da sala. O dia segue.")


func test_a_save_problem_stays_on_screen() -> void:
	_main.notice = "SAVE_FAILED"
	_hud._process(0.0)
	_hud._expire(60.0)
	assert_str(_hud.notices[&"save"].label.key).is_equal("SAVE_FAILED")


func test_nothing_in_the_hud_takes_the_mouse() -> void:
	_seat(5.0)
	_spa.clock = 30.0
	_hud._process(0.0)
	for control: Control in _hud.find_children("*", "Control", true, false):
		assert_int(control.mouse_filter).override_failure_message(str(control)).is_equal(
			Control.MOUSE_FILTER_IGNORE
		)


func test_the_habit_is_written_from_the_door_to_the_seat() -> void:
	var client: Client = _seat(40.0)
	client.phase = Client.Phase.ARRIVING
	client.habit = Client.Habit.SLEEPY
	_hud._process(0.0)
	assert_str(_hud.signs.balloons["client:50"].label.key).is_equal("HABIT_SLEEPY")
	client.phase = Client.Phase.WAITING
	_hud._process(0.0)
	assert_bool(_hud.signs.balloons["client:50"].label.visible).is_false()


func test_a_dying_fire_asks_for_wood_before_the_sauna_stops() -> void:
	var sauna: Sauna = Bench.add_room(_spa, Room.Kind.SAUNA, 1)
	var client: Client = _seat(40.0)
	client.habit = Client.Habit.SINGER
	client.phase = Client.Phase.BATHING
	client.room = 1
	client.wait = 30.0
	sauna.client = client.id
	sauna.fire = News.EMBERS
	_hud._process(0.0)
	assert_str(_hud.signs.balloons["room:1"].label.key).is_equal("STEP_WOOD")
	assert_str(_hud.signs.balloons["client:50"].label.key).is_equal("SIGN_SINGING")
	assert_str(_hud.caption_text.text).contains("Fogo")
	sauna.fire = client.wait
	_hud._process(0.0)
	assert_bool(_hud.signs.balloons.has("room:1")).is_false()
