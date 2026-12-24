class_name OpinionData
extends RefCounted
## Lo que una tribu piensa de los exploradores: la confianza que se ganaron o perdieron, y por qué cambió la última vez.

const LIMIT := 5   # con esto alcanza para dar vuelta cualquier primera impresión

var trust := 0
var opinion := 0   # la última que se avisó: la confianza y la primera impresión
var last_deed := Deed.Kind.NONE
var last_change := 0


func trust_more(amount: int) -> void:
	trust = clampi(trust + amount, -LIMIT, LIMIT)
