shader_type canvas_item;
// Un pedazo de empedrado viejo: el pasto se lo come por los bordes, distinto en cada lugar.

uniform float pixel = 3.0;   // de la imagen: lo que mide cada cuadradito

varying vec2 place;
varying flat float chance;

float random(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(random(cell), random(cell + vec2(1, 0)), part.x), mix(random(cell + vec2(0, 1)), random(cell + vec2(1, 1)), part.x), part.y);
}

void vertex() {
	// Cada pedazo trae en su color de qué parte de la imagen sale, de 0 a 1, y su suerte
	place = COLOR.rg;
	chance = COLOR.b;
	COLOR = vec4(1.0);
}

void fragment() {
	vec2 dot_at = floor(place * vec2(200, 112) / pixel);
	vec2 from_middle = (dot_at * pixel / vec2(200, 112) - 0.5) * 2.0;
	float eaten = noise(dot_at / 7.0 + chance * 91.0) * 0.75 + noise(dot_at / 2.5 + chance * 37.0) * 0.35;
	vec4 stone = texture(TEXTURE, UV);
	stone.rgb *= vec3(0.62, 0.68, 0.58);   // gastada y con verdín
	stone.a *= step(length(from_middle) + eaten * 0.9, 1.15);
	COLOR = stone;
}
