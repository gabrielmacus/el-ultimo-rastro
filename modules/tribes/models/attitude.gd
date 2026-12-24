class_name Attitude
extends RefCounted
## Cómo recibe una tribu, o uno de ellos, a un explorador, según la opinión que tiene de él. De peor a mejor.

## HOSTILE ataca. WARY no quiere tratos. NEUTRAL deja pasar. FRIENDLY saluda y ayuda. KIN lo trata como a uno de los suyos.
enum Kind { HOSTILE, WARY, NEUTRAL, FRIENDLY, KIN }

const ROOTS := 2   # cuánto pesan las raíces, a favor o en contra
const KIN_FROM := 4
const LIKES_FROM := 2
const DOUBTS_FROM := -2
const HATES_FROM := -3


## Lo que opina antes de conocerlo: depende de si lleva las raíces de la planta en el cuerpo.
static func at_first(bond: Bond.Kind, has_roots: bool) -> int:
	if bond == Bond.Kind.HIDES:
		return 0
	return ROOTS if (bond == Bond.Kind.TENDS) == has_roots else -ROOTS


static func of(opinion: int) -> Kind:
	if opinion >= LIKES_FROM:
		return Kind.KIN if opinion >= KIN_FROM else Kind.FRIENDLY
	if opinion <= DOUBTS_FROM:
		return Kind.HOSTILE if opinion <= HATES_FROM else Kind.WARY
	return Kind.NEUTRAL
