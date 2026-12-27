class_name Link
extends Node

## Leva os pedidos até quem hospeda e o estado do spa até os convidados. Fica fora da
## partida, para existir antes dela dos dois lados.
##
## O estado vai inteiro, 10 vezes por segundo, sem garantia de entrega: o próximo
## corrige o que se perdeu. Vai comprimido e em partes que cabem num pacote da Epic.

## Passos da rede entre um estado e outro.
const EVERY: int = 3
## A Epic aceita 1170 bytes por pacote; a sobra é do cabeçalho da Godot e do EOSG.
const PART: int = 1000
const MOST_PARTS: int = 8
## Estado aberto não passa disto. Limite contra pacote malformado.
const MOST_BYTES: int = 65536
## Pedidos de uma pessoa entre dois passos. Mais que isso não é gente apertando botão.
const MOST_ASKS: int = 4

var arena: Arena
## Tamanho do último estado e do maior, em bytes, para medir.
var last_bytes: int = 0
var worst_bytes: int = 0

## Pedidos que esperam o passo em que quem hospeda já tem os comandos da pessoa.
var _early: Array[Array] = []
var _parts: Dictionary[int, PackedByteArray] = {}
var _parts_of: int = -1
var _shown: int = -1
## O estado inteiro que vem antes de a partida começar neste computador.
var _first: PackedByteArray = []


func _init() -> void:
	name = "Link"


func _ready() -> void:
	NetworkTime.on_tick.connect(_on_tick)
	NetworkTime.after_tick_loop.connect(_release)


func open(in_arena: Arena) -> void:
	arena = in_arena
	arena.asked.connect(ask)
	_early.clear()
	_parts.clear()
	_parts_of = -1
	_shown = -1


## Sem partida: o que chegar atrasado da anterior não vale para a próxima.
func close() -> void:
	arena = null
	_first.clear()
	_early.clear()


func ask(verb: int, target: Vector2i) -> void:
	var id: int = multiplayer.get_unique_id()
	var held: int = Thing.number_of(arena.spa.held_by(id))
	if multiplayer.is_server():
		arena.spa.asks.append([id, verb, target, held])
	else:
		_ask.rpc_id(1, verb, target, held)


@rpc("any_peer", "call_remote", "reliable")
func _ask(verb: int, target: Vector2i, held: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or arena == null or arena.spa.person_with(id) == null:
		return
	var mine: int = _early.filter(func(one: Array) -> bool: return one[0] == id).size()
	if mine < MOST_ASKS:
		_early.append([id, verb, target, held])


## Manda a uma pessoa o spa de agora, com todo mundo no lugar. Vai com garantia e em
## ordem: chega antes do aviso de começo que quem hospeda manda em seguida.
func send_first(id: int, spa: Spa) -> void:
	var bytes: PackedByteArray = seal(spa.pack())
	for from: int in range(0, bytes.size(), PART):
		_receive_first.rpc_id(id, bytes.slice(from, from + PART))


@rpc("authority", "call_remote", "reliable")
func _receive_first(part: PackedByteArray) -> void:
	if _first.size() < MOST_PARTS * PART:
		_first.append_array(part)


## Põe em `spa` o estado que chegou por `send_first`. Falso se não era um estado.
func take_first(spa: Spa) -> bool:
	var state: Dictionary = open_state(_first)
	_first.clear()
	return spa.unpack(state)


## Depois da volta do relógio, quem pediu já andou até onde pediu.
func _release() -> void:
	if arena != null:
		arena.spa.asks.append_array(_early)
	_early.clear()


func _on_tick(_delta: float, tick: int) -> void:
	if arena == null or tick % EVERY != 0 or not multiplayer.is_server():
		return
	if multiplayer.get_peers().is_empty():
		return
	var bytes: PackedByteArray = close_state(arena.spa.pack())
	last_bytes = bytes.size()
	worst_bytes = maxi(worst_bytes, last_bytes)
	var count: int = ceili(float(bytes.size()) / PART)
	for index: int in count:
		_state.rpc(tick, index, count, bytes.slice(index * PART, (index + 1) * PART))


@rpc("authority", "call_remote", "unreliable")
func _state(tick: int, index: int, count: int, part: PackedByteArray) -> void:
	# Estado mais velho que o da tela é descartado.
	if arena == null or tick <= _shown or tick < _parts_of or count > MOST_PARTS:
		return
	if tick != _parts_of:
		_parts.clear()
		_parts_of = tick
	_parts[index] = part
	if _parts.size() < count:
		return
	var bytes: PackedByteArray = []
	for order: int in count:
		bytes.append_array(_parts.get(order, PackedByteArray()))
	_parts.clear()
	var state: Dictionary = open_state(bytes)
	if arena.spa.unpack(state, false):
		_shown = tick


## As pessoas ficam de fora: o andar delas já vai pela previsão do netfox.
static func close_state(state: Dictionary) -> PackedByteArray:
	state.erase("people")
	return seal(state)


static func seal(state: Dictionary) -> PackedByteArray:
	return var_to_bytes(state).compress(FileAccess.COMPRESSION_GZIP)


## Vazio se não for um estado. `bytes_to_var` não lê objeto da Godot.
static func open_state(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty():
		return {}
	var plain: PackedByteArray = bytes.decompress_dynamic(MOST_BYTES, FileAccess.COMPRESSION_GZIP)
	if plain.is_empty():
		return {}
	var state: Variant = bytes_to_var(plain)
	return state if state is Dictionary else {}
