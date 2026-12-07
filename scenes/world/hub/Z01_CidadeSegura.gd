class_name Z01CidadeSegura
extends Node3D

## Hub Vila Nova de Tapera (Z01_CidadeSegura): Base UUC, Armazém, Enfermaria, NPCs e Saída para a Serra.

signal departure_triggered(target_zone: String)

@export var player: Player = null
@export var environment_controller: TaperaEnvironmentController = null
@export var dialogue_system: DialogueSystem = null
@export var shop_system: SupplyShopSystem = null
@export var journal_ui: UUCJournalUI = null
@export var rest_point: Interactable3D = null
@export var shop_point: Interactable3D = null
@export var infirmary_point: Interactable3D = null
@export var journal_point: Interactable3D = null
@export var exit_serra_point: Interactable3D = null
@export var hub_npcs: Array[HubNPC] = []


func _ready() -> void:
	if journal_ui != null:
		var inv: InventorySystem = player.inventory if player != null else null
		journal_ui.setup(dialogue_system, shop_system, inv)
		if not journal_ui.rest_requested.is_connected(_on_journal_rest_requested):
			journal_ui.rest_requested.connect(_on_journal_rest_requested)
		if not journal_ui.infirmary_requested.is_connected(_on_journal_infirmary_requested):
			journal_ui.infirmary_requested.connect(_on_journal_infirmary_requested)

	if rest_point != null and not rest_point.interacted.is_connected(_on_rest_interacted):
		rest_point.interacted.connect(_on_rest_interacted)
	if shop_point != null and not shop_point.interacted.is_connected(_on_shop_interacted):
		shop_point.interacted.connect(_on_shop_interacted)
	if infirmary_point != null and not infirmary_point.interacted.is_connected(_on_infirmary_interacted):
		infirmary_point.interacted.connect(_on_infirmary_interacted)
	if journal_point != null and not journal_point.interacted.is_connected(_on_journal_interacted):
		journal_point.interacted.connect(_on_journal_interacted)
	if exit_serra_point != null and not exit_serra_point.interacted.is_connected(_on_exit_serra_interacted):
		exit_serra_point.interacted.connect(_on_exit_serra_interacted)

	for npc: HubNPC in hub_npcs:
		if npc != null and not npc.npc_talked.is_connected(_on_npc_talked):
			npc.npc_talked.connect(_on_npc_talked)

	if not EventBus.time_period_changed.is_connected(_on_time_period_changed):
		EventBus.time_period_changed.connect(_on_time_period_changed)

	_sync_atmosphere_to_time()


func rest_and_save(slot_name: String = "slot_01") -> bool:
	TimeCycleManager.advance_period()
	if player != null:
		player.health = player.max_health
		player.stamina = player.max_stamina
		player.is_exhausted = false
		EventBus.player_health_changed.emit(player.health, player.max_health)
		EventBus.player_stamina_changed.emit(player.stamina, player.max_stamina)
	_sync_atmosphere_to_time()
	var inv: InventorySystem = player.inventory if player != null else null
	return SaveSystem.save_game(slot_name, player, inv)


func use_infirmary(cost_brl: int = 0) -> bool:
	if player == null:
		return false
	if cost_brl > 0:
		if SaveSystem.currency_brl < cost_brl:
			return false
		SaveSystem.currency_brl -= cost_brl
	player.heal(player.max_health)
	player.set_status(&"bleeding", false)
	player.set_status(&"coughing", false)
	player.set_status(&"intoxicated", false)
	return true


func buy_supply(item_id: StringName, quantity: int = 1) -> bool:
	if shop_system == null or player == null or player.inventory == null:
		return false
	return shop_system.buy_item(item_id, quantity, player.inventory)


func open_journal(tab_idx: int = 0) -> void:
	if journal_ui != null:
		journal_ui.open_tab(tab_idx)


func start_npc_dialogue(npc_id: StringName) -> bool:
	if dialogue_system == null:
		return false
	for npc: HubNPC in hub_npcs:
		if npc != null and npc.npc_id == npc_id:
			return dialogue_system.start_dialogue_from_file(npc.dialogue_json_path)
	return false


func request_exit_to_serra() -> void:
	departure_triggered.emit("Z02_EstacaoFerroviaria")
	EventBus.zone_transition_requested.emit("Z02_EstacaoFerroviaria", "spawn_default")


func _sync_atmosphere_to_time() -> void:
	if environment_controller == null:
		return
	var base_density: float = environment_controller.default_fog_density
	environment_controller.apply_alan_wake_mist(base_density * TimeCycleManager.get_fog_density_multiplier())


func _on_time_period_changed(_new_period: int, _day_count: int) -> void:
	_sync_atmosphere_to_time()


func _on_rest_interacted(_actor: Node) -> void:
	rest_and_save("slot_01")


func _on_shop_interacted(_actor: Node) -> void:
	open_journal(3)


func _on_infirmary_interacted(_actor: Node) -> void:
	use_infirmary(0)


func _on_journal_interacted(_actor: Node) -> void:
	open_journal(0)


func _on_exit_serra_interacted(_actor: Node) -> void:
	request_exit_to_serra()


func _on_npc_talked(_npc_id: StringName, dialogue_path: String) -> void:
	if dialogue_system != null:
		if journal_ui != null:
			journal_ui.visible = true
		dialogue_system.start_dialogue_from_file(dialogue_path)


func _on_journal_rest_requested() -> void:
	rest_and_save("slot_01")


func _on_journal_infirmary_requested() -> void:
	use_infirmary(0)
