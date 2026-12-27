class_name Office
extends RefCounted

## O escritório, entre um dia e outro: parcela, dificuldade e abrir o próximo dia. Só
## quem hospeda decide; os ajudantes se contratam por `Spa.hire`.

const MEDIUM: int = 1


## O próximo dia a abrir.
static func next_day(spa: Spa) -> int:
	return spa.day + 1


static func is_free_of_debt(spa: Spa) -> bool:
	return spa.paid >= spa.balance.debts.size()


## O dia chegou, mesmo que falte dinheiro.
static func is_due(spa: Spa) -> bool:
	return not is_free_of_debt(spa) and next_day(spa) >= spa.balance.debt_days[spa.paid]


static func has_helper(spa: Spa, task: int) -> bool:
	return spa.helpers.any(func(helper: Helper) -> bool: return helper.task == task)


static func can_pay(spa: Spa) -> bool:
	if spa.phase != Spa.Phase.DONE or not is_due(spa):
		return false
	return spa.money >= spa.balance.debts[spa.paid]


static func pay(spa: Spa) -> bool:
	if not can_pay(spa):
		return false
	spa.money -= spa.balance.debts[spa.paid]
	spa.paid += 1
	return true


static func set_level(spa: Spa, level: int) -> bool:
	if spa.phase != Spa.Phase.DONE or level < 0 or level >= spa.balance.level_patience.size():
		return false
	spa.level = level
	return true


static func open_day(spa: Spa) -> void:
	if spa.phase == Spa.Phase.DONE:
		spa.start_day(next_day(spa))
