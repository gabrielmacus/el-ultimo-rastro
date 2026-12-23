class_name StatusText
extends RefCounted
## Escribe un estado a partir de su ficha: "Atrapado 2 turnos: no te ataca".


static func on_animal(type: StatusType, amount: int) -> String:
	return _write(type, amount, type.on_animal)


static func on_explorer(type: StatusType, amount: int) -> String:
	return _write(type, amount, type.on_explorer)


static func _write(type: StatusType, amount: int, meaning: String) -> String:
	if not type.lasts_turns:
		return "%s: %s" % [type.display_name, meaning % amount]
	if amount == 1:
		return "%s: %s" % [type.display_name, meaning]
	return "%s %d turnos: %s" % [type.display_name, amount, meaning]
