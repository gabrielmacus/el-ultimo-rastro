class_name ClashBlow
extends RefCounted
## Un turno de una pelea del mapa: uno avisa, ataca, y al otro le llega cuando le tiene que llegar.

var attacker: ClashFighter
var target: ClashFighter
var is_last: bool   # con este cae
var is_over := false   # las reglas ya la terminaron
var time := 0.0
var hits_at := -1.0   # -1 = todavía está avisando
var has_landed := false

var _move: AnimalMove


func _init(who: ClashFighter, whom: ClashFighter, is_the_last: bool, move: AnimalMove = null) -> void:
	attacker = who
	target = whom
	is_last = is_the_last
	_move = move if move != null else who.strongest_move()
	attacker.warn(_move)
	target.waited += 0.01   # el próximo turno es suyo


func launch() -> void:
	attacker.waited = 0
	attacker.drawing.rival = target.drawing
	hits_at = time + attacker.drawing.time_to_hit(_move.animation)
	attacker.drawing.act(_move.animation)
	attacker.drawing.take_pose(&"idle")
