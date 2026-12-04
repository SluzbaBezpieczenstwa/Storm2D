class_name World
extends RefCounted
## Stan mapy: siatka kafelków, drzwi, pokoje, punkty startowe i cel.
## Wczytywany z JSON-a generatora (format opisany w docs/format_mapy.md).

const FORMAT_VERSION := 1

enum Tile { FLOOR, WALL, WINDOW, DOOR }
enum DoorState { OPEN, CLOSED, LOCKED }

var width := 0
var height := 0
var tiles := PackedByteArray()
var room_grid := PackedInt32Array()   # id pokoju dla każdego kafelka, -1 = brak
var doors: Array[Dictionary] = []     # {id, cell: Vector2i, state: DoorState, rooms: Array}
var door_at := {}                     # Vector2i -> indeks w doors
var spawns: Array[Dictionary] = []    # {type, kind, cell: Vector2i, patrol: Array[Vector2i]}
var goal := {}                        # {type, cell: Vector2i} lub pusty


static func from_json_text(text: String) -> World:
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Mapa: niepoprawny JSON")
		return null
	return from_dict(data)


static func from_dict(d: Dictionary) -> World:
	var version := int(d.get("format_version", -1))
	if version != FORMAT_VERSION:
		push_error("Mapa: format_version %d, oczekiwano %d" % [version, FORMAT_VERSION])
		return null

	var w := World.new()
	var rows: Array = d["tiles"]
	w.height = rows.size()
	w.width = str(rows[0]).length()
	w.tiles.resize(w.width * w.height)
	w.room_grid.resize(w.width * w.height)
	w.room_grid.fill(-1)

	for y in w.height:
		var row: String = rows[y]
		for x in w.width:
			var ch: String = row[x]
			var t: int = Tile.FLOOR
			if ch == "#":
				t = Tile.WALL
			elif ch == "W":
				t = Tile.WINDOW
			elif ch == "D":
				t = Tile.DOOR
			w.tiles[y * w.width + x] = t

	if d.has("room_grid"):
		var rg: Array = d["room_grid"]
		for y in w.height:
			var r: Array = rg[y]
			for x in w.width:
				w.room_grid[y * w.width + x] = int(r[x])

	for dd in d.get("doors", []):
		var door: Dictionary = dd
		var cell := _vec(door["cell"])
		var state_name := str(door.get("state", "closed"))
		var st: int = DoorState.CLOSED
		if state_name == "open":
			st = DoorState.OPEN
		elif state_name == "locked":
			st = DoorState.LOCKED
		w._add_door(int(door.get("id", w.doors.size())), cell, st, door.get("rooms", []))

	# Kafelek 'D' bez wpisu w "doors" traktujemy jak zwykłe zamknięte drzwi.
	for y in w.height:
		for x in w.width:
			var c := Vector2i(x, y)
			if w.tile(c) == Tile.DOOR and not w.door_at.has(c):
				w._add_door(w.doors.size(), c, DoorState.CLOSED, [])

	for s in d.get("spawns", []):
		var sp: Dictionary = s
		var pts: Array[Vector2i] = []
		for p in sp.get("patrol", []):
			pts.append(_vec(p))
		w.spawns.append({
			"type": str(sp.get("type", "")),
			"kind": str(sp.get("kind", "")),
			"cell": _vec(sp["cell"]),
			"patrol": pts,
		})

	if d.has("goal"):
		var g: Dictionary = d["goal"]
		w.goal = {"type": str(g.get("type", "")), "cell": _vec(g["cell"])}

	return w


static func _vec(a) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))


func _add_door(id: int, cell: Vector2i, state: int, rooms: Array) -> void:
	door_at[cell] = doors.size()
	doors.append({"id": id, "cell": cell, "state": state, "rooms": rooms})


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height


func tile(c: Vector2i) -> int:
	if not in_bounds(c):
		return Tile.WALL
	return tiles[c.y * width + c.x]


func door_index(c: Vector2i) -> int:
	return door_at.get(c, -1)


func door_state(c: Vector2i) -> int:
	var i := door_index(c)
	if i < 0:
		return -1
	return doors[i]["state"]


func room_of(c: Vector2i) -> int:
	if not in_bounds(c):
		return -1
	return room_grid[c.y * width + c.x]


## Czy da się wejść na kafelek. Drzwi zamknięte na klucz blokują
## (wyważanie dojdzie później jako osobna akcja).
func is_walkable(c: Vector2i) -> bool:
	var t := tile(c)
	if t == Tile.FLOOR:
		return true
	if t == Tile.DOOR:
		return door_state(c) != DoorState.LOCKED
	return false


## Czy kafelek zasłania widok. Okna nie zasłaniają, zamknięte drzwi tak.
## TODO: dym (granaty) jako dodatkowa warstwa blokująca.
func blocks_sight(c: Vector2i) -> bool:
	var t := tile(c)
	if t == Tile.WALL:
		return true
	if t == Tile.DOOR:
		return door_state(c) != DoorState.OPEN
	return false


## Koszt wejścia na kafelek dla A*. Zamknięte drzwi kosztują więcej (otwieranie).
func move_cost(c: Vector2i) -> float:
	if door_state(c) == DoorState.CLOSED:
		return 2.0
	return 1.0
