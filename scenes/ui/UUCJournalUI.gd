class_name UUCJournalUI
extends Control

## Interface do Diário UUC (Mapa de Tapera, Pistas, Troféus, Armazém/Descanso e Diálogo).

signal rest_requested()
signal infirmary_requested()
signal close_requested()

const ZONE_CATALOG: Array[Dictionary] = [
	{"id": "Z01_CidadeSegura", "name": "Z01 — Vila Nova de Tapera (Hub)", "flag": ""},
	{"id": "Z02_EstacaoFerroviaria", "name": "Z02 — Estação Ferroviária", "flag": "zone_unlocked_z02"},
	{"id": "Z03_CasasDeMaquinas", "name": "Z03 — Casas de Máquinas", "flag": "zone_unlocked_z03"},
	{"id": "Z04_GaleriasFluviais", "name": "Z04 — Galerias Fluviais", "flag": "zone_unlocked_z04"},
	{"id": "Z05_GaleriasSubterraneas", "name": "Z05 — Galerias Subterrâneas", "flag": "zone_unlocked_z05"},
	{"id": "Z06_BunkerMataAtlantica", "name": "Z06 — Bunker da Mata Atlântica", "flag": "zone_unlocked_z06"},
	{"id": "Z07_CatacumbasSecretas", "name": "Z07 — Catacumbas Secretas", "flag": "zone_unlocked_z07"},
	{"id": "Z08_LaboratorioHidreletrica", "name": "Z08 — Laboratório / Hidrelétrica", "flag": "zone_unlocked_z08"},
]

@export var tab_container: TabContainer = null
@export var header_status_label: Label = null
@export var map_list_label: Label = null
@export var clues_list_label: Label = null
@export var trophies_list_label: Label = null
@export var shop_currency_label: Label = null
@export var shop_items_box: VBoxContainer = null
@export var shop_feedback_label: Label = null
@export var dialogue_panel: PanelContainer = null
@export var dialogue_speaker_label: Label = null
@export var dialogue_body_label: Label = null
@export var dialogue_choices_box: VBoxContainer = null

var _dialogue_system: DialogueSystem = null
var _shop_system: SupplyShopSystem = null
var _inventory: InventorySystem = null


func setup(dialogue_sys: DialogueSystem, shop_sys: SupplyShopSystem, inv: InventorySystem) -> void:
	_dialogue_system = dialogue_sys
	_shop_system = shop_sys
	_inventory = inv

	if _dialogue_system != null:
		if not _dialogue_system.dialogue_started.is_connected(_on_dialogue_started):
			_dialogue_system.dialogue_started.connect(_on_dialogue_started)
		if not _dialogue_system.dialogue_updated.is_connected(_on_dialogue_updated):
			_dialogue_system.dialogue_updated.connect(_on_dialogue_updated)
		if not _dialogue_system.dialogue_finished.is_connected(_on_dialogue_finished):
			_dialogue_system.dialogue_finished.connect(_on_dialogue_finished)

	if _shop_system != null:
		if not _shop_system.transaction_completed.is_connected(_on_shop_transaction_completed):
			_shop_system.transaction_completed.connect(_on_shop_transaction_completed)
		if not _shop_system.transaction_failed.is_connected(_on_shop_transaction_failed):
			_shop_system.transaction_failed.connect(_on_shop_transaction_failed)

	refresh_all()


func open_tab(tab_idx: int) -> void:
	visible = true
	if tab_container != null and tab_idx >= 0 and tab_idx < tab_container.get_tab_count():
		tab_container.current_tab = tab_idx
	refresh_all()


func close_journal() -> void:
	visible = false
	close_requested.emit()


func refresh_all() -> void:
	_refresh_header()
	_refresh_map()
	_refresh_clues()
	_refresh_trophies()
	_refresh_shop()


func get_map_zone_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for z: Dictionary in ZONE_CATALOG:
		var flag_name: String = str(z["flag"])
		var unlocked: bool = flag_name == "" or SaveSystem.has_flag(StringName(flag_name))
		out.append({
			"id": z["id"],
			"name": z["name"],
			"unlocked": unlocked,
		})
	return out


func _refresh_header() -> void:
	if header_status_label == null:
		return
	header_status_label.text = "DIÁRIO UUC — Dia %d (%s) | Agente: %s | Caixa: R$ %d" % [
		TimeCycleManager.day_count,
		TimeCycleManager.get_period_name(),
		String(SaveSystem.active_profile_id),
		SaveSystem.currency_brl,
	]


