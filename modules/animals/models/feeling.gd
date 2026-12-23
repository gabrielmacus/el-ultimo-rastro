class_name Feeling
extends RefCounted
## Lo que le provoca a uno otro que anda por el mapa, sea un animal, alguien de una tribu o un explorador.

## IGNORES sigue de largo. GREETS se arrima a saludar. GUARDS avisa y, de cerca, ataca. ATTACKS lo persigue. AVOIDS escapa.
enum Kind { IGNORES, GREETS, GUARDS, ATTACKS, AVOIDS }


static func by_temper(temper: Temper.Kind) -> Kind:
	match temper:
		Temper.Kind.HUNTS:
			return Kind.ATTACKS
		Temper.Kind.DEFENDS:
			return Kind.GUARDS
	return Kind.AVOIDS


## Entre dos que no son exploradores. Los del mismo bando no se meten entre ellos.
static func between(one: AnimalType, other: AnimalType) -> Kind:
	if one.side == other.side:
		return Kind.IGNORES
	return Kind.ATTACKS if other.side in one.enemies else by_temper(one.temper)
