class_name ThingPicture
extends RefCounted
## El dibujo de una cosa o de una carta, para mostrarlo en la pantalla. Lo que todavía no tiene dibujo se ve con su color.

## El papel sobre el que está dibujada una carta.
const PAPER := Color("cdb27a")


static func of(picture: Texture2D, color: Color, side: float) -> Control:
	var shown: Control
	if picture != null:
		var drawing := TextureRect.new()
		drawing.texture = picture
		drawing.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		drawing.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shown = drawing
	else:
		var swatch := ColorRect.new()
		swatch.color = color
		shown = swatch
	shown.custom_minimum_size = Vector2(side, side)
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shown
