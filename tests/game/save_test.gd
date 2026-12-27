extends GdUnitTestSuite

## Spa guardado (US-14).

const FILE: String = "user://save_test.json"

var spa: Spa


func before_test() -> void:
	SpaFile.path = FILE
	_clean()
	spa = Bench.spa()
	spa.day = 4
	spa.money = 137
	spa.paid = 1
	spa.level = 2
	spa.next_client = 30
	Bench.add_room(spa, Room.Kind.SAUNA, 3)
	spa.add_helper(Helper.Task.WOOD)
	spa.work_kind = Room.Kind.BATH
	spa.work_plot = 5
	spa.work_left = 61.5


func after_test() -> void:
	_clean()
	SpaFile.path = ""


func test_what_comes_back_plays_the_next_day_the_same_way() -> void:
	assert_bool(SpaFile.save(SpaFile.describe(spa))).is_true()
	var back: Spa = _load()
	assert_dict(SpaFile.describe(back)).is_equal(SpaFile.describe(spa))
	assert_str(back.problem()).is_empty()
	for one: Spa in [spa, back]:
		assert_str(Bench.play_day(one, 5)).is_empty()
	assert_dict(SpaFile.describe(back)).is_equal(SpaFile.describe(spa))
	assert_int(back.served).is_equal(spa.served)


## Cada dia abre arrumado, então o arquivo não precisa lembrar da bagunça.
func test_each_day_starts_tidy() -> void:
	spa.start_day(5)
	for thing: Thing in spa.things:
		thing.drop(FloorGrid.middle(spa.desk()))
		thing.state = Thing.State.USED
	spa.wet[spa.desk()] = 1.0
	spa.rooms[0].is_used = true
	spa.start_day(6)
	assert_dict(spa.wet).is_empty()
	assert_bool(spa.rooms[0].is_used).is_false()
	for thing: Thing in spa.things:
		assert_int(thing.place).is_equal(Thing.Place.STATION)
		assert_int(thing.state).is_equal(Thing.State.CLEAN)
	assert_str(spa.problem()).is_empty()


func test_closing_in_the_middle_of_the_writing_keeps_the_last_spa() -> void:
	SpaFile.save(SpaFile.describe(spa))
	# A gravação para em qualquer ponto do arquivo ao lado: o principal nem mudou.
	var whole: String = FileAccess.get_file_as_string(FILE)
	for size: int in [0, 1, whole.length() / 2, whole.length() - 1]:
		_write(FILE + ".tmp", whole.left(size))
		assert_int(SpaFile.read()["money"]).is_equal(137)
	assert_bool(SpaFile.save(SpaFile.describe(spa))).is_true()


func test_a_broken_file_falls_back_to_the_copy_and_never_replaces_it() -> void:
	SpaFile.save(SpaFile.describe(spa))
	spa.money = 500
	SpaFile.save(SpaFile.describe(spa))
	_write(FILE, '{"version": 1, "da')
	assert_int(SpaFile.read()["money"]).is_equal(137)
	spa.money = 900
	assert_bool(SpaFile.save(SpaFile.describe(spa))).is_true()
	assert_int(SpaFile.read()["money"]).is_equal(900)
	_write(FILE, "")
	assert_int(SpaFile.read()["money"]).is_equal(137)


## Campo que ainda não existia recebe o valor de um spa novo.
func test_an_old_file_opens_with_what_it_has() -> void:
	_write(FILE, '{"day": 3, "money": 80, "rooms": [{"kind": 0, "plot": 2}]}')
	var back: Spa = _load()
	assert_int(back.day).is_equal(3)
	assert_int(back.money).is_equal(80)
	assert_int(back.rooms[0].plot).is_equal(2)
	assert_int(back.level).is_equal(Office.MEDIUM)
	assert_str(back.problem()).is_empty()


func test_a_newer_file_is_never_overwritten() -> void:
	var newer: String = '{"version": 2, "spas": []}'
	for place: String in [FILE, FILE + ".bak"]:
		_clean()
		_write(place, newer)
		assert_dict(SpaFile.read()).is_empty()
		assert_bool(SpaFile.is_locked()).is_true()
		assert_bool(SpaFile.save(SpaFile.describe(spa))).is_false()
		assert_str(FileAccess.get_file_as_string(place)).is_equal(newer)


