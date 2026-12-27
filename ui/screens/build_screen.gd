class_name BuildScreen
extends UiScreen

## T05: primeiro o terreno, depois a sala. O mapa segue a ordem em que o spa aparece.
## Qualquer pessoa escolhe a obra; quem hospeda confere.

const WIDTH: float = 1360.0
const GAP: int = 32
const PER_ROW: int = 3
## Na ordem de `Room.Kind`.
const ICONS: PackedStringArray = ["banheira", "sauna", "massagem", "lama"]
const NAMES: PackedStringArray = ["KIND_BATH", "KIND_SAUNA", "KIND_MASSAGE", "KIND_MUD"]
const SHORT: PackedStringArray = ["PLOT_BATH", "PLOT_SAUNA", "PLOT_MASSAGE", "PLOT_MUD"]
const BUSY: PackedStringArray = ["BUSY_BATH", "BUSY_SAUNA", "BUSY_MASSAGE", "BUSY_MUD"]
const DEMOLISH: PackedStringArray = [
	"DEMOLISH_BATH", "DEMOLISH_SAUNA", "DEMOLISH_MASSAGE", "DEMOLISH_MUD"
]

var plot: int = 0
var kind: int = Room.Kind.BATH
var head: MoneyHead
var plots: Array[ItemCard] = []
## Só as salas que já existem como regra, na ordem de `Works.BUILDABLE`.
var kinds: Array[ItemCard] = []
var build_button: Button
var demolish_button: Button
var back_button: Button
var note: Notice
var place: UiLabel
var why: UiLabel

var _spa: Spa


func build() -> void:
	_spa = ui.main.arena.spa
	var me: Player = ui.main.arena.mine()
	plot = maxi(0, Reach.plot_near(_spa, me.person) if me != null else 0)
	for one: int in Works.BUILDABLE:
		if Works.is_unlocked(_spa, one) and _spa.money >= _spa.balance.build_prices[one]:
			kind = one
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	head = MoneyHead.new("BUILD_TITLE")
	inside.add_child(head)
	var columns: Array[VBoxContainer] = UiKit.two_columns(inside, GAP)
	columns[0].add_child(UiKit.left(UiLabel.new("BUILD_WHERE")))
	_add_plots(columns[0])
	place = UiKit.left(UiLabel.new("BUILD_PLACE", [], &"MutedLabel"))
	columns[0].add_child(place)
	columns[1].add_child(UiKit.left(UiLabel.new("BUILD_WHAT")))
	for one: int in Works.BUILDABLE:
		var card: ItemCard = ItemCard.new(NAMES[one])
		UiKit.on_press(card, func() -> void: kind = one)
		columns[1].add_child(card)
		kinds.append(card)
	note = Notice.new(Notice.Kind.INFO, "BUILD_SHARED")
	inside.add_child(note)
	var actions: HFlowContainer = HFlowContainer.new()
	inside.add_child(actions)
	build_button = UiKit.button("", _start, &"PrimaryButton")
	actions.add_child(build_button)
	demolish_button = UiKit.button("BUILD_DEMOLISH", _ask_demolish, &"DangerButton")
	actions.add_child(demolish_button)
	back_button = UiKit.button("BUILD_BACK", back)
	actions.add_child(back_button)
	why = UiKit.left(UiKit.one_line("BUILD_INSIDE", [], &"MutedLabel"))
	why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions.add_child(why)
	refresh()


func main_focus() -> Control:
	return build_button if build_button.visible and not build_button.disabled else back_button


func back() -> bool:
	ui.go(&"hud")
	return true


## O botão que abriu também fecha. Antes da interface, que usaria Tab para andar o foco.
func _input(event: InputEvent) -> void:
	if ui.dialog == null and event.is_action_pressed(&"build"):
		get_viewport().set_input_as_handled()
		UiSound.ring(&"back")
		back()


func _process(_delta: float) -> void:
	# Em grupo o dia não para enquanto se escolhe.
	if _spa.phase == Spa.Phase.DONE:
		ui.go(&"result")
		return
	refresh()


