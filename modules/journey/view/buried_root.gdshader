shader_type canvas_item;
// Una raíz medio enterrada: se hunde y asoma a lo largo, el pasto le come los bordes y la luz le da de arriba.
// UV.x va a lo largo y UV.y a lo ancho.

uniform vec3 cover : source_color = vec3(0.16, 0.25, 0.14);
uniform float seed = 0.0;
uniform float wide = 10.0;   // píxeles de ancho
uniform float long = 100.0;  // y de largo

uniform bool joined = false;   // si al final se une a algo, no se mete en la tierra

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float speck(float n) {
	return fract(sin(n * 91.7 + seed) * 43758.5453);
}

float smooth_speck(float n) {
	return mix(speck(floor(n)), speck(floor(n) + 1.0), smoothstep(0.0, 1.0, fract(n)));
}

void fragment() {
	float along = UV.x * long;
	float across = (UV.y - 0.5) * 2.0;
	// En las puntas se mete en la tierra; en el medio, a veces casi
	float out_of_ground = smoothstep(0.0, 0.2, UV.x) * (joined ? 1.0 : smoothstep(1.0, 0.8, UV.x));
	out_of_ground *= 0.62 + 0.38 * smooth_speck(along / 22.0);
	// Las hojitas y terrones que la tapan, de a píxeles
	float bite = speck(floor(along / 2.0) + (across > 0.0 ? 40.0 : 0.0)) * 0.42;
	float half_seen = out_of_ground - bite * (0.35 + 0.65 * (1.0 - out_of_ground));
	vec4 drawn = texture(TEXTURE, vec2(along / 128.0, UV.y));
	float edge = abs(across);
	if (edge > out_of_ground || drawn.a < 0.3) {
		discard;
	}
	vec3 color = drawn.rgb * tint.rgb * mix(1.12, 0.6, smoothstep(-0.7, 0.9, across / max(out_of_ground, 0.1)));
	if (edge > half_seen) {
		color = cover * (0.7 + 0.45 * speck(floor(along / 2.0) + 7.0));
	}
	COLOR = vec4(color, tint.a);
}
