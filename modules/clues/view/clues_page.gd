class_name CluesPage
extends HBoxContainer
## La página del rastro: el dibujo antiguo, lo que el explorador busca y lo que entendió hasta ahora.

const PAST := Color("a9b8ac")
const TITLE := Color("ffe08a")

@export var questions: Array[ClueQuestion] = []
## Las palabras de las tribus, para lo que está escrito con sus símbolos.
@export var words: Array[WordType] = []
## Lo que busca, según cuántas preguntas respondió. La primera, cuando no sabe nada.
@export_multiline var goals: Array[String] = []

@onready var _drawing: OldDrawing = $Drawing
@onready var _rows: VBoxContainer = $Scroll/Rows


func _ready() -> void:
	visibility_changed.connect(refresh)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var answered := questions.filter(CluesModule.is_answered.handle).size()
	_add(goals[answered], 21, Color.WHITE)
	var has_any := false
	for question in questions:
		var clues := CluesModule.get_clues.handle(question)
		_drawing.show_part(question.part, _clearness(question, clues.size()))
		# Una pregunta que todavía no se hizo no se anticipa
		if not clues.is_empty():
			has_any = true
			_show_question(question, clues)
	_drawing.visible = has_any
	if not has_any:
		_add("Acá se anota lo que vas descubriendo. Fijate en las ruinas, en los campamentos y en lo que cuenta la gente.", 18, PAST)


func _show_question(question: ClueQuestion, clues: Array[ClueType]) -> void:
	_add(question.title, 23, TITLE)
	if CluesModule.is_answered.handle(question):
		_add(question.conclusion, 19, Color.WHITE)
	for clue in clues:
		_rows.add_child(WritingView.of("·  " + clue.note, words, PAST))


# Con una sola pista se adivina; con las que hacen falta, se ve entera
func _clearness(question: ClueQuestion, found: int) -> float:
	return 1.0 if found >= question.needed else 0.35 * found / (question.needed - 1)


func _add(text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_rows.add_child(label)
