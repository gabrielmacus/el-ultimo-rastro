class_name AnimalType
extends Resource
## Ficha de quien anda por el mapa y puede pelear: un animal o alguien de una tribu. Todos son la misma clase con
## distintos datos.

@export var display_name: String
@export var health := 10
@export var moves: Array[AnimalMove] = []
@export var loot: Dictionary[ResourceType, int] = {}
## Cartas que se pueden ganar al vencerlo: se ofrecen algunas, y se elige una.
@export var rewards: Array[CardType] = []
## Si nada lo asusta.
@export var fearless := false
@export_group("Con los demás")
## Los del mismo bando no se pelean entre ellos.
@export var side: StringName = &"wild"
## A los de estos bandos los ataca apenas los ve, tenga el carácter que tenga.
@export var enemies: Array[StringName] = []
@export_group("En el mapa")
@export var temper := Temper.Kind.HUNTS
## Hasta dónde deja que se le acerquen, si se defiende. En metros.
@export var space := 3.0
## Cuánto tarda en volver a las andadas después de una pelea sin ganador. En minutos del juego.
@export var calm_minutes := 90
@export var fears_fire := true
## Si camina a la par de los suyos.
@export var walks_together := false
## Si acecha: persigue escondido en el pasto alto, y salta recién a esta distancia, en metros. 0 = no acecha.
@export var pounces_from := 0.0
## Si al ganarle a otro en el mapa se queda comiendo, y después anda tranquilo.
@export var eats_prey := false
## Si duerme, a cuántos metros lo despierta alguien que corre. 0 = el ruido no lo despierta.
@export var hears := 0.0
## Si no se da por vencido: después de una pelea se queda aturdido un momento y vuelve a buscar al explorador.
@export var never_gives_up := false
@export var roam_speed := 1.5    # metros por segundo
@export var chase_speed := 4.0   # metros por segundo
@export var sight := 6.0         # metros
@export var sight_at_night := 10.0   # metros
