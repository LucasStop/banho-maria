extends Node

## Teste de arte: o spa do jogo num instante montado de propósito, com as quatro
## pessoas, todas as manias, banheira, sauna e obra. Com `-- PASTA` grava e sai.

var _view: PixelView = PixelView.new()


func _ready() -> void:
	add_child(_view)
	var spa: Spa = Bench.spa(4, 1)
	_furnish(spa)
	_fill(spa)
	var arena: Arena = Arena.new(spa)
	arena.set_multiplayer_authority(2)
	_view.world.add_child(arena)
	_view.look_at_point(Blocks.at(Vector2(spa.plan.size()) * FloorGrid.CELL / 2.0, 0.5))
	var folder: String = "".join(OS.get_cmdline_user_args())
	if folder == "":
		return
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(folder + "/spa.png")
	get_tree().quit()


func _furnish(spa: Spa) -> void:
	var bath: Bath = spa.rooms[0]
	bath.water = spa.balance.fill_seconds
	bath.is_salted = true
	for plot: int in [2, 3]:
		var sauna: Sauna = Bench.add_room(spa, Room.Kind.SAUNA, plot)
		sauna.fire = spa.balance.fire_most / plot
		sauna.is_steamy = plot == 2
		sauna.is_used = plot == 3
	Bench.add_room(spa, Room.Kind.BATH, 4)
	spa.work_plot = 1
	spa.work_is_up = true
	spa.work_left = 20.0
	for cell: Vector2i in [Vector2i(3, 5), Vector2i(4, 5), Vector2i(0, 2)]:
		spa.wet[cell] = 1.0


func _fill(spa: Spa) -> void:
	for habit: int in Client.Habit.size():
		var client: Client = Client.new(habit + 1)
		client.habit = habit
		client.wants = [Room.Kind.BATH]
		client.phase = Client.Phase.WAITING
		client.pos = FloorGrid.middle(spa.plan.cells_of("R")[habit % 6])
		spa.clients.append(client)
	for index: int in 2:
		var inside: Client = spa.clients[index]
		inside.phase = Client.Phase.BATHING
		inside.room = index
		spa.rooms[index].client = inside.id
		inside.pos = FloorGrid.middle(spa.gear_of(spa.rooms[index])[1])
	spa.clients[-1].phase = Client.Phase.LEAVING
	spa.clients[-1].pos = FloorGrid.middle(Vector2i(10, 3))
	var kinds: Array[int] = [Thing.Kind.WOOD, Thing.Kind.BUCKET, Thing.Kind.TOWEL]
	for order: int in 3:
		Bench.put(spa, order + 1, Vector2i(2 + order * 3, 2))
		Bench.thing(spa, kinds[order]).give(Thing.Place.HAND, order + 1)
	Bench.put(spa, 4, Vector2i(6, 5))
	var towels: Array = spa.things.filter(
		func(thing: Thing) -> bool: return thing.kind == Thing.Kind.TOWEL
	)
	towels[1].state = Thing.State.USED
	towels[1].give(Thing.Place.ROOM, 2)
	towels[2].state = Thing.State.USED
	towels[2].give(Thing.Place.STATION, spa.station_of(Station.Kind.WASHER))
	towels[3].state = Thing.State.WASHED
	towels[3].give(Thing.Place.STATION, spa.station_of(Station.Kind.LINE))
