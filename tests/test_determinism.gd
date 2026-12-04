extends SceneTree
## Test determinizmu: ta sama mapa, ten sam seed i te same komendy
## muszą dać identyczny stan po N tickach.
##
##   godot --headless --path . --script res://tests/test_determinism.gd
##
## Kod wyjścia 0 = OK, 1 = błąd. Jeśli test pada, ktoś w sim/ użył
## globalnego randf(), czasu systemowego, fizyki albo węzłów.

const MAPS := ["res://maps/test_01.json"]
const TICKS := 2000
const SEED := 42


func _initialize() -> void:
	var ok := true
	for map_path in MAPS:
		var a := _run(map_path, SEED)
		var b := _run(map_path, SEED)
		if a != b:
			printerr("FAIL %s: hash %d != %d" % [map_path, a, b])
			ok = false
		else:
			print("OK   %s: hash %d" % [map_path, a])
	quit(0 if ok else 1)


func _run(map_path: String, p_seed: int) -> int:
	var world := World.from_json_text(FileAccess.get_file_as_string(map_path))
	if world == null:
		return -1
	var sim := Sim.create(world, p_seed)
	var bot := ScriptedBot.new()
	for i in TICKS:
		bot.update(sim)
		sim.step()
	return sim.state_hash()
