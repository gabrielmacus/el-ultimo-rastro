shader_type canvas_item;
#include "res://shared/view/hole.gdshaderinc"
// Lo mismo de siempre, recortado por el hueco del pozo en que se metió.

void vertex() {
	place_in_hole = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR.a *= seen_in_hole();
}
