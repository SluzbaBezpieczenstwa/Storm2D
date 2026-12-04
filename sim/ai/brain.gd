class_name Brain
extends RefCounted
## Bazowa klasa „mózgu” NPC.
##
## Sim wywołuje metody w dwóch fazach, najpierw dla wszystkich NPC:
##   1. perceive() - tylko czyta świat i aktualizuje wiedzę NPC,
##   2. decide()   - zwraca intencję; NIE zmienia świata.
## Intencje wykonuje Sim w fazie 3, więc wynik nie zależy od kolejności NPC.
##
## Intencje (Dictionary):
##   {}                                  - kontynuuj to, co robisz
##   {"type": "move_to", "cell": Vector2i}
##   {"type": "stop"}


func perceive(_sim: Sim, _unit: Unit) -> void:
	pass


func decide(_sim: Sim, _unit: Unit) -> Dictionary:
	return {}


## Krótka nazwa stanu do debugowania, widoku i hasha stanu.
func debug_state() -> String:
	return ""
