class_name Effort
extends RefCounted
## Cuánto cansa juntar algo ahora. Lo que dice la ficha, y de noche más.

const NIGHT_FACTOR := 2

var _get_energy: GetEnergyHandler
var _get_day: GetDayHandler


func _init(get_energy: GetEnergyHandler, get_day: GetDayHandler) -> void:
	_get_energy = get_energy
	_get_day = get_day


func cost_of(type: ResourceSourceType) -> int:
	var is_night := _get_day.handle().phase() == DayPhase.Kind.NIGHT
	return type.energy_cost * (NIGHT_FACTOR if is_night else 1)


func can_afford(explorer_id: int, type: ResourceSourceType) -> bool:
	return cost_of(type) <= _get_energy.handle(explorer_id)
