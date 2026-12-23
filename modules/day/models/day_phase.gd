class_name DayPhase
extends RefCounted
## Las partes del día y a cuántos minutos de amanecer (6:00) empieza cada una.

enum Kind { MORNING, AFTERNOON, DUSK, NIGHT }

const AFTERNOON_START := 7 * 60.0   # 13:00
const DUSK_START := 12 * 60.0       # 18:00
const NIGHT_START := 14 * 60.0      # 20:00


static func at(minutes_since_dawn: float) -> Kind:
	if minutes_since_dawn >= NIGHT_START:
		return Kind.NIGHT
	if minutes_since_dawn >= DUSK_START:
		return Kind.DUSK
	if minutes_since_dawn >= AFTERNOON_START:
		return Kind.AFTERNOON
	return Kind.MORNING
