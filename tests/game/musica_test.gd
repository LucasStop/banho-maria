extends GdUnitTestSuite

## GDD, seção 9: o rádio toca o dia aberto e o resto, e acelera no último minuto.

var _main: Main


func before_test() -> void:
	SpaFile.path = ""
	Options.path = ""
	_main = auto_free(load("res://game/main.tscn").instantiate())
	add_child(_main)
	NetworkTime.stop()


func test_both_tracks_exist_and_repeat() -> void:
	for track: String in ["menu", "dia"]:
		var stream: AudioStreamOggVorbis = load(Music.PATH % track)
		assert_bool(stream.loop).override_failure_message(track).is_true()


func test_the_track_follows_the_day() -> void:
	_main.music._process(0.0)
	assert_str(_main.music.track).is_equal("menu")
	_main._start(Bench.spa(1, 2), {1: 0})
	_main.music._process(0.0)
	assert_str(_main.music.track).is_equal("dia")
	_main.arena.spa.phase = Spa.Phase.DONE
	_main.music._process(0.0)
	assert_str(_main.music.track).is_equal("menu")


func test_the_music_speeds_up_only_in_the_last_minute() -> void:
	var spa: Spa = Bench.spa(1, 2)
	spa.clock = 200.0
	assert_float(Music.pace(spa)).is_equal(1.0)
	spa.clock = News.LAST
	assert_float(Music.pace(spa)).is_equal(1.0)
	spa.clock = News.LAST / 2.0
	assert_float(Music.pace(spa)).is_equal_approx(1.0 + Music.RUSH / 2.0, 0.001)
	spa.clock = 0.0
	assert_float(Music.pace(spa)).is_equal_approx(1.0 + Music.RUSH, 0.001)
	# Depois que a porta fecha, o relógio recomeça para o prazo final.
	spa.phase = Spa.Phase.CLOSING
	spa.clock = spa.balance.overtime
	assert_float(Music.pace(spa)).is_equal_approx(1.0 + Music.RUSH, 0.001)
