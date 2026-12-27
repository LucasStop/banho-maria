class_name Room
extends Packed

## Uma sala pronta. Por enquanto só a banheira: abrir a torneira, esperar encher,
## fechar, pôr os sais, entregar a toalha e, depois, esvaziar.

enum Kind { BATH, SAUNA, MASSAGE, MUD }
## O que falta fazer, para o balão e para os ajudantes.
enum Need { OPEN_TAP, FILLING, CLOSE_TAP, SALTS, READY, BUSY, TOWEL, EMPTY, DRAINING }

var kind: int = Kind.BATH
var plot: int = 0
## Segundos de água na banheira.
var water: float = 0.0
var tap: bool = false
var is_salted: bool = false
## Água usada, que precisa sair.
var is_used: bool = false
var is_draining: bool = false
## Segundos transbordando.
var over: float = 0.0
## Quem está na sala ou a caminho dela, ou 0.
var client: int = 0
var wants_towel: bool = false


func _init(in_kind: int = Kind.BATH, in_plot: int = 0) -> void:
	kind = in_kind
	plot = in_plot


func fields() -> PackedStringArray:
	return [
		"kind",
		"plot",
		"water",
		"tap",
		"is_salted",
		"is_used",
		"is_draining",
		"over",
		"client",
		"wants_towel"
	]


func is_full(balance: Balance) -> bool:
	return water >= balance.fill_seconds


func need(balance: Balance) -> Need:
	if wants_towel:
		return Need.TOWEL
	if tap and is_full(balance):
		return Need.CLOSE_TAP
	if client != 0:
		return Need.BUSY
	if is_draining:
		return Need.DRAINING
	if is_used:
		return Need.EMPTY
	if not is_full(balance):
		return Need.FILLING if tap else Need.OPEN_TAP
	return Need.READY if is_salted else Need.SALTS


func is_ready(balance: Balance) -> bool:
	return client == 0 and not is_used and is_salted and is_full(balance)


## Apertar Usar perto da sala. Devolve se algo mudou.
func use(thing: Thing, balance: Balance) -> bool:
	if thing != null and thing.kind == Thing.Kind.SALTS and _can_salt(balance):
		is_salted = true
		return true
	if tap:
		tap = false
		return true
	if is_draining:
		return false
	if is_used and client == 0:
		is_draining = true
		return true
	if not is_used and not is_full(balance):
		tap = true
		return true
	return false


func _can_salt(balance: Balance) -> bool:
	return is_full(balance) and not is_salted and not is_used


## Devolve quantas casas novas a água molhou neste passo.
func step(delta: float, balance: Balance) -> int:
	if is_draining:
		water = maxf(0.0, water - delta * balance.fill_seconds / balance.drain_seconds)
		if water <= 0.0:
			is_draining = false
			is_used = false
			is_salted = false
	if not tap:
		over = 0.0
		return 0
	var before: int = _spilled(balance)
	if is_full(balance):
		over += delta
	water = minf(balance.fill_seconds, water + delta)
	return _spilled(balance) - before


func _spilled(balance: Balance) -> int:
	if over < balance.spill_grace:
		return 0
	return 1 + floori((over - balance.spill_grace) / balance.spill_every)
