class_name StoryRepository
extends RefCounted
## Las historias de esta partida.

var stories: Array[StoryData] = []
var way := PackedVector2Array()   # el camino que sigue el explorador en este mapa, en metros
