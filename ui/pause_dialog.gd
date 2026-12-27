class_name PauseDialog
extends UiDialog

## T09: pausa e confirmação da saída, sozinho: o jogo para.


func _init() -> void:
	super("PAUSE_TITLE", "PAUSE_BODY", [], Notice.Kind.INFO)


## Estreito, sem ícone e com os botões um embaixo do outro.
func _build(title_key: String, body_key: String, args: Array, _kind: Notice.Kind) -> void:
	var inside: VBoxContainer = UiKit.panel(self, UiKit.PAUSE_WIDTH, &"DialogPanel")
	title = UiLabel.new(title_key, [], &"TitleLabel")
	inside.add_child(title)
	body = UiLabel.new(body_key, args)
	inside.add_child(body)
	_actions = UiKit.column()
	inside.add_child(_actions)


static func open(ui: Interface) -> void:
	var box: PauseDialog = PauseDialog.new()
	box.add_action("PAUSE_RESUME", Callable(), &"PrimaryButton")
	box.add_action("PAUSE_LEAVE", ask_leave.bind(ui), &"DangerButton")
	ui.show_dialog(box)


## Entre um dia e outro tudo já está guardado, e não há o que confirmar.
static func ask_leave(ui: Interface) -> void:
	if ui.main.arena.spa.phase == Spa.Phase.DONE:
		ui.main.leave_day()
		return
	var box: UiDialog = UiDialog.new("LEAVE_TITLE", "LEAVE_ALONE", [], Notice.Kind.WARNING)
	box.add_action("LEAVE_STAY", Callable(), &"PrimaryButton")
	box.add_action("PAUSE_LEAVE", ui.main.leave_day, &"DangerButton")
	ui.show_dialog(box)
