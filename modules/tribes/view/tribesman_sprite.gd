class_name TribesmanSprite
extends WalkerSprite
## Alguien de una tribu. Todas usan el mismo dibujo: se las reconoce por el color de la ropa y de las plumas.

const DYE: Shader = preload("res://modules/tribes/view/dye.gdshader")

var _dye := ShaderMaterial.new()


func wear(tribe: TribeType) -> void:
	_dye.shader = DYE
	_dye.set_shader_parameter("cloth", tribe.cloth)
	_dye.set_shader_parameter("feathers", tribe.feathers)
	picture.material = _dye


func _use(gait: WalkSheet) -> void:
	super(gait)
	_dye.set_shader_parameter("mask", gait.mask)
