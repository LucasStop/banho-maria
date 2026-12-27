class_name Packed
extends RefCounted

## Estado em tipos simples, na ordem de `fields`. O mesmo valor serve para gravar,
## para a rede e para os testes.


func fields() -> PackedStringArray:
	return []


func pack() -> Array:
	var values: Array = []
	for field: String in fields():
		var value: Variant = get(field)
		values.append(value.duplicate() if value is Array else value)
	return values


## Recusa, sem mexer em nada, o que não tem o tamanho e os tipos esperados.
func unpack(values: Array) -> bool:
	var names: PackedStringArray = fields()
	if values.size() != names.size():
		return false
	for index: int in names.size():
		if typeof(values[index]) != typeof(get(names[index])):
			return false
	for index: int in names.size():
		var value: Variant = values[index]
		if value is Array:
			(get(names[index]) as Array).assign(value)
		else:
			set(names[index], value)
	return true
