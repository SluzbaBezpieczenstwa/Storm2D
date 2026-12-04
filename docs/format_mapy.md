# Format mapy (wersja 1)

> Propozycja do uzgodnienia. Generator zapisuje, gra i AI czytają. Każda niezgodna zmiana podnosi `format_version`.

Przykład: [`maps/test_01.json`](../maps/test_01.json).

## Pola

| Pole | Typ | Opis |
|---|---|---|
| `format_version` | int | Obecnie `1`. Gra odrzuca mapy z inną wersją. |
| `name` | string | Nazwa mapy. |
| `tiles` | string[] | Wiersze siatki, wszystkie tej samej długości. `#` ściana, `.` podłoga, `W` okno, `D` drzwi. |
| `room_grid` | int[][] | Id pokoju dla każdego kafelka; `-1` dla ścian, okien i drzwi. |
| `doors` | object[] | `{id, cell: [x, y], state, rooms: [a, b]}`, gdzie `state` to `open`, `closed` albo `locked`. Drzwi są krawędziami grafu pokoi. |
| `spawns` | object[] | `{type, kind, cell, patrol?}`. `type`: `operator`, `enemy`, `civilian`, `hostage`. `kind`: np. `patrol`, `sentry`. `patrol`: lista punktów `[x, y]`. |
| `cover_hints` | object[] | Podpowiedzi osłon z prefabów (opcjonalne). Wybór i rezerwację osłon robi AI. |
| `goal` | object | `{type, cell}`, np. zakładnik do uwolnienia. |

## Ustalenia

- **Okna:** widać przez nie, nie da się przez nie przejść. Wejście do budynku tylko przez drzwi.
- **Drzwi zamknięte na klucz:** można je wyważyć (akcja trwa i generuje głośne zdarzenie dźwiękowe). Walidacja osiągalności w generatorze traktuje je jako przejście z kosztem. W szkielecie wyważanie nie jest jeszcze zaimplementowane, więc na razie blokują ruch.
- **Współrzędne:** `x` rośnie w prawo, `y` w dół, `[0, 0]` to lewy górny róg.
