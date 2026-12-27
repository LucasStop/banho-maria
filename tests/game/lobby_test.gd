extends GdUnitTestSuite

## US-07 e US-13: a lista da sala. O pedido do convidado vem da rede e não é confiável.

const GUEST: int = 7
const LATE: int = 9

var _lobby: GameLobby


func before_test() -> void:
	_lobby = auto_free(GameLobby.new())
	add_child(_lobby)
	_lobby.open(0, Office.MEDIUM)
	_lobby.add(GUEST)
	_lobby.mark_ready(GUEST)


func _cousin(id: int) -> int:
	return _lobby.find(id).cousin


func test_each_arrival_gets_a_free_cousin_to_confirm() -> void:
	assert_int(_cousin(GUEST)).is_equal(1)
	assert_object(_lobby.undecided()).is_same(_lobby.find(GUEST))
	_lobby._give(GUEST, 1)
	assert_object(_lobby.undecided()).is_null()


func test_a_confirmed_cousin_is_refused_to_the_others() -> void:
	_lobby._give(GUEST, 3)
	var refusals: Array[int] = []
	_lobby.refused.connect(func() -> void: refusals.append(1))
	_lobby.choose(3)
	assert_int(_cousin(1)).is_equal(0)
	assert_array(refusals).has_size(1)


func test_a_suggestion_not_confirmed_gives_way() -> void:
	_lobby.choose(1)
	assert_int(_cousin(1)).is_equal(1)
	assert_int(_cousin(GUEST)).is_equal(0)


func test_leaving_frees_the_cousin() -> void:
	_lobby._give(GUEST, 3)
	_lobby.remove(GUEST)
	_lobby.choose(3)
	assert_int(_cousin(1)).is_equal(3)


func test_strange_requests_change_nothing() -> void:
	for request: Array in [[GUEST, -1], [GUEST, 4], [99, 3]]:
		_lobby._give(request[0], request[1])
	assert_int(_cousin(GUEST)).is_equal(1)
	assert_object(_lobby.undecided()).is_same(_lobby.find(GUEST))


## Quem já está no spa não troca de primo, e o dele não vai para quem chega.
func test_with_the_spa_open_only_who_waits_can_choose() -> void:
	_lobby.go_to(&"day")
	_lobby._give(GUEST, 3)
	assert_int(_cousin(GUEST)).is_equal(1)
	_lobby.add(LATE)
	assert_array(_lobby.crew().keys()).contains_exactly([1, GUEST])
	_lobby._give(LATE, 3)
	assert_int(_cousin(LATE)).is_equal(3)
	_lobby._give(LATE, 0)
	assert_int(_cousin(1)).is_equal(0)
	assert_int(_cousin(LATE)).is_equal(3)
	_lobby.mark_ready(LATE)
	assert_dict(_lobby.crew()).is_equal({1: 0, GUEST: 1, LATE: 3})


## Em qualquer ordem de entrada, saída e escolha, dois nunca ficam com o mesmo.
func test_two_people_never_share_a_cousin() -> void:
	seed(26)
	for turn: int in 500:
		var id: int = [1, GUEST, LATE, 11].pick_random()
		if id != 1 and randf() < 0.2:
			_lobby.remove(id)
		elif _lobby.find(id) == null:
			_lobby.add(id)
		else:
			_lobby._give(id, randi() % 4)
		var used: Array = _lobby.members.map(
			func(member: GameLobby.Member) -> int: return member.cousin
		)
		for cousin: int in used:
			assert_int(used.count(cousin)).is_equal(1)


## US-18: em grupo a cena só acaba quando todos aceitam.
func test_the_scene_ends_when_everyone_accepts() -> void:
	_lobby.tell(1)
	_lobby.skip(true)
	assert_int(_lobby.count_skipping()).is_equal(1)
	assert_int(_lobby.tale).is_equal(1)
	_lobby.skip(false)
	_lobby._mark_skip(GUEST, true, 1)
	assert_int(_lobby.tale).is_equal(1)
	_lobby.skip(true)
	assert_int(_lobby.tale).is_equal(-1)
	_lobby.tell(2)
	assert_int(_lobby.count_skipping()).is_zero()


## Pedido atrasado, de quem não existe ou de quem ainda está entrando não conta.
func test_only_who_is_in_the_scene_votes() -> void:
	_lobby.tell(2)
	_lobby.add(LATE)
	for request: Array in [[GUEST, 1], [99, 2], [LATE, 2]]:
		_lobby._mark_skip(request[0], true, request[1])
	assert_int(_lobby.count_skipping()).is_zero()
	# Quem entra no meio passa a contar.
	_lobby.mark_ready(LATE)
	_lobby.skip(true)
	_lobby._mark_skip(GUEST, true, 2)
	assert_int(_lobby.tale).is_equal(2)
	_lobby._mark_skip(LATE, true, 2)
	assert_int(_lobby.tale).is_equal(-1)


func test_who_leaves_does_not_hold_the_scene() -> void:
	_lobby.tell(3)
	_lobby.skip(true)
	_lobby.remove(GUEST)
	assert_int(_lobby.tale).is_equal(-1)
