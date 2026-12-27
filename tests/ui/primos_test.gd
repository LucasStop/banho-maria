extends GdUnitTestSuite

## US-13: quatro primos diferentes na aparência e iguais em tudo o mais.


func test_the_cousin_changes_only_the_looks() -> void:
	var states: Array[Dictionary] = []
	var looks: Array[String] = []
	for cousin: int in Player.COUSINS.size():
		var arena: Arena = auto_free(Arena.new(Bench.spa(1, 1), {1: cousin}))
		add_child(arena)
		looks.append(arena.players[0]._body.who)
		states.append(arena.spa.pack())
	assert_array(looks).contains_exactly(Player.COUSINS)
	for state: Dictionary in states:
		assert_dict(state).is_equal(states[0])


func test_each_cousin_has_a_card_with_its_own_symbol_name_and_text() -> void:
	var seen: Array[String] = []
	for cousin: int in Player.COUSINS.size():
		(
			assert_bool(
				ResourceLoader.exists("res://assets/ui/icons/%s.png" % Player.COUSINS[cousin])
			)
			. is_true()
		)
		for key: String in [WhoCard.NAMES[cousin], WhoCard.TEXTS[cousin], WhoCard.CALLED[cousin]]:
			assert_str(tr(key)).is_not_equal(key)
			assert_array(seen).not_contains([tr(key)])
			seen.append(tr(key))