func refresh() -> void:
	var here: int = Works.room_at(_spa, plot)
	var is_busy: bool = _spa.work_plot >= 0
	head.money.show_text("", [UiKit.cash(_spa.money)])
	for at: int in plots.size():
		_show_plot(at)
	for at: int in kinds.size():
		_show_kind(kinds[at], Works.BUILDABLE[at], is_busy or here >= 0)
	if here >= 0:
		place.show_text("BUILD_TAKEN", [UiKit.cash(Works.refund(_spa, _spa.rooms[here].kind))])
	else:
		place.show_text("BUILD_PLACE")
	note.visible = is_busy or not multiplayer.is_server()
	if is_busy:
		note.label.show_text(BUSY[_spa.work_kind], [HudSigns.clock(_spa.work_left)])
	else:
		note.label.show_text("BUILD_SHARED")
	# Um dá lugar ao outro, e botão escondido larga o foco.
	var is_lost: bool = demolish_button.has_focus() if here < 0 else build_button.has_focus()
	build_button.visible = here < 0
	build_button.text = tr("BUILD_START").format([UiKit.cash(_spa.balance.build_prices[kind])])
	build_button.disabled = not Works.can_build(_spa, kind, plot)
	demolish_button.visible = here >= 0
	demolish_button.disabled = not Works.can_demolish(_spa, plot)
	why.visible = demolish_button.visible and demolish_button.disabled
	if why.visible:
		why.show_text("BUILD_INSIDE" if _spa.rooms[here].client != 0 else "BUILD_ONLY")
	if is_lost:
		main_focus().grab_focus()
	keep_focus()


func _add_plots(column: VBoxContainer) -> void:
	for first: int in [0, PER_ROW]:
		var row: HBoxContainer = HBoxContainer.new()
		column.add_child(row)
		for at: int in range(first, first + PER_ROW):
			var card: ItemCard = ItemCard.new("", true)
			UiKit.on_press(card, func() -> void: plot = at)
			row.add_child(card)
			plots.append(card)
		if first == 0:
			var aisle: PanelContainer = PanelContainer.new()
			aisle.theme_type_variation = &"Aisle"
			aisle.add_child(UiLabel.new("BUILD_AISLE", [], &"CaptionLabel"))
			column.add_child(aisle)


func _show_plot(at: int) -> void:
	var room: int = Works.room_at(_spa, at)
	var icon_name: String = "vazio"
	var key: String = "PLOT_FREE"
	if at == _spa.work_plot:
		icon_name = "martelo"
		key = "PLOT_WORK"
	elif room >= 0:
		icon_name = ICONS[_spa.rooms[room].kind]
		key = SHORT[_spa.rooms[room].kind]
	plots[at].show_state(icon_name, at == plot, false)
	plots[at].note.show_text(key)


func _show_kind(card: ItemCard, one: int, is_closed: bool) -> void:
	var price: int = _spa.balance.build_prices[one]
	var missing: int = price - _spa.money
	var is_locked: bool = not Works.is_unlocked(_spa, one)
	var is_short: bool = missing > 0 and not is_locked
	var is_off: bool = is_locked or is_short or is_closed
	card.show_state("cadeado" if is_locked else ICONS[one], one == kind, is_off, is_short)
	if is_locked:
		card.note.show_text("BUILD_LOCKED", [one])
	elif is_short:
		card.note.show_text("COST_SHORT", [UiKit.cash(price), UiKit.cash(missing)])
	else:
		var minutes: int = ceili(_spa.balance.build_seconds / 60.0)
		card.note.show_text("BUILD_PRICE", [UiKit.cash(price), minutes])


func _start() -> void:
	ui.main.arena.order(Spa.Verb.BUILD, Vector2i(kind, plot))
	ui.go(&"hud")


func _ask_demolish() -> void:
	var room: Room = _spa.rooms[Works.room_at(_spa, plot)]
	var back_money: String = UiKit.cash(Works.refund(_spa, room.kind))
	var box: UiDialog = UiDialog.new(
		DEMOLISH[room.kind], "DEMOLISH_TEXT", [back_money], Notice.Kind.WARNING
	)
	box.add_action("DEMOLISH_KEEP", Callable(), &"PrimaryButton")
	var order: Callable = ui.main.arena.order.bind(Spa.Verb.DEMOLISH, Vector2i(0, plot))
	box.add_action("BUILD_DEMOLISH", order, &"DangerButton")
	ui.show_dialog(box)
