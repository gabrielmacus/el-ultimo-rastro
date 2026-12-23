class_name ItemText
extends RefCounted
## Escribe para qué sirve algo que se lleva, a partir de su ficha.


static func effect(item: ResourceType) -> String:
	var parts: Array[String] = []
	if item.energy_when_used > 0:
		parts.append("+%d de energía" % item.energy_when_used)
	if item.health_when_used > 0:
		parts.append("+%d de vida" % item.health_when_used)
	if item.cures_infection:
		parts.append("Saca una raíz de la planta, con su carta, y devuelve %d de vida máxima" % ListenHandler.HEALTH_COST)
	return "\n".join(parts)


static func can_be_used(item: ResourceType) -> bool:
	return effect(item) != ""


## Por qué ahora no.
static func why_not(item: ResourceType) -> String:
	if item.cures_infection:
		return "No tenés raíces"
	return "Ya tenés la vida completa" if item.health_when_used > 0 else "Ya tenés toda la energía"
