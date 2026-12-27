class_name HudScreen
extends UiScreen

## T04: relógio, dinheiro, o que está na mão, avisos, dicas e legendas. Só lê o estado
## que todos os lados têm, e nada aqui pega o mouse.

const MARGIN: float = 32.0
const NOTICES_BOTTOM: float = 28.0
## Espaço da coluna da direita, que os avisos nunca cobrem.
const COLUMN: float = 300.0
const NOTICES_GAP: int = 12
## O que um aviso tem além do texto: borda, folga e ícone.
const NOTICE_SIDES: float = 120.0
const PANEL_WIDTH: float = 166.0
const PANEL_WIDTH_TEXT: float = 64.0
const CLOCK_ICON: float = 36.0
const HELD_ICON: float = 56.0
const NOTICE_SECONDS: float = 5.0
const CAPTION_SECONDS: float = 3.0
## O material desce no passo seguinte: só depois disto a obra está mesmo parada.
const STUCK_SECONDS: float = 0.5
## Na ordem de `Client.Habit`.
const GONE: PackedStringArray = [
	"HUD_GONE",
	"HUD_GONE_SINGER",
	"HUD_GONE_HASTY",
	"HUD_GONE_CHILLY",
	"HUD_GONE_FICKLE",
	"HUD_GONE_THRIFTY",
	"HUD_GONE_SLEEPY"
]
## Na ordem de `Room.Kind`.
const READY: PackedStringArray = [
	"HUD_READY_BATH", "HUD_READY_SAUNA", "HUD_READY_MASSAGE", "HUD_READY_MUD"
]
const CAPTIONS: Dictionary[int, String] = {
	News.Kind.IMPATIENT: "CAPTION_IMPATIENT",
	News.Kind.SINGING: "CAPTION_SINGING",
	News.Kind.SPILLING: "CAPTION_SPILLING",
	News.Kind.LAST_MINUTE: "CAPTION_LAST_MINUTE",
}

## O que a pessoa já fez desde que abriu o jogo: a dica não volta.
static var learned: Dictionary[StringName, bool] = {}

var day_panel: PanelContainer
var day: UiLabel
var clock: UiLabel
var closed: UiLabel
var money: UiLabel
var gain: UiLabel
var held: UiLabel
var signs: HudSigns
var caption: PanelContainer = PanelContainer.new()
var caption_text: UiLabel = UiKit.one_line("", [""])
## Avisos à vista, pelo assunto.
var notices: Dictionary[StringName, PanelContainer] = {}

var _me_panel: PanelContainer
var _clock_icon: PixelIcon = PixelIcon.new("relogio", CLOCK_ICON)
var _held_icon: PixelIcon = PixelIcon.new("", HELD_ICON)
var _list: VBoxContainer = VBoxContainer.new()
var _news: News = News.new()
## Quanto falta para um aviso passageiro sumir.
var _left: Dictionary[StringName, float] = {}
var _caption_left: float = 0.0
var _gain_left: float = 0.0
var _stuck_for: float = 0.0
## Quem estava no spa no último quadro, e o primo de cada um.
var _crew: Dictionary[int, int] = {}


func build() -> void:
	signs = HudSigns.new(ui.main.view)
	add_child(signs)
	_build_day()
	_build_hands()
	_build_list()
	ui.main.pings.pinged.connect(_on_pinged)
	_crew = _crew_now()
	_news.look(ui.main.arena.spa)
	_process(0.0)
	_let_clicks_through(self)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	get_viewport().set_input_as_handled()
	if ui.dialog != null:
		UiSound.ring(&"back")
		ui.dialog.back()
	else:
		UiSound.ring(&"confirm")
		PauseDialog.open(ui)


func _process(delta: float) -> void:
	var arena: Arena = ui.main.arena
	# Na pausa de quem joga sozinho o tempo dos avisos também para.
	if not arena.halted:
		_expire(delta)
	_show_day(arena.spa)
	_show_hands(arena.spa, arena.mine())
	signs.follow(arena, ui.main.pings.spots)
	for event: Array in _news.look(arena.spa):
		_tell(event)
	_watch(arena.spa, 0.0 if arena.halted else delta)
	_watch_crew()
	_show_tip(arena)
	_fit_notices()


## Som importante, em texto.
func show_caption(key: String) -> void:
	if not Options.current.captions:
		return
	caption_text.show_text("", ["[%s]" % tr(key)])
	caption.show()
	_caption_left = CAPTION_SECONDS


