class_name MapCurtain
extends RefCounted
## Mientras algo tapa la pantalla entera (una pelea, un lugar), el mapa no se dibuja: no se ve y pesa lo mismo. Nadie se entera:
## para el juego sigue estando visible.

static var is_closed := false

static var _map: RID


## Recién cuando ya no se ve nada del mapa. `cover` es la capa que lo tapa, que cuelga del mapa.
static func close(cover: Node) -> void:
	var above := cover.get_parent()
	while above != null:
		if above is CanvasItem:
			_map = (above as CanvasItem).get_canvas_item()
		above = above.get_parent()
	if _map.is_valid():
		is_closed = true
		RenderingServer.canvas_item_set_visible(_map, false)


## Antes de que se vuelva a ver.
static func open() -> void:
	if is_closed:
		RenderingServer.canvas_item_set_visible(_map, true)
	is_closed = false
	_map = RID()
