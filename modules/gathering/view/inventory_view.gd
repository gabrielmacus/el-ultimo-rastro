class_name InventoryView
extends PanelContainer
## Los contadores de lo que se lleva, en pantalla. Lo demás se ve en la mochila.

## Qué recursos se muestran, en este orden.
@export var resources: Array[ResourceType] = []

var _counters: Dictionary[ResourceType, Label] = {}

@onready var _rows: VBoxContainer = $Rows


func _ready() -> void:
	for resource in resources:
		_add_row(resource)
	EventBus.subscribe(ResourceGatheredEvent, _on_gathered)
	EventBus.subscribe(ResourceAmountChangedEvent, _on_amount_changed)


func _exit_tree() -> void:
	EventBus.unsubscribe(ResourceGatheredEvent, _on_gathered)
	EventBus.unsubscribe(ResourceAmountChangedEvent, _on_amount_changed)


func _add_row(resource: ResourceType) -> void:
	var row := HBoxContainer.new()
	var swatch := ColorRect.new()
	swatch.color = resource.color
	swatch.custom_minimum_size = Vector2(14, 14)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	title.text = resource.display_name
	title.custom_minimum_size.x = 150
	var counter := Label.new()
	row.add_child(swatch)
	row.add_child(title)
	row.add_child(counter)
	_rows.add_child(row)
	_counters[resource] = counter
	_show_amount(resource, GatheringModule.count_resource.handle(resource))


func _show_amount(resource: ResourceType, amount: int) -> void:
	if not _counters.has(resource):
		return
	(_counters[resource].get_parent() as Control).visible = amount > 0
	visible = _counters.values().any(func(counter: Label) -> bool: return (counter.get_parent() as Control).visible)
	_counters[resource].text = str(amount) if resource.max_carried == 0 else "%d/%d" % [amount, resource.max_carried]


func _on_gathered(event: ResourceGatheredEvent) -> void:
	_show_amount(event.resource, event.total)


func _on_amount_changed(event: ResourceAmountChangedEvent) -> void:
	_show_amount(event.resource, event.total)
