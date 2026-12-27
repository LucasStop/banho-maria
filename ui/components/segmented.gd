class_name Segmented
extends HFlowContainer

## Escolha de um entre poucos. Os rótulos são chaves de tradução ou texto que não
## muda com o idioma ("2", "Português").

signal chosen(value: Variant)

const CHECK: Texture2D = preload("res://assets/ui/check.svg")
const CHECK_SIDE: int = 24

var value: Variant

var _values: Array = []
var _locked: bool = false


## `items` é uma lista de pares `[valor, rótulo]`.
func _init(items: Array, current: Variant) -> void:
	value = current
	var group: ButtonGroup = ButtonGroup.new()
	for item: Array in items:
		var option: Button = UiKit.button(item[1], _choose.bind(item[0]), &"SegmentButton")
		option.toggle_mode = true
		option.add_theme_constant_override("icon_max_width", CHECK_SIDE)
		option.button_group = group
		option.set_pressed_no_signal(item[0] == current)
		_values.append(item[0])
		add_child(option)
	_mark()


## Mostra a escolha que outra pessoa fez, sem avisar ninguém.
func show_value(picked: Variant) -> void:
	value = picked
	selected().set_pressed_no_signal(true)
	_mark()
	_disable_others()


## Só para olhar. A escolhida continua acesa: apagada, não se vê qual é.
func lock() -> void:
	_locked = true
	_disable_others()


## Todos numa linha só, para quem divide a largura com outra coisa.
func keep_in_line() -> void:
	custom_minimum_size.x = get_theme_constant(&"h_separation") * (get_child_count() - 1)
	for option: Button in get_children():
		custom_minimum_size.x += option.get_combined_minimum_size().x


func _disable_others() -> void:
	for option: Button in get_children():
		option.disabled = _locked and option != selected()


## O botão escolhido, para começar o foco nele.
func selected() -> Button:
	var at: int = _values.find(value)
	return get_child(maxi(at, 0)) as Button


func _choose(picked: Variant) -> void:
	if picked != value:
		value = picked
		_mark()
		chosen.emit(picked)


## A escolhida também leva um sinal: só a cor não basta. É imagem porque a fonte do
## jogo não tem esse sinal, e a do sistema varia.
func _mark() -> void:
	for option: Button in get_children():
		option.icon = CHECK if option == selected() else null
