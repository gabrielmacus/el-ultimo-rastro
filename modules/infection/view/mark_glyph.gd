class_name MarkGlyph
extends Node2D
## La marca de la infección, dibujada: un brote por cada paso. La misma en el brazo, arriba de quien la mira y al lado de la vida. Provisoria.

const STEM := Color("2f4a22")
const FRESH := Color("7a1f3d")   # el último brote
const SHARP := Color("16240f")   # sobre el cuerpo o la selva
const PULSE := 0.8               # segundos que late

var level := 0:
	set(value):
		level = value
		queue_redraw()
## De 0 a 1.
var beat := 0.0:
	set(value):
		beat = value
		queue_redraw()
## Un color que la hace brillar sobre el cuerpo. Transparente = sin brillo.
var glow := Color.TRANSPARENT


func _ready() -> void:
	# Se ve igual de noche
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func pulse() -> void:
	beat = 1
	create_tween().tween_property(self, "beat", 0.0, PULSE)


func _draw() -> void:
	if glow.a > 0:
		for ring in 4:
			draw_circle(Vector2(-14, -12), (26.0 + beat * 22) * (ring + 1) / 4, Color(glow, 0.1 + beat * 0.08))
	var stem := STEM if glow.a == 0 else SHARP
	draw_circle(Vector2.ZERO, 4.0 + beat * 4, stem)
	for i in level:
		var tone := (FRESH if glow.a == 0 else glow) if i == level - 1 else stem
		var tip := Vector2.UP.rotated((i - 2) * 0.62) * (24.0 + beat * 5)
		draw_line(Vector2.ZERO, tip, tone, 3 if glow.a == 0 else 5)
		draw_circle(tip, 4 if glow.a == 0 else 6, tone)
