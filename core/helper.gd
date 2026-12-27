class_name Helper
extends Person

## Um ajudante: faz uma tarefa só, com as mesmas mãos e o mesmo alcance de uma pessoa.
## Ninguém esbarra nele, então ele nunca tranca passagem.

enum Task { LAUNDRY, BATHS, WOOD, CLEANING }

var task: int = Task.LAUNDRY
## Segundos parado com algo na mão. No limite, larga, para outro poder usar.
var still: float = 0.0


## O número é negativo para nunca bater com o de uma pessoa da rede.
func _init(in_task: int = Task.LAUNDRY) -> void:
	super(-1 - in_task)
	task = in_task


func fields() -> PackedStringArray:
	return ["id", "pos", "facing", "task", "still", "use"]


func work(delta: float, spa: Spa) -> void:
	var held: Thing = spa.held_by(id)
	use = held != null and Reach.puddle_of(spa, self).x >= 0
	if use:
		still = 0.0
		return
	var job: Array = _job(spa, held)
	if job.is_empty():
		job = [spa.plan.homes[task], -1, Spa.NOTHING]
	if Chores.is_there(spa, self, job):
		spa.act(id, job[1], job[2])
		still = 0.0
		return
	var before: Vector2 = pos
	pos = spa.grid.walk(pos, job[0], spa.balance.helper_speed * delta)
	var is_moving: bool = not pos.is_equal_approx(before)
	if is_moving:
		facing = (pos - before).normalized()
	still = 0.0 if is_moving or held == null else still + delta
	if still >= spa.balance.helper_hold:
		spa.act(id, Spa.Verb.GRAB, Vector2i(Spa.Target.FLOOR, 0))
		still = 0.0


func _job(spa: Spa, held: Thing) -> Array:
	match task:
		Task.LAUNDRY:
			return _wash(spa, held)
		Task.BATHS:
			return _fill(spa)
		Task.WOOD:
			return _stoke(spa, held)
		Task.CLEANING:
			return _mop(spa, held)
	return []


## Da toalha usada até a prateleira. Só pega o que já tem para onde ir.
func _wash(spa: Spa, held: Thing) -> Array:
	const NEXT: Dictionary[int, Station.Kind] = {
		Thing.State.USED: Station.Kind.WASHER,
		Thing.State.WASHED: Station.Kind.LINE,
		Thing.State.CLEAN: Station.Kind.SHELF,
	}
	if held != null:
		return Chores.store(spa, self, NEXT[held.state], held)
	for state: int in [Thing.State.WASHED, Thing.State.USED, Thing.State.CLEAN]:
		for thing: Thing in spa.things:
			if not thing.is_towel(state) or thing.wait > 0.0 or thing.place == Thing.Place.HAND:
				continue
			var is_drying: bool = thing.is_in(
				Thing.Place.STATION, spa.station_of(Station.Kind.LINE)
			)
			if state == Thing.State.CLEAN and not is_drying:
				continue
			if not Chores.store(spa, self, NEXT[state], thing).is_empty():
				return Chores.fetch(spa, self, thing)
	return []


## Esvazia, abre a torneira e fica ao lado até fechar. Sais e toalha são dos outros.
func _fill(spa: Spa) -> Array:
	for need: Room.Need in [
		Room.Need.CLOSE_TAP, Room.Need.FILLING, Room.Need.EMPTY, Room.Need.OPEN_TAP
	]:
		for index: int in spa.rooms.size():
			if spa.rooms[index].need(spa.balance) == need:
				var verb: int = -1 if need == Room.Need.FILLING else Spa.Verb.USE
				return Chores.at_room(spa, index, verb)
	return []


## Mantém o fogo aceso. A água das pedras e a cinza são dos outros.
func _stoke(spa: Spa, held: Thing) -> Array:
	var coldest: int = -1
	for index: int in spa.rooms.size():
		var sauna: Sauna = spa.rooms[index] as Sauna
		if sauna == null or not sauna.has_space(spa.balance):
			continue
		if coldest < 0 or sauna.fire < (spa.rooms[coldest] as Sauna).fire:
			coldest = index
	if held != null:
		if coldest < 0:
			return Chores.store(spa, self, Station.Kind.WOODPILE, held)
		return Chores.at_room(spa, coldest, Spa.Verb.USE)
	return [] if coldest < 0 else Chores.fetch(spa, self, Chores.loose(spa, Thing.Kind.WOOD))


func _mop(spa: Spa, held: Thing) -> Array:
	if held != null:
		if spa.wet.is_empty():
			return Chores.store(spa, self, Station.Kind.COUNTER, held)
		return [spa.wet.keys()[0], -1, Spa.NOTHING]
	if spa.wet.is_empty():
		return []
	return Chores.fetch(spa, self, Chores.loose(spa, Thing.Kind.MOP))
