shader_type canvas_item;
// El piso: a cada terreno le pone su textura, y los bordes entre uno y otro salen irregulares en vez de en rombos.

uniform sampler2D terrain : filter_nearest, repeat_disable;   // qué terreno hay en cada metro
uniform sampler2D grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D tall_grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D dirt : source_color, filter_nearest, repeat_enable;
uniform sampler2D water : source_color, filter_nearest, repeat_enable;
uniform sampler2D thicket : source_color, filter_nearest, repeat_enable;

const vec2 PERIOD = vec2(348.0, 174.0);   // cada cuánto se repite la textura, en píxeles del juego
const float DOT = 0.68;                   // el cuadradito del piso
const float WANDER = 0.55;                // cuánto se corre un borde, en metros
const int WATER = 3;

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

int kind_at(vec2 meters) {
	vec2 wander = vec2(noise(meters * 1.3), noise(meters * 1.3 + 50.0)) + 0.35 * vec2(noise(meters * 5.0), noise(meters * 5.0 + 50.0)) - 0.675;
	ivec2 cell = ivec2(floor(meters + wander * WANDER));
	if (cell != clamp(cell, ivec2(0), textureSize(terrain, 0) - 1)) {
		return 4;   // fuera del mapa todo es matorral
	}
	return int(round(texelFetch(terrain, cell, 0).r * 255.0));
}

vec3 paint(int kind, vec2 at) {
	if (kind == 1) return texture(tall_grass, at).rgb;
	if (kind == 2) return texture(dirt, at).rgb;
	if (kind == WATER) return texture(water, at + vec2(floor(TIME * 5.0) * DOT, 0.0) / PERIOD).rgb;
	if (kind == 4) return texture(thicket, at).rgb;
	return texture(grass, at).rgb;
}

void fragment() {
	vec2 at = floor(spot / DOT) * DOT;
	vec2 meters = vec2(at.y / 16.0 + at.x / 32.0, at.y / 16.0 - at.x / 32.0) / 2.0;
	int kind = kind_at(meters);
	// De a manchas se usa otra parte de la textura, para que no se note que se repite
	vec2 other = noise(meters * 0.35) + 0.1 * noise(meters * 6.0) > 0.55 ? vec2(0.37, 0.61) : vec2(0.0);
	vec3 color = paint(kind, at / PERIOD + other);
	// La orilla: tierra oscura hacia arriba, y un filo claro donde empieza el agua
	int above = kind_at(meters - vec2(0.13));
	if (kind == WATER && above != WATER) {
		color = vec3(0.24, 0.19, 0.13);
	} else if (kind == WATER && kind_at(meters - vec2(0.2)) != WATER) {
		color = mix(color, vec3(0.75, 0.88, 0.9), 0.45);
	} else if (kind != WATER && above != kind) {
		color *= 0.86;
	}
	COLOR.rgb = color;
}
