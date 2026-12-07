extends GutTest


func before_each() -> void:
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()


func after_each() -> void:
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()


func test_joaquim_night_only_dialogue_and_clue_flags() -> void:
	var dlg: DialogueSystem = add_child_autofree(DialogueSystem.new())

	# Durante o dia, Seu Joaquim recusa revelar pistas
	TimeCycleManager.set_period(TimeCycleManager.Period.DIA, 1)
	assert_true(dlg.start_dialogue_from_file("res://data/lore/dialogues/joaquim_hub.json"))
	var day_node: Dictionary = dlg.get_current_node()
	assert_true((day_node.get("choices", []) as Array).is_empty())
	assert_true(dlg.advance_line())
	assert_false(dlg.is_active)
	assert_false(SaveSystem.has_flag(&"clue_gate_code_z02"))

	# À noite, Seu Joaquim revela os vagões S-09 e o código do portão
	TimeCycleManager.set_period(TimeCycleManager.Period.NOITE, 1)
	assert_true(dlg.start_dialogue_from_file("res://data/lore/dialogues/joaquim_hub.json"))
	var night_node: Dictionary = dlg.get_current_node()
	assert_eq((night_node.get("choices", []) as Array).size(), 2)
	assert_true(dlg.select_choice(0))
	assert_true(SaveSystem.has_flag(&"clue_gate_code_z02"))
	assert_true(SaveSystem.discovered_lore_ids.has(&"lore_joaquim_vagoes_1985"))
	dlg.end_dialogue()


func test_mateus_helena_arnaldo_dialogues_unlock_routes_and_lore() -> void:
	var dlg: DialogueSystem = add_child_autofree(DialogueSystem.new())

	assert_true(dlg.start_dialogue_from_file("res://data/lore/dialogues/mateus_hub.json"))
	assert_true(dlg.select_choice(0))
	assert_true(SaveSystem.has_flag(&"zone_unlocked_z02"))
	assert_true(SaveSystem.has_flag(&"clue_vigias_ferrovia_z02"))
	dlg.end_dialogue()

	assert_true(dlg.start_dialogue_from_file("res://data/lore/dialogues/helena_hub.json"))
	assert_true(dlg.select_choice(0))
	assert_true(SaveSystem.has_flag(&"zone_unlocked_z04"))
	assert_true(SaveSystem.has_flag(&"clue_flooded_galleries_z04"))
	dlg.end_dialogue()

	assert_true(dlg.start_dialogue_from_file("res://data/lore/dialogues/arnaldo_hub.json"))
	assert_true(dlg.select_choice(0))
	assert_true(SaveSystem.has_flag(&"clue_projeto_serra_negra"))
	assert_true(SaveSystem.has_flag(&"clue_catacumbas_1986"))
	dlg.end_dialogue()


func test_supply_shop_economy_and_inventory_limits() -> void:
	var shop: SupplyShopSystem = add_child_autofree(SupplyShopSystem.new())
	var inv: InventorySystem = add_child_autofree(InventorySystem.new())
	inv.max_slots = 2

	SaveSystem.currency_brl = 100
	assert_true(shop.buy_item(&"battery_pack", 2, inv), "Compra de 2 pilhas (R$ 40) deve passar")
	assert_eq(SaveSystem.currency_brl, 60)
	assert_eq(inv.get_item_count(&"battery_pack"), 2)

	assert_true(shop.buy_item(&"mask_filter", 1, inv), "Compra de 1 filtro (R$ 30) deve passar")
	assert_eq(SaveSystem.currency_brl, 30)
	assert_eq(inv.get_used_slots_count(), 2)

	# Mochila cheia (2/2 slots usados): tentativa de comprar item novo deve falhar sem descontar R$
	assert_false(shop.buy_item(&"bandage", 1, inv), "Não deve comprar se mochila estiver cheia")
	assert_eq(SaveSystem.currency_brl, 30)

	# Saldo insuficiente
	SaveSystem.currency_brl = 5
	assert_false(shop.buy_item(&"battery_pack", 1, inv), "Saldo insuficiente deve bloquear compra")
	assert_eq(SaveSystem.currency_brl, 5)

	# Venda devolve 50% do valor
	var earned: int = shop.sell_item(&"mask_filter", 1, inv)
	assert_eq(earned, 15)
	assert_eq(SaveSystem.currency_brl, 20)
	assert_eq(inv.get_item_count(&"mask_filter"), 0)
