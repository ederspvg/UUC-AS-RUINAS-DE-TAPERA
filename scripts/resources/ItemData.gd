class_name ItemData
extends Resource

## Definição orientada a dados de itens, ferramentas e consumíveis do UUC.

enum ItemCategory {
	TOOL = 0,
	CONSUMABLE = 1,
	KEY_ITEM = 2,
	WEAPON = 3,
	EQUIPMENT = 4,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var category: ItemCategory = ItemCategory.CONSUMABLE
@export var stackable: bool = true
@export var max_stack: int = 5
@export var weight: float = 0.5
@export var value_brl: int = 25
@export var effect_tag: StringName = &""
@export var effect_power: float = 0.0
