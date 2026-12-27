class_name PickScreen
extends UiScreen

## T02: primo e dificuldade, antes de começar um spa. Em grupo, cada um escolhe o seu
## e quem criou a sala escolhe a dificuldade e abre.

const WIDTH: float = 1640.0
## Na ordem de `Balance.level_patience`.
const LEVELS: Array[Array] = [[0, "LEVEL_EASY"], [1, "LEVEL_MEDIUM"], [2, "LEVEL_HARD"]]
const LEVEL_TEXTS: Array[String] = ["LEVEL_EASY_TEXT", "LEVEL_MEDIUM_TEXT", "LEVEL_HARD_TEXT"]

var cards: Array[WhoCard] = []
var levels: Segmented
var start_button: Button
var note: Notice
var waiting: UiLabel

var _cousin: int = Options.current.cousin
var _level_text: UiLabel
var _lobby: GameLobby
## O primo que outra pessoa pegou antes, ou -1.
var _missed: int = -1


func build() -> void:
	_lobby = ui.main.lobby
	add_child(Tiles.on_screen())
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	# Sem lugar ao lado, o código e os botões descem uma linha.
	var head: HFlowContainer = HFlowContainer.new()
	inside.add_child(head)
	var title: UiLabel = _left(UiKit.one_line("PICK_TITLE", [], &"TitleLabel"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if _lobby.is_open():
		var code: HBoxContainer = HBoxContainer.new()
		code.add_child(UiKit.one_line("ROOM_CODE_LABEL"))
		code.add_child(UiKit.one_line("", [ui.main.room_code()], &"CodeLabel"))
		head.add_child(code)
	note = Notice.new(Notice.Kind.WARNING, "PICK_STILL")
	inside.add_child(note)
	var row: HBoxContainer = HBoxContainer.new()
	inside.add_child(row)
	for cousin: int in Player.COUSINS.size():
		var card: WhoCard = WhoCard.new(cousin)
		UiKit.on_press(card, choose.bind(cousin))
		cards.append(card)
		row.add_child(card)
	# Em grupo, numa tela 4:3 com o texto maior, esta linha não cabe.
	var is_big: bool = Options.current.text_scale > 1.25
	if not (_lobby.is_open() and is_big and get_viewport_rect().size.aspect() < 1.5):
		inside.add_child(_left(UiLabel.new("PICK_SAME", [], &"MutedLabel")))
	var bottom: HFlowContainer = HFlowContainer.new()
	inside.add_child(bottom)
	_add_level(bottom)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_child(actions)
	var back_button: Button = UiKit.button("COMMON_BACK", back)
	actions.add_child(back_button)
	var start_key: String = "PICK_OPEN" if _lobby.is_open() else "PICK_START"
	start_button = UiKit.button(start_key, _start, &"PrimaryButton")
	actions.add_child(start_button)
	waiting = UiKit.one_line("PICK_WAIT", [], &"MutedLabel")
	waiting.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions.add_child(waiting)
	# Pela distância, a direita do último nível subiria para um cartão.
	var last: Button = levels.get_child(-1)
	last.focus_neighbor_right = last.get_path_to(back_button)
	back_button.focus_neighbor_left = back_button.get_path_to(last)
	if _is_guest():
		levels.lock()
	_lobby.changed.connect(refresh)
	_lobby.refused.connect(_on_refused)
	refresh()


func main_focus() -> Control:
	return cards[_mine()] if _is_guest() or start_button.disabled else start_button


func back() -> bool:
	if _is_guest():
		ui.go(&"room")
	elif _lobby.is_open():
		ui.main.open_place(&"room")
	else:
		ui.go(&"menu")
	return true


func choose(cousin: int) -> void:
	_missed = -1
	_cousin = cousin
	if _lobby.is_open():
		_lobby.choose(cousin)
	refresh()


func refresh() -> void:
	# Saindo da sala, a lista é zerada antes de a tela trocar.
	if not is_inside_tree() or (ui.main.session != null and _lobby.me() == null):
		return
	var online: bool = _lobby.is_open()
	for card: WhoCard in cards:
		var taker: GameLobby.Member = _lobby.owner_of(card.cousin)
		var is_taken: bool = taker != null and taker.chosen
		card.show_state(card.cousin == _mine(), is_taken, "ROOM_YOU" if online else "PICK_CHOSEN")
	start_button.visible = not _is_guest()
	start_button.disabled = online and not ui.main.can_open()
	waiting.visible = _is_guest()
	note.visible = _missed >= 0 or (online and not _is_guest() and start_button.disabled)
	for card: WhoCard in cards:
		card.text_label.visible = not note.visible or Options.current.text_scale <= 1.25
	if _missed >= 0:
		note.label.show_text("PICK_MISSED", [tr(WhoCard.CALLED[_missed])])
	else:
		note.label.show_text("PICK_STILL")
	if online:
		waiting.show_text("PICK_WAIT" if _lobby.me().chosen else "PICK_CONFIRM")
		levels.show_value(_lobby.level)
		_level_text.show_text(LEVEL_TEXTS[_lobby.level])


func _add_level(bottom: HFlowContainer) -> void:
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(inside)
	inside.add_child(_left(UiLabel.new("PICK_LEVEL_BY" if _is_guest() else "PICK_LEVEL")))
	levels = Segmented.new(LEVELS, Office.MEDIUM)
	levels.chosen.connect(_show_level)
	var row: HBoxContainer = HBoxContainer.new()
	inside.add_child(row)
	row.add_child(levels)
	levels.keep_in_line()
	_level_text = _left(UiKit.one_line("", [], &"MutedLabel"))
	_level_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_level_text)
	_level_text.show_text(LEVEL_TEXTS[Office.MEDIUM])


func _show_level(level: int) -> void:
	_level_text.show_text(LEVEL_TEXTS[level])
	if _lobby.is_open() and not _is_guest() and level != _lobby.level:
		_lobby.set_level(level)


func _start() -> void:
	if _lobby.is_open():
		ui.main.open_spa()
	else:
		ui.main.start_over(_cousin, levels.value)


func _mine() -> int:
	return _lobby.me().cousin if _lobby.is_open() else _cousin


func _is_guest() -> bool:
	return _lobby.is_open() and not multiplayer.is_server()


func _on_refused() -> void:
	_missed = _cousin
	refresh()


func _left(label: UiLabel) -> UiLabel:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label
