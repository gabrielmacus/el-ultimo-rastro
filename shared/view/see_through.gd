class_name SeeThrough
extends Node
## Que nadie importante quede escondido: lo alto que lo tapa se vuelve medio transparente. Vale para cualquier StillSprite
## alto del mapa y para cualquiera que esté en el grupo SEEN: el explorador, y quien avisa o persigue.

const SEEN := &"seen_through_things"
const COVERS := &"covers"
const EVERY := 0.1   # segundos entre una mirada y otra

var _wait := 0.0


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0:
		return
	_wait = EVERY
	look()


func look() -> void:
	var bodies: Array[Vector2] = []
	for body: Node2D in get_tree().get_nodes_in_group(SEEN):
		bodies.append(body.global_position)
	var covers := get_tree().get_nodes_in_group(COVERS)
	var most: Dictionary[StillSprite, int] = {}
	for body in bodies:
		var over := covers.filter(func(cover: StillSprite) -> bool: return cover.hides(body))
		for cover: StillSprite in over:
			most[cover] = maxi(most.get(cover, 0), over.size())
	for cover: StillSprite in covers:
		cover.let_see(most.get(cover, 0))


## Entra o sale de los que se tienen que ver siempre.
static func keep_seen(body: Node2D, is_seen: bool) -> void:
	if is_seen == body.is_in_group(SEEN):
		return
	if is_seen:
		body.add_to_group(SEEN)
	else:
		body.remove_from_group(SEEN)
