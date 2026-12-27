class_name SpaFile
extends RefCounted

## O spa entre um dia e outro (US-14), em JSON com `version` e uma cópia `.bak`. Só
## guarda o que muda de um dia para o outro: o resto é arrumado por `Spa.start_day`.
## O arquivo é editável por quem joga, então tudo é conferido antes de usar.

const VERSION: int = 1
## Limites contra arquivo estragado, não de balanceamento.
const MAX_BYTES: int = 1 << 16
const MOST: int = 1 << 30

## Vazio não lê nem grava. Sem janela não há quem jogue: assim teste e robô nunca
## tocam no spa de verdade. O teste que precisa de arquivo troca o caminho.
static var path: String = "" if DisplayServer.get_name() == "headless" else "user://spa.json"


static func describe(spa: Spa) -> Dictionary:
	var data: Dictionary = {
		"version": VERSION,
		"day": spa.day,
		"money": spa.money,
		"paid": spa.paid,
		"level": spa.level,
		"most_rooms": spa.most_rooms,
		"next_client": spa.next_client,
		"rooms":
		spa.rooms.map(
			func(room: Room) -> Dictionary: return {"kind": room.kind, "plot": room.plot}
		),
		"helpers": spa.helpers.map(func(helper: Helper) -> int: return helper.task),
	}
	if spa.work_plot >= 0:
		data["work"] = {"kind": spa.work_kind, "plot": spa.work_plot, "left": spa.work_left}
	return data


## O que está guardado, ou vazio.
static func read() -> Dictionary:
	if path == "":
		return {}
	var data: Dictionary = _open(path)
	if data.is_empty():
		data = _open(path + ".bak")
	return {} if _is_newer(data) else data


## Há um spa de uma versão mais nova do jogo, que esta não abre nem apaga.
static func is_locked() -> bool:
	return path != "" and (_is_newer(_open(path)) or _is_newer(_open(path + ".bak")))


## Põe num spa recém-criado o que veio de `read`, entre um dia e outro.
static func restore(spa: Spa, data: Dictionary) -> void:
	for field: String in ["day", "money", "paid", "level", "most_rooms", "next_client"]:
		spa.set(field, data[field])
	spa.rooms.clear()
	for room: Dictionary in data["rooms"]:
		spa.rooms.append(Room.make(room["kind"], room["plot"]))
	for _count: int in spa.balance.towels_per_room * (spa.most_rooms - 1):
		spa.add_thing(Thing.Kind.TOWEL)
	for task: int in data["helpers"]:
		spa.add_helper(task)
	if data.has("work"):
		spa.work_kind = data["work"]["kind"]
		spa.work_plot = data["work"]["plot"]
		spa.work_left = data["work"]["left"]
	spa.phase = Spa.Phase.DONE
	spa.tidy()


## Escreve ao lado, confere e troca. Falso se não gravou.
static func save(data: Dictionary) -> bool:
	# Regravar um formato que este jogo não conhece apagaria o que veio depois.
	if path == "" or is_locked():
		return false
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	# Disco cheio deixa o arquivo pela metade: só troca o que abre de volta.
	if _open(temporary).is_empty():
		return false
	# Principal estragado não pode substituir a cópia que ainda abre.
	if not _open(path).is_empty() and DirAccess.copy_absolute(path, path + ".bak") != OK:
		return false
	return DirAccess.rename_absolute(temporary, path) == OK


## Apaga o spa e a cópia, para começar outro. O de versão mais nova fica.
static func erase() -> void:
	if path == "" or is_locked():
		return
	# O principal por último: parar no meio não pode trazer de volta uma cópia velha.
	for suffix: String in [".tmp", ".bak", ""]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


static func _is_newer(data: Dictionary) -> bool:
	return data.get("version", 0) > VERSION


## Vazio quando não abre ou o conteúdo não vale. De versão mais nova vem só a versão.
static func _open(from: String) -> Dictionary:
	if not FileAccess.file_exists(from):
		return {}
	var file: FileAccess = FileAccess.open(from, FileAccess.READ)
	if file == null:
		return {}
	# Grande demais para ler pode ser de uma versão mais nova: não se regrava.
	if file.get_length() > MAX_BYTES:
		return {"version": VERSION + 1}
	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var version: Variant = json.data.get("version", 0)
	if version is float and version > VERSION:
		return {"version": VERSION + 1}
	return _check(json.data)


## Só o que vale, com números inteiros. Campo que uma versão antiga não tinha recebe o
## valor de um spa novo; campo com valor impossível recusa o arquivo.
static func _check(data: Dictionary) -> Dictionary:
	var balance: Balance = load("res://data/balance.tres")
	var clean: Dictionary = {"version": VERSION}
	var rooms: Variant = data.get("rooms")
	var helpers: Variant = data.get("helpers", [])
	if not rooms is Array or rooms.is_empty() or not helpers is Array:
		return {}
	# Campo: [menor, maior, valor se faltar]. Sem valor, o campo é obrigatório.
	var limits: Dictionary[String, Array] = {
		"day": [1, MOST],
		"money": [0, MOST],
		"paid": [0, balance.debts.size(), 0],
		"level": [0, balance.level_patience.size() - 1, Office.MEDIUM],
		"most_rooms": [rooms.size(), Spa.PLOTS, rooms.size()],
		"next_client": [1, MOST, 1],
	}
	for field: String in limits:
		var limit: Array = limits[field]
		var value: Variant = data.get(field, limit[2] if limit.size() > 2 else null)
		if not _is_whole(value, limit[0], limit[1]):
			return {}
		clean[field] = int(value)
	var plots: Array[int] = []
	clean["rooms"] = rooms.map(_place.bind(plots))
	if data.has("work"):
		clean["work"] = _place(data["work"], plots)
		var left: Variant = data["work"].get("left") if data["work"] is Dictionary else null
		if not (left is float and left >= 0.0 and left <= balance.build_seconds):
			return {}
		clean["work"]["left"] = left
	if plots.has(-1) or helpers.any(func(task: Variant) -> bool: return not _is_task(task)):
		return {}
	clean["helpers"] = helpers.map(func(task: float) -> int: return int(task))
	for list: Array in [plots, clean["helpers"]]:
		for one: int in list:
			if list.count(one) > 1:
				return {}
	return clean


## Tipo e terreno de uma sala; anota o terreno em `plots`, ou -1 se algo não vale.
static func _place(one: Variant, plots: Array[int]) -> Dictionary:
	var is_right: bool = (
		one is Dictionary
		and _is_whole(one.get("kind"), 0, MOST)
		and int(one["kind"]) in Works.BUILDABLE
		and _is_whole(one.get("plot"), 0, Spa.PLOTS - 1)
	)
	plots.append(int(one["plot"]) if is_right else -1)
	return {"kind": int(one["kind"]), "plot": int(one["plot"])} if is_right else {}


static func _is_task(task: Variant) -> bool:
	return _is_whole(task, 0, MOST) and int(task) in Spa.HIRABLE


## O JSON da Godot entrega todo número como `float`.
static func _is_whole(value: Variant, least: int, most: int) -> bool:
	if not (value is float or value is int):
		return false
	var number: float = value
	return number >= least and number <= most and number == floorf(number)
