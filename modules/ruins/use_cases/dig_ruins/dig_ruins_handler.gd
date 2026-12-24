class_name DigRuinsHandler
extends RefCounted
## Arma por dentro cada ruina de la zona, siempre igual para la misma zona.

const FAR := Vector2(300, 300)   # metros: lejos de todo lo de afuera
const APART := 80.0

var _ruins: RuinRepository


func _init(ruins: RuinRepository) -> void:
	_ruins = ruins


func handle(map: MapData, types: Array[RuinType]) -> void:
	_ruins.ruins.clear()
	var next_id := 1
	for thing in map.things:
		for type in types:
			if thing.kind != type.door:
				continue
			var ruin := RuinData.new()
			ruin.type = type
			ruin.door = thing.position
			ruin.origin = FAR + Vector2(APART * _ruins.ruins.size(), 0)
			var random := RandomNumberGenerator.new()
			random.seed = hash([map.start, thing.position])
			var plan := RuinPlan.new(random)
			plan.lay(ruin)
			ruin.loose_floors = plan.loose_floors()
			for treasure in ruin.treasures:
				treasure.id = next_id
				next_id += 1
			if ruin.chamber != null:
				for mechanism in ruin.chamber.mechanisms:
					mechanism.id = next_id
					next_id += 1
			_ruins.ruins.append(ruin)
			EventBus.publish(RuinDugEvent.new(ruin))
			for place in ruin.loose_floors:
				EventBus.publish(TrapSetEvent.new(type.loose_floor, PackedVector2Array([place]), ruin.landing))
