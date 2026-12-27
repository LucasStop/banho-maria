class_name Habits
extends RefCounted

## As manias dos clientes (GDD, seção 6): quem tem qual e o que cada uma muda.


## Metade dos clientes tem mania, numa ordem fixa em dado. A que não cabe vira nenhuma.
static func give(spa: Spa, client: Client) -> void:
	var kinds: Array[int] = spa.kinds()
	var line: PackedInt32Array = spa.balance.habits
	var habit: int = line[client.id % line.size()]
	if spa.day < spa.balance.habits_from:
		return
	match habit:
		Client.Habit.SINGER:
			if not Room.Kind.SAUNA in kinds:
				return
			if not Room.Kind.SAUNA in client.wants:
				client.wants[0] = Room.Kind.SAUNA
		Client.Habit.FICKLE:
			if kinds.size() < 2:
				return
			client.wait = spa.balance.doubt_seconds
		Client.Habit.HASTY:
			client.patience_most *= spa.balance.hasty_patience
			client.patience = client.patience_most
	client.habit = habit


## Ainda vai trocar de pedido. Ninguém chama nem cobra paciência até lá.
static func is_in_doubt(client: Client) -> bool:
	return client.habit == Client.Habit.FICKLE and not client.is_done


static func doubt(spa: Spa, client: Client, delta: float) -> void:
	client.wait = maxf(0.0, client.wait - delta)
	if client.wait > 0.0:
		return
	client.is_done = true
	for kind: int in spa.kinds():
		if kind == client.wants[0]:
			continue
		var second: int = client.wants.find(kind)
		if second > 0:
			client.wants[second] = client.wants[0]
		client.wants[0] = kind
		return


## O que o cliente inventa no meio do serviço, uma vez só.
static func in_room(spa: Spa, client: Client, room: Room) -> void:
	if client.is_done:
		return
	if client.habit == Client.Habit.CHILLY and client.wait <= room.seconds(spa.balance) / 2.0:
		room.wish = Room.Need.HEAT
		client.is_done = true
	elif client.habit == Client.Habit.SLEEPY and client.wait <= 0.0:
		room.wish = Room.Need.WAKE
		client.is_done = true


static func is_singing(spa: Spa, client: Client) -> bool:
	if client.habit != Client.Habit.SINGER or client.phase != Client.Phase.BATHING:
		return false
	return spa.rooms[client.room].kind == Room.Kind.SAUNA


## Quanto a paciência gasta por segundo.
static func hurry(spa: Spa, client: Client) -> float:
	for other: Client in spa.clients:
		var gap: float = other.pos.distance_to(client.pos)
		if other != client and gap <= spa.balance.song_reach and is_singing(spa, other):
			return spa.balance.song_calm
	return 1.0


static func tip(spa: Spa, client: Client) -> float:
	var more: float = spa.balance.hasty_tip if client.habit == Client.Habit.HASTY else 1.0
	return spa.balance.tip * more * client.patience / client.patience_most


## O economista sai com a toalha e ainda disfarça um pouco na porta.
static func pocket(spa: Spa, client: Client, towel: Thing) -> void:
	if client.habit == Client.Habit.THRIFTY:
		towel.give(Thing.Place.CLIENT, client.id)
		client.wait = spa.balance.door_seconds


## Se a pessoa ainda está parada na porta, com a toalha.
static func lingers(spa: Spa, client: Client, delta: float) -> bool:
	if spa.first_in(Thing.Place.CLIENT, client.id) == null:
		return false
	client.wait -= delta
	return client.wait > 0.0


## O que foi levado volta limpo pelo correio, no dia seguinte.
static func bring_back(spa: Spa) -> void:
	for thing: Thing in spa.things:
		if thing.place == Thing.Place.CLIENT or thing.place == Thing.Place.AWAY:
			thing.give(Thing.Place.STATION, spa.station_of(Station.Kind.SHELF))
			thing.state = Thing.State.CLEAN
