class_name Deed
extends RefCounted
## Lo que hizo un explorador que una tribu no se olvida.

enum Kind { NONE, ROOTS, TRADED, HELPED, WRONGED, SAVED, FELLED, FELLED_ENEMY, LOOTED, FOUGHT_BESIDE, FELL_BESIDE, ABANDONED, BETRAYED }

## Cuánto cambia la confianza. HELPED, WRONGED y BETRAYED dependen de lo que dice la opción del lugar.
const WORTH: Dictionary[Kind, int] = {
	Kind.TRADED: 1,
	Kind.SAVED: 2,
	Kind.FELLED: -1,
	Kind.FELLED_ENEMY: 1,
	Kind.LOOTED: -1,
	Kind.FOUGHT_BESIDE: 1,
	Kind.FELL_BESIDE: 1,
	Kind.ABANDONED: -2,
}
