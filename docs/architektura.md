# Architektura

## Model i widok

Gra jest podzielona na **model** (`sim/`) i **widok** (`view/`).

- Model zawiera całą logikę: mapę, jednostki, ruch, drzwi, strzały, dym i AI. Składa się wyłącznie ze zwykłych klas (`RefCounted`) i jest przesuwany stałym krokiem przez `Sim.step()`.
- Widok tylko rysuje stan modelu, odtwarza dźwięki i przekazuje polecenia gracza jako komendy.

Gra i benchmark używają tego samego modelu. W grze `view/main.gd` wywołuje `step()` 20 razy na sekundę czasu gry, a benchmark wywołuje go w pętli najszybciej, jak się da.

## Zasady modelu (`sim/`)

1. **Czas w tickach.** Symulacja chodzi z częstotliwością 20 Hz (`Sim.TICK_RATE`). Timery (przeładowanie, wyważanie, dym) liczą ticki, nie sekundy. AI podejmuje decyzje co 2. tick, z przesunięciem zależnym od `id` jednostki.
2. **Stała kolejność w ticku:** komendy → percepcja → decyzje AI → wykonanie intencji → ruch → sprawdzenie końca misji. Decyzje są zbierane dla wszystkich NPC, zanim którakolwiek zostanie wykonana, więc wynik nie zależy od kolejności na liście.
3. **Bez fizyki i węzłów Godota.** Ruch i kolizje działają na siatce. Linia wzroku to własny Bresenham, sprawdzany w obu kierunkach, żeby był symetryczny. Strzały to hitscan.
4. **Zakazane w `sim/`:** `extends Node`, globalne `randf()`/`randi()`, `Time.*`, `await`, sygnały do widoku i wszystko z drzewa sceny.
5. **Losowość tylko z własnych strumieni.** Strumienie są wyprowadzane z jednego seeda przez `SimRng.make(seed, tag, id)`. Każdy podsystem i każda jednostka ma swój strumień, więc dodatkowe losowanie w jednym miejscu nie przesuwa pozostałych.

## Zdarzenia

Model zapisuje zdarzenia ostatniego ticka w `sim.events`, np. `door_open`, `ai_alarm`, później `shot`, `reload`, `breach`. Z tej samej listy korzysta widok (dźwięk, animacja) i słuch AI. Dźwięk kończącego się magazynka to jedno zdarzenie, które słyszy i gracz, i przeciwnicy.

## Komendy i powtórki

Gracz i bot sterują operatorami wyłącznie przez `sim.queue_command()`. Wykonane komendy trafiają do `sim.command_log`, więc seed i log komend odtwarzają misję co do ticka. Przydaje się to do debugowania i pokazywania sytuacji w pracy pisemnej.

## AI (`sim/ai/`)

Każdy NPC ma obiekt `Brain` z dwiema metodami:

- `perceive(sim, unit)`: tylko czyta świat,
- `decide(sim, unit) -> Dictionary`: zwraca intencję i nie zmienia świata.

Plan warstw: percepcja → FSM poziomu alarmu → Behavior Tree wewnątrz stanu → Utility AI do wyborów z punktacją → blackboard grupy.

## Determinizm

`tests/test_determinism.gd` uruchamia tę samą mapę z tym samym seedem dwa razy i porównuje `Sim.state_hash()`. Test ma przechodzić przed każdym mergem.

## Podział odpowiedzialności

| Obszar | Kto |
|---|---|
| `sim/sim.gd`, `sim/world.gd`, `sim/unit.gd`, `view/` | wspólne |
| `sim/ai/`, `sim/los.gd`, `sim/path.gd`, `bench/bot.gd` | AI (4694) |
| `gen/`, wczytywanie JSON w `world.gd` | generator (4693) |
