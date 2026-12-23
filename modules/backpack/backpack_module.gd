class_name BackpackModule
extends RefCounted
## Registro del módulo: usar lo que se lleva encima. Va último: les pregunta a los demás si a alguien le hace falta, y
## cada uno reacciona a lo que se usó.

static var can_use: CanUseHandler
static var use_item: UseItemHandler


static func register() -> void:
	can_use = CanUseHandler.new(
		GatheringModule.has_resources, EnergyModule.get_energy, HealthModule.get_health, HealthModule.get_maximum,
		InfectionModule.get_infection)
	use_item = UseItemHandler.new(can_use)
