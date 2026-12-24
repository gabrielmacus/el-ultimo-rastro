class_name PitDebris
extends CPUParticles2D
## Lo que salta cuando alguien cae en un pozo: las hojas de la tapa, y la tierra al llegar al fondo. Termina y se va.

const LEAF: Texture2D = preload("res://modules/ruins/view/pictures/loose_leaf_1.png")
const EARTH := Color(0.36, 0.25, 0.16)


static func leaves() -> PitDebris:
	var burst := PitDebris.new()
	burst._throw(18, 70, 0.8)
	burst.texture = LEAF
	burst.scale_amount_min = StillSprite.SIZE * 0.8
	burst.scale_amount_max = StillSprite.SIZE * 1.2
	burst.angle_max = 360
	burst.angular_velocity_max = 300
	return burst


static func earth() -> PitDebris:
	var burst := PitDebris.new()
	burst._throw(26, 95, 0.6)
	burst.color = EARTH
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 3
	return burst


func _throw(how_many: int, fast: float, seconds: float) -> void:
	z_index = 2
	amount = how_many
	one_shot = true
	explosiveness = 0.95
	lifetime = seconds
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(24, 8)
	direction = Vector2.UP
	spread = 50
	gravity = Vector2(0, 260)
	initial_velocity_min = fast * 0.5
	initial_velocity_max = fast
	finished.connect(queue_free)
	emitting = true
