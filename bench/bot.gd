class_name ScriptedBot
extends RefCounted
## Skryptowany bot-gracz: wydaje komendy tak jak gracz, przez sim.queue_command().
## Na razie najprostszy wariant: wszyscy operatorzy idą do celu misji.
## Wspólne narzędzie obu prac: testuje AI przeciwników (4694)
## i ocenia trudność wygenerowanych budynków (4693).
##
## TODO: omijanie wykrytych wrogów, czekanie na drzwiach, warianty strategii.

var _sent := false


func update(sim: Sim) -> void:
	if _sent or sim.world.goal.is_empty():
		return
	var goal_cell: Vector2i = sim.world.goal["cell"]
	for u in sim.units:
		if u.alive and u.faction == Unit.Faction.OPERATOR:
			sim.queue_command({"tick": sim.tick, "unit": u.id, "type": "move", "cell": goal_cell})
	_sent = true
