shader_type canvas_item;
// Las puntas del pasto que apenas tapan la suela de quien pisa, en el cuadro que se está viendo de una hoja.

uniform float floor_at = 0.0;   // dónde pisa, en píxeles de toda la hoja
uniform float slack = 10.0;     // cuánto más arriba puede haber otro pie apoyado
uniform vec3 cover : source_color = vec3(0.21, 0.31, 0.17);

const float TALLEST = 8.0;
const float CLUMP = 3.0;

float speck(float n) {
	return fract(sin(n * 91.7) * 43758.5453);
}

void fragment() {
	vec2 place = floor(UV / TEXTURE_PIXEL_SIZE);
	float column = floor(place.x / CLUMP);
	float blade = floor(TALLEST * speck(column));
	float below = textureLod(TEXTURE, UV + vec2(0.0, blade) * TEXTURE_PIXEL_SIZE, 0.0).a;
	float is_blade = step(0.5, texture(TEXTURE, UV).a) * (1.0 - step(0.5, below)) * step(floor_at - slack - TALLEST, place.y);
	COLOR = vec4(cover * (0.8 + 0.4 * speck(column + 7.0)), is_blade);
}
