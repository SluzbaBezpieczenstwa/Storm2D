class_name GridPath
extends RefCounted
## A* po siatce kafelków (4 kierunki), deterministyczny:
## remisy rozstrzygane po h, a potem po kolejności dodania.
## TODO: 8 kierunków bez ścinania rogów, graf pokoi do planowania zgrubnego.

const DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]


## Zwraca listę kafelków od pierwszego kroku do celu (bez startu).
## Pusta lista = brak ścieżki albo start == cel.
static func find_path(world: World, start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if start == goal or not world.is_walkable(goal):
		return result

	var g := {start: 0.0}
	var came := {}
	var closed := {}
	var order := 0
	var heap := _Heap.new()
	var h0 := _h(start, goal)
	heap.push([h0, h0, order, start])

	while not heap.is_empty():
		var item: Array = heap.pop()
		var cur: Vector2i = item[3]
		if closed.has(cur):
			continue
		if cur == goal:
			var c: Vector2i = cur
			while c != start:
				result.append(c)
				c = came[c]
			result.reverse()
			return result
		closed[cur] = true
		var cur_g: float = g[cur]
		for d in DIRS:
			var nb: Vector2i = cur + d
			if closed.has(nb) or not world.is_walkable(nb):
				continue
			var ng: float = cur_g + world.move_cost(nb)
			var old_g: float = g.get(nb, INF)
			if ng < old_g:
				g[nb] = ng
				came[nb] = cur
				order += 1
				var h := _h(nb, goal)
				heap.push([ng + h, h, order, nb])
	return result


static func _h(a: Vector2i, b: Vector2i) -> float:
	return float(absi(a.x - b.x) + absi(a.y - b.y))


## Kopiec binarny; element: [f, h, kolejność, kafelek].
class _Heap:
	var items: Array = []

	func is_empty() -> bool:
		return items.is_empty()

	func push(item: Array) -> void:
		items.append(item)
		var i := items.size() - 1
		while i > 0:
			var p := (i - 1) >> 1
			if not _less(items[i], items[p]):
				break
			_swap(i, p)
			i = p

	func pop() -> Array:
		var top: Array = items[0]
		var last: Array = items.pop_back()
		if not items.is_empty():
			items[0] = last
			var i := 0
			var n := items.size()
			while true:
				var l := 2 * i + 1
				var r := l + 1
				var m := i
				if l < n and _less(items[l], items[m]):
					m = l
				if r < n and _less(items[r], items[m]):
					m = r
				if m == i:
					break
				_swap(i, m)
				i = m
		return top

	func _swap(a: int, b: int) -> void:
		var t: Array = items[a]
		items[a] = items[b]
		items[b] = t

	func _less(a: Array, b: Array) -> bool:
		if a[0] != b[0]:
			return a[0] < b[0]
		if a[1] != b[1]:
			return a[1] < b[1]
		return a[2] < b[2]
