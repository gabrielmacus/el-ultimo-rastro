class_name RuinSounds
extends Resource
## Ficha de lo que se oye adentro de una ruina.

@export_group("Mientras dura")
@export var ambience: SoundType
## Las paredes, mientras avanzan.
@export var walls: SoundType
@export var rock: SoundType
@export var collapse: SoundType
## Los fuegos de la entrada, de cerca.
@export var fire: SoundType
@export_group("Una vez")
## Cada tanto, a lo lejos.
@export var far_thud: SoundType
## Las puertas que se traban, o se destraban.
@export var slab: SoundType
@export var lever: SoundType
@export var column: SoundType
## Se mueve toda: sacaron algo.
@export var stirs: SoundType