func _tell(event: Array) -> void:
	match event[0]:
		News.Kind.PAID:
			var key: String = "HUD_PAID_TIP" if event[2] > 0 else "HUD_PAID"
			_flash(&"paid", key, [UiKit.cash(event[1]), UiKit.cash(event[2])])
			gain.show_text("HUD_GAIN", [UiKit.cash(event[1] + event[2])])
			_gain_left = NOTICE_SECONDS
		News.Kind.STORMED_OUT:
			_flash(&"gone", GONE[event[1]], [], Notice.Kind.WARNING)
		News.Kind.WORK_DONE:
			_flash(&"ready", READY[event[1]])
		News.Kind.LAST_MINUTE:
			_flash(&"last", "HUD_LAST_MINUTE", [], Notice.Kind.WARNING)
		News.Kind.CLOSED:
			_flash(&"closed", "HUD_CLOSED")
	if CAPTIONS.has(event[0]):
		show_caption(CAPTIONS[event[0]])


## Avisos que ficam enquanto a situação durar.
func _watch(spa: Spa, delta: float) -> void:
	_toggle(&"flood", News.is_spilling(spa), Notice.Kind.ERROR, "HUD_FLOOD")
	var is_stuck: bool = spa.work_plot >= 0 and not spa.work_is_up
	_stuck_for = _stuck_for + delta if is_stuck and spa.phase == Spa.Phase.OPEN else 0.0
	_toggle(&"stuck", _stuck_for > STUCK_SECONDS, Notice.Kind.WARNING, "HUD_STUCK")
	_toggle(&"save", ui.main.notice != "", Notice.Kind.WARNING, ui.main.notice)
	# Até a T06 existir.
	var key: String = "DONE_HOST" if multiplayer.is_server() else "DONE_GUEST"
	var sums: Array = [spa.day, spa.served, spa.angry, UiKit.cash(spa.earned)]
	_toggle(&"done", spa.phase == Spa.Phase.DONE, Notice.Kind.INFO, key, sums)


func _watch_crew() -> void:
	var now: Dictionary[int, int] = _crew_now()
	for id: int in now:
		if not _crew.has(id):
			_flash(&"joined", "HUD_JOINED", [tr(WhoCard.NAMES[now[id]])])
	for id: int in _crew:
		if not now.has(id):
			var called: String = tr(WhoCard.NAMES[_crew[id]])
			_flash(&"left", "HUD_LEFT", [called], Notice.Kind.WARNING)
	_crew = now


func _crew_now() -> Dictionary[int, int]:
	var now: Dictionary[int, int] = {}
	for player: Player in ui.main.arena.players:
		now[player.person.id] = player.cousin
	return now


func _on_pinged(id: int) -> void:
	# Quem apontou já sabe.
	if is_inside_tree() and id != multiplayer.get_unique_id():
		var player: Player = ui.main.arena.player_with(id)
		_flash(&"ping", "HUD_PING", [tr(WhoCard.NAMES[player.cousin])])


func _show_day(spa: Spa) -> void:
	var is_last: bool = News.is_last_minute(spa)
	var is_closed: bool = spa.phase != Spa.Phase.OPEN
	_write(day, "HUD_DAY", [spa.day])
	_write(clock, "", [HudSigns.clock(spa.clock)])
	_write(money, "", [UiKit.cash(spa.money)])
	day_panel.theme_type_variation = &"HudAlarm" if is_last else &"HudPanel"
	clock.theme_type_variation = &"AlarmLabel" if is_last else &"HeadingLabel"
	_clock_icon.texture = Balloon.picture("porta" if is_closed else "relogio")
	closed.visible = is_closed
	gain.visible = _gain_left > 0.0


func _show_hands(spa: Spa, me: Player) -> void:
	var thing: Thing = spa.held_by(me.person.id) if me != null else null
	_held_icon.visible = thing != null
	if thing == null:
		_write(held, "HAND_FREE", [])
		return
	_write(held, "HAND" + HudSigns.name_of(thing), [])
	var is_towel: bool = thing.kind == Thing.Kind.TOWEL
	_held_icon.texture = Balloon.picture(
		Arena.TOWELS[thing.state] if is_towel else Arena.TOOLS[thing.kind]
	)


## Uma dica por vez, até a pessoa fazer aquilo uma vez.
func _show_tip(arena: Arena) -> void:
	var me: Player = arena.mine()
	if me == null:
		return
	if arena.spa.held_by(me.person.id) != null:
		learned[&"grab"] = true
	if me.input.use:
		learned[&"use"] = true
	var tip: StringName = &""
	if arena.spa.phase != Spa.Phase.DONE:
		tip = &"use" if learned.has(&"grab") else &"grab"
	for action: StringName in [&"grab", &"use"]:
		var id: StringName = "tip_" + action
		if action != tip or learned.has(action):
			_drop_notice(id)
		elif not notices.has(id):
			_add_notice(id, _new_tip(action))


