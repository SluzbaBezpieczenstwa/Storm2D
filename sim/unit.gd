class_name Unit
extends RefCounted
## Jednostka w symulacji: operator, przeciwnik albo cywil.
## Pozycja w jednostkach kafelków; środek kafelka (x, y) to (x + 0.5, y + 0.5).

enum Faction { OPERATOR, ENEMY, CIVILIAN }

var id := 0
var faction: int = Faction.ENEMY
var kind := ""                       # np. "patrol", "sentry", "hostage"
var alive := true                    # gra "lethal": żyje albo nie żyje
var pos := Vector2.ZERO
var prev_pos := Vector2.ZERO         # pozycja z poprzedniego ticka (do interpolacji w widoku)
var facing := Vector2.RIGHT
var speed := 2.0                     # kafelki na sekundę
var path: Array[Vector2i] = []
var move_target := Vector2i(-1, -1)
var brain: Brain = null              # null = brak AI (np. operator sterowany przez gracza)
var rng: RandomNumberGenerator


func cell() -> Vector2i:
	return Vector2i(floori(pos.x), floori(pos.y))


static func cell_center(c: Vector2i) -> Vector2:
	return Vector2(c) + Vector2(0.5, 0.5)
