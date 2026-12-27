class_name OfficeScreen
extends UiScreen

## T06, segundo passo: dívida, dificuldade e ajudantes, antes de abrir o dia. Só quem
## hospeda decide; `Main` grava cada escolha.

const WIDTH: float = 1640.0
const GAP: int = 32
const DEBT_ICON: float = 36.0
## O último dia da história: depois dele, com dívida, os dias são extras.
const LAST_DAY: int = 10
## Tarefa, nome, o que faz e ícone, na ordem da tela.
const HELPERS: Array[Array] = [
	[Helper.Task.LAUNDRY, "HELPER_LAUNDRY", "HELPER_LAUNDRY_TEXT", "tanque"],
	[Helper.Task.BATHS, "HELPER_BATHS", "HELPER_BATHS_TEXT", "torneira"],
	[Helper.Task.CLEANING, "HELPER_CLEANING", "HELPER_CLEANING_TEXT", "pano"],
	[Helper.Task.WOOD, "HELPER_WOOD", "HELPER_WOOD_TEXT", "lenha"],
]

var head: MoneyHead
var why: UiLabel
var pay_button: Button
var levels: Segmented
## Na ordem de `HELPERS`.
var helpers: Array[ItemCard] = []
var open_button: Button
var leave_button: Button
var extra: Notice
var save_note: Notice

var _spa: Spa
var _debts: Array[Dictionary] = []


func build() -> void:
	_spa = ui.main.arena.spa
	add_child(Tiles.on_screen())
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	inside.theme_type_variation = &"TightColumn"
	head = MoneyHead.new("OFFICE_TITLE")
	inside.add_child(head)
	extra = Notice.new(Notice.Kind.INFO, "OFFICE_EXTRA")
	inside.add_child(extra)
	save_note = Notice.new(Notice.Kind.WARNING, "SAVE_FAILED")
	inside.add_child(save_note)
	var columns: Array[VBoxContainer] = UiKit.two_columns(inside, GAP)
	_build_debt(columns[0])
	columns[1].add_child(UiKit.left(UiLabel.new("OFFICE_HELPERS", [], &"HeadingLabel")))
	for one: Array in HELPERS:
		var card: ItemCard = ItemCard.new(one[1])
		UiKit.on_press(card, func() -> void: _spa.hire(one[0]))
		columns[1].add_child(card)
		helpers.append(card)
	var actions: HFlowContainer = HFlowContainer.new()
	inside.add_child(actions)
	open_button = UiKit.button("", ui.main.open_day, &"PrimaryButton")
	if multiplayer.is_server():
		actions.add_child(open_button)
	else:
		add_child(open_button)
		open_button.hide()
		actions.add_child(waiting_for_host("OFFICE_WAIT"))
		levels.lock()
	leave_button = UiKit.button(
		"OFFICE_LEAVE" if multiplayer.is_server() else "ROOM_LEAVE", ui.main.leave_day
	)
	actions.add_child(leave_button)
	refresh()


func main_focus() -> Control:
	return open_button if open_button.visible else leave_button


func back() -> bool:
	ui.main.leave_day()
	return true


func _process(_delta: float) -> void:
	if _spa.phase != Spa.Phase.DONE:
		ui.main.office_open = false
		ui.go(&"hud")
		return
	refresh()


func refresh() -> void:
	var day: int = Office.next_day(_spa)
	var is_free: bool = Office.is_free_of_debt(_spa)
	var is_extra: bool = day > LAST_DAY and not is_free
	head.title.show_text(
		"OFFICE_FREE_TITLE" if is_free else "OFFICE_EXTRA_TITLE" if is_extra else "OFFICE_TITLE"
	)
	head.money.show_text("", [UiKit.cash(_spa.money)])
	save_note.visible = ui.main.notice != ""
	# Os dois juntos não cabem com o texto maior, e este importa mais.
	extra.visible = is_extra and not save_note.visible
	save_note.label.show_text(ui.main.notice if save_note.visible else "SAVE_FAILED")
	for at: int in _debts.size():
		_show_debt(at)
	_show_payment(is_free)
	if levels.value != _spa.level:
		levels.show_value(_spa.level)
	for at: int in helpers.size():
		_show_helper(helpers[at], HELPERS[at])
	open_button.text = tr("OFFICE_OPEN").format([day])
	keep_focus()


