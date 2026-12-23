shader_type canvas_item;
// Solo la forma del dibujo, de un color parejo.

void fragment() {
	COLOR = vec4(1.0, 1.0, 1.0, step(0.5, texture(TEXTURE, UV).a));
}
