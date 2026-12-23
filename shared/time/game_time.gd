class_name GameTime
extends RefCounted
## Escribe los minutos del juego como se leen en pantalla.


## 90 → "1 h 30"
static func duration(minutes: int) -> String:
	if minutes < 60:
		return "%d min" % minutes
	return "%d h" % (minutes / 60) if minutes % 60 == 0 else "%d h %d" % [minutes / 60, minutes % 60]
