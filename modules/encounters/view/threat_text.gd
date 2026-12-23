class_name ThreatText
extends RefCounted
## Escribe lo que se ve venir de un animal: solo el gesto. Qué hace cada uno se aprende peleando; quien quiera el
## detalle, lo tiene en números.


static func at_a_glance(encounter: EncounterData, foe: FoeData, health: int) -> String:
	if foe.lost_move:
		return "Perdió su oportunidad"
	# El único aviso: nadie tiene que perder sin entender por qué
	if not encounter.is_crowd and encounter.damage_to_take() >= health:
		return foe.next_move.warning + "\n¡Te puede tumbar!"
	return foe.next_move.warning


## Lo que se lee al lado de la vida del explorador. Contra varios, el aviso va acá: ninguno tumba solo.
static func over_explorer(encounter: EncounterData, health: int) -> String:
	if encounter.is_crowd and encounter.damage_to_take() >= health:
		return "¡Te pueden tumbar!"
	return "Te estás cubriendo" if encounter.block > 0 else ""


## Con más de un bando en la pelea, también se ve contra quién va.
static func against(encounter: EncounterData, foe: FoeData) -> String:
	if foe == encounter.ally:
		if foe.block > 0:
			return "Lo estás cubriendo"
		if foe.lost_move or encounter.foes.size() == 1:
			return ""
	if foe.lost_move or encounter.rivals_of(foe).is_empty():
		return ""
	if foe.target_id == 0:
		return "¡Va contra vos!"
	return "Va contra el %s" % encounter.get_fighter(foe.target_id).type.display_name.to_lower()


static func in_numbers(encounter: EncounterData, foe: FoeData) -> String:
	if foe.lost_move:
		return "Este turno no ataca"
	var move := foe.next_move
	var text := "%d de daño" % foe.expected_damage()
	if encounter.block > 0 and foe.target_id == 0:
		text += ", frenás %d" % encounter.block
	var target := encounter.get_fighter(foe.target_id)
	if target != null and target.block > 0:
		text += ", frenás %d" % target.block
	for status in move.on_itself:
		text += "\n" + StatusText.on_animal(status, move.on_itself[status])
	for status in move.on_explorer:
		var describe := StatusText.on_explorer if foe.target_id == 0 else StatusText.on_animal
		text += "\n" + str(describe.call(status, move.on_explorer[status]))
	return text
