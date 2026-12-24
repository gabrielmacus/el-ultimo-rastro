class_name PlaceText
extends RefCounted
## Escribe lo que cuesta una opción y lo que dejó, a partir de su ficha.

const LORES: Dictionary[Lore.Kind, String] = {
	Lore.Kind.TRAIL: "Aprendés a leer rastros y trampas",
	Lore.Kind.PLANTS: "Aprendés a conocer las plantas",
}


## Vacío si es gratis.
static func cost(option: PlaceOption) -> String:
	var parts := _amounts(option.resources, "-%d %s")
	if option.energy > 0:
		parts.append("-%d energía" % option.energy)
	if option.least > Attitude.Kind.WARY and option.least < Attitude.Kind.KIN:
		parts.append("Si no desconfían de vos" if option.least == Attitude.Kind.NEUTRAL else "Si confían en vos")
	if option.earned > 0:
		parts.append("Si hiciste algo por ellos")
	if option.needs_ruin:
		parts.append("Si sabés dónde está")
	if option.minutes > 0:
		parts.append(GameTime.duration(option.minutes))
	if not option.is_risky() and option.outcomes[0].health < 0:
		parts.append("%d de vida" % option.outcomes[0].health)
	if not option.is_risky() and option.outcomes[0].gift != null:
		parts.append(PlantVoice.price())
	return "\n".join(parts)


## Lo que se puede esperar. Si puede pasar más de una cosa, no se sabe.
static func promise(option: PlaceOption) -> String:
	if not option.tells_gains:
		return ""
	if option.is_risky():
		return "Puede salir bien o mal"
	var parts := _given(option.outcomes[0], false)
	if CluesModule.next_clue.handle(option.outcomes[0].clues) != null:
		parts.append("Una pista")
	return "\n".join(parts)


static func gains(outcome: PlaceOutcome) -> String:
	var parts := _given(outcome)
	if outcome.gift != null:
		parts.append(PlantVoice.price())
	return "\n".join(parts)


static func _given(outcome: PlaceOutcome, tells_harm := true) -> Array[String]:
	var parts := _amounts(outcome.resources, "+%d %s")
	for card in outcome.cards:
		parts.append("Carta: %s" % card.display_name)
	if outcome.health > 0 or (outcome.health < 0 and tells_harm):
		parts.append("%+d de vida" % outcome.health)
	if outcome.energy != 0:
		parts.append("%+d energía" % outcome.energy)
	if outcome.gift != null:
		parts.append("Carta: %s" % outcome.gift.display_name)
	if outcome.teaches > 0:
		parts.append("+1 palabra" if outcome.teaches == 1 else "+%d palabras" % outcome.teaches)
	if outcome.lore != Lore.Kind.NONE:
		parts.append(LORES[outcome.lore])
	if outcome.trust != 0:
		parts.append("Confían más en vos" if outcome.trust > 0 else "Confían menos en vos")
	if outcome.angers and not tells_harm:
		parts.append("Te van a atacar")
	if outcome.opens_way:
		parts.append("Pasás a otra zona.\nNo se vuelve")
	return parts


static func _amounts(resources: Dictionary[ResourceType, int], pattern: String) -> Array[String]:
	var parts: Array[String] = []
	for resource in resources:
		parts.append(pattern % [resources[resource], resource.display_name.to_lower()])
	return parts
