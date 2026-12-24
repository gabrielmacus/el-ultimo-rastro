class_name WalkSheet
extends Resource
## Ficha del dibujo de alguien que camina: su hoja y cómo se la lee. Cada fila es una dirección. En cada fila, la primera
## columna es quieto y las demás son los pasos.

const STEPS := 10
const SLOWER := 0.85   # cuánto tiene que bajar esa velocidad para volver: así no va y viene en el límite
const SLACK := deg_to_rad(8)   # para no saltar entre dos direcciones cuando camina justo en el medio

@export var texture: Texture2D
## Si se tiñe: rojo donde va el color de la tela y verde donde va el de las plumas.
@export var mask: Texture2D
## 8 = una por dirección: frente, y sigue girando por la derecha hasta dar la vuelta.
## 1 = solo la diagonal de frente a la derecha, que se espeja para ir a la izquierda.
@export_enum("Espejada:1", "Ocho direcciones:8") var rows := 8
## De píxeles de la hoja a píxeles del juego.
@export var size := 0.34
## Dónde pisa, en píxeles de su cuadro.
@export var feet := Vector2(128, 228)
## Cuántos metros avanza en una vuelta entera de la animación, en cada fila. Sale de medir los pies en la hoja
## (`comfy/herramientas/zancada.py`). Con uno solo, vale para todas.
@export var strides := PackedFloat32Array([1.8])
## En qué pasos (de 1 a 10) se apoya un pie. Sale de medir la hoja (`comfy/herramientas/pisadas.py`).
@export var footfalls := PackedInt32Array([1, 6])
## Arrastra un pie: ese sí se desliza por el piso, y no pisa. El otro queda plantado como el de cualquiera.
@export var drags_a_foot := false
## Al caer queda panza arriba, como un animal de cuatro patas. Si no, queda acostado.
@export var falls_on_back := false
## Es más largo que ancho, como un animal: en diagonal, pisa a distinta altura adelante y atrás.
@export var is_long := false
## Lleva algo en una mano. Espejado, le cambiaría de mano al girar: cada dirección va con su propio dibujo.
@export var carries_on_one_side := false
@export_group("Ir más rápido")
## La hoja que se usa desde esa velocidad, por ejemplo corriendo. Sin ninguna, usa siempre esta.
@export var faster: WalkSheet
## Metros por segundo.
@export var faster_from := 2.5


## La fila para mirar hacia ese lado del mundo: la que en pantalla mira más parecido. Sigue en la que está si la diferencia
## es poca. Se compara en pantalla porque ahí el mundo se ve aplastado: si no, yendo en diagonal quedaba de frente.
func row_toward(direction: Vector2, current: int) -> int:
	if rows == 1:
		return 0
	var toward := IsoProjection.to_screen(direction).angle()
	var best := current
	var smallest := _turn_to(current, toward) - SLACK
	for row in rows:
		if _turn_to(row, toward) < smallest:
			smallest = _turn_to(row, toward)
			best = row
	return best


# Cuánto le falta girar a lo dibujado en esa fila. En el mundo, el frente es la diagonal (1, 1)
func _turn_to(row: int, toward: float) -> float:
	return absf(angle_difference(IsoProjection.to_screen(Vector2.from_angle(PI / 4 - row * PI / 4)).angle(), toward))


## Si hay que espejar el dibujo. Yendo derecho hacia arriba o hacia abajo, queda como estaba.
func is_mirrored_toward(direction: Vector2, current: bool) -> bool:
	if rows != 1:
		return false
	var sideways := direction.normalized().x - direction.normalized().y
	return current if absf(sideways) < 0.2 else sideways < 0


## La hoja para esa velocidad. Sigue en la que está si la diferencia es poca.
func gait_at(speed: float, current: WalkSheet) -> WalkSheet:
	if faster == null or speed < faster_from * (SLOWER if current != self else 1.0):
		return self
	return faster.gait_at(speed, current)


## Cuánto baja la línea donde pisa, hacia la derecha: la de la diagonal del mundo hacia la que mira.
func slope_of(row: int) -> float:
	if not is_long or row % 2 == 0:
		return 0
	# Hacia el lado al que cae la sombra, un poco menos: si no, quedaría aplastada en una línea
	return 0.5 if row in [1, 5] else -0.38


func stride_of(row: int) -> float:
	return strides[mini(row, strides.size() - 1)]


## Cuántas veces se apoyó un pie entre dos momentos, en vueltas: aunque se saltee cuadros, no pierde ni repite ninguna.
func footfalls_between(before: float, after: float) -> int:
	var count := 0
	for step in footfalls:
		var at := float(step - 1) / STEPS
		count += floori(after - at) - floori(before - at)
	return count


## La columna, según cuántas vueltas lleva dadas.
func column_at(turns: float) -> int:
	return 1 + posmod(floori(turns * STEPS), STEPS)
