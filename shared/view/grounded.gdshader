shader_type canvas_item;
// Algo quieto, apoyado en el piso: el pasto le tapa un poco el borde de abajo, y el piso se oscurece justo donde toca.
// Las medidas son píxeles de la imagen. Para espejarlo hay que usar la escala, no `flip_h`.

const float MARGIN = 14.0;   // lugar alrededor de la imagen para lo oscuro
const float REACH = 11.0;    // hasta dónde se oscurece
const float DARK = 0.62;
const float GRASS = 7.0;     // lo más alto que tapa el pasto
const vec3 SHADE = vec3(0.02, 0.07, 0.06);

void vertex() {
	vec2 side = UV * 2.0 - 1.0;
	VERTEX += side * MARGIN;
	UV += side * MARGIN * TEXTURE_PIXEL_SIZE;
}

#define SOLID(at) (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0 ? 0.0 : step(0.5, textureLod(TEXTURE, at, 0.0).a))

float speck(float n) {
	return fract(sin(n * 91.7) * 43758.5453);
}

void fragment() {
	vec2 dot_size = TEXTURE_PIXEL_SIZE;
	vec2 place = floor(UV / dot_size);
	float tall = 1.0 / dot_size.y;
	// Lo que está cerca del piso. En algo bajo, casi todo; en un árbol, las raíces y no las lianas
	float deep = max(tall * 0.2, min(tall * 0.5, 45.0));
	float low = smoothstep(tall - deep, tall - deep * 0.6, place.y);
	vec4 drawn = UV.x < 0.0 || UV.y < 0.0 || UV.x > 1.0 || UV.y > 1.0 ? vec4(0.0) : texture(TEXTURE, UV);
	float shade = 0.0;
	if (low > 0.0) {
		float blade = floor(speck(floor(place.x / 2.0)) * GRASS * low);
		vec2 below = UV + vec2(0.0, blade) * dot_size;
		drawn.a *= SOLID(below);
		for (float up = 1.0; up <= REACH; up += 2.0) {
			for (float aside = -4.0; aside <= 4.0; aside += 4.0) {
				vec2 above = UV + vec2(aside, -up) * dot_size;
				shade = max(shade, SOLID(above) * (1.0 - up / (REACH + 1.0)));
			}
		}
		shade *= DARK * low;
	}
	float whole = drawn.a + shade * (1.0 - drawn.a);
	COLOR = vec4(mix(SHADE, drawn.rgb, drawn.a / max(whole, 0.001)), whole);
}
