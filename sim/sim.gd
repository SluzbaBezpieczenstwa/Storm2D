class_name Sim
extends RefCounted
## Model gry: cała logika, bez węzłów i bez zegara klatek.
##
## Ta sama klasa napędza grę (view/main.gd wywołuje step() 20 razy na sekundę)
## i benchmark (bench/run_bench.gd wywołuje step() w pętli najszybciej, jak się da).
## Zasady: docs/architektura.md.

const TICK_RATE := 20
const DT := 1.0 / TICK_RATE
const AI_EVERY_N_TICKS := 2           # decyzje AI z częstotliwością 10 Hz

var world: World
var units: Array[Unit] = []
var tick := 0
var root_seed := 0
var finished := false
var result := ""                      # "", "success"
var events: Array[Dictionary] = []    # zdarzenia z ostatniego ticka (dla widoku i słuchu AI)
var command_log: Array[Dictionary] = []   # wykonane komendy; seed + log = powtórka misji
var _commands: Array[Dictionary] = []


static func create(p_world: World, p_seed: int) -> Sim:
	var s := Sim.new()
	s.world = p_world
	s.root_seed = p_seed
	s._spawn_units()
	return s


func _spawn_units() -> void:
	for sp in world.spawns:
		var u := Unit.new()
		u.id = units.size()
		var start_cell: Vector2i = sp["cell"]
		u.pos = Unit.cell_center(start_cell)
		u.prev_pos = u.pos
		u.rng = SimRng.make(root_seed, "unit", u.id)
		u.kind = sp["kind"]
		var t: String = sp["type"]
		if t == "operator":
			u.faction = Unit.Faction.OPERATOR
			u.speed = 3.5
		elif t == "enemy":
			u.faction = Unit.Faction.ENEMY
			u.speed = 2.0
			var b := PatrolFSM.new()
			b.waypoints.assign(sp["patrol"])
			if b.waypoints.is_empty():
				b.waypoints.append(start_cell)   # wartownik: jeden punkt
			u.brain = b
		else:
			u.faction = Unit.Faction.CIVILIAN
			u.speed = 2.0
		units.append(u)


## Komenda od gracza lub bota, np.
## {"tick": 120, "unit": 0, "type": "move", "cell": Vector2i(4, 2)}
func queue_command(cmd: Dictionary) -> void:
	_commands.append(cmd)


func get_unit(id: int) -> Unit:
	if id < 0 or id >= units.size():
		return null
	return units[id]


func emit_event(type: String, source_id: int, cell: Vector2i, extra: Dictionary = {}) -> void:
	var e := {"type": type, "tick": tick, "source": source_id, "cell": cell}
	e.merge(extra)
	events.append(e)


## Jeden krok symulacji. Kolejność jest stała:
## komendy -> percepcja -> decyzje -> wykonanie intencji -> ruch -> koniec misji.
func step() -> void:
	if finished:
		return
	events.clear()
	for u in units:
		u.prev_pos = u.pos

	_apply_commands()

	# NPC myślą co AI_EVERY_N_TICKS ticków, rozłożeni po id, żeby nie myśleć naraz.
	var thinking: Array[Unit] = []
	for u in units:
		if u.alive and u.brain != null and u.id % AI_EVERY_N_TICKS == tick % AI_EVERY_N_TICKS:
			thinking.append(u)

	for u in thinking:
		u.brain.perceive(self, u)

	var intents: Array[Dictionary] = []
	for u in thinking:
		intents.append(u.brain.decide(self, u))

	for i in thinking.size():
		_apply_intent(thinking[i], intents[i])

	_move_units()
	tick += 1
	_check_end()


func _apply_commands() -> void:
	var rest: Array[Dictionary] = []
	for c in _commands:
		if int(c.get("tick", tick)) <= tick:
			_apply_command(c)
		else:
			rest.append(c)
	_commands = rest


func _apply_command(c: Dictionary) -> void:
	var u := get_unit(int(c.get("unit", -1)))
	if u == null or not u.alive:
		return
	var logged := c.duplicate()
	logged["tick"] = tick
	command_log.append(logged)
	if c.get("type", "") == "move":
		_set_move_target(u, c["cell"])


func _apply_intent(u: Unit, intent: Dictionary) -> void:
	var t: String = intent.get("type", "")
	if t == "move_to":
		_set_move_target(u, intent["cell"])
	elif t == "stop":
		u.path.clear()
		u.move_target = u.cell()


func _set_move_target(u: Unit, cell: Vector2i) -> void:
	if cell == u.move_target and (not u.path.is_empty() or u.cell() == cell):
		return   # już tam idzie albo już jest
	u.move_target = cell
	u.path = GridPath.find_path(world, u.cell(), cell)


## Ruch po ścieżkach. Wejście w zamknięte drzwi najpierw je otwiera (zajmuje resztę ticka).
## TODO: kolizje między jednostkami, wyważanie drzwi zamkniętych na klucz.
func _move_units() -> void:
	for u in units:
		if not u.alive:
			continue
		var budget: float = u.speed * DT
		while budget > 0.0 and not u.path.is_empty():
			var next_cell: Vector2i = u.path[0]
			var di := world.door_index(next_cell)
			if di >= 0:
				var door: Dictionary = world.doors[di]
				if door["state"] == World.DoorState.CLOSED:
					door["state"] = World.DoorState.OPEN
					emit_event("door_open", u.id, next_cell)
					break
			if not world.is_walkable(next_cell):
				u.path.clear()
				break
			var target := Unit.cell_center(next_cell)
			var to: Vector2 = target - u.pos
			var dist := to.length()
			if dist > 0.0001:
				u.facing = to / dist
			if dist <= budget:
				u.pos = target
				budget -= dist
				u.path.pop_front()
			else:
				u.pos += to / dist * budget
				budget = 0.0


func _check_end() -> void:
	if world.goal.is_empty():
		return
	var goal_cell: Vector2i = world.goal["cell"]
	for u in units:
		if u.alive and u.faction == Unit.Faction.OPERATOR and u.cell() == goal_cell and u.path.is_empty():
			finished = true
			result = "success"
			emit_event("mission_success", u.id, goal_cell)
			return


## Hash całego stanu; dwa przebiegi z tym samym seedem i komendami
## muszą dać ten sam wynik (tests/test_determinism.gd).
func state_hash() -> int:
	var parts: Array = [tick, finished, result]
	for u in units:
		var brain_state := ""
		if u.brain != null:
			brain_state = u.brain.debug_state()
		parts.append([u.id, u.alive, u.pos, u.facing, u.path.size(), brain_state])
	for d in world.doors:
		parts.append(d["state"])
	return hash(parts)
