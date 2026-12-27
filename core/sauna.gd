class_name Sauna
extends Room

## Sauna: pôr lenha, jogar água nas pedras, entregar a toalha e, depois, varrer a
## cinza. Sem fogo ela esfria e o serviço para, sem perder o que foi feito.

## Segundos de fogo que restam.
var fire: float = 0.0
var is_steamy: bool = false
## Segundos de vassoura que faltam.
var ash: float = 0.0


func fields() -> PackedStringArray:
	return super() + PackedStringArray(["fire", "is_steamy", "ash"])


func need(_balance: Balance) -> Need:
	if wants_towel:
		return Need.TOWEL
	if client != 0:
		return wish as Need if fire > 0.0 else Need.ADD_WOOD
	if is_used:
		return Need.SWEEP
	if fire <= 0.0:
		return Need.ADD_WOOD
	return Need.READY if is_steamy else Need.STEAM


func is_working() -> bool:
	return fire > 0.0 and super()


## Cabe outra lenha sem desperdiçar.
func has_space(balance: Balance) -> bool:
	return fire + balance.wood_seconds <= balance.fire_most


func use(thing: Thing, balance: Balance) -> bool:
	if super(thing, balance):
		return true
	if thing == null:
		return false
	if thing.kind == Thing.Kind.WOOD and has_space(balance):
		fire += balance.wood_seconds
		wish = Need.BUSY
		return true
	if thing.kind == Thing.Kind.BUCKET and fire > 0.0 and not is_steamy and not is_used:
		is_steamy = true
		return true
	return false


func labor(_thing: Thing, delta: float) -> bool:
	if not is_used or client != 0:
		return false
	ash = maxf(0.0, ash - delta)
	is_used = ash > 0.0
	return true


func leave(balance: Balance) -> void:
	super(balance)
	is_steamy = false
	ash = balance.sweep_seconds


func step(delta: float, _balance: Balance) -> int:
	fire = maxf(0.0, fire - delta)
	return 0
