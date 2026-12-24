shader_type canvas_item;
#include "res://shared/view/hole.gdshaderinc"
// Tiñe solo la tela (rojo en la máscara) y las plumas (verde), y conserva las sombras del dibujo.

uniform sampler2D mask : filter_nearest;
uniform vec4 cloth : source_color = vec4(1.0);
uniform vec4 feathers : source_color = vec4(1.0);

// Lo claro que es cada parte en el dibujo original
const float CLOTH_LIGHT = 0.48;
const float FEATHERS_LIGHT = 0.75;

varying vec4 tone;

void vertex() {
	tone = COLOR;
	place_in_hole = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 drawn = texture(TEXTURE, UV);
	vec2 part = texture(mask, UV).rg;
	float light = max(drawn.r, max(drawn.g, drawn.b));
	drawn.rgb = mix(drawn.rgb, min(cloth.rgb * light / CLOTH_LIGHT, vec3(1.0)), part.r);
	drawn.rgb = mix(drawn.rgb, min(feathers.rgb * light / FEATHERS_LIGHT, vec3(1.0)), part.g);
	COLOR = drawn * tone * seen_in_hole();
}
