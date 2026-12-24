shader_type canvas_item;
// Las raíces en el cuerpo: tiñen la piel, de a poco, según hasta dónde llegaron. La piel se reconoce por su color.

#include "res://shared/view/worn_blade.gdshaderinc"

uniform float level = 0.0;   // de 0 a 5
uniform bool is_blunt = false;   // lo que tiene en la mano está sin filo
uniform vec2 cell = vec2(394.0, 304.0);   // píxeles de cada cuadro
const float DENT = 3.0;   // píxeles de cada mella
const vec3 ROOT = vec3(0.30, 0.60, 0.23);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 drawn = texture(TEXTURE, UV);
	if (is_blunt) {
		drawn = worn_blade(drawn, OPEN_AROUND(TEXTURE_PIXEL_SIZE * DENT * 1.3), floor(mod(UV / TEXTURE_PIXEL_SIZE, cell) / DENT));
	}
	float light = max(drawn.r, 0.001);
	vec2 tone = drawn.gb / light;
	float is_skin = step(0.6, light) * step(0.5, tone.x) * step(tone.x, 0.82) * step(tone.y, 0.62) * step(0.25, tone.y);
	vec2 place = floor(UV / TEXTURE_PIXEL_SIZE);
	float vein = step(0.55, fract(sin(floor(place.y / 3.0) * 12.9 + floor((place.x + place.y) / 5.0) * 78.2) * 437.5));
	float grown = level / 5.0;
	drawn.rgb = mix(drawn.rgb, ROOT * light, is_skin * min(level, 1.0) * (0.25 + 0.45 * grown + 0.3 * vein * grown));
	COLOR = drawn * tint;
}
