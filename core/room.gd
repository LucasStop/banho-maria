class_name Room
extends Packed

## Uma sala pronta: o que há em comum entre elas. Cada tipo tem o próprio arquivo e
## nasce por `make`, para o estado que chega da rede ou do disco virar a sala certa.

enum Kind { BATH, SAUNA, MASSAGE, MUD }
## O que falta fazer, para o balão e para os ajudantes.
enum Need {
	OPEN_TAP,
	FILLING,
	CLOSE_TAP,
	SALTS,
	READY,
	BUSY,
	TOWEL,
	EMPTY,
	DRAINING,
	ADD_WOOD,
	STEAM,
	SWEEP,
	HEAT,
	WAKE,
	ROSEMARY,
	LAVENDER,
	RUB,
	SHEET,
	MUD,
	MIX,
	SPREAD,
	RINSE,
	BASIN
}

var kind: int = Kind.BATH
var plot: int = 0
## Precisa ser arrumada antes de receber outra pessoa.
var is_used: bool = false
## Quem está na sala ou a caminho dela, ou 0.
var client: int = 0
## A pessoa já entrou; antes disso ainda está a caminho.
var is_inside: bool = false
## O serviço acabou e falta o último passo: a toalha ou, na lama, o enxágue.
var wants_towel: bool = false
## O que a mania de quem está dentro pede: `HEAT`, `WAKE` ou, sem pedido, `BUSY`.
var wish: int = Need.BUSY
## Segundos que faltam para arrumar a sala depois do uso, segurando Usar.
var mess: float = 0.0
## Acima de zero enquanto alguém trabalha aqui com as mãos.
var hands: float = 0.0


func fields() -> PackedStringArray:
	return [
		"kind", "plot", "is_used", "client", "is_inside", "wants_towel", "wish", "mess", "hands"
	]


static func make(in_kind: int, in_plot: int = 0) -> Room:
	var room: Room
	match in_kind:
		Kind.SAUNA:
			room = Sauna.new()
		Kind.MASSAGE:
			room = Massage.new()
		Kind.MUD:
			room = Mud.new()
		_:
			room = Bath.new()
	room.kind = in_kind
	room.plot = in_plot
	return room


## A sala que corresponde a um estado de `pack`; `unpack` ainda confere o resto.
static func blank(values: Variant) -> Room:
	var is_known: bool = values is Array and not values.is_empty() and values[0] is int
	return make(values[0] if is_known else Kind.BATH)


func copy() -> Room:
	var twin: Room = make(kind)
	twin.unpack(pack())
	return twin


func need(_balance: Balance) -> Need:
	return Need.READY


func is_ready(balance: Balance) -> bool:
	return client == 0 and need(balance) == Need.READY


## Falso quando o serviço para no meio, sem perder o que já foi feito.
func is_working() -> bool:
	return wish != Need.HEAT


## Falso quando quem está dentro perde a paciência.
func is_tended() -> bool:
	return is_working()


## O serviço terminou sem toalha: já pode pagar.
func is_finished() -> bool:
	return false


func seconds(balance: Balance) -> float:
	return balance.service_seconds[kind]


## Apertar Usar perto da sala. Devolve se algo mudou.
func use(thing: Thing, _balance: Balance) -> bool:
	var has_bucket: bool = thing != null and thing.kind == Thing.Kind.BUCKET
	if wish != Need.WAKE and (wish != Need.HEAT or not has_bucket):
		return false
	wish = Need.BUSY
	return true


## Segurar Usar perto da sala, por `delta` segundos. Com zero, só pergunta.
func labor(_thing: Thing, delta: float) -> bool:
	if not is_used or client != 0:
		return false
	mess = maxf(0.0, mess - delta)
	is_used = mess > 0.0
	hands = maxf(hands, 2.0 * delta)
	return true


## O serviço acabou, ou quem estava nela foi embora.
func leave(balance: Balance) -> void:
	client = 0
	is_inside = false
	mess = balance.tidy_seconds
	wants_towel = false
	wish = Need.BUSY
	is_used = true


## Devolve quantas casas novas a água molhou neste passo.
func step(delta: float, _balance: Balance) -> int:
	hands = maxf(0.0, hands - delta)
	return 0
