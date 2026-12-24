class_name HazardRepository
extends RefCounted
## Los peligros del mapa y a quiénes les puede tocar.

var map: MapData
var hazards: Array[HazardData] = []
var explorers: Array[int] = []
var others: Dictionary[int, StringName] = {}   # los demás que andan por el mapa, con su bando
var fierce: Array[int] = []   # de esos, los que atacan
var held: Dictionary[int, float] = {}   # segundos que le quedan a cada uno que está atrapado
var falling: Dictionary[int, float] = {}   # segundos que le faltan para llegar al fondo
var jumped: Dictionary[int, bool] = {}   # los que bajaron a propósito: no se golpean
var beaten: Dictionary[int, float] = {}   # exploradores tendidos en el fondo: segundos hasta que despiertan en otro lado
var held_by: Dictionary[int, HazardData] = {}   # en cuál
var comes_from: Dictionary[int, Vector2] = {}   # de qué lado venía: por ahí sale
var climbing: Dictionary[int, bool] = {}   # los que ya están saliendo
var hollows: Dictionary[Vector2, Vector2] = {}   # dónde hay algo hueco debajo, y adónde se cae

var _next_id := 1


func clear() -> void:
	hazards.clear()
	held.clear()
	falling.clear()
	beaten.clear()
	climbing.clear()
	hollows.clear()


func add(type: HazardType, place: Vector2) -> HazardData:
	var hazard := HazardData.new(_next_id, type, place)
	_next_id += 1
	hazards.append(hazard)
	return hazard
