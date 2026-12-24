class_name BackpackView
extends Control
## La mochila: todo lo que se lleva, para qué sirve cada cosa y el botón de usarla. Abrirla frena el juego.

const SLOT := Vector2(134, 116)

@export var explorer: PlayerView
## Lo que puede haber, en este orden.
@export var items: Array[ResourceType] = []
@export var card_scene: PackedScene

var _chosen: ResourceType
var _was_paused := false   # se puede abrir desde el campamento

@onready var _open: Button = $Open
@onready var _window: Control = $Window
@onready var _slots: GridContainer = $Window/Panel/Rows/Tabs/Cosas/Slots
@onready var _empty: Label = $Window/Panel/Rows/Tabs/Cosas/Slots/Empty
@onready var _name: Label = $Window/Panel/Rows/Tabs/Cosas/Details/Rows/Name
@onready var _about: Label = $Window/Panel/Rows/Tabs/Cosas/Details/Rows/About
@onready var _effect: Label = $Window/Panel/Rows/Tabs/Cosas/Details/Rows/Effect
@onready var _use: Button = $Window/Panel/Rows/Tabs/Cosas/Details/Rows/Use
@onready var _cards: HFlowContainer = $Window/Panel/Rows/Tabs/Cartas/Cards
@onready var _tribes: TribesPage = $Window/Panel/Rows/Tabs/Tribus
@onready var _close: Button = $Window/Panel/Rows/Close


func _ready() -> void:
	_window.hide()
	_open.text = "Mochila" + TouchControls.key("  [I]")
	TouchControls.fit(($Window/Panel/Rows/Tabs as TabContainer).get_tab_bar())
	_close.text = "Cerrar" + TouchControls.key("  [I]")
	_open.pressed.connect(toggle)
	_close.pressed.connect(toggle)
	_use.pressed.connect(_on_use_pressed)


# Con pantalla táctil, mientras se camina está entre los demás botones
func _process(_delta: float) -> void:
	_open.visible = get_tree().paused or not TouchControls.is_used()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("backpack") or (_window.visible and event.is_action_pressed("ui_cancel")):
		toggle()
		get_viewport().set_input_as_handled()
	# Abierta, las demás teclas no hacen nada por detrás
	elif _window.visible and event is InputEventKey:
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _window.visible:
		_window.hide()
		get_tree().paused = _was_paused
		return
	# En pausa sin estar acampando: hay algo más en pantalla
	if get_tree().paused and not CampModule.is_camping.handle():
		return
	_was_paused = get_tree().paused
	get_tree().paused = true
	_tribes.explorer_id = explorer.explorer_id
	_refresh()
	_window.show()


func _refresh() -> void:
	var carried := items.filter(func(item: ResourceType) -> bool: return GatheringModule.count_resource.handle(item) > 0)
	if _chosen not in carried:
		_chosen = null if carried.is_empty() else carried[0]
	for slot in _slots.get_children():
		if slot != _empty:
			_slots.remove_child(slot)
			slot.queue_free()
	_empty.visible = carried.is_empty()
	for item: ResourceType in carried:
		_slots.add_child(_slot_of(item))
	_show_details()
	_show_cards()


func _slot_of(item: ResourceType) -> Button:
	var slot := Button.new()
	slot.custom_minimum_size = SLOT
	slot.theme_type_variation = &"SlotButton"
	slot.toggle_mode = true
	slot.button_pressed = item == _chosen
	slot.focus_mode = Control.FOCUS_NONE
	slot.pressed.connect(func() -> void:
		_chosen = item
		_refresh())
	var rows := VBoxContainer.new()
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 1)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	var picture := ThingPicture.of(item.picture, item.color, 40)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var title := Ink.write(item.display_name, &"Hint")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	var amount := Label.new()
	amount.text = "× %d" % GatheringModule.count_resource.handle(item)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(picture)
	rows.add_child(title)
	rows.add_child(amount)
	slot.add_child(rows)
	return slot


func _show_details() -> void:
	($Window/Panel/Rows/Tabs/Cosas/Details as Control).visible = _chosen != null
	if _chosen == null:
		return
	_name.text = _chosen.display_name
	_about.text = _chosen.description
	_effect.text = ItemText.effect(_chosen)
	_effect.visible = ItemText.can_be_used(_chosen)
	_use.visible = _effect.visible
	_use.disabled = not BackpackModule.can_use.handle(explorer.explorer_id, _chosen)
	_use.text = ItemText.why_not(_chosen) if _use.disabled else _chosen.use_name


## Una de cada carta, con cuántas hay.
func _show_cards() -> void:
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	var amounts: Dictionary[CardType, int] = {}
	var samples: Dictionary[CardType, CardData] = {}
	for card in CardsModule.get_cards.handle(explorer.explorer_id):
		amounts[card.type] = amounts.get(card.type, 0) + 1
		samples[card.type] = card
	for type in amounts:
		var rows := VBoxContainer.new()
		var view: CardView = card_scene.instantiate()
		var amount := Label.new()
		amount.text = "× %d" % amounts[type]
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cards.add_child(rows)
		rows.add_child(view)
		rows.add_child(amount)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.show_card(samples[type], CardsModule.knows_rule.handle(explorer.explorer_id, type))


func _on_use_pressed() -> void:
	BackpackModule.use_item.handle(explorer.explorer_id, _chosen)
	_refresh()
