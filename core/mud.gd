class_name Mud
extends Room

## Máscara de lama: buscar a lama, misturar, aplicar, esperar secar, enxaguar com o
## balde e, depois, lavar a bacia. Não leva toalha: o enxágue termina o serviço.

var has_mud: bool = false
## Segundos que faltam para misturar e para aplicar.
var mix: float = 0.0
var spread: float = 0.0
## Só dura o instante entre o balde e o pagamento.
var is_rinsed: bool = false


func fields() -> PackedStringArray:
	return super() + PackedStringArray(["has_mud", "mix", "spread"])


func need(_balance: Balance) -> Need:
	if wants_towel:
		return Need.RINSE
	if client != 0:
		return Need.SPREAD if is_inside and spread > 0.0 else wish as Need
	if is_used:
		return Need.BASIN
	if not has_mud:
		return Need.MUD
	return Need.MIX if mix > 0.0 else Need.READY


func is_working() -> bool:
	return is_inside and spread <= 0.0 and super()


## Quem está recebendo a máscara não perde a paciência.
func is_tended() -> bool:
	return is_working() or hands > 0.0


## Já aplicada: descansa no rosto até o balde.
func is_masked() -> bool:
	return is_inside and has_mud and spread <= 0.0


func is_finished() -> bool:
	return is_rinsed


func use(thing: Thing, balance: Balance) -> bool:
	if super(thing, balance):
		return true
	if thing == null:
		return false
	if thing.kind == Thing.Kind.BUCKET and wants_towel:
		is_rinsed = true
		return true
	if thing.kind == Thing.Kind.MUD and client == 0 and not is_used and not has_mud:
		has_mud = true
		mix = balance.mix_seconds
		spread = balance.spread_seconds
		return true
	return false


func labor(thing: Thing, delta: float) -> bool:
	if super(thing, delta):
		return true
	if client == 0 and has_mud and mix > 0.0:
		mix = maxf(0.0, mix - delta)
	elif is_inside and spread > 0.0:
		spread = maxf(0.0, spread - delta)
	else:
		return false
	hands = maxf(hands, 2.0 * delta)
	return true


func leave(balance: Balance) -> void:
	super(balance)
	has_mud = false
	is_rinsed = false
	mix = 0.0
	spread = 0.0
