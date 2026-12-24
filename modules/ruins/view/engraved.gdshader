shader_type canvas_item;
// Un dibujo tallado en el piso: se queda con las líneas y los volúmenes, sin sus colores.

uniform vec4 carved : source_color = vec4(0.13, 0.10, 0.07, 1.0);
uniform vec4 worn : source_color = vec4(0.80, 0.68, 0.47, 1.0);

void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	float light = dot(seen.rgb, vec3(0.3, 0.6, 0.1));
	COLOR = vec4(mix(carved.rgb, worn.rgb, smoothstep(0.12, 0.42, light)), seen.a * 0.85);
}
