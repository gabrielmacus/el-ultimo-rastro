shader_type canvas_item;
render_mode unshaded;   // se ve igual de noche
// El borde de un dibujo, por afuera, y nada más.

uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);   // qué parte de la imagen es: donde empieza y donde termina
uniform float width = 3.0;    // píxeles de la imagen: un cuadradito del dibujo
// Lo mismo que hace grounded.gdshader con lo blando, para ir pegado
uniform float lean = 0.0;
uniform float wind = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
	float phase = MODEL_MATRIX[3].x * 0.021;
	float breeze = wind * (sin(TIME * 1.1 + phase) + 0.4 * sin(TIME * 2.3 + phase * 3.1));
	VERTEX.x += (lean + breeze) * (1.0 - UV.y);
}

#define SOLID(at) (at.x < cell.x || at.y < cell.y || at.x > cell.z || at.y > cell.w ? 0.0 : step(0.5, textureLod(TEXTURE, at, 0.0).a))

void fragment() {
	float near = 0.0;
	for (float turn = 0.0; turn < 8.0; turn += 1.0) {
		vec2 at = UV + vec2(cos(turn * 0.7854), sin(turn * 0.7854)) * width * TEXTURE_PIXEL_SIZE;
		near = max(near, SOLID(at));
	}
	COLOR = vec4(tint.rgb, tint.a * near * (1.0 - SOLID(UV)));
}
