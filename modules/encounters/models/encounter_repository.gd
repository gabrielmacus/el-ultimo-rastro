class_name EncounterRepository
extends RefCounted
## El encuentro en curso, uno por vez.

var current: EncounterData   # null = ninguno
var reward: Array[CardType] = []   # las cartas para elegir por la última pelea ganada
var winner_id: int
