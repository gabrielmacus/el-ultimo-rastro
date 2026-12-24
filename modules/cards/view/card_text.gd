class_name CardText
extends RefCounted
## Escribe lo que hace una carta a partir de su ficha. No nombra animales: habla de gestos.

const WHEN: Dictionary[Gesture.Kind, String] = {
	Gesture.Kind.STRIKE: "Si va a golpear",
	Gesture.Kind.LEAP: "Si va a saltar",
	Gesture.Kind.CIRCLE: "Si te rodea",
	Gesture.Kind.ROAR: "Si va a rugir",
}


## Lo que hace siempre. Gastada, pega menos.
static func effect(type: CardType, damage := type.damage) -> String:
	var parts: Array[String] = []
	if damage > 0:
		parts.append("Pega %d" % damage)
	if type.block > 0:
		parts.append("Frena %d" % type.block)
	if type.heal > 0:
		parts.append("Cura %d" % type.heal)
	for status in type.statuses:
		parts.append(StatusText.on_animal(status, type.statuses[status]))
	return ("A todos:\n" if type.reaches_all else "") + "\n".join(parts)


## Contra qué rinde más y qué se gana: "Si va a saltar: doble daño y no te ataca". Vacío si rinde siempre igual.
static func rule(type: CardType) -> String:
	if type.counters == Gesture.Kind.NONE:
		return ""
	return "%s: %s" % [WHEN[type.counters], " y ".join(gains(type))]


## Lo que va al pie: la regla si ya la descubrió, y si no, la pista.
static func under(type: CardType, is_known: bool) -> String:
	return rule(type) if is_known else type.hint


## Todo junto, para las listas.
static func in_full(type: CardType, is_known: bool) -> String:
	return (effect(type) + "\n" + under(type, is_known)).strip_edges()


## Lo que se gana de más, lo principal primero.
static func gains(type: CardType) -> Array[String]:
	var parts: Array[String] = []
	if type.damage > 0:
		parts.append("doble daño")
	if type.statuses.keys().any(func(status: StatusType) -> bool: return status.drains):
		parts.append("doble veneno")
	if type.counter_damage > 0:
		parts.append("también pega %d" % type.counter_damage)
	if type.counter_prevents == 100:
		parts.append("no te ataca")
	elif type.counter_prevents == 50:
		parts.append("te pega la mitad")
	elif type.counter_prevents > 0:
		parts.append("te pega %d%% menos" % type.counter_prevents)
	return parts


static func uses(card: CardData) -> String:
	if card.type.uses == 0:
		return "No se gasta"
	return card.type.worn_name if card.is_worn_out() else "Usos: %d" % card.uses_left
