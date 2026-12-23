class_name ClueType
extends Resource
## Ficha de una pista: ayuda a responder una pregunta. No importa quién la da.

@export var id: StringName
@export var question: ClueQuestion
## Lo que se ve o se escucha al encontrarla.
@export_multiline var text: String
## Lo que queda anotado. Las palabras de las tribus van entre llaves, por su identificador: "{water}".
@export_multiline var note: String