func _new_tip(action: StringName) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	box.theme_type_variation = &"NoticeInfo"
	var line: HBoxContainer = HBoxContainer.new()
	box.add_child(line)
	if action == &"use":
		line.add_child(UiKit.one_line("TIP_USE_BEFORE"))
	line.add_child(Prompt.new(action))
	line.add_child(UiKit.one_line("TIP_USE" if action == &"use" else "TIP_GRAB"))
	return box


func _toggle(id: StringName, on: bool, kind: Notice.Kind, key: String, args: Array = []) -> void:
	if not on:
		_drop_notice(id)
		return
	if not notices.has(id):
		_add_notice(id, Notice.new(kind, key, args, true))
	_write((notices[id] as Notice).label, key, args)


func _flash(
	id: StringName, key: String, args: Array = [], kind: Notice.Kind = Notice.Kind.INFO
) -> void:
	_toggle(id, true, kind, key, args)
	_left[id] = NOTICE_SECONDS


func _add_notice(id: StringName, box: PanelContainer) -> void:
	notices[id] = box
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_list.add_child(box)
	# A legenda fica sempre embaixo.
	_list.move_child(caption, -1)
	_let_clicks_through(box)


func _drop_notice(id: StringName) -> void:
	if notices.has(id):
		_list.remove_child(notices[id])
		notices[id].queue_free()
		notices.erase(id)


func _expire(delta: float) -> void:
	for id: StringName in _left.keys():
		_left[id] -= delta
		if _left[id] <= 0.0:
			_left.erase(id)
			_drop_notice(id)
	_gain_left -= delta
	_caption_left -= delta
	if _caption_left <= 0.0:
		caption.hide()


## Cada aviso tem a largura da frase e só quebra a linha quando ela não cabe.
func _fit_notices() -> void:
	for box: PanelContainer in notices.values():
		var notice: Notice = box as Notice
		if notice == null:
			continue
		var label: UiLabel = notice.label
		var font_size: int = label.get_theme_font_size(&"font_size")
		var wide: float = (
			label
			. get_theme_font(&"font")
			. get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			. x
		)
		label.custom_minimum_size.x = minf(ceilf(wide) + 1.0, _list.size.x - NOTICE_SIDES)


## A cada quadro, só refaz a frase que mudou.
func _write(label: UiLabel, key: String, args: Array) -> void:
	if label.key != key or label.args != args:
		label.show_text(key, args)


func _let_clicks_through(box: Control) -> void:
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for inside: Node in box.find_children("*", "Control", true, false):
		(inside as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_day() -> void:
	var inside: VBoxContainer = _panel(Control.PRESET_TOP_RIGHT)
	day_panel = inside.get_parent()
	day = UiKit.one_line("HUD_DAY", [0])
	inside.add_child(day)
	var line: HBoxContainer = HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 8)
	inside.add_child(line)
	line.add_child(_clock_icon)
	clock = UiKit.one_line("", [""], &"HeadingLabel")
	line.add_child(clock)
	closed = UiKit.one_line("HUD_DOOR", [], &"SmallLabel")
	inside.add_child(closed)
	money = UiKit.one_line("", [""], &"HeadingLabel")
	inside.add_child(money)
	gain = UiKit.one_line("HUD_GAIN", [""], &"GainLabel")
	inside.add_child(gain)


func _build_hands() -> void:
	var inside: VBoxContainer = _panel(Control.PRESET_BOTTOM_RIGHT)
	_me_panel = inside.get_parent()
	inside.add_child(UiKit.one_line("HUD_HANDS", [], &"CaptionLabel"))
	inside.add_child(_held_icon)
	held = UiKit.one_line("HAND_FREE")
	inside.add_child(held)


## Painel da coluna da direita, que cresce para dentro da tela. Devolve o de dentro.
func _panel(corner: Control.LayoutPreset) -> VBoxContainer:
	var box: PanelContainer = PanelContainer.new()
	box.theme_type_variation = &"HudPanel"
	box.custom_minimum_size.x = PANEL_WIDTH + PANEL_WIDTH_TEXT * Options.current.text_scale
	add_child(box)
	box.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if corner == Control.PRESET_BOTTOM_RIGHT:
		box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var inside: VBoxContainer = VBoxContainer.new()
	inside.add_theme_constant_override("separation", 4)
	box.add_child(inside)
	return inside


func _build_list() -> void:
	_list.add_theme_constant_override("separation", NOTICES_GAP)
	add_child(_list)
	_list.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_list.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_list.offset_left = 0.0
	_list.offset_right = -COLUMN
	_list.offset_top = -NOTICES_BOTTOM
	_list.offset_bottom = -NOTICES_BOTTOM
	caption.theme_type_variation = &"CaptionPanel"
	caption.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caption.add_child(caption_text)
	_list.add_child(caption)
	caption.hide()
