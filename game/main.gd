class_name Main
extends Node

## Cena principal. No protótipo o spa abre direto, sem menu.


func _ready() -> void:
	print("%s %s" % [_setting("name"), _setting("version")])


func _setting(key: String) -> String:
	return ProjectSettings.get_setting("application/config/" + key)
