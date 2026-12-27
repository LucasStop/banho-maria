class_name SpaEffects
extends Node3D

## Som, bolhas e poeira do spa: nota o que mudou no estado que está na tela e responde
## uma vez em cada computador. Nada aqui altera o jogo (GDD, seção 9).

const DIR: String = "res://assets/audio/sfx/%s.wav"
## Na ordem de `Thing.Kind`.
const THINGS: PackedStringArray = [
	"towel", "salts", "mop", "wood", "bucket", "rosemary", "lavender", "mud"
]
## Na ordem de `Client.Habit`: toca na porta, antes de a mania pesar.
const HELLOS: PackedStringArray = [
	"",
	"hello_singer",
	"hello_hasty",
	"hello_chilly",
	"hello_fickle",
	"hello_thrifty",
	"hello_sleepy"
]
const TOLD: Dictionary[int, StringName] = {
	News.Kind.PAID: &"paid",
	News.Kind.STORMED_OUT: &"stormed",
	News.Kind.IMPATIENT: &"foot_tap",
	News.Kind.WORK_DONE: &"work_done",
	News.Kind.LAST_MINUTE: &"last_minute",
	News.Kind.CLOSED: &"closed",
	News.Kind.BATH_FULL: &"bath_full",
	News.Kind.FIRE_LOW: &"fire_low",
}
const LOOPS: Array[StringName] = [
	&"washer_loop",
	&"tap_loop",
	&"spill_loop",
	&"fire_loop",
	&"sweep_loop",
	&"mop_loop",
	&"rub_loop",
	&"sheet_loop",
	&"mix_loop",
	&"sing_loop",
	&"whistle_loop",
	&"snore_loop"
]
const REST: Array[StringName] = [
	&"step_1",
	&"step_2",
	&"step_3",
	&"dash",
	&"ping",
	&"washed",
	&"dried",
	&"salts",
	&"drain",
	&"wood_in",
	&"steam",
	&"fire_out",
	&"oil",
	&"mud_in",
	&"rinse",
	&"arrive",
	&"chilly",
	&"fickle",
	&"wake"
]
## Arrumar depois do uso, na ordem de `Room.Kind`. A banheira só abre o ralo.
const TIDYING: Array[StringName] = [&"", &"sweep_loop", &"sheet_loop", &"mop_loop"]
const DUST: Color = Color("#E8D6B0")
const FOAM: Color = Color("#FFFCF6")
## O volume cai isto por metro até quem joga. O que é aviso toca sempre inteiro.
const FALLOFF: float = 0.7
const STRIDE: float = 0.95
## O estado chega 10 vezes por segundo: um trabalho parado há menos que isto continua.
const LINGER: float = 0.4
const PUFF_EVERY: float = 0.5

## Os sons que já tocaram, para os testes.
var heard: Array[StringName] = []

var _arena: Arena
var _news: News = News.new()
var _voices: AudioStreamPlayer = AudioStreamPlayer.new()
## Ler do disco no meio do dia atrasaria o quadro.
var _streams: Dictionary[StringName, AudioStream] = {}
var _loops: Dictionary[StringName, AudioStreamPlayer] = {}
var _day: int = -1
var _things: Dictionary[int, Array] = {}
var _rooms: Array[Dictionary] = []
var _clients: Dictionary[int, bool] = {}
var _wet: Dictionary[Vector2i, float] = {}
## Segundos que o som de esfregar e o de varrer ainda duram, e onde.
var _labor: Dictionary[StringName, float] = {}
var _labor_at: Dictionary[StringName, Vector2] = {}
var _spots: Dictionary[int, Vector3] = {}
var _walked: Dictionary[int, float] = {}
var _dashing: Dictionary[int, bool] = {}
var _puff_in: float = 0.0


func _init(arena: Arena) -> void:
	_arena = arena
	for sound: StringName in sounds():
		_streams[sound] = load(DIR % sound)
	var stream: AudioStreamPolyphonic = AudioStreamPolyphonic.new()
	stream.polyphony = 24
	_voices.stream = stream
	_voices.bus = &"Sfx"
	add_child(_voices)
	for sound: StringName in LOOPS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = _streams[sound]
		player.bus = &"Sfx"
		add_child(player)
		_loops[sound] = player


