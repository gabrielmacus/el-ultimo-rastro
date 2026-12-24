shader_type canvas_item;
// Lo oscuro del piso pegado al pie que pisa, en el cuadro que se está viendo de una hoja: la forma del pie, desparramada y suave.

uniform float floor_at = 0.0;   // dónde pisa, en píxeles de toda la hoja
uniform float slack = 10.0;     // cuánto más arriba puede haber otro pie apoyado

const float WIDE = 9.0;    // píxeles que se desparrama a los costados
const float FLAT = 4.0;    // y hacia arriba y abajo
const float DARK = 0.6;

void fragment() {
	float y = UV.y / TEXTURE_PIXEL_SIZE.y;
	float shade = 0.0;
	float total = 0.0;
	for (float up = -1.0; up <= 1.0; up += 0.25) {
		for (float aside = -1.0; aside <= 1.0; aside += 0.25) {
			float weight = max(0.0, 1.0 - length(vec2(aside, up)));
			vec2 place = vec2(aside * WIDE, up * FLAT);
			float from = y + place.y;
			// Solo la suela: lo de más arriba no toca el piso
			float sole = smoothstep(floor_at - slack - 2.0, floor_at - slack + 2.0, from) * step(from, floor_at + 1.0);
			shade += weight * sole * step(0.5, textureLod(TEXTURE, UV + place * TEXTURE_PIXEL_SIZE, 0.0).a);
			total += weight;
		}
	}
	COLOR = vec4(0.02, 0.07, 0.06, smoothstep(0.0, 0.7, shade / total) * DARK);
}
