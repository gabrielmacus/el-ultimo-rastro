class_name PlaceSceneView
extends Control
## Un lugar de cerca: se ve, se lee qué pasa y se elige como una carta.

signal closed

@export var option_scene: PackedScene

var explorer_id: int
var place: PlaceData
var type: PlaceType:
	get:
		return place.type
var picture: PackedScene
var backdrop: Texture2D
var light := Color.WHITE

var _clue: ClueType   # lo que se descubrió acá

@onready var _scenery: Control = $Scenery
@onready var _story: PanelContainer = $Story
@onready var _title: Label = $Story/Rows/Title
@onready var _text: Label = $Story/Rows/Text
@onready var _gains: Label = $Story/Rows/Gains
@onready var _options: HBoxContainer = $Options
@onready var _leave: Button = $Leave
@onready var _talk: Button = $Talk
@onready var _trade: TradeView = $Trade
@onready var _villager: VillagerShape = $Scenery/Stage/Villager


func _ready() -> void:
	_scenery.modulate = light.lerp(Color.WHITE, 0.35)
	($Scenery/Backdrop as TextureRect).texture = backdrop
	($Scenery/Stage/Spot as Node2D).add_child(picture.instantiate())
	_title.text = type.display_name
	var is_watched := PlacesModule.can_choose.is_watched()
	_text.text = StoryText.read(type.text_alone if type.is_guarded and not is_watched else PlacesModule.remembers.text_of(type))
	_gains.hide()
	_show_options()
	_villager.hide()
	_talk.hide()
	if type.person != null:
		_show_person(type.person)
	elif (not type.trades.is_empty() or is_watched) and PlacesModule.remembers.shows_people(type):
		_show_host(TribesModule.get_host.handle(type))
	_talk.pressed.connect(_on_talk_pressed)
	_trade.closed.connect(_on_trade_closed)
	_leave.pressed.connect(_on_leave_pressed)
	EventBus.subscribe(ClueFoundEvent, _on_clue_found)
	EventBus.subscribe(OptionChosenEvent, _on_option_chosen)


func _exit_tree() -> void:
	EventBus.unsubscribe(ClueFoundEvent, _on_clue_found)
	EventBus.unsubscribe(OptionChosenEvent, _on_option_chosen)


# La gente del lugar. Si no lo quieren cerca, no hay con quién hablar
func _show_host(tribe: TribeType) -> void:
	_villager.show()
	_trade.villager = _villager
	_talk.visible = not type.trades.is_empty()
	if tribe == null:
		return
	_villager.cloth = tribe.cloth
	_villager.feathers = tribe.feathers
	if type != tribe.meeting:
		_title.text += "  ·  %s" % tribe.display_name
	var attitude := TribesModule.get_attitude.of_host(tribe, explorer_id)
	_talk.visible = attitude > Attitude.Kind.WARY and not type.trades.is_empty()
	if attitude == Attitude.Kind.HOSTILE and not type.is_guarded:
		_villager.arm = 0.4
		_text.text = "Te cierran el paso y te muestran las lanzas. Con vos no quieren hablar."


func _show_person(person: PersonType) -> void:
	_villager.show()
	_villager.cloth = person.tribe.cloth
	_villager.feathers = person.tribe.feathers
	_title.text = "%s  ·  %s" % [person.display_name, person.tribe.display_name]


func _on_talk_pressed() -> void:
	_set_choosing(false)
	_trade.open(explorer_id, place)


func _on_trade_closed() -> void:
	_set_choosing(true)
	# Lo que se intercambió puede alcanzar para otra opción
	_show_options()


func _set_choosing(is_choosing: bool) -> void:
	for part: Control in [_story, _options, _talk, _leave]:
		part.visible = is_choosing


func _show_options() -> void:
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	for option in type.options:
		if not PlacesModule.can_choose.is_offered(option):
			continue
		var view: OptionView = option_scene.instantiate()
		_options.add_child(view)
		view.show_option(option)
		view.pressed.connect(PlacesModule.choose_option.handle.bind(option))


# Llega antes que lo elegido: las reglas ya lo resolvieron
func _on_clue_found(event: ClueFoundEvent) -> void:
	_clue = event.clue


func _on_option_chosen(event: OptionChosenEvent) -> void:
	_options.hide()
	_talk.hide()
	_text.text = StoryText.read(event.outcome.text)
	_gains.text = PlaceText.gains(event.outcome).replace("\n", "     ")
	if _clue != null:
		_text.text += "\n" + StoryText.read(_clue.text)
		_gains.text = "     ".join([_gains.text, "Una pista nueva (mochila, Rastro)"]).strip_edges()
	_gains.visible = _gains.text != ""
	_leave.text = "Continuar"


func _on_leave_pressed() -> void:
	_leave.disabled = true
	closed.emit()
