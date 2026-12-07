class_name Z05GaleriasSubterraneas
extends Node3D

## Galerias Subterrâneas (Z05): geração modular por seed integrada ao DungeonGraphGenerator e gás tóxico.

@export var dungeon_seed: int = 1986
@export var player: Player = null
@export var environment_controller: TaperaEnvironmentController = null
@export var generator: DungeonGraphGenerator = null
@export var gas_pocket: ToxicGasPocket = null
@export var foreman_diary_pickup: LorePickup3D = null
@export var transition_to_fluvial: ZoneTransition = null
@export var transition_to_bunker: ZoneTransition = null

var generated_layout: Dictionary = {}


func _ready() -> void:
	if environment_controller != null:
		var base_density: float = environment_controller.default_fog_density
		environment_controller.apply_alan_wake_mist(base_density * TimeCycleManager.get_fog_density_multiplier() * 1.1)

	if generator != null:
		generated_layout = generator.generate_layout(dungeon_seed, 8, 8, 16, 0.30)
		generator.build_3d_from_layout(generated_layout, &"galeria")

		var entry_coord: Vector2i = generated_layout.get("entry", Vector2i.ZERO) as Vector2i
		var exit_coord: Vector2i = generated_layout.get("exit", Vector2i(7, 7)) as Vector2i
		var cell_sz: float = generator.cell_size

		if player != null:
			player.position = Vector3(float(entry_coord.x) * cell_sz, 0.1, float(entry_coord.y) * cell_sz)
		if transition_to_bunker != null:
			transition_to_bunker.position = Vector3(float(exit_coord.x) * cell_sz, 1.0, float(exit_coord.y) * cell_sz)
