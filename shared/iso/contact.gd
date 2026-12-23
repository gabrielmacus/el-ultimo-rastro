class_name Contact
extends RefCounted
## Cómo responde una cosa del mapa a quien la pisa o la toca. Cada ficha tiene que decir uno: si no, queda como una calcomanía.

enum Kind {
	UNSET,    ## Falta decirlo: una prueba falla.
	GROUND,   ## Es parte del piso: no hay nada dibujado aparte.
	FLAT,     ## Está acostado en el piso: siempre debajo de los pies.
	SOFT,     ## Se atraviesa: tapa los pies de quien entra y se aparta.
	SOLID,    ## Frena, según su base.
	RAISED,   ## Se sube por sus accesos.
}
