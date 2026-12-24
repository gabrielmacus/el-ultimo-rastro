class_name TakenSprite
extends TribesmanSprite
## Alguien de una tribu al que tomó la planta. Es el dibujo de su gente con otros colores, hasta que tenga el suyo.

const SKIN := Color(0.78, 0.95, 0.68)     # el tono de todo el cuerpo
const ASLEEP := Color(0.6, 0.75, 0.55)
const GLOW := Color(0.7, 1.0, 0.45)       # la savia: así se los distingue en la oscuridad
const ROOTS := Color("33491f")
const LEAVES := Color("8fb457")
const NODS := 1.4                         # segundos

var _holder: AnimalView
var _nod := 0.0


func _ready() -> void:
	super()
	_dye.shader = DYE
	_dye.set_shader_parameter("cloth", ROOTS)
	_dye.set_shader_parameter("feathers", LEAVES)
	picture.material = _dye
	_holder = get_parent() as AnimalView
	add_child(RuinView.glow(Vector2.UP * 26, 0.6, GLOW, 0.75))


# Dormido se mece apenas, de pie
func _process(delta: float) -> void:
	super(delta)
	if _holder == null:
		return
	var is_asleep := AnimalsModule.get_mood.handle(_holder.animal_id) == Mood.Kind.ASLEEP
	picture.self_modulate = picture.self_modulate.lerp(ASLEEP if is_asleep else SKIN, minf(1, delta * 3))
	_nod += delta
	if is_asleep:
		picture.rotation = sin(_nod * TAU / (NODS * 3)) * 0.04
