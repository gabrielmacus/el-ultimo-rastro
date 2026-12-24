class_name PlantVoice
extends RefCounted
## Lo que dice la planta. Con cada raíz deja de hablarle a alguien de afuera, hasta que las dos voces son una.

const TEMPTATION := "No tenés que morir acá.\nPuedo prestarte mis raíces."

## Lo que ofrece, según cuánto avanzó la infección.
const OFFERS: Array[String] = [
	"Tomá mis raíces", "Tomá mis raíces", "Otra vez. Te sirvieron", "Podemos más", "Dejanos ayudarte", "Ya no hace falta pedirlo"]

## Lo que dice al crecer hasta ese nivel. En 0 nunca creció.
const WHISPERS: Array[String] = [
	"", "Son tuyas. Y vos, un poco mío.", "Son tuyas. Y vos, un poco mío.", "¿Ves? Te cuido.",
	"Ya casi no duele. ¿No es cierto?", "Estas manos siempre fueron mías."]


static func offer(level: int) -> String:
	return OFFERS[level]


static func whisper(level: int) -> String:
	return WHISPERS[level]
