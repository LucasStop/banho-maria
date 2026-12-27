class_name GameLobby
extends Node

## Quem está na sala, com que primo, e em que tela quem hospeda está. Quem hospeda é o
## dono da lista e a manda inteira a cada mudança; o convidado só pede o próprio primo.

signal changed
## O primo pedido já tinha dono.
signal refused


class Member:
	extends RefCounted

	var id: int = 0
	## Na ordem de `Player.COUSINS`. Ao entrar, o primeiro livre.
	var cousin: int = 0
	## Já confirmou o primo.
	var chosen: bool = false
	## Relógio acertado: pode entrar no spa.
	var ready: bool = false


## Em ordem de entrada. Vazia fora de sala.
var members: Array[Member] = []
## Tela de quem hospeda: `room`, `pick` ou `day`.
var place: StringName = &"room"
## Dificuldade, na ordem de `Balance.level_patience`.
var level: int = Office.MEDIUM


func _init() -> void:
	# O RPC acha o nó pelo caminho, que precisa ser igual em todos.
	name = "Lobby"


func is_open() -> bool:
	return not members.is_empty()


func me() -> Member:
	return find(multiplayer.get_unique_id())


func find(id: int) -> Member:
	for member: Member in members:
		if member.id == id:
			return member
	return null


func owner_of(cousin: int) -> Member:
	for member: Member in members:
		if member.cousin == cousin:
			return member
	return null


## Quem já pode entrar no spa, com o primo de cada um.
func crew() -> Dictionary[int, int]:
	var found: Dictionary[int, int] = {}
	for member: Member in members:
		if member.ready:
			found[member.id] = member.cousin
	return found


## Quem já acertou o relógio e ainda não confirmou o primo.
func undecided() -> Member:
	for member: Member in members:
		if member.ready and not member.chosen:
			return member
	return null


func clear() -> void:
	members.clear()
	place = &"room"
	changed.emit()


## De quem hospeda, com a sala aberta.
func open(cousin: int, how_hard: int) -> void:
	level = how_hard
	place = &"room"
	var host: Member = Member.new()
	host.id = 1
	host.cousin = cousin
	host.chosen = true
	host.ready = true
	members = [host]
	share()


func add(id: int) -> void:
	if find(id) != null:
		return
	var member: Member = Member.new()
	member.id = id
	for cousin: int in Player.COUSINS.size():
		if owner_of(cousin) == null:
			member.cousin = cousin
			break
	members.append(member)
	share()


func remove(id: int) -> void:
	var member: Member = find(id)
	if member != null:
		members.erase(member)
		share()


## Com o spa aberto, quem fica pronto entra na hora com o primo que tiver.
func mark_ready(id: int) -> void:
	var member: Member = find(id)
	if member != null and not member.ready:
		member.ready = true
		member.chosen = member.chosen or place == &"day"
		share()


func go_to(where: StringName) -> void:
	place = where
	if place == &"day":
		for member: Member in members:
			member.chosen = member.chosen or member.ready
	share()


func set_level(how_hard: int) -> void:
	level = how_hard
	share()


## Pede o primo para quem joga aqui.
func choose(cousin: int) -> void:
	if multiplayer.is_server():
		_give(1, cousin)
	else:
		_ask.rpc_id(1, cousin)


@rpc("any_peer", "call_remote", "reliable")
func _ask(cousin: int) -> void:
	if multiplayer.is_server():
		_give(multiplayer.get_remote_sender_id(), cousin)


## O pedido vem da rede: só vale de quem está na sala e ainda não está no spa.
func _give(id: int, cousin: int) -> void:
	var member: Member = find(id)
	if member == null or cousin < 0 or cousin >= Player.COUSINS.size():
		return
	if place == &"day" and member.ready:
		return
	var owner_now: Member = owner_of(cousin)
	if owner_now != null and owner_now != member:
		if owner_now.chosen:
			if id == 1:
				refused.emit()
			else:
				_refuse.rpc_id(id)
			return
		# Ainda era só a sugestão da entrada: troca com quem escolheu.
		owner_now.cousin = member.cousin
	member.cousin = cousin
	member.chosen = true
	share()


@rpc("authority", "call_remote", "reliable")
func _refuse() -> void:
	refused.emit()


func share() -> void:
	if multiplayer.is_server():
		var rows: Array[Array] = []
		for member: Member in members:
			rows.append([member.id, member.cousin, member.chosen, member.ready])
		for peer: int in multiplayer.get_peers():
			_receive.rpc_id(peer, rows, place, level)
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive(rows: Array, where: StringName, how_hard: int) -> void:
	members.clear()
	for row: Array in rows:
		var member: Member = Member.new()
		member.id = row[0]
		member.cousin = posmod(row[1], Player.COUSINS.size())
		member.chosen = row[2]
		member.ready = row[3]
		members.append(member)
	place = where
	level = clampi(how_hard, 0, 2)
	changed.emit()
