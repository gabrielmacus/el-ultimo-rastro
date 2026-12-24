class_name StoneFigure
extends SleeperSprite
## La estatua que cuida la ruina. Dormida es de piedra: no respira. En la entrada está sobre su pedestal, igual a las otras; en otro
## lado, agarrada por las raíces. Al despertar se le encienden los ojos, y donde pisa salta polvo.

const NEAR := 24.0    # píxeles: hasta acá sigue en su pedestal
const DUST := Color(0.62, 0.57, 0.5, 0.75)

var _home := Vector2.INF


func _ready() -> void:
	super()
	stepped.connect(_raise_dust)


func _bed() -> int:
	if _home == Vector2.INF:
		_home = global_position
	return 0 if global_position.distance_to(_home) < NEAR else 1


func _raise_dust() -> void:
	var dust := CPUParticles2D.new()
	dust.amount = 7
	dust.lifetime = 0.5
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(12, 3)
	dust.direction = Vector2.UP
	dust.spread = 80
	dust.gravity = Vector2(0, 30)
	dust.initial_velocity_min = 10
	dust.initial_velocity_max = 30
	dust.scale_amount_min = 1.5
	dust.scale_amount_max = 3
	dust.color = DUST
	dust.top_level = true
	dust.global_position = global_position
	dust.finished.connect(dust.queue_free)
	add_child(dust)
	dust.emitting = true
