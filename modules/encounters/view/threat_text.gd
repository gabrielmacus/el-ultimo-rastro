class_name ThreatText
extends RefCounted
## Lo que se avisa con palabras. Qué va a hacer cada uno se ve en su cuerpo, no se escribe: descubrirlo es parte de la gracia.


static func at_a_glance(encounter: EncounterData, foe: FoeData, health: int) -> String:
	if foe.lost_move:
		return "Perdió su oportunidad"
	# El único aviso: nadie tiene que perder sin entender por qué
	if not encounter.is_crowd and encounter.damage_to_take() >= health:
		return "¡Te puede tumbar!"
	return ""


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