func _ready() -> void:
	_voices.play()


## Todos os que o spa usa. Os da interface ficam em `UiSound`.
static func sounds() -> Array[StringName]:
	var all: Array[StringName] = LOOPS + REST
	for thing: String in THINGS:
		all.append(StringName("take_" + thing))
		all.append(StringName("put_" + thing))
	for hello: String in HELLOS.slice(1):
		all.append(StringName(hello))
	all.append_array(TOLD.values())
	return all


## Toca uma vez. Com lugar, fica mais baixo quanto mais longe de quem joga.
func ring(sound: StringName, at: Vector2 = Vector2.INF) -> void:
	heard.append(sound)
	var voices: AudioStreamPlaybackPolyphonic = _voices.get_stream_playback()
	if voices != null:
		voices.play_stream(_streams[sound], 0.0, -FALLOFF * _away(at))


## Liga ou desliga um som contínuo, no lugar mais perto de quem joga.
func hum(sound: StringName, places: Array[Vector2]) -> void:
	var player: AudioStreamPlayer = _loops[sound]
	if places.is_empty():
		player.stop()
		return
	player.volume_db = -FALLOFF * places.map(_away).min()
	if not player.playing:
		heard.append(sound)
		player.play()


func is_humming(sound: StringName) -> bool:
	return _loops[sound].playing


## Cubinhos que saltam e somem.
func puff(at: Vector2, height: float, color: Color, amount: int) -> void:
	var cloud: CPUParticles3D = CPUParticles3D.new()
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.12
	cube.material = Models.flat_paint(color)
	cloud.mesh = cube
	cloud.amount = ceili(amount / 3.0) if Options.current.reduce_motion else amount
	cloud.lifetime = 0.6
	cloud.one_shot = true
	cloud.explosiveness = 0.9
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = 0.4
	cloud.direction = Vector3.UP
	cloud.spread = 60.0
	cloud.initial_velocity_min = 1.0
	cloud.initial_velocity_max = 2.0
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.finished.connect(cloud.queue_free)
	cloud.position = Blocks.at(at, height)
	add_child(cloud)
	cloud.emitting = true


func _away(at: Vector2) -> float:
	var me: Player = _arena.mine()
	return 0.0 if me == null or not at.is_finite() else at.distance_to(me.person.pos)


func _process(delta: float) -> void:
	var spa: Spa = _arena.spa
	var told: Array[Array] = _news.look(spa)
	# O dia que começa arruma tudo: nada disso aconteceu de verdade.
	var is_new: bool = spa.day != _day
	_day = spa.day
	if is_new:
		_labor.clear()
	else:
		for event: Array in told:
			if TOLD.has(event[0]):
				ring(TOLD[event[0]])
	_watch_things(spa, is_new)
	_watch_rooms(spa, is_new)
	_watch_clients(spa, is_new)
	_watch_floor(spa, is_new)
	_watch_people(is_new)
	for work: StringName in _labor.keys():
		_labor[work] -= delta
		if _labor[work] <= 0.0:
			_labor.erase(work)
	_hum_all(spa)
	_puff_in -= delta
	if _puff_in <= 0.0 and _is_running(spa):
		_puff_in = PUFF_EVERY
		_puff_work(spa)


func _is_running(spa: Spa) -> bool:
	return not _arena.halted and spa.phase != Spa.Phase.DONE


func _watch_things(spa: Spa, is_new: bool) -> void:
	for thing: Thing in spa.things:
		var now: Array = [thing.place, thing.holder, thing.state]
		var was: Array = _things.get(thing.id, now)
		_things[thing.id] = now
		if is_new or now == was:
			continue
		var kind: String = THINGS[thing.kind]
		if thing.place == Thing.Place.HAND:
			ring(StringName("take_" + kind), _place_of(spa, thing))
		elif was[0] == Thing.Place.HAND and thing.place != Thing.Place.AWAY:
			ring(StringName("put_" + kind), _place_of(spa, thing))
		if thing.state == Thing.State.WASHED and was[2] == Thing.State.USED:
			ring(&"washed", _place_of(spa, thing))
		elif thing.state == Thing.State.CLEAN and was[2] == Thing.State.WASHED:
			ring(&"dried", _place_of(spa, thing))


