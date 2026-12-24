class_name OpinionText
extends RefCounted
## Escribe lo que una tribu piensa del explorador. Nunca con números.

const COLORS: Dictionary[Attitude.Kind, Color] = {
	Attitude.Kind.KIN: Ink.GREEN,
	Attitude.Kind.FRIENDLY: Ink.GREEN,
	Attitude.Kind.NEUTRAL: Ink.OCHRE,
	Attitude.Kind.WARY: Ink.OCHRE,
	Attitude.Kind.HOSTILE: Ink.RED,
}
const TITLES: Dictionary[Attitude.Kind, String] = {
	Attitude.Kind.KIN: "Sos uno de los suyos",
	Attitude.Kind.FRIENDLY: "Confían en vos",
	Attitude.Kind.NEUTRAL: "No saben qué pensar de vos",
	Attitude.Kind.WARY: "Desconfían de vos",
	Attitude.Kind.HOSTILE: "Te quieren lejos",
}
const MEANINGS: Dictionary[Attitude.Kind, String] = {
	Attitude.Kind.KIN: "Te dan lo que a otros no.",
	Attitude.Kind.FRIENDLY: "Se acercan a saludarte, hablan e intercambian con vos.",
	Attitude.Kind.NEUTRAL: "Te dejan pasar y podés hablarles, pero no se acercan.",
	Attitude.Kind.WARY: "Te dejan pasar, pero no hacen tratos con vos.",
	Attitude.Kind.HOSTILE: "Te echan, te atacan si te acercás, y no hablan ni intercambian.",
}
const REASONS: Dictionary[Deed.Kind, String] = {
	Deed.Kind.ROOTS: "Se fijaron si llevás raíces en la piel.",
	Deed.Kind.TRADED: "Intercambiaste con ellos.",
	Deed.Kind.HELPED: "Les diste algo tuyo.",
	Deed.Kind.WRONGED: "Les robaste.",
	Deed.Kind.SAVED: "Le sacaste de encima a uno que lo atacaba.",
	Deed.Kind.FELLED: "Venciste a uno de los suyos.",
	Deed.Kind.FELLED_ENEMY: "Venciste a uno de sus enemigos.",
	Deed.Kind.LOOTED: "Te llevaste lo de uno de los suyos, que acababa de caer.",
	Deed.Kind.FOUGHT_BESIDE: "Uno de los suyos peleó a tu lado, y ganaron juntos.",
	Deed.Kind.FELL_BESIDE: "Uno de los suyos cayó por ayudarte, y vos seguiste peleando hasta ganar.",
	Deed.Kind.BETRAYED: "Se enteraron de lo que le contaste a otra tribu.",
	Deed.Kind.ABANDONED: "Escapaste y dejaste peleando solo a uno de los suyos.",
}


## Lo que se avisa. Si ya lo reciben distinto, eso es lo importante.
static func change(tribe: TribeType, before: int, now: int) -> String:
	var attitude := Attitude.of(now)
	if attitude == Attitude.of(before):
		return "%s %s en vos" % [tribe.display_name, "confían más" if now > before else "confían menos"]
	match attitude:
		Attitude.Kind.KIN:
			return "Para %s ya sos de los suyos" % tribe.display_name.replace("Los ", "los ")
		Attitude.Kind.WARY:
			return "%s ahora desconfían de vos" % tribe.display_name
		Attitude.Kind.FRIENDLY:
			return "%s ahora confían en vos" % tribe.display_name
		Attitude.Kind.HOSTILE:
			return "%s ahora te quieren lejos" % tribe.display_name
	return "%s ahora no saben qué pensar de vos" % tribe.display_name


## Lo último que recuerdan.
static func memory(known: OpinionData) -> String:
	if known.last_deed == Deed.Kind.NONE and Attitude.of(known.opinion) != Attitude.Kind.NEUTRAL:
		return "Es la primera impresión: se fijaron si llevás raíces en la piel."
	if known.last_deed == Deed.Kind.NONE:
		return "Todavía no hiciste nada que recuerden."
	return "%s %s" % [REASONS[known.last_deed], "Eso les gustó." if known.last_change > 0 else "Eso no les gustó."]
