class_name PatrolFSM
extends Brain
## M1: przeciwnik z FSM spokój -> alarm.
##   CALM  - chodzi po punktach patrolu (jeden punkt = wartownik),
##   ALARM - idzie do ostatniej znanej pozycji operatora; po ALARM_GIVE_UP_TICKS
##           bez kontaktu wraca do patrolu.
## TODO M2: stany podejrzenie / walka / szukanie, słuch, strzelanie.

enum State { CALM, ALARM }

const VIEW_RANGE := 8.0                      # w kafelkach
const FOV_DEG := 100.0
const ALARM_GIVE_UP_TICKS := 20 * 8         # 8 s przy Sim.TICK_RATE = 20

var state: int = State.CALM
var waypoints: Array[Vector2i] = []
var wp_index := 0
var last_known := Vector2i(-1, -1)
var last_seen_tick := -1
var _sees_target := false


func perceive(sim: Sim, unit: Unit) -> void:
	_sees_target = false
	for other in sim.units:
		var o: Unit = other
		if not o.alive or o.faction != Unit.Faction.OPERATOR:
			continue
		if Perception.can_see(sim.world, unit, o, VIEW_RANGE, FOV_DEG):
			_sees_target = true
			last_known = o.cell()
			last_seen_tick = sim.tick
			break  # TODO: wybór celu (Utility AI)


func decide(sim: Sim, unit: Unit) -> Dictionary:
	if state == State.CALM:
		if _sees_target:
			state = State.ALARM
			sim.emit_event("ai_alarm", unit.id, unit.cell())
			return {"type": "move_to", "cell": last_known}
		return _patrol(unit)

	# State.ALARM
	if sim.tick - last_seen_tick > ALARM_GIVE_UP_TICKS:
		state = State.CALM
		sim.emit_event("ai_calm", unit.id, unit.cell())
		return _patrol(unit)
	return {"type": "move_to", "cell": last_known}


func _patrol(unit: Unit) -> Dictionary:
	if waypoints.is_empty():
		return {"type": "stop"}
	if unit.cell() == waypoints[wp_index] and unit.path.is_empty():
		wp_index = (wp_index + 1) % waypoints.size()
	return {"type": "move_to", "cell": waypoints[wp_index]}


func debug_state() -> String:
	return "ALARM" if state == State.ALARM else "CALM"
