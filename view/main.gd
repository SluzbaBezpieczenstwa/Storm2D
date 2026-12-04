extends Node2D
## Widok i napęd symulacji w grze.
## Cała logika jest w Sim; ten węzeł tylko odmierza ticki i rysuje stan.
##
## Sterowanie (tymczasowe, do testowania AI):
##   PPM    - wyślij operatora na kafelek
##   Spacja - pauza
##   1 / 2 / 3 - prędkość x1 / x2 / x4

@export_file("*.json") var map_path := "res://maps/test_01.json"
@export var sim_seed := 12345

const TILE := 24.0
const ORIGIN := Vector2(24, 24)

var sim: Sim
var paused := false
var time_scale := 1.0
var _acc := 0.0
var _alpha := 0.0
var _selected := 0


func _ready() -> void:
	var world := World.from_json_text(FileAccess.get_file_as_string(map_path))
	if world == null:
		push_error("Nie udało się wczytać mapy: %s" % map_path)
		return
	sim = Sim.create(world, sim_seed)
	position = ORIGIN


func _process(delta: float) -> void:
	if sim == null:
		return
	if not paused:
		_acc += delta * time_scale
	while _acc >= Sim.DT:
		sim.step()
		_acc -= Sim.DT
		_consume_events(sim.events)
	_alpha = _acc / Sim.DT
	queue_redraw()


## Zdarzenia z symulacji -> dźwięki, animacje, HUD. Na razie tylko log.
func _consume_events(events: Array[Dictionary]) -> void:
	for e in events:
		print("[tick %d] %s (jednostka %d)" % [e["tick"], e["type"], e["source"]])


func _unhandled_input(event: InputEvent) -> void:
	if sim == null:
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		var key := (event as InputEventKey).keycode
		if key == KEY_SPACE:
			paused = not paused
		elif key == KEY_1:
			time_scale = 1.0
		elif key == KEY_2:
			time_scale = 2.0
		elif key == KEY_3:
			time_scale = 4.0
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			var cell := Vector2i((get_local_mouse_position() / TILE).floor())
			sim.queue_command({"tick": sim.tick, "unit": _selected, "type": "move", "cell": cell})


func _draw() -> void:
	if sim == null:
		return
	var w := sim.world

	for y in w.height:
		for x in w.width:
			var c := Vector2i(x, y)
			var t := w.tile(c)
			var col := Color(0.12, 0.12, 0.13)
			if t == World.Tile.WALL:
				col = Color(0.28, 0.28, 0.32)
			elif t == World.Tile.WINDOW:
				col = Color(0.45, 0.65, 0.85)
			elif t == World.Tile.DOOR:
				var st := w.door_state(c)
				if st == World.DoorState.OPEN:
					col = Color(0.30, 0.22, 0.12)
				elif st == World.DoorState.LOCKED:
					col = Color(0.55, 0.15, 0.15)
				else:
					col = Color(0.65, 0.45, 0.20)
			draw_rect(Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)), col)

	if not w.goal.is_empty():
		var gc: Vector2i = w.goal["cell"]
		draw_rect(Rect2(Vector2(gc) * TILE, Vector2(TILE, TILE)), Color.GOLD, false, 2.0)

	for u in sim.units:
		var p: Vector2 = u.prev_pos.lerp(u.pos, _alpha) * TILE
		var col := Color(0.3, 0.6, 1.0)
		if u.faction == Unit.Faction.ENEMY:
			col = Color(0.3, 0.85, 0.4)
		elif u.faction == Unit.Faction.CIVILIAN:
			col = Color(0.9, 0.9, 0.9)

		if u.brain is PatrolFSM:
			var fsm := u.brain as PatrolFSM
			if fsm.state == PatrolFSM.State.ALARM:
				col = Color(1.0, 0.25, 0.2)
			_draw_cone(p, u.facing, PatrolFSM.VIEW_RANGE * TILE, PatrolFSM.FOV_DEG, col)

		if not u.alive:
			col = Color(0.4, 0.4, 0.4)
		draw_circle(p, TILE * 0.35, col)
		draw_line(p, p + u.facing * TILE * 0.5, Color.WHITE, 2.0)

	var status := "tick %d   %s   x%.0f" % [sim.tick, "PAUZA" if paused else "", time_scale]
	if sim.finished:
		status += "   KONIEC: %s" % sim.result
	draw_string(ThemeDB.fallback_font, Vector2(0, w.height * TILE + 18), status)


## Stożek widzenia (tylko podgląd; nie uwzględnia ścian, w przeciwieństwie do percepcji).
func _draw_cone(p: Vector2, facing: Vector2, radius: float, fov_deg: float, col: Color) -> void:
	var pts := PackedVector2Array([p])
	var half := deg_to_rad(fov_deg) * 0.5
	var steps := 12
	for i in steps + 1:
		var a := facing.angle() - half + (2.0 * half) * i / steps
		pts.append(p + Vector2.from_angle(a) * radius)
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.08))
