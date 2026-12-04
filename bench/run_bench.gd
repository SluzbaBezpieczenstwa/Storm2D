extends SceneTree
## Benchmark headless: każda mapa z maps/ x N seedów, wynik do CSV.
##
##   godot --headless --path . --script res://bench/run_bench.gd -- --seeds=20 --out=bench_out.csv
##
## Domyślnie: 10 seedów, plik user://bench.csv.

const MAPS_DIR := "res://maps"
const MAX_TICKS := Sim.TICK_RATE * 180    # 3 minuty czasu gry


func _initialize() -> void:
	var seeds := 10
	var out_path := "user://bench.csv"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.get_slice("=", 1))
		elif a.begins_with("--out="):
			out_path = a.get_slice("=", 1)

	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		printerr("Nie mogę otworzyć %s" % out_path)
		quit(1)
		return
	f.store_line("map,seed,ticks,result,alarms,first_alarm_tick,usec")

	var maps: Array = Array(DirAccess.get_files_at(MAPS_DIR))
	maps.sort()
	var runs := 0
	for file_name in maps:
		if not str(file_name).ends_with(".json"):
			continue
		var text := FileAccess.get_file_as_string(MAPS_DIR + "/" + str(file_name))
		for s in seeds:
			var world := World.from_json_text(text)
			if world == null:
				continue
			f.store_line(_run_one(str(file_name), world, s))
			runs += 1

	f.close()
	print("Benchmark: %d przebiegów -> %s" % [runs, ProjectSettings.globalize_path(out_path)])
	quit(0)


func _run_one(map_name: String, world: World, p_seed: int) -> String:
	var sim := Sim.create(world, p_seed)
	var bot := ScriptedBot.new()
	var alarms := 0
	var first_alarm := -1
	var t0 := Time.get_ticks_usec()   # pomiar czasu tylko tutaj, nigdy w sim/
	while not sim.finished and sim.tick < MAX_TICKS:
		bot.update(sim)
		sim.step()
		for e in sim.events:
			if e["type"] == "ai_alarm":
				alarms += 1
				if first_alarm < 0:
					first_alarm = int(e["tick"])
	var usec := Time.get_ticks_usec() - t0
	var res: String = sim.result if sim.finished else "timeout"
	return "%s,%d,%d,%s,%d,%d,%d" % [map_name, p_seed, sim.tick, res, alarms, first_alarm, usec]
