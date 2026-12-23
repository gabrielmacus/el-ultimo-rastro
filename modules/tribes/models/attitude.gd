class_name Attitude
extends RefCounted
## Cómo recibe una tribu a un explorador, según la opinión que tiene de él.

enum Kind { FRIENDLY, NEUTRAL, HOSTILE }

const ROOTS := 2   # cuánto pesan las raíces, a favor o en contra
const LIKES_FROM := 2
const HATES_FROM := -2


## Lo que opina antes de conocerlo: depende de si lleva las raíces de la planta en el cuerpo.
static func at_first(bond: Bond.Kind, has_roots: bool) -> int:
	if bond == Bond.Kind.HIDES:
		return 0
	return ROOTS if (bond == Bond.Kind.TENDS) == has_roots else -ROOTS


static func of(opinion: int) -> Kind:
	if opinion >= LIKES_FROM:
		return Kind.FRIENDLY
	return Kind.HOSTILE if opinion <= HATES_FROM else Kind.NEUTRAL
