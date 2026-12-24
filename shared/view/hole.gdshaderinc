// Quien está en un pozo: lo que queda bajo el piso se ve solo por el hueco.
uniform vec2 hole_at = vec2(0.0);     // en pantalla del mapa
uniform vec2 hole_half = vec2(0.0);   // 0 = no está en ninguno
uniform float ground_at = 0.0;        // a qué altura de la pantalla está el piso donde se apoya

varying vec2 place_in_hole;

float seen_in_hole() {
	if (hole_half.x <= 0.0 || place_in_hole.y < ground_at) {
		return 1.0;
	}
	vec2 from = (place_in_hole - hole_at) / hole_half;
	return step(dot(from, from), 1.0);
}
