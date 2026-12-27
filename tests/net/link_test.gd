extends GdUnitTestSuite

## Estado do spa pela rede: tamanho, volta inteira e pacote ruim (ADR 0002).


## O maior spa que o protótipo permite: 6 salas, 4 pessoas, ajudantes e recepção cheia.
func test_a_full_spa_fits_in_two_epic_packets() -> void:
	var spa: Spa = _full_spa()
	var bytes: PackedByteArray = Link.close_state(spa.pack())
	print("spa cheio: %d bytes" % bytes.size())
	assert_int(bytes.size()).is_less(2 * Link.PART)


func test_state_goes_and_comes_back_without_touching_people() -> void:
	var spa: Spa = _full_spa()
	var guest: Spa = Bench.spa(4)
	guest.people[1].pos = Vector2(3, 4)
	assert_bool(guest.unpack(Link.open_state(Link.close_state(spa.pack())), false)).is_true()
	assert_vector(guest.people[1].pos).is_equal(Vector2(3, 4))
	var sent: Dictionary = spa.pack()
	var got: Dictionary = guest.pack()
	sent.erase("people")
	got.erase("people")
	assert_dict(got).is_equal(sent)


## Quem chega no meio do dia começa com todo mundo no lugar, mesmo que o spa venha em
## mais de uma parte.
func test_the_first_state_brings_the_people_too() -> void:
	var spa: Spa = _full_spa()
	spa.people[2].pos = Vector2(3, 4)
	var link: Link = auto_free(Link.new())
	var bytes: PackedByteArray = Link.seal(spa.pack())
	var half: int = bytes.size() / 2
	var guest: Spa = Bench.spa(0)
	link._receive_first(bytes.slice(0, half))
	link._receive_first(bytes.slice(half))
	assert_bool(link.take_first(guest)).is_true()
	assert_dict(guest.pack()).is_equal(spa.pack())
	# O que sobrou de uma entrada não estraga a seguinte.
	assert_bool(link.take_first(guest)).is_false()


func test_a_late_person_gets_a_free_cousin_and_enters_once() -> void:
	var arena: Arena = auto_free(Arena.new(Bench.spa(2, 1), {1: 1, 2: 0}))
	add_child(arena)
	assert_int(arena.free_cousin()).is_equal(2)
	arena.add_player(7, 2)
	arena.add_player(7, 3)
	assert_array(arena.spa.people.map(func(one: Person) -> int: return one.id)).is_equal([1, 2, 7])
	assert_int(arena.players[-1].cousin).is_equal(2)
	arena.remove_player(1)
	assert_int(arena.free_cousin()).is_equal(1)


func test_broken_bytes_change_nothing() -> void:
	var guest: Spa = Bench.spa(1, 1)
	var before: Dictionary = guest.pack()
	var whole: PackedByteArray = Link.close_state(_full_spa().pack())
	for bytes: PackedByteArray in [
		PackedByteArray(), whole.slice(0, 40), var_to_bytes([1, 2]).compress(3)
	]:
		assert_bool(guest.unpack(Link.open_state(bytes), false)).is_false()
	assert_dict(guest.pack()).is_equal(before)


## O convidado manda o que quiser; quem hospeda só faz o que a pessoa alcança.
func test_rubbish_asks_change_nothing() -> void:
	var spa: Spa = Bench.spa(2, 1)
	var before: Dictionary = spa.pack()
	for ask: Array in [
		[2, 99, Vector2i(1, 1)],
		[2, -1, Vector2i(-5, -5)],
		[2, Spa.Verb.GRAB, Vector2i(Spa.Target.THING, 9999)],
		[2, Spa.Verb.GRAB, Vector2i(Spa.Target.STATION, 9999)],
		[2, Spa.Verb.GRAB, Vector2i(Spa.Target.PERSON, -7)],
		[2, Spa.Verb.USE, Vector2i(Spa.Target.ROOM, 9999)],
		[2, Spa.Verb.BUILD, Vector2i(99, 99)],
		[2, Spa.Verb.DEMOLISH, Vector2i(0, 99)],
		[77, Spa.Verb.GRAB, Vector2i(Spa.Target.THING, 1)],
	]:
		assert_bool(spa.act(ask[0], ask[1], ask[2])).is_false()
	assert_dict(spa.pack()).is_equal(before)


func test_older_state_and_missing_part_are_dropped() -> void:
	var link: Link = auto_free(Link.new())
	link.arena = auto_free(Arena.new(Bench.spa(1, 1)))
	add_child(link.arena)
	var spa: Spa = _full_spa()
	var bytes: PackedByteArray = Link.close_state(spa.pack())
	var half: int = bytes.size() / 2
	# As partes podem chegar trocadas, e a repetida não conta duas vezes.
	link._state(30, 1, 2, bytes.slice(half))
	link._state(30, 1, 2, bytes.slice(half))
	assert_int(link.arena.spa.rooms.size()).is_equal(1)
	link._state(30, 0, 2, bytes.slice(0, half))
	assert_int(link.arena.spa.rooms.size()).is_equal(spa.rooms.size())
	link._state(27, 0, 1, Link.close_state(Bench.spa(1, 1).pack()))
	assert_int(link.arena.spa.rooms.size()).is_equal(spa.rooms.size())


func _full_spa() -> Spa:
	var spa: Spa = Bench.spa(4, 10)
	for plot: int in range(1, Spa.PLOTS):
		Bench.add_room(spa, plot % 2, plot)
	for task: int in Spa.HIRABLE:
		spa.add_helper(task)
	# Metade do dia: gente em todo canto, com posições que não se repetem.
	for index: int in spa.arrivals.size() / 2:
		spa.arrivals[index] = 0.1 * index
	Bench.run(spa, 12.34)
	return spa
