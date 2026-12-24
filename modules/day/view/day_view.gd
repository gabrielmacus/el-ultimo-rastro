class_name DayView
extends Label
## Qué día es, la hora y qué parte del día corre.

const NAMES: Dictionary[DayPhase.Kind, String] = {
	DayPhase.Kind.MORNING: "mañana",
	DayPhase.Kind.AFTERNOON: "tarde",
	DayPhase.Kind.DUSK: "está atardeciendo",
	DayPhase.Kind.NIGHT: "noche",
}
const STEP := 5   # el reloj se muestra de a cinco minutos

@export var daylight: DaylightView


func _process(_delta: float) -> void:
	var day := daylight.shown
	var clock := floori(day.minutes_since_dawn() / STEP) * STEP + DayData.DAWN_HOUR * 60
	text = "Día %d · %02d:%02d · %s" % [day.number(), clock / 60 % 24, clock % 60, NAMES[day.phase()]]
