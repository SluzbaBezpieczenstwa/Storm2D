class_name LOS
extends RefCounted
## Linia wzroku po siatce (Bresenham), bez fizyki Godota.
##
## Zwykły Bresenham nie jest symetryczny: A może widzieć B, a B nie widzieć A.
## Dlatego sprawdzamy linię w obu kierunkach i wymagamy, żeby obie były czyste.
## Kafelki startowy i docelowy nie są sprawdzane.


static func has_los(world: World, a: Vector2i, b: Vector2i) -> bool:
	return _line_clear(world, a, b) and _line_clear(world, b, a)


static func _line_clear(world: World, a: Vector2i, b: Vector2i) -> bool:
	var x := a.x
	var y := a.y
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var err := dx + dy
	while x != b.x or y != b.y:
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x += sx
		if e2 <= dx:
			err += dx
			y += sy
		if (x != b.x or y != b.y) and world.blocks_sight(Vector2i(x, y)):
			return false
	return true
