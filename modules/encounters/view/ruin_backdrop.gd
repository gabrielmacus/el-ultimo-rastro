class_name RuinBackdrop
extends Control
## Fondo provisorio de una pelea adentro de una ruina: una pared de piedra, dos fuegos y el piso de losas.

const HORIZON := 420.0     # píxeles desde abajo, igual que en la selva
const ROW := 58.0
const BRICK := 128.0
const WALL: Array[Color] = [Color("5d5345"), Color("564c3f"), Color("645a4b"), Color("51483c")]
const SEAM := Color("2b251e")
const FLOOR_FAR := Color("4b4337")
const FLOOR_NEAR := Color("8a7b64")
const MOSS := Color("52602f")
const FIRE := Color(1.0, 0.62, 0.25)
const FLAMES: Array[Color] = [Color("d9531e"), Color("f59a2f"), Color("ffe08a")]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var horizon := size.y - HORIZON
	draw_rect(Rect2(Vector2.ZERO, size), SEAM)
	var row := 0
	var y := horizon - ROW
	while y > -ROW:
		var x := -BRICK * (0.5 if row % 2 == 0 else 1.0)
		while x < size.x:
			draw_rect(Rect2(x + 2, y + 2, BRICK - 4, ROW - 4), WALL[random.randi_range(0, WALL.size() - 1)].darkened(0.06 * row))
			if random.randf() < 0.12:
				draw_rect(Rect2(x + random.randf_range(8, 90), y + 2, random.randf_range(8, 20), random.randf_range(14, 46)), MOSS.darkened(0.06 * row))
			x += BRICK
		y -= ROW
		row += 1
	draw_polygon([Vector2(0, horizon), Vector2(size.x, horizon), size, Vector2(0, size.y)], [FLOOR_FAR, FLOOR_FAR, FLOOR_NEAR, FLOOR_NEAR])
	# Las juntas del piso se van hacia el fondo
	var middle := size.x / 2
	for i in range(-14, 15):
		draw_line(Vector2(middle + i * 70, horizon), Vector2(middle + i * 170, size.y), Color(SEAM, 0.7), 2)
	for i in range(1, 7):
		var across := horizon + HORIZON * pow(i / 7.0, 1.7)
		draw_line(Vector2(0, across), Vector2(size.x, across), Color(SEAM, 0.7), 2)
	for side: float in [0.12, 0.5, 0.88]:
		_draw_fire(Vector2(size.x * side, horizon - 70))


func _draw_fire(place: Vector2) -> void:
	for i in 6:
		draw_circle(place, 230 - i * 36, Color(FIRE, 0.045))
	draw_line(place + Vector2(0, 14), place + Vector2(0, 80), SEAM, 8)
	draw_colored_polygon([place + Vector2(-20, 0), place + Vector2(20, 0), place + Vector2(11, 18), place + Vector2(-11, 18)], WALL[2].lightened(0.1))
	for i in FLAMES.size():
		var wide := 15.0 - i * 5
		draw_colored_polygon([place + Vector2(-wide, 0), place + Vector2(-2, -42 + i * 12), place + Vector2(wide, 0)], FLAMES[i])
