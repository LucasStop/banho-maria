class_name News
extends RefCounted

## O que aconteceu no spa desde a última olhada, tirado só da diferença entre dois
## estados. Assim quem hospeda e quem entrou veem os mesmos avisos, sem mensagem a mais
## na rede.

## `PAID` traz o preço e a gorjeta; `STORMED_OUT`, a mania; `WORK_DONE`, o tipo da sala.
enum Kind {
	PAID,
	STORMED_OUT,
	IMPATIENT,
	SINGING,
	SPILLING,
	WORK_DONE,
	LAST_MINUTE,
	CLOSED,
	BATH_FULL,
	FIRE_LOW
}

## Segundos em que o dia está acabando.
const LAST: float = 60.0
## Com esta paciência, ou menos, a pessoa está quase indo embora.
const LOW: float = 10.0
## Com estes segundos de fogo, ou menos, a sauna pede lenha.
const EMBERS: float = 12.0

var _day: int = -1
var _earned: int = 0
var _plot: int = -1
var _phase: int = Spa.Phase.DONE
## Quem espera a toalha e em que tipo de sala.
var _due: Dictionary[int, int] = {}
## O que já foi contado e ainda vale: [notícia, número].
var _known: Dictionary[Array, bool] = {}


## Cada notícia é [tipo, ...]. A primeira olhada de cada dia só guarda o que vê.
func look(spa: Spa) -> Array[Array]:
	var found: Array[Array] = []
	if spa.earned > _earned:
		found.append(_payment(spa))
	if _plot >= 0 and spa.work_plot != _plot and Works.room_at(spa, _plot) >= 0:
		found.append([Kind.WORK_DONE, spa.rooms[Works.room_at(spa, _plot)].kind])
	if spa.phase == Spa.Phase.CLOSING and _phase == Spa.Phase.OPEN:
		found.append([Kind.CLOSED])
	var now: Dictionary[Array, bool] = _facts(spa)
	for fact: Array in now:
		if not _known.has(fact):
			found.append([fact[0]] if fact[0] != Kind.STORMED_OUT else [fact[0], fact[2]])
	var is_new: bool = spa.day != _day
	_day = spa.day
	_earned = spa.earned
	_plot = spa.work_plot
	_phase = spa.phase
	_known = now
	_due.clear()
	for client: Client in spa.clients:
		if client.phase == Client.Phase.WANTS_TOWEL:
			_due[client.id] = spa.rooms[client.room].kind
	if is_new:
		found.clear()
	return found


static func is_last_minute(spa: Spa) -> bool:
	return spa.phase == Spa.Phase.OPEN and spa.clock <= LAST


static func is_spilling(spa: Spa) -> bool:
	for room: Room in spa.rooms:
		var bath: Bath = room as Bath
		if bath != null and bath.tap and bath.over >= spa.balance.spill_grace:
			return true
	return false


## A torneira está aberta e a banheira já encheu, ainda sem molhar o chão.
static func is_brimming(spa: Spa, room: Room) -> bool:
	var bath: Bath = room as Bath
	return bath != null and bath.tap and bath.is_full(spa.balance)


## O fogo acaba antes do banho de quem está na sauna.
static func is_fire_low(spa: Spa, room: Room) -> bool:
	var sauna: Sauna = room as Sauna
	var client: Client = null if sauna == null else spa.client_with(sauna.client)
	if client == null or client.phase != Client.Phase.BATHING:
		return false
	return sauna.fire > 0.0 and sauna.fire <= EMBERS and client.wait > sauna.fire


## Se a pessoa perde a paciência agora, sentada ou numa sala que parou.
static func is_hurt(spa: Spa, client: Client) -> bool:
	if client.phase == Client.Phase.BATHING:
		return not spa.rooms[client.room].is_working()
	return client.phase == Client.Phase.WAITING or client.phase == Client.Phase.WANTS_TOWEL


func _facts(spa: Spa) -> Dictionary[Array, bool]:
	var now: Dictionary[Array, bool] = {}
	for client: Client in spa.clients:
		if client.is_angry:
			now[[Kind.STORMED_OUT, client.id, client.habit]] = true
		elif client.patience <= LOW and is_hurt(spa, client):
			now[[Kind.IMPATIENT, client.id]] = true
		if Habits.is_singing(spa, client):
			now[[Kind.SINGING, client.id]] = true
	for index: int in spa.rooms.size():
		if is_brimming(spa, spa.rooms[index]):
			now[[Kind.BATH_FULL, index]] = true
		if is_fire_low(spa, spa.rooms[index]):
			now[[Kind.FIRE_LOW, index]] = true
	if is_spilling(spa):
		now[[Kind.SPILLING]] = true
	if is_last_minute(spa):
		now[[Kind.LAST_MINUTE]] = true
	return now


## O preço sai de quem recebeu a toalha; o que passar dele é gorjeta. Se um estado se
## perdeu no caminho e a conta não fecha, tudo vira preço.
func _payment(spa: Spa) -> Array:
	var gained: int = spa.earned - _earned
	var price: int = 0
	for id: int in _due:
		var client: Client = spa.client_with(id)
		var is_served: bool = client == null or client.phase != Client.Phase.WANTS_TOWEL
		if is_served and (client == null or not client.is_angry):
			price += spa.balance.prices[_due[id]]
	if price == 0 or price > gained:
		price = gained
	return [Kind.PAID, price, gained - price]
