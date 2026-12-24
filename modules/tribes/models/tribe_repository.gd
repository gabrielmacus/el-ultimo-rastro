class_name TribeRepository
extends RefCounted
## Las tribus de la zona y su gente.

var opinions: Dictionary[TribeType, OpinionData] = {}   # de todas las tribus: van de zona en zona
var visited: TribeType   # con quiénes está el explorador
var with := 0   # con cuál de ellos, si es uno solo
var saved: Array[TribeType] = []   # a quiénes dejó de atacar el que ahora pelea con el explorador
var lost_friend: TribeType   # de quiénes era el que cayó al lado del explorador, en esta pelea
var explorers: Array[int] = []
var map: MapData
var owner: TribeType   # la de la aldea
var visitors: Array[TribeType] = []   # las que andan de paso
var guardian: TribeType   # la que cuida el paso a la otra zona
var guards: Array[int] = []   # los que lo están cuidando
var post := Vector2.ZERO   # dónde queda ese paso
var news: Array[NewsData] = []   # lo que alguno sabe y todavía no les contó a los suyos
var home := Vector2.ZERO   # dónde está la aldea

var _people: Dictionary[int, TribeType] = {}
var _residents: Array[int] = []


func add(id: int, tribe: TribeType, is_resident: bool) -> void:
	_people[id] = tribe
	if is_resident:
		_residents.append(id)


func remove(id: int) -> void:
	_people.erase(id)
	news = news.filter(func(one: NewsData) -> bool: return one.teller != id)
	_residents.erase(id)
	guards.erase(id)


func of(tribe: TribeType) -> Array[int]:
	return _people.keys().filter(func(id: int) -> bool: return _people[id] == tribe)


## Los que andan de paso: ni viven en la aldea ni cuidan el paso.
func passing(tribe: TribeType) -> int:
	return of(tribe).filter(func(id: int) -> bool: return id not in guards and id not in _residents).size()


func tribe_of(id: int) -> TribeType:
	return _people.get(id)


## Lo que uno sabe y los suyos todavía no.
func grudge(id: int) -> int:
	var sum := 0
	for one in news:
		sum += one.worth if one.teller == id and id != 0 else 0
	return sum


func count(are_residents: bool) -> int:
	return _residents.size() if are_residents else _people.size() - _residents.size() - guards.size()
