shader_type canvas_item;
// Lo oscuro del piso pegado al pie que pisa, en el cuadro que se está viendo de una hoja.

uniform float floor_at = 0.0;   // dónde pisa, en píxeles de toda la hoja
uniform float slack = 10.0;     // cuánto más arriba puede haber otro pie apoyado

const float REACH = 7.0;
const float DARK = 0.6;

void fragment() {
	float y = UV.y / TEXTURE_PIXEL_SIZE.y;
	float shade = 0.0;
	if (y > floor_at - slack && y < floor_at + REACH) {
		for (float up = 1.0; up <= REACH; up += 1.0) {
			for (float aside = -3.0; aside <= 3.0; aside += 3.0) {
				shade = max(shade, step(0.5, textureLod(TEXTURE, UV + vec2(aside, -up) * TEXTURE_PIXEL_SIZE, 0.0).a) * (1.0 - up / (REACH + 1.0)));
			}
		}
	}
	COLOR = vec4(0.02, 0.07, 0.06, shade * DARK);
}
