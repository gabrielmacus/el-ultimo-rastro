class_name TargetView
extends Node2D
## La tecla de acción. Resalta lo elegido, dice qué se le puede hacer y avisa cuando se usa. Es el único lugar que lee esa tecla:
## qué se elige lo deciden las reglas, y qué pasa, el módulo que lo ofreció.

const BELOW := 18.0   # píxeles

static var _shapes: Dictionary[String, Node2D] = {}

@export var explorer: PlayerView

var target: TargetData   # lo elegido, o null

var _texts: Dictionary[StringName, Callable] = {}

@onready var _outline: Outline = $Outline
@onready var _prompt: Label = $Prompt


func _enter_tree() -> void:
	_shapes.clear()


## Cómo se ve algo que se puede usar, para resaltarlo.
static func show_as(kind: StringName, id: int, shape: Node2D) -> void:
	_shapes[_key(kind, id)] = shape


static func shape_of(what: TargetData) -> Node2D:
	var shape: Variant = _shapes.get(_key(what.kind, what.id))
	return shape as Node2D if is_instance_valid(shape) else null


## Quién escribe el cartel de una clase de cosas: recibe el id y devuelve un TargetText, o null si ya no está.
func describe(kind: StringName, text: Callable) -> void:
	_texts[kind] = text


func _physics_process(_delta: float) -> void:
	if not Input.is_action_pressed("gather"):
		TargetsModule.use_target.release()
	# Antes de volver a elegir: se usa lo que se estaba viendo
	elif Input.is_action_just_pressed("gather") and not get_tree().paused:
		TargetsModule.use_target.handle(explorer.explorer_id)
	target = TargetsModule.choose_target.handle(explorer.explorer_id)
	_show_target()


func _process(_delta: float) -> void:
	visible = not get_tree().paused


func _show_target() -> void:
	var text: TargetText = null
	if target != null:
		text = _texts[target.kind].call(target.id)
	_prompt.visible = text != null
	_outline.follow(shape_of(target) if text != null else null)
	if text == null:
		return
	_outline.is_available = text.is_available
	_prompt.text = "[E] " + text.words if text.is_available else text.words
	_prompt.reset_size()
	_prompt.global_position = IsoProjection.to_screen(target.position) + Vector2(-_prompt.size.x / 2, BELOW)


static func _key(kind: StringName, id: int) -> String:
	return "%s:%d" % [kind, id]
