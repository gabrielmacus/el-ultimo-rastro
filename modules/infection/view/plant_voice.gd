class_name PlantVoice
extends RefCounted
## Lo que dice la planta. Con cada raíz deja de hablarle a alguien de afuera, hasta que las dos voces son una.

const NO_MORE := "«Ya no hace falta pedirlo»"

## Lo que dice al crecer hasta ese nivel. En 0 nunca creció.
const WHISPERS: Array[String] = [
	"", "Son tuyas. Y vos, un poco mío.", "Son tuyas. Y vos, un poco mío.", "¿Ves? Te cuido.",
	"Ya casi no duele. ¿No es cierto?", "Estas manos siempre fueron mías."]


## La primera vez que habla. Ya está adentro: no se presenta.
static func temptation() -> String:
	return StoryText.line(&"plant_first")


## Lo que se puede hacer con ella en una pelea, y lo que cuesta.
static func offer(level: int, gift: CardType) -> String:
	if level >= InfectionRepository.MAXIMUM:
		return NO_MORE
	return "%s\nCarta: %s\n%s" % [StoryText.line(&"plant_offer"), gift.display_name, price()]


static func price() -> String:
	return StoryText.line(&"plant_price") % InfectionRepository.HEALTH_COST


static func whisper(level: int) -> String:
	return WHISPERS[level]
