class_name Massage
extends Room

## Massagem: a pessoa deita e pede um óleo; trazer o certo, massagear segurando Usar,
## entregar a toalha e, depois, trocar o lençol.

const OILS: Dictionary[Thing.Kind, Room.Need] = {
	Thing.Kind.ROSEMARY: Need.ROSEMARY, Thing.Kind.LAVENDER: Need.LAVENDER
}

var is_oiled: bool = false


func fields() -> PackedStringArray:
	return super() + PackedStringArray(["is_oiled"])


## O óleo que a pessoa pede vem do número dela, igual em todos os computadores.
func oil() -> Thing.Kind:
	return OILS.keys()[client % OILS.size()]


func need(_balance: Balance) -> Need:
	if wants_towel:
		return Need.TOWEL
	if client != 0:
		if not is_inside or wish != Need.BUSY:
			return wish as Need
		return Need.RUB if is_oiled else OILS[oil()]
	return Need.SHEET if is_used else Need.READY


## O serviço é a própria massagem: só anda com as mãos nela.
func is_working() -> bool:
	return is_oiled and hands > 0.0 and super()


func use(thing: Thing, balance: Balance) -> bool:
	if super(thing, balance):
		return true
	if thing == null or is_oiled or not is_inside or thing.kind != oil():
		return false
	is_oiled = true
	return true


func labor(thing: Thing, delta: float) -> bool:
	if super(thing, delta):
		return true
	if not is_oiled or wants_towel or wish != Need.BUSY:
		return false
	hands = maxf(hands, 2.0 * delta)
	return true


func leave(balance: Balance) -> void:
	super(balance)
	is_oiled = false