func _refresh_map() -> void:
	if map_list_label == null:
		return
	var lines: PackedStringArray = PackedStringArray()
	for entry: Dictionary in get_map_zone_entries():
		var tag: String = "[LIBERADA]" if bool(entry["unlocked"]) else "[INTERDITADA]"
		lines.append("%s %s" % [tag, str(entry["name"])])
	map_list_label.text = "\n".join(lines)


func _refresh_clues() -> void:
	if clues_list_label == null:
		return
	var lines: PackedStringArray = PackedStringArray()
	lines.append("=== DOCUMENTOS DE LORE ===")
	if SaveSystem.discovered_lore_ids.is_empty():
		lines.append("(Nenhum documento arquivado ainda)")
	else:
		for lid: StringName in SaveSystem.discovered_lore_ids:
			lines.append("• " + String(lid))

	lines.append("")
	lines.append("=== PISTAS E FLAGS ATIVAS ===")
	if SaveSystem.unlocked_flags.is_empty():
		lines.append("(Entreviste moradores na Vila Nova de Tapera)")
	else:
		for fkey: Variant in SaveSystem.unlocked_flags.keys():
			if bool(SaveSystem.unlocked_flags[fkey]):
				lines.append("• " + str(fkey))
	clues_list_label.text = "\n".join(lines)


func _refresh_trophies() -> void:
	if trophies_list_label == null:
		return
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Troféus registrados (%d):" % SaveSystem.unlocked_trophies.size())
	if SaveSystem.unlocked_trophies.is_empty():
		lines.append("• Nenhum troféu de expedição desbloqueado ainda.")
	else:
		for tid: StringName in SaveSystem.unlocked_trophies:
			lines.append("★ " + String(tid))
	trophies_list_label.text = "\n".join(lines)


func _refresh_shop() -> void:
	if shop_currency_label != null:
		shop_currency_label.text = "Saldo disponível: R$ %d" % SaveSystem.currency_brl

	if shop_items_box == null or _shop_system == null:
		return
	for child: Node in shop_items_box.get_children():
		child.queue_free()

	for item: ItemData in _shop_system.get_catalog_items():
		var btn: Button = Button.new()
		btn.text = "Comprar %s (R$ %d)" % [item.display_name, item.value_brl]
		btn.pressed.connect(func() -> void:
			_shop_system.buy_item(item.id, 1, _inventory)
		)
		shop_items_box.add_child(btn)


func _on_shop_transaction_completed(item_id: StringName, quantity: int, remaining_brl: int) -> void:
	if shop_feedback_label != null:
		shop_feedback_label.text = "Compra confirmada (%s x%d). Saldo: R$ %d" % [String(item_id), quantity, remaining_brl]
	refresh_all()


func _on_shop_transaction_failed(reason: String) -> void:
	if shop_feedback_label != null:
		shop_feedback_label.text = reason


func _on_rest_button_pressed() -> void:
	rest_requested.emit()
	refresh_all()


func _on_infirmary_button_pressed() -> void:
	infirmary_requested.emit()
	refresh_all()


func _on_close_button_pressed() -> void:
	close_journal()


func _on_dialogue_started(_npc_id: StringName, node_data: Dictionary) -> void:
	_render_dialogue_node(node_data)


func _on_dialogue_updated(node_data: Dictionary) -> void:
	_render_dialogue_node(node_data)


func _on_dialogue_finished(_npc_id: StringName) -> void:
	if dialogue_panel != null:
		dialogue_panel.visible = false
	refresh_all()


func _render_dialogue_node(node_data: Dictionary) -> void:
	if dialogue_panel == null:
		return
	dialogue_panel.visible = true
	if dialogue_speaker_label != null:
		dialogue_speaker_label.text = str(node_data.get("speaker", ""))
	if dialogue_body_label != null:
		dialogue_body_label.text = str(node_data.get("text", ""))
	if dialogue_choices_box == null:
		return

	for child: Node in dialogue_choices_box.get_children():
		child.queue_free()

	var choices: Array = node_data.get("choices", []) as Array
	if choices.is_empty():
		var cont_btn: Button = Button.new()
		cont_btn.text = "Encerrar conversa"
		cont_btn.pressed.connect(func() -> void:
			if _dialogue_system != null:
				_dialogue_system.advance_line()
		)
		dialogue_choices_box.add_child(cont_btn)
	else:
		for idx: int in range(choices.size()):
			var ch: Dictionary = choices[idx] as Dictionary
			var ch_btn: Button = Button.new()
			ch_btn.text = str(ch.get("label", "Escolher"))
			var captured_idx: int = idx
			ch_btn.pressed.connect(func() -> void:
				if _dialogue_system != null:
					_dialogue_system.select_choice(captured_idx)
			)
			dialogue_choices_box.add_child(ch_btn)
