class_name TribeRepository
extends RefCounted
## Las dos tribus de la zona y su gente.

var opinions: Dictionary[TribeType, OpinionData] = {}   # de todas las tribus: van de zona en zona
var visited: TribeType   # con quiénes está el explorador
var saved: Array[TribeType] = []   # a quiénes dejó de atacar el que ahora pelea con el explorador
var lost_friend: TribeType   # de quiénes era el que cayó al lado del explorador, en esta pelea
var explorers: Array[int] = []
var map: MapData
var owner: TribeType   # la de la aldea
var visitor: TribeType   # la que anda de paso
var home := Vector2.ZERO   # dónde está la aldea

var _people: Dictionary[int, TribeType] = {}
var _residents: Array[int] = []


func add(id: int, tribe: TribeType, is_resident: bool) -> void:
	_people[id] = tribe
	if is_resident:
		_residents.append(id)


func remove(id: int) -> void:
	_people.erase(id)
	_residents.erase(id)


func of(tribe: TribeType) -> Array[int]:
	return _people.keys().filter(func(id: int) -> bool: return _people[id] == tribe)


func tribe_of(id: int) -> TribeType:
	return _people.get(id)


func count(are_residents: bool) -> int:
	return _residents.size() if are_residents else _people.size() - _residents.size()
