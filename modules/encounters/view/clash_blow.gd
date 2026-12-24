class_name ClashBlow
extends RefCounted
## Un golpe de una pelea del mapa: quién, a quién, cuándo sale y cuándo llega.

var attacker: ClashFighter
var target: ClashFighter
var is_last: bool   # con este cae
var is_quick: bool   # contesta de cerca, sin avisar
var share := 1.0   # qué parte del camino hace: la mitad, si el otro viene a la vez
var wait := 0.0   # segundos hasta que sale
var hits_in := -1.0   # segundos hasta que llega, una vez que salió
var is_launched := false
var has_landed := false


func _init(who: ClashFighter, whom: ClashFighter, is_the_last := false, quick := false) -> void:
	attacker = who
	target = whom
	is_last = is_the_last
	is_quick = quick


func launch() -> void:
	is_launched = true
	var move := attacker.strongest_move()
	attacker.drawing.rival = target.drawing
	hits_in = attacker.drawing.strike(move.animation, is_quick, share)


## Cuánto tarda en llegar desde que sale.
func time_to_hit() -> float:
	return attacker.drawing.strike_time(attacker.strongest_move().animation, is_quick)
