class_name Balloon
extends PanelContainer

## Balão por cima do spa: figura, texto curto, número e rosto. O rosto muda de forma,
## não só de cor.

const ICON: float = 40.0
const FACE: float = 32.0
const HAPPY: int = 30

var label: UiLabel = UiKit.one_line("")
var number: UiLabel = UiKit.one_line("", [], &"SignLabel")

var _icon: PixelIcon = PixelIcon.new("", ICON)
var _face: PixelIcon = PixelIcon.new("", FACE)
var _shown: Array = []


func _init() -> void:
	theme_type_variation = &"Sign"
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	add_child(line)
	for part: Control in [_icon, label, number, _face]:
		line.add_child(part)


## O rosto de quem ainda espera estes segundos.
static func face_for(left: int) -> String:
	if left > HAPPY:
		return "feliz"
	return "neutro" if left > News.LOW else "bravo"


## Quanto a pessoa ainda espera, com ou sem o passo que falta para atendê-la.
func tell_wait(icon: String, left: int, key: String = "") -> void:
	tell(icon, key, str(left), left <= News.LOW, face_for(left))


## O que ficar vazio não aparece. Só refaz quando algo muda.
func tell(
	icon: String, key: String, value: String = "", is_bad: bool = false, face: String = ""
) -> void:
	var next: Array = [icon, key, value, is_bad, face]
	if next == _shown:
		return
	_shown = next
	theme_type_variation = &"SignBad" if is_bad else &"Sign"
	_icon.texture = picture(icon)
	label.show_text(key)
	label.visible = key != ""
	number.show_text("", [value])
	number.visible = value != ""
	_face.visible = face != ""
	if face != "":
		_face.texture = picture(face)


static func picture(id: String) -> Texture2D:
	return load("res://assets/ui/icons/%s.png" % id)
