shader_type canvas_item;
// Solo la forma del dibujo, de un color parejo: el del nodo.

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	COLOR = vec4(tint.rgb, tint.a * step(0.35, texture(TEXTURE, UV).a));
}
