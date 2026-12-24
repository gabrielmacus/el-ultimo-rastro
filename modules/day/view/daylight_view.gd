class_name DaylightView
extends CanvasModulate
## Hace correr el día y tiñe el mapa según la hora. De noche solo se ve alrededor del explorador.

## Cuántos minutos reales dura un día entero si no se trabaja. La noche llega un poco después de la mitad.
@export var real_minutes_per_day := 14.0
## El color de la luz a lo largo del día.
@export var tints: Gradient
@export var explorer: PlayerView
## El color de la oscuridad donde no llega el sol.
@export var underground := Color(0.22, 0.23, 0.29)

## Cuánta oscuridad hay: 0 de día, 1 de noche cerrada.
static var dark := 0.0

## La hora que se ve. Cuando un trabajo o dormir empujan el reloj, la alcanza rápido en vez de saltar.
var shown := DayData.new()
## Si el explorador está donde no llega el sol.
var is_underground := false

var _background := RenderingServer.get_default_clear_color()

# Su imagen es mucho más grande que lo que alumbra: si solo tocara una parte de la pantalla, cortaría los dibujos que van juntos
@onready var _light: PointLight2D = $Light


func _exit_tree() -> void:
	RenderingServer.set_default_clear_color(_background)


func _process(delta: float) -> void:
	# En pausa el día no corre solo, pero se sigue viendo pasar lo que se descansa
	if not get_tree().paused:
		DayModule.advance_day.handle(delta / (real_minutes_per_day * 60) * DayData.MINUTES_PER_DAY)
	var now := DayModule.get_day.handle().minutes
	shown.minutes = move_toward(shown.minutes, now, maxf(60, (now - shown.minutes) * 4) * delta)
	is_underground = RuinsModule.find_ruin.handle(explorer.explorer_id) != null
	color = underground if is_underground else tints.sample(shown.minutes_since_dawn() / DayData.MINUTES_PER_DAY)
	RenderingServer.set_default_clear_color(Color.BLACK if is_underground else _background * color)
	ShadowLayer.shine_at(DayData.MINUTES_PER_DAY * 0.75 if is_underground else shown.minutes_since_dawn())
	# Al atardecer todavía se ve bien: el círculo aparece recién cuando oscurece
	dark = smoothstep(0.6, 0.1, color.get_luminance())
	_light.energy = dark
	_light.visible = _light.energy > 0   # aunque no alumbre, obliga a dibujar de a una cada cosa que toca


# Va con la física, igual que el explorador
func _physics_process(_delta: float) -> void:
	_light.global_position = explorer.global_position