func _place_of(spa: Spa, thing: Thing) -> Vector2:
	match thing.place:
		Thing.Place.FLOOR:
			return thing.pos
		Thing.Place.STATION:
			return FloorGrid.middle(spa.stations[thing.holder].cells[0])
		Thing.Place.ROOM:
			return _front_of(spa, spa.rooms[thing.holder])
	for person: Person in spa.people:
		if person.id == thing.holder:
			return person.pos
	for helper: Helper in spa.helpers:
		if helper.id == thing.holder:
			return helper.pos
	return Vector2.INF


func _front_of(spa: Spa, room: Room) -> Vector2:
	return FloorGrid.middle(spa.entry_of(room))


func _watch_rooms(spa: Spa, is_new: bool) -> void:
	var now: Array[Dictionary] = []
	for index: int in spa.rooms.size():
		var room: Room = spa.rooms[index]
		var state: Dictionary = {
			&"plot": room.plot, &"kind": room.kind, &"wish": room.wish, &"mess": room.mess
		}
		if room is Bath:
			state.merge({&"salted": room.is_salted, &"draining": room.is_draining})
		elif room is Sauna:
			state.merge({&"fire": room.fire, &"steamy": room.is_steamy})
		elif room is Massage:
			state.merge({&"oiled": room.is_oiled, &"rubbed": room.is_working()})
		elif room is Mud:
			state.merge({&"mud": room.has_mud, &"left": room.mix + room.spread})
			state[&"waits"] = room.client if room.wants_towel else 0
		now.append(state)
		if is_new or index >= _rooms.size():
			continue
		var was: Dictionary = _rooms[index]
		if was[&"plot"] == room.plot and was[&"kind"] == room.kind:
			_compare(_front_of(spa, room), state, was)
	_rooms = now


func _compare(at: Vector2, now: Dictionary, was: Dictionary) -> void:
	if now[&"wish"] == Room.Need.HEAT and was[&"wish"] != Room.Need.HEAT:
		ring(&"chilly")
	elif was[&"wish"] == Room.Need.HEAT and now[&"wish"] != Room.Need.HEAT:
		# Na sauna, lenha também serve, e tem som próprio.
		if now.get(&"fire", 0.0) <= was.get(&"fire", 0.0):
			ring(&"steam", at)
	elif was[&"wish"] == Room.Need.WAKE and now[&"wish"] != Room.Need.WAKE:
		ring(&"wake", at)
	if now[&"kind"] == Room.Kind.BATH:
		if now[&"salted"] and not was[&"salted"]:
			ring(&"salts", at)
		if now[&"draining"] and not was[&"draining"]:
			ring(&"drain", at)
	elif now[&"kind"] == Room.Kind.SAUNA:
		if now[&"steamy"] and not was[&"steamy"]:
			ring(&"steam", at)
		if now[&"fire"] > was[&"fire"]:
			ring(&"wood_in", at)
		elif now[&"fire"] <= 0.0 and was[&"fire"] > 0.0:
			ring(&"fire_out", at)
	elif now[&"kind"] == Room.Kind.MASSAGE:
		if now[&"oiled"] and not was[&"oiled"]:
			ring(&"oil", at)
		if now[&"rubbed"]:
			_work_at(&"rub_loop", at)
	else:
		_compare_mud(at, now, was)
	if now[&"mess"] < was[&"mess"]:
		_work_at(TIDYING[now[&"kind"]], at)


func _compare_mud(at: Vector2, now: Dictionary, was: Dictionary) -> void:
	if now[&"mud"] and not was[&"mud"]:
		ring(&"mud_in", at)
	elif now[&"left"] < was[&"left"] and now[&"mud"]:
		_work_at(&"mix_loop", at)
	if was[&"waits"] != 0 and now[&"waits"] == 0:
		var client: Client = _arena.spa.client_with(was[&"waits"])
		if client == null or not client.is_angry:
			ring(&"rinse", at)