func test_impossible_values_are_refused() -> void:
	var good: Dictionary = SpaFile.describe(spa)
	var room: Dictionary = {"kind": 0, "plot": 0}
	var wrong: Array[Dictionary] = [
		{"day": 0},
		{"day": 1.5},
		{"day": "4"},
		{"money": -1},
		{"money": 1e300},
		{"paid": 6},
		{"level": 3},
		{"most_rooms": 1},
		{"most_rooms": 7},
		{"next_client": 0},
		{"rooms": []},
		{"rooms": [room, room]},
		{"rooms": [{"kind": 99, "plot": 0}]},
		{"rooms": [{"kind": 0, "plot": 6}]},
		{"rooms": [7]},
		{"helpers": [0, 0]},
		{"helpers": [9]},
		{"helpers": {}},
		{"work": 3},
		{"work": {"kind": 0, "plot": 0, "left": 10}},
		{"work": {"kind": 0, "plot": 5, "left": 1e9}},
		{"work": {"kind": 0, "plot": 5}},
	]
	for change: Dictionary in wrong:
		_write(FILE, JSON.stringify(good.merged(change, true)))
		assert_dict(SpaFile.read()).override_failure_message(str(change)).is_empty()
	for text: String in ["", "[]", "null", "{}", "oi"]:
		_write(FILE, text)
		assert_dict(SpaFile.read()).is_empty()


func test_the_game_saves_between_days_and_opens_where_it_stopped() -> void:
	var main: Main = _open_game()
	main._process(0.0)
	assert_bool(FileAccess.file_exists(FILE)).is_false()
	main.arena.spa.money = 77
	main.arena.spa.phase = Spa.Phase.DONE
	main._process(0.0)
	Office.open_day(main.arena.spa)
	main.arena.spa.money = 999
	main._process(0.0)
	# Saiu no meio do dia 2: volta ao começo dele, com o que tinha.
	var again: Main = _open_game()
	assert_int(again.arena.spa.phase).is_equal(Spa.Phase.DONE)
	assert_int(again.arena.spa.day).is_equal(1)
	assert_int(again.arena.spa.money).is_equal(77)
	assert_int(again.arena.spa.helpers.size()).is_equal(1)


## Começar outro spa apaga também a cópia, senão o antigo voltaria.
func test_starting_over_erases_the_spa_and_its_copy() -> void:
	SpaFile.save(SpaFile.describe(spa))
	SpaFile.save(SpaFile.describe(spa))
	assert_bool(FileAccess.file_exists(FILE + ".bak")).is_true()
	SpaFile.erase()
	assert_dict(SpaFile.read()).is_empty()
	assert_bool(FileAccess.file_exists(FILE + ".bak")).is_false()


func test_a_spa_from_a_newer_game_is_never_erased() -> void:
	_write(FILE, JSON.stringify({"version": SpaFile.VERSION + 1}))
	SpaFile.erase()
	assert_bool(FileAccess.file_exists(FILE)).is_true()


## O spa guardado aparece atrás do menu, mas parado e sem ninguém: nada é regravado.
func test_the_menu_never_changes_the_saved_spa() -> void:
	SpaFile.save(SpaFile.describe(spa))
	var before: String = FileAccess.get_file_as_string(FILE)
	var main: Main = _open_menu()
	main.arena.spa.money = 9999
	main._process(0.0)
	assert_int(main.arena.spa.rooms.size()).is_equal(spa.rooms.size())
	assert_str(FileAccess.get_file_as_string(FILE)).is_equal(before)


func test_a_guest_never_touches_their_own_spa() -> void:
	SpaFile.save(SpaFile.describe(spa))
	var before: String = FileAccess.get_file_as_string(FILE)
	var main: Main = _open_game()
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, main.get_path())
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", 45999)
	api.multiplayer_peer = peer
	assert_bool(main.multiplayer.is_server()).is_false()
	main.arena.spa.money = 5000
	main.arena.spa.phase = Spa.Phase.DONE
	main._keep()
	peer.close()
	get_tree().set_multiplayer(null, main.get_path())
	assert_str(FileAccess.get_file_as_string(FILE)).is_equal(before)


func _open_menu() -> Main:
	var main: Main = auto_free(load("res://game/main.tscn").instantiate())
	add_child(main)
	return main


func _open_game() -> Main:
	var main: Main = _open_menu()
	main.play_alone()
	return main


func _load() -> Spa:
	var back: Spa = Bench.spa()
	SpaFile.restore(back, SpaFile.read())
	return back


func _write(to: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _clean() -> void:
	for ending: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(FILE + ending):
			DirAccess.remove_absolute(FILE + ending)
