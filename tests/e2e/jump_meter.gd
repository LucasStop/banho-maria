class_name JumpMeter
extends RefCounted

## Procura salto visível: quanto cada pessoa desenhada andou além do que as regras
## permitem (ADR 0002: até 0,5 m). Chame `sample` uma vez por quadro, depois do
## desenho.
##
## A interpolação espalha o salto de um passo de rede por vários quadros, então a
## conta é feita numa janela de `WINDOW`, não de um quadro ao outro.

const TOLERANCE: float = 0.5
## Cabe um passo de rede inteiro (33 ms).
const WINDOW: float = 0.05
## O desenho anda um passo atrás do estado: a velocidade da corrida ainda vale.
const LIMIT_MEMORY: float = 0.1

## Falso mede o estado da rede antes da suavização, só para relatar.
var drawn: bool = true
## Maior excesso visto, em metros.
var worst: float = 0.0
var jumps: Array[String] = []

var _trails: Dictionary[String, Array] = {}
var _dashed: Dictionary[String, float] = {}


func sample(arena: Arena, delta: float) -> void:
	var balance: Balance = arena.spa.balance
	for player: Player in arena.players:
		var person: Person = player.person
		var key: String = "pessoa %s" % player.name
		var fast: float = maxf(0.0, _dashed.get(key, 0.0) - delta)
		if person.dash_for > 0.0 or person.speed.length() > balance.walk_speed + 0.1:
			fast = LIMIT_MEMORY
		_dashed[key] = fast
		var at: Vector2 = Vector2(player.position.x, player.position.z)
		var limit: float = balance.dash_speed if fast > 0.0 else balance.walk_speed
		track(key, at if drawn else person.pos, delta, limit)


## `limit` é o máximo por segundo.
func track(key: String, pos: Vector2, delta: float, limit: float) -> void:
	# Cada ponto: posição, idade e quanto dava para andar desde então.
	var trail: Array = _trails.get(key, [])
	var excess: float = -INF
	for point: Array in trail:
		point[1] += delta
		point[2] += limit * delta
		excess = maxf(excess, pos.distance_to(point[0]) - point[2])
	worst = maxf(worst, excess)
	if excess > TOLERANCE:
		jumps.append("%s %.2f m além, em %s" % [key, excess, pos])
		trail.clear()
	trail = trail.filter(func(point: Array) -> bool: return point[1] < WINDOW - 0.001)
	trail.append([pos, 0.0, 0.0])
	_trails[key] = trail
