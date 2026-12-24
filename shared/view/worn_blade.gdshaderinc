// El metal sin filo: opaco, con óxido y mellado en el borde. El metal se reconoce porque es claro y casi no tiene color.

// Si algo de alrededor está vacío, es el borde. Es una macro porque la imagen no se puede pasar a una función.
#define OPEN_AROUND(reach) min(min(texture(TEXTURE, UV + vec2(-1.0, -1.0) * (reach)).a, texture(TEXTURE, UV + vec2(1.0, -1.0) * (reach)).a), \
	min(texture(TEXTURE, UV + vec2(-1.0, 1.0) * (reach)).a, texture(TEXTURE, UV + vec2(1.0, 1.0) * (reach)).a))

const vec3 NICK = vec3(0.13, 0.10, 0.09);   // las mellas, como el borde del dibujo

// `place`: el punto adentro de su cuadro, en mellas. Así quedan quietas de un cuadro a otro.
vec4 worn_blade(vec4 drawn, float open, vec2 place) {
	float light = max(max(drawn.r, drawn.g), drawn.b);
	float dark = min(min(drawn.r, drawn.g), drawn.b);
	float is_metal = step(0.42, light) * step(light - dark, light * 0.125) * step(0.5, drawn.a);
	float rust = step(0.55, fract(sin(dot(place, vec2(12.9, 78.2))) * 437.5));
	vec3 dull = light * mix(vec3(0.70, 0.67, 0.63), vec3(0.72, 0.45, 0.28), rust);
	float notch = step(open, 0.5) * step(0.68, fract(sin(floor((place.x + place.y * 2.0) / 2.0) * 91.7) * 215.3));
	return vec4(mix(drawn.rgb, mix(dull, NICK, notch), is_metal), drawn.a);
}
