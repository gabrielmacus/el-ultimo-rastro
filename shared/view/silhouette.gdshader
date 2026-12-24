shader_type canvas_item;
// Solo la forma del dibujo, de un color parejo: el del nodo.
// En el piso, un hueco angosto (entre la cola y la pata, entre el brazo y el arma) se ve como una mancha clara: se rellena.

const int STEPS = 10;

uniform float fills = 0.0;   // píxeles de ancho del hueco más grande que se rellena

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	bool is_body = texture(TEXTURE, UV).a >= 0.35;
	if (!is_body && fills > 0.0) {
		// Hay cuerpo a los dos lados, y entre los dos no pasan de ese ancho
		float left = fills;
		float right = fills;
		for (int i = STEPS; i > 0; i--) {
			float away = fills * float(i) / float(STEPS);
			if (textureLod(TEXTURE, UV - vec2(away * TEXTURE_PIXEL_SIZE.x, 0.0), 0.0).a >= 0.35) {
				left = away;
			}
			if (textureLod(TEXTURE, UV + vec2(away * TEXTURE_PIXEL_SIZE.x, 0.0), 0.0).a >= 0.35) {
				right = away;
			}
		}
		is_body = left + right <= fills;
	}
	COLOR = vec4(tint.rgb, is_body ? tint.a : 0.0);
}
