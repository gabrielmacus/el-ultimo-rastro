class_name RollingRock
extends Node2D
## La piedra que rueda. Primero tiembla en su lugar; después gira según los metros que avanza, para que no patine.

const LOOK: Shader = preload("res://modules/hazards/view/rolling_rock.gdshader")
const SILHOUETTE: Texture2D = preload("res://modules/world/view/things/rock_1.png")
const RADIUS := 34.0      # píxeles
const TILT := PI / 6      # cuánto mira para abajo la cámara
const TREMBLE := 1.6      # píxeles
const FLAT := 2.0         # en pantalla, lo que va hacia el fondo mide la mitad

var hazard: HazardData

var _ball := Polygon2D.new()
var _shadow: CastShadow
var _dust := CPUParticles2D.new()
var _turn := Basis.IDENTITY


func _ready() -> void:
	var side := RADIUS * 1.1
	_ball.polygon = PackedVector2Array([Vector2(-side, -side), Vector2(side, -side), Vector2(side, side), Vector2(-side, side)])
	_ball.uv = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	_ball.texture = _blank()
	_ball.position.y = -RADIUS * 0.86
	_ball.material = ShaderMaterial.new()
	(_ball.material as ShaderMaterial).shader = LOOK
	_raise_dust()
	add_child(_dust)
	add_child(_ball)
	_tell_turn()
	var layer := ShadowLayer.under(self)
	if layer != null:
		_shadow = layer.cast()
		_shadow.show_picture(SILHOUETTE, Vector2(94, 140), StillSprite.SIZE, false)
		_shadow.move_to(global_position)


func _exit_tree() -> void:
	if is_instance_valid(_shadow):
		_shadow.queue_free()


func _physics_process(_delta: float) -> void:
	if hazard.waits > 0:
		_ball.position.x = randf_range(-TREMBLE, TREMBLE)
		return
	_ball.position.x = 0
	_dust.emitting = true
	var before := position
	position = IsoProjection.to_screen(hazard.position)
	var lift := RaisedFloor.height_at(get_tree(), global_position)
	_ball.position.y = -RADIUS * 0.86 - lift
	if is_instance_valid(_shadow):
		_shadow.move_to(global_position + Vector2.UP * lift)
	var moved := position - before
	var ground := Vector3(moved.x, 0, moved.y * FLAT)
	if ground.length() > 0.01:
		_turn = (Basis(Vector3.UP.cross(ground).normalized(), ground.length() / RADIUS) * _turn).orthonormalized()
		_tell_turn()


# De lo que se ve en pantalla a la cara de la piedra que toca ahí
func _tell_turn() -> void:
	(_ball.material as ShaderMaterial).set_shader_parameter("turn", _turn.transposed() * Basis(Vector3.RIGHT, -TILT))


func _raise_dust() -> void:
	_dust.emitting = false
	_dust.amount = 26
	_dust.lifetime = 0.9
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(20, 5)
	_dust.direction = Vector2.UP
	_dust.spread = 60
	_dust.gravity = Vector2(0, -6)
	_dust.initial_velocity_min = 8
	_dust.initial_velocity_max = 26
	_dust.scale_amount_min = 3
	_dust.scale_amount_max = 7
	_dust.color = Color(0.52, 0.42, 0.29, 0.5)


## Llegó al final: se hace pedazos y queda el polvo un momento.
func shatter() -> void:
	set_physics_process(false)
	_ball.hide()
	if is_instance_valid(_shadow):
		_shadow.queue_free()
	_dust.emitting = false
	var burst: CPUParticles2D = _dust.duplicate()
	burst.amount = 40
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.initial_velocity_max = 90
	burst.gravity = Vector2(0, 90)
	burst.color = Color(0.45, 0.4, 0.33, 0.9)
	burst.finished.connect(queue_free)
	add_child(burst)
	burst.emitting = true


func _blank() -> Texture2D:
	var image := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)
