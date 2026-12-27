class_name UiScreen
extends Control

## Base de uma tela. A `Interface` preenche `ui` e `data`, põe na árvore e chama
## `build`. Uma tela por arquivo, em `ui/screens/`.

var ui: Interface
var data: Dictionary = {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func build() -> void:
	pass


## Onde o foco começa.
func main_focus() -> Control:
	return null


## A sala acabou ou não abriu. Verdadeiro se a tela mostra o erro ela mesma.
func handle_end(_failure: EosRoom.Failure, _reason: Session.Reason) -> bool:
	return false


## O botão em foco pode se apagar com o que mudou: o foco volta ao principal.
func keep_focus() -> void:
	var focused: BaseButton = get_viewport().gui_get_focus_owner() as BaseButton
	if ui.dialog != null or focused == null or not is_ancestor_of(focused):
		return
	if focused.disabled or not focused.is_visible_in_tree():
		main_focus().grab_focus()


## Quem entrou na sala de alguém espera por essa pessoa.
func waiting_for_host(key: String) -> UiLabel:
	var host: Player = ui.main.arena.player_with(1)
	var called: String = tr(WhoCard.NAMES[host.cousin]) if host != null else ""
	var made: UiLabel = UiKit.one_line(key, [called], &"MutedLabel")
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return made


## Esc ou B. Verdadeiro se a tela usou o evento.
func back() -> bool:
	return false
