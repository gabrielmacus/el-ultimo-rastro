class_name AnimalData
extends WalkState
## Uno de los que andan por el mapa, animal o persona: qué es y en qué anda.

var type: AnimalType
var is_person := false
var welcome := Feeling.Kind.IGNORES   # si es una persona, lo que le provoca un explorador: lo dice su tribu
var has_home := false
var home := Vector2.ZERO   # si vive en algún lado, no se aleja
var is_posted := false   # cuida un lugar: no se mueve de `home`. De noche se guía por el oído
var mood := Mood.Kind.ROAMING
var target := 0   # a quién le presta atención
var sees_explorer := false
var fears: Array[int] = []   # de quiénes escapa
var rival := 0   # con quién se está peleando
var stands := Vector2.ZERO   # peleando: de qué lado del medio se plantó
var circles := false   # si a mitad de la pelea cambian de lado
var fights_on := false   # viene de la pelea de un explorador: esta la sigue hasta el final
var is_beaten := false   # ya se sabe que el próximo golpe lo tumba
var cover := Vector2.ZERO   # el pasto donde se esconde, si acecha
var hides_in := 0.0   # segundos hasta buscar otro más cerca
var is_hidden := false   # si ahora lo tapa el pasto
var is_asleep := false
var unrest := 0.0   # de 0 a 1: dormido, cuánto lo molestó el ruido. Con 1 se despierta
var disturbed_by := 0   # a quién oyó
var still_for := 0.0   # segundos que le falta quedarse quieto: recién despierta, o quedó aturdido
var busy_for := 0.0   # segundos que lleva peleando, persiguiendo a otro o saludando
var calm_until := 0.0   # minuto del juego hasta el que no le presta atención a un explorador
var eats_until := 0.0   # minuto del juego hasta el que come lo que cazó
var leaves_until := 0.0   # minuto del juego hasta el que se aleja, si antes no llega lejos


const GETS_UP := 1.8   # segundos
const STIRS := 0.9     # segundos de ruido cerca hasta que se despierta
const SETTLES := 1.6   # y de silencio, hasta que se vuelve a dormir


func _init(animal_type: AnimalType) -> void:
	type = animal_type


func wake() -> void:
	is_asleep = false
	unrest = 0
	still_for = GETS_UP


func feeling_for_explorers() -> Feeling.Kind:
	return welcome if is_person else Feeling.by_temper(type.temper)


## Si al encontrarse con un explorador puede haber pelea.
func would_fight_explorers() -> bool:
	return feeling_for_explorers() not in [Feeling.Kind.IGNORES, Feeling.Kind.GREETS]
