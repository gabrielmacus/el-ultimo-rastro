shader_type canvas_item;
// Algo quieto, apoyado en el piso: pasto, o tierra suelta, le tapa el borde de abajo, y el piso se oscurece alrededor de donde
// toca. Las medidas son píxeles de la imagen. Para espejarlo hay que usar la escala, no `flip_h`.

uniform vec3 cover : source_color = vec3(0.21, 0.31, 0.17);   // el color de lo que tapa
uniform float tallest = 11.0;                                 // hasta dónde sube
uniform float clump = 2.0;                                    // de qué ancho es cada hoja o terrón
// Si hay alguien adentro (SoftThing): las hojas se separan de donde está y se inclinan, más cuanto más arriba
uniform float open = 0.0;
uniform float lean = 0.0;
uniform float walker = 0.0;     // por dónde entró
uniform bool is_front = false;  // lo que va delante de quien entró: solo de `line` para abajo
uniform float line = 0.0;

const float CHUNK = 3.0;     // se corre de a cuadraditos
const float WIDE = 45.0;     // hasta dónde se separan
const float MARGIN = 14.0;   // lugar alrededor de la imagen para lo oscuro
const vec2 REACH = vec2(10.0, 5.0);
const float DARK = 0.75;
const vec3 SHADE = vec3(0.02, 0.06, 0.05);

varying vec4 tint;   // el color y la transparencia del nodo: sin esto, lo que se aclara para dejar ver se dibujaría entero

void vertex() {
	tint = COLOR;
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
	// Lo que está cerca del piso. En algo bajo, casi la mitad; en un árbol, las raíces y no las lianas
	float deep = max(tall * 0.2, min(tall * 0.42, 45.0));
	float low = smoothstep(tall - deep, tall - deep * 0.6, place.y);
	// Se lee siempre: leerla solo adentro dejaba una rayita gris en el borde
	vec2 at = UV;
	bool is_gap = false;
	if (open > 0.0 || lean != 0.0) {
		float up = clamp(1.0 - UV.y, 0.0, 1.0);
		float moved = UV.x / dot_size.x - round(lean * up / CHUNK) * CHUNK - walker;
		float apart = round(open * up * exp(-pow(moved / WIDE, 2.0)) / CHUNK) * CHUNK;
		float from = moved - sign(moved) * apart;
		is_gap = from * moved < 0.0;
		at.x = (from + walker) * dot_size.x;
	}
	vec4 drawn = textureGrad(TEXTURE, at, dFdx(UV), dFdy(UV));
	drawn *= float(at.x >= 0.0 && at.y >= 0.0 && at.x <= 1.0 && at.y <= 1.0 && !is_gap);
	float shade = 0.0;
	if (low > 0.0) {
		float column = floor(place.x / clump);
		float blade = floor((0.25 + 0.75 * speck(column)) * tallest * low);
		vec2 below = UV + vec2(0.0, blade) * dot_size;
		if (drawn.a > 0.5 && SOLID(below) < 0.5) {
			drawn.rgb = cover * (0.72 + 0.4 * speck(column + 7.0));
		}
		for (float ring = 0.35; ring < 1.1; ring += 0.32) {
			for (float turn = 0.0; turn < 8.0; turn += 1.0) {
				float angle = (turn + ring * 1.6) * 0.7854;
				vec2 near = UV + (vec2(cos(angle), sin(angle)) * REACH * ring + vec2(0.0, -1.5)) * dot_size;
				shade += SOLID(near) / 24.0;
			}
		}
		shade = smoothstep(0.0, 0.6, shade) * DARK * low * (is_gap ? 0.4 : 1.0);
	}
	if (is_front) {
		// El corte no es una línea derecha: cada hoja llega hasta donde llega
		drawn.a *= step(line - 9.0 * speck(floor(place.x / 4.0)), place.y);
		shade = 0.0;
	}
	float whole = drawn.a + shade * (1.0 - drawn.a);
	COLOR = vec4(mix(SHADE, drawn.rgb, drawn.a / max(whole, 0.001)), whole) * tint;
}
