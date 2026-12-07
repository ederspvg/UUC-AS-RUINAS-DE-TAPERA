class_name LoreDocument
extends Resource

## Documento colecionável, manifesto ou registro de lore fiel a lore.MD.

enum DocType {
	MANIFEST = 0,
	DIARY = 1,
	REPORT = 2,
	PHOTO = 3,
	TAPE = 4,
}

@export var id: StringName = &""
@export var title: String = ""
@export var zone_id: StringName = &""
@export var doc_type: DocType = DocType.DIARY
@export var year_label: String = "1986"
@export_multiline var body_text: String = ""
@export var unlocks_flag: StringName = &""
@export var clue_points: int = 1
