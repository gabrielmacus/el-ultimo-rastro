class_name GlyphView
extends Control
## Una palabra de las tribus: su símbolo y, si ya se entiende, lo que quiere decir abajo.

const NAME_HEIGHT := 20.0
const NAME_SIZE := 15

var word: WordType:
	set(value):
		word = value
		queue_redraw()


static func of(shown: WordType, side := 56.0) -> GlyphView:
	var view := GlyphView.new()
	view.word = shown
	view.custom_minimum_size = Vector2(maxf(side, 100), side + NAME_HEIGHT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view


func _draw() -> void:
	var side := size.y - NAME_HEIGHT
	var corner := Vector2((size.x - side) / 2, 0)
	for stroke in word.strokes:
		var line := PackedVector2Array()
		for point in stroke:
			line.append(corner + point * side)
		draw_polyline(line, Ink.RED, maxf(3, side / 14), true)
	var meaning := word.meaning.display_name if LanguageModule.knows_word.handle(word) else "?"
	var font := get_theme_default_font()
	var width := font.get_string_size(meaning, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	draw_string(
		font, Vector2((size.x - width) / 2, size.y - 4), meaning, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE,
		Ink.PLAIN if meaning != "?" else Ink.FAINT)
