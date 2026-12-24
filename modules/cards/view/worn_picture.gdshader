shader_type canvas_item;
render_mode unshaded;   // se lee igual de noche
// El dibujo de una carta cuando su objeto quedó sin filo.

#include "res://shared/view/worn_blade.gdshaderinc"

const float DENT = 6.0;   // píxeles de cada mella

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	COLOR = tint * worn_blade(texture(TEXTURE, UV), OPEN_AROUND(TEXTURE_PIXEL_SIZE * DENT * 1.3), floor(UV / TEXTURE_PIXEL_SIZE / DENT));
}
