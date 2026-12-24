shader_type canvas_item;
// Lo que ya está pintado en PaintedThings: solo queda mecerlo. Cuánto, está guardado en las esquinas de cada dibujo.

uniform float most = 0.25;
uniform sampler2D sheet : filter_nearest;   // la misma imagen: TEXTURE no se puede leer en vertex()

varying vec4 tint;

void vertex() {
	tint = COLOR;
	// Lo mismo que hace grounded.gdshaderinc: la base no se mueve
	float sway = texelFetch(sheet, ivec2(round(UV / TEXTURE_PIXEL_SIZE)), 0).r * most;
	float phase = MODEL_MATRIX[3].x * 0.021;
	VERTEX.x += sway * max(-VERTEX.y, 0.0) * (sin(TIME * 1.1 + phase) + 0.4 * sin(TIME * 2.3 + phase * 3.1));
}

void fragment() {
	COLOR = texture(TEXTURE, UV) * tint;
}