func _watch_clients(spa: Spa, is_new: bool) -> void:
	var now: Dictionary[int, bool] = {}
	for client: Client in spa.clients:
		now[client.id] = client.is_done
		if is_new:
			continue
		if not _clients.has(client.id):
			ring(&"arrive")
			if client.habit != Client.Habit.NONE:
				ring(StringName(HELLOS[client.habit]))
		elif client.habit == Client.Habit.FICKLE and client.is_done and not _clients[client.id]:
			ring(&"fickle")
	_clients = now


func _watch_floor(spa: Spa, is_new: bool) -> void:
	for cell: Vector2i in _wet:
		if not is_new and spa.wet.get(cell, 0.0) < _wet[cell]:
			_work_at(&"mop_loop", FloorGrid.middle(cell))
	_wet = spa.wet.duplicate()


func _work_at(sound: StringName, at: Vector2) -> void:
	_labor[sound] = LINGER
	_labor_at[sound] = at


## Passo pelo que se vê andar, para a rede não repetir nenhum.
func _watch_people(is_new: bool) -> void:
	for player: Player in _arena.players:
		var id: int = player.person.id
		var moved: float = player.position.distance_to(_spots.get(id, player.position))
		_spots[id] = player.position
		if moved < Arena.LEAP:
			_walked[id] = _walked.get(id, 0.0) + moved
		if _walked.get(id, 0.0) >= STRIDE:
			_walked[id] = 0.0
			ring(StringName("step_%d" % randi_range(1, 3)), player.person.pos)
		var is_dashing: bool = player.person.dash_for > 0.0
		if is_dashing and not _dashing.get(id, false) and not is_new:
			ring(&"dash", player.person.pos)
			puff(player.person.pos, 0.1, DUST, 6)
		_dashing[id] = is_dashing


func _hum_all(spa: Spa) -> void:
	var places: Dictionary[StringName, Array] = {}
	if _is_running(spa):
		places = _noises(spa)
	for sound: StringName in LOOPS:
		var spots: Array[Vector2] = []
		spots.assign(places.get(sound, []))
		hum(sound, spots)


func _noises(spa: Spa) -> Dictionary[StringName, Array]:
	var places: Dictionary[StringName, Array] = {}
	for room: Room in spa.rooms:
		var at: Vector2 = _front_of(spa, room)
		if room is Bath and room.tap:
			var is_over: bool = room.over >= spa.balance.spill_grace
			places.get_or_add(&"spill_loop" if is_over else &"tap_loop", []).append(at)
		elif room is Sauna and room.fire > 0.0:
			places.get_or_add(&"fire_loop", []).append(at)
		if room.wish == Room.Need.WAKE and room.client != 0:
			places.get_or_add(&"snore_loop", []).append(at)
	for client: Client in spa.clients:
		if Habits.is_singing(spa, client):
			places.get_or_add(&"sing_loop", []).append(client.pos)
		if spa.first_in(Thing.Place.CLIENT, client.id) != null:
			places.get_or_add(&"whistle_loop", []).append(client.pos)
	var washer: Vector2 = _washer(spa)
	if washer.is_finite():
		places[&"washer_loop"] = [washer]
	for work: StringName in _labor:
		places[work] = [_labor_at[work]]
	return places


## Onde a lavadora está batendo, ou infinito.
func _washer(spa: Spa) -> Vector2:
	var index: int = spa.station_of(Station.Kind.WASHER)
	for thing: Thing in spa.things:
		if thing.is_in(Thing.Place.STATION, index) and thing.wait > 0.0:
			return FloorGrid.middle(spa.stations[index].cells[0])
	return Vector2.INF


## Espuma da lavadora, e a obra, que só tem poeira: pedreiro não faz barulho.
func _puff_work(spa: Spa) -> void:
	var washer: Vector2 = _washer(spa)
	if washer.is_finite():
		puff(washer, Arena.TABLES[Station.Kind.WASHER] + 0.3, FOAM, 3)
	if spa.work_plot >= 0 and spa.work_is_up and spa.phase == Spa.Phase.OPEN:
		var cells: Array = spa.plan.plot_cells(spa.work_plot)
		puff((FloorGrid.middle(cells[0]) + FloorGrid.middle(cells[-1])) / 2.0, 0.4, DUST, 6)
