shader_type canvas_item;
// El piso: a cada terreno le pone su textura, y los bordes entre uno y otro salen irregulares en vez de en rombos.

uniform sampler2D terrain : filter_nearest, repeat_disable;   // qué terreno hay en cada metro
uniform bool only_water = false;   // el agua se mueve: va aparte de lo que se pinta una sola vez
uniform float strength = 1.0;      // encima de las sombras va otra vez, más transparente
uniform sampler2D grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D tall_grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D dirt : source_color, filter_nearest, repeat_enable;
uniform sampler2D water : source_color, filter_nearest, repeat_enable;
uniform sampler2D thicket : source_color, filter_nearest, repeat_enable;

const vec2 PERIOD = vec2(348.0, 174.0);   // cada cuánto se repite la textura, en píxeles del juego
const float DOT = 0.68;                   // el cuadradito del piso
const float WANDER = 0.6;                 // cuánto se corre un borde, en metros
const int WATER = 3;
const vec3 WATER_TONE = vec3(0.139, 0.335, 0.43);
const vec3 MUD = vec3(0.2, 0.145, 0.095);

varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float speck(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(speck(i), speck(i + vec2(1.0, 0.0)), f.x), mix(speck(i + vec2(0.0, 1.0)), speck(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Qué terreno se ve ahí: el que más pesa entre los cuatro metros que lo rodean, así las esquinas salen redondas. En `share`
// queda cuánto pesa: 1 es bien adentro.
int kind_at(vec2 meters, out float share) {
	vec2 wander = vec2(noise(meters * 1.3), noise(meters * 1.3 + 50.0)) + 0.5 * vec2(noise(meters * 5.0), noise(meters * 5.0 + 50.0)) - 0.75;
	vec2 at = meters - 0.5 + wander * WANDER;
	ivec2 cell = ivec2(floor(at));
	vec2 f = fract(at);
	vec4 weights = vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y);
	ivec4 kinds;
	for (int i = 0; i < 4; i++) {
		ivec2 one = cell + ivec2(i % 2, i / 2);
		bool is_inside = one == clamp(one, ivec2(0), textureSize(terrain, 0) - 1);
		kinds[i] = is_inside ? int(round(texelFetch(terrain, one, 0).r * 255.0)) : 4;   // fuera del mapa todo es matorral
	}
	int best = 4;
	share = 0.0;
	for (int i = 0; i < 4; i++) {
		float total = 0.0;
		for (int j = 0; j < 4; j++) {
			total += kinds[j] == kinds[i] ? weights[j] : 0.0;
		}
		if (kinds[i] == WATER) {
			total -= 0.12;   // en la duda es orilla: lo que crece al lado no queda con la base en el agua
		}
		if (total > share) {
			share = total;
			best = kinds[i];
		}
	}
	return best;
}

vec3 paint(int kind, vec2 at) {
	if (kind == 1) return texture(tall_grass, at).rgb;
	if (kind == 2) return texture(dirt, at).rgb;
	if (kind == WATER) return (texture(water, at + vec2(floor(TIME * 3.0) * DOT, 0.0) / PERIOD).rgb - WATER_TONE) * 1.7 + WATER_TONE;
	if (kind == 4) return texture(thicket, at).rgb;
	return texture(grass, at).rgb;
}

void fragment() {
	vec2 at = floor(spot / DOT) * DOT;
	vec2 meters = vec2(at.y / 16.0 + at.x / 32.0, at.y / 16.0 - at.x / 32.0) / 2.0;
	float share;
	int kind = kind_at(meters, share);
	if (only_water && kind != WATER) {
		discard;
	}
	// De a manchas se usa otra parte de la textura, para que no se note que se repite
	vec2 other = noise(meters * 0.35) + 0.1 * noise(meters * 6.0) > 0.55 ? vec2(0.37, 0.61) : vec2(0.0);
	vec3 color = paint(kind, at / PERIOD + other);
	float share_above;
	int above = kind_at(meters - vec2(0.12), share_above);
	if (kind == WATER) {
		// Barro en la orilla, después agua baja y clara, y adentro más oscura
		float depth = share + 0.25 * (noise(meters * 4.0) - 0.5);
		color = mix(mix(color, vec3(0.2, 0.39, 0.38), 0.6), color * 0.8, smoothstep(0.4, 0.88, depth));
		// Reflejos: rayitas claras que van y vienen
		float glint = noise(vec2(at.x / 26.0 + TIME * 0.12, at.y / 3.0)) * noise(vec2(at.x / 60.0, at.y / 40.0 + TIME * 0.05));
		if (glint > 0.56) {
			color = mix(color, vec3(0.42, 0.62, 0.68), 0.4);
		}
		if (above != WATER) {
			// El borde del barranco: oscuro abajo y tierra más clara arriba
			float share_near;
			color = kind_at(meters - vec2(0.06), share_near) == WATER ? MUD * 0.8 : MUD * 1.6;
		} else if (share < 0.44 + 0.1 * noise(meters * 7.0)) {
			color = mix(color, MUD * 1.7, 0.55);
		}
	} else if (above != kind) {
		color *= 0.8;
	}
	COLOR = vec4(color, strength);
}
