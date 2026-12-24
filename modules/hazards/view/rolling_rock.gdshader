shader_type canvas_item;
// Una piedra redonda que gira de verdad: la luz queda quieta y lo que gira son sus grietas y su musgo.

uniform mat3 turn;                   // de lo que se ve a la cara de la piedra que toca ahí
const float GRID = 72.0;             // cuadraditos de lado a lado
const vec3 SUN = vec3(-0.45, 0.78, 0.43);
const vec3 STONE = vec3(0.47, 0.46, 0.44);
const vec3 MOSS = vec3(0.36, 0.4, 0.16);

float speck(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	return mix(
		mix(mix(speck(i), speck(i + vec3(1, 0, 0)), f.x), mix(speck(i + vec3(0, 1, 0)), speck(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(speck(i + vec3(0, 0, 1)), speck(i + vec3(1, 0, 1)), f.x), mix(speck(i + vec3(0, 1, 1)), speck(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	vec2 at = ((floor(UV * GRID) + 0.5) / GRID * 2.0 - 1.0) * 1.1;
	at.y = -at.y;
	float far = length(at);
	vec3 rim = turn * vec3(at / max(far, 0.001), 0.0);
	float size = 1.0 - 0.13 * noise(rim * 2.2 + 7.0);   // no es una bola perfecta
	vec3 seen = vec3(at, sqrt(max(0.0, size * size - far * far))) / size;
	vec3 face = turn * seen;
	// Facetas: cada bulto mira para un lado un poco distinto
	vec3 bump = vec3(noise(face * 3.0), noise(face * 3.0 + 20.0), noise(face * 3.0 + 40.0)) - 0.5;
	float light = clamp(dot(normalize(seen + (transpose(turn) * bump) * 0.9), SUN), 0.0, 1.0);
	float shade = floor((0.32 + 0.85 * light) * 7.0 + 0.5) / 7.0;
	vec3 color = STONE * shade * (0.9 + 0.2 * noise(face * 14.0));
	float moss = noise(face * 2.4 + 11.0) + 0.25 * noise(face * 9.0);
	color = moss > 0.82 ? MOSS * (shade + 0.15) : color;
	float crack = abs(noise(face * 2.8 + 31.0) - 0.5);
	color *= crack < 0.025 ? 0.5 : 1.0;
	color *= far > size - 0.05 ? 0.35 : 1.0;   // el contorno
	COLOR = vec4(color, far <= size ? 1.0 : 0.0);
}
