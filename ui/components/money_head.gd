class_name MoneyHead
extends HBoxContainer

## Título de uma tela com o caixa do spa do outro lado.

const COIN: float = 40.0

var title: UiLabel
var money: UiLabel = UiKit.one_line("", [""], &"HeadingLabel")


func _init(title_key: String) -> void:
	title = UiKit.left(UiLabel.new(title_key, [], &"TitleLabel"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(title)
	add_child(PixelIcon.new("dinheiro", COIN))
	add_child(money)
