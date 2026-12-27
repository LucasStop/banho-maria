class_name HudScreen
extends UiScreen

## T04: por cima do dia aberto. Por enquanto só abre a pausa.


func _unhandled_input(event: InputEvent) -> void:
	# Em grupo a pausa chega com a tela da sala.
	if not event.is_action_pressed(&"pause") or ui.main.session != null:
		return
	get_viewport().set_input_as_handled()
	if ui.dialog != null:
		UiSound.ring(&"back")
		ui.dialog.back()
	else:
		UiSound.ring(&"confirm")
		PauseDialog.open(ui)
