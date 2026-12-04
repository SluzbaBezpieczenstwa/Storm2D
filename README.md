# Storm2D
#Tactical Shooter with a strathegic edge
Taktyczna gra 2D z widokiem z góry (połączenie Door Kickers i Intravenous), tworzona w Godot 4 w ramach dwóch prac inżynierskich:

- **4693**: proceduralne generowanie budynków (`gen/`),
- **4694**: AI postaci niezależnych (`sim/ai/`).

## Wymagania

- Godot 4.4 lub nowszy (wersja standardowa, GDScript)

## Uruchomienie

```bash
# pierwsze uruchomienie: import projektu (tworzy .godot/ i rejestr klas)
godot --headless --path . --import

# gra
godot --path .

# test determinizmu (kod wyjścia 0 = OK)
godot --headless --path . --script res://tests/test_determinism.gd

# benchmark: wszystkie mapy z maps/ x 20 seedów -> CSV
godot --headless --path . --script res://bench/run_bench.gd -- --seeds=20 --out=bench_out.csv
```

Sterowanie (tymczasowe): **PPM** wysyła operatora na kafelek, **Spacja** to pauza, **1/2/3** zmieniają prędkość.

## Struktura

```
sim/       model gry: tylko RefCounted, zero węzłów (wspólne)
  ai/      percepcja, FSM, później BT, Utility AI, blackboard (4694)
view/      węzły: rysowanie, dźwięk, HUD, wejście (wspólne)
gen/       generator budynków (4693)
bench/     benchmark headless i bot-gracz
tests/     testy uruchamiane headless
maps/      mapy w formacie JSON
docs/      architektura i format mapy
```

## Zasady

Przed pierwszym commitem w `sim/` przeczytaj [docs/architektura.md](docs/architektura.md). Format map opisuje [docs/format_mapy.md](docs/format_mapy.md).

Zmiany w `sim/sim.gd`, `sim/world.gd` i `sim/unit.gd` to wspólny rdzeń, więc przechodzą przez obie osoby (pull request z review).
