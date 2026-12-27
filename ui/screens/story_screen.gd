class_name StoryScreen
extends UiScreen

## T07: uma cena da história, com o spa atrás. A cena é `GameLobby.tale`: 0 é a chegada
## dos primos e as outras vêm a cada parcela paga. Cada um vira as próprias páginas, que
## também viram sozinhas; a cena nunca passa de 20 segundos.

const SECONDS: float = 20.0
const TEXT_WIDTH: float = 900.0
const BUTTON_WIDTH: float = 320.0
const STRIP_HEIGHT: float = 26.0
## Páginas de cada cena, com o texto em `TALE_<cena>_<página>`.
const PAGES: Array[int] = [3, 2, 2, 3, 3, 4]

var next_button: Button
var skip_button: Button
var page: int = 0

var _lobby: GameLobby
var _tale: int = 0
## Desde o começo da cena, e nesta página.
var _spent: float = 0.0
var _read: float = 0.0
var _step: UiLabel
var _text: UiLabel = UiLabel.new("", [""], &"StoryLabel")
var _votes: UiLabel = UiLabel.new("", [""], &"SmallLabel")


static func text_key(tale: int, at: int) -> String:
	return "TALE_%d_%d" % [tale, at + 1]


func build() -> void:
	_lobby = ui.main.lobby
	_tale = _lobby.tale
	var bottom: VBoxContainer = VBoxContainer.new()
	bottom.add_theme_constant_override("separation", 0)
	add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_child(Tiles.strip(STRIP_HEIGHT))
	var box: PanelContainer = PanelContainer.new()
	box.theme_type_variation = &"StoryPanel"
	bottom.add_child(box)
	var line: HBoxContainer = HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(line)
	var words: VBoxContainer = UiKit.column(&"TightColumn")
	words.custom_minimum_size.x = minf(TEXT_WIDTH, size.x - BUTTON_WIDTH - 2.0 * UiKit.MARGINS)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	_step = UiLabel.new("", [""], &"CaptionLabel")
	for label: UiLabel in [_step, _text, _votes]:
		words.add_child(UiKit.left(label))
	var actions: VBoxContainer = UiKit.column()
	actions.custom_minimum_size.x = BUTTON_WIDTH
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(actions)
	next_button = UiKit.button("STORY_NEXT", turn, &"PrimaryButton")
	actions.add_child(next_button)
	skip_button = UiKit.button("STORY_SKIP", back)
	actions.add_child(skip_button)
	_lobby.changed.connect(refresh)
	_show_page()


func main_focus() -> Control:
	return skip_button if next_button.disabled else next_button


## Sozinho, pula na hora. Em grupo, aceita pular ou volta atrás.
func back() -> bool:
	_lobby.skip(not _is_waiting())
	return true


## A página seguinte. Na última, segue adiante; em grupo, isso é aceitar o fim.
func turn() -> void:
	if page + 1 < PAGES[_tale]:
		page += 1
		_show_page()
	else:
		_lobby.skip(true)


func refresh() -> void:
	# O aviso do fim da cena, ou da sala, chega com esta tela ainda aberta.
	if not is_inside_tree() or _lobby.tale != _tale:
		return
	var is_last: bool = page == PAGES[_tale] - 1
	next_button.text = "STORY_NEXT"
	if is_last:
		next_button.text = "BUILD_BACK" if _tale > 0 else "PICK_OPEN"
	next_button.disabled = is_last and _is_waiting()
	skip_button.text = "STORY_STAY" if _is_waiting() else "STORY_SKIP"
	if next_button.disabled and next_button.has_focus():
		skip_button.grab_focus()
	var votes: int = _lobby.count_skipping()
	_votes.visible = votes > 0
	_votes.show_text(
		"STORY_WAIT" if _is_waiting() else "STORY_VOTES", [votes, _lobby.crew().size()]
	)


## Em grupo, quem hospeda é dono do limite: a cena acaba para todos quando o dele acaba.
func _process(delta: float) -> void:
	_spent += delta
	_read += delta
	if _spent >= SECONDS:
		if multiplayer.is_server():
			_lobby.end_tale()
	elif page + 1 < PAGES[_tale] and _read >= SECONDS / PAGES[_tale]:
		turn()


func _is_waiting() -> bool:
	var me: GameLobby.Member = _lobby.me()
	return me != null and me.skipping


func _show_page() -> void:
	_read = 0.0
	_step.show_text("STORY_STEP", [tr("TALE_%d" % _tale), page + 1, PAGES[_tale]])
	_text.show_text(text_key(_tale, page))
	refresh()
