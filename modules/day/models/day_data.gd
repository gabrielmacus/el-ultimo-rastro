class_name DayData
extends RefCounted
## El reloj del juego: minutos desde el amanecer del día 1. Hay uno solo para todo el grupo.

const MINUTES_PER_DAY := 24 * 60.0
const DAWN_HOUR := 6

var minutes := 0.0


## Qué día es. Empieza al amanecer, no a medianoche.
func number() -> int:
	return floori(minutes / MINUTES_PER_DAY) + 1


func minutes_since_dawn() -> float:
	return fmod(minutes, MINUTES_PER_DAY)


func phase() -> DayPhase.Kind:
	return DayPhase.at(minutes_since_dawn())


func start_next() -> void:
	minutes = number() * MINUTES_PER_DAY
