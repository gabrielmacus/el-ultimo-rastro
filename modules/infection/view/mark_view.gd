class_name MarkView
extends PanelContainer
## La marca que el explorador lleva en el brazo, al lado de su vida. Cambia cuando se lo ve sentirla (`InfectionView`).

@export var explorer: PlayerView

var _glyph := MarkGlyph.new()


func _ready() -> void:
	add_child(_glyph)
	_glyph.level = InfectionModule.get_infection.handle(explorer.explorer_id)
	resized.connect(_center)
	_center()


func show_level(level: int) -> void:
	_glyph.level = level
	_glyph.pulse()


# Si la próxima caída es la última, no deja de latir
func _process(_delta: float) -> void:
	if _glyph.level == InfectionRepository.MAXIMUM and _glyph.beat == 0:
		_glyph.pulse()


func _center() -> void:
	_glyph.position = size / 2 + Vector2(0, 14)