func _build_debt(column: VBoxContainer) -> void:
	column.add_child(UiKit.left(UiLabel.new("OFFICE_DEBT", [], &"HeadingLabel")))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	for price: int in _spa.balance.debts:
		var box: PanelContainer = PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(box)
		var inside: VBoxContainer = VBoxContainer.new()
		inside.add_theme_constant_override("separation", 4)
		box.add_child(inside)
		var picture: PixelIcon = PixelIcon.new("cadeado", DEBT_ICON)
		inside.add_child(picture)
		inside.add_child(UiKit.one_line("", [price]))
		var when: UiLabel = UiKit.one_line("DEBT_PAID", [], &"SmallLabel")
		inside.add_child(when)
		_debts.append({"box": box, "icon": picture, "when": when})
	why = UiKit.left(UiLabel.new("OFFICE_CAN"))
	column.add_child(why)
	pay_button = UiKit.button("", func() -> void: Office.pay(_spa))
	column.add_child(pay_button)
	column.add_child(UiKit.left(UiLabel.new("OFFICE_LEVEL")))
	levels = Segmented.new(PickScreen.LEVELS, _spa.level)
	levels.chosen.connect(func(level: int) -> void: Office.set_level(_spa, level))
	column.add_child(levels)


func _show_debt(at: int) -> void:
	var is_paid: bool = at < _spa.paid
	var is_now: bool = at == _spa.paid and Office.is_due(_spa)
	var picture: String = "ok" if is_paid else "dinheiro" if is_now else "cadeado"
	_debts[at]["icon"].texture = Balloon.picture(picture)
	var is_ready: bool = is_now and Office.can_pay(_spa)
	_debts[at]["box"].theme_type_variation = &"DebtCardNow" if is_ready else &"DebtCard"
	if is_paid or is_now:
		_debts[at]["when"].show_text("DEBT_PAID" if is_paid else "DEBT_NOW")
	else:
		_debts[at]["when"].show_text("DEBT_DAY", [_spa.balance.debt_days[at]])


func _show_payment(is_free: bool) -> void:
	pay_button.visible = not is_free
	if is_free:
		why.show_text("OFFICE_FREE")
		return
	var price: int = _spa.balance.debts[_spa.paid]
	pay_button.text = tr("OFFICE_PAY").format([UiKit.cash(price)])
	pay_button.disabled = not Office.can_pay(_spa) or not multiplayer.is_server()
	var number: int = _spa.paid + 1
	if not Office.is_due(_spa):
		why.show_text("OFFICE_EARLY", [number, _spa.balance.debt_days[_spa.paid]])
	elif Office.can_pay(_spa):
		why.show_text("OFFICE_CAN")
	else:
		why.show_text("OFFICE_SHORT", [UiKit.cash(price - _spa.money), number])


func _show_helper(card: ItemCard, one: Array) -> void:
	var price: int = _spa.balance.hire_price
	var has: bool = Office.has_helper(_spa, one[0])
	var is_locked: bool = one[0] == Helper.Task.WOOD and not Room.Kind.SAUNA in _spa.kinds()
	var is_short: bool = _spa.money < price and not has and not is_locked
	var is_off: bool = not _spa.can_hire(one[0]) or not multiplayer.is_server()
	card.show_state("cadeado" if is_locked and not has else one[3], false, is_off, is_short)
	card.mark.visible = has
	if has:
		card.note.show_text("HELPER_HIRED")
	elif is_locked:
		card.note.show_text("HELPER_LOCKED")
	elif is_short:
		card.note.show_text("COST_SHORT", [UiKit.cash(price), UiKit.cash(price - _spa.money)])
	else:
		card.note.show_text("HELPER_PRICE", [tr(one[2]), UiKit.cash(price)])
