class_name ZoneDefinition
extends Resource

## Configuração orientada a dados de uma zona de Tapera (Z01–Z08).

@export var zone_id: StringName = &""
@export var display_name: String = ""
@export var scene_path: String = ""
@export var kit_name: StringName = &"galeria"
@export var grid_width: int = 9
@export var grid_height: int = 9
@export var target_room_count: int = 16
@export var cell_size: float = 4.0
@export var deterioration_rate: float = 0.25
@export var required_unlock_flag: StringName = &""
