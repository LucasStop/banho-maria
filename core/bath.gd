class_name Bath
extends Room

## Banheira quente: abrir a torneira, esperar encher, fechar, pôr os sais, entregar a
## toalha e, depois, esvaziar.

## Segundos de água na banheira.
var water: float = 0.0
var tap: bool = false
var is_salted: bool = false
var is_draining: bool = false
## Segundos transbordando.
var over: float = 0.0


func fields() -> PackedStringArray:
	return super() + PackedStringArray(["water", "tap", "is_salted", "is_draining", "over"])


func is_full(balance: Balance) -> bool:
	return water >= balance.fill_seconds


func need(balance: Balance) -> Need:
	if wants_towel:
		return Need.TOWEL
	if tap and is_full(balance):
		return Need.CLOSE_TAP
	if client != 0:
		return wish as Need
	if is_draining:
		return Need.DRAINING
	if is_used:
		return Need.EMPTY
	if not is_full(balance):
		return Need.FILLING if tap else Need.OPEN_TAP
	return Need.READY if is_salted else Need.SALTS


## Com a torneira aberta ainda dá para chamar: a água já está pronta.
func is_ready(balance: Balance) -> bool:
	return client == 0 and not is_used and is_salted and is_full(balance)


func use(thing: Thing, balance: Balance) -> bool:
	if thing != null and thing.kind == Thing.Kind.SALTS and _can_salt(balance):
		is_salted = true
		return true
	if tap:
		tap = false
		return true
	if super(thing, balance):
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


## Depois do banho é só abrir o ralo: não há o que segurar.
func labor(_thing: Thing, _delta: float) -> bool:
	return false


func _can_salt(balance: Balance) -> bool:
	return is_full(balance) and not is_salted and not is_used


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
