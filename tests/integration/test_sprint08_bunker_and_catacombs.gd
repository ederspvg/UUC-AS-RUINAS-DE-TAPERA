extends GutTest

const Z02_SCENE: PackedScene = preload("res://scenes/world/zones/Z02_EstacaoFerroviaria.tscn")
const Z03_SCENE: PackedScene = preload("res://scenes/world/zones/Z03_CasasDeMaquinas.tscn")
const Z04_SCENE: PackedScene = preload("res://scenes/world/zones/Z04_GaleriasFluviais.tscn")
const Z05_SCENE: PackedScene = preload("res://scenes/world/zones/Z05_GaleriasSubterraneas.tscn")
const Z06_SCENE: PackedScene = preload("res://scenes/world/zones/Z06_BunkerMataAtlantica.tscn")
const Z07_SCENE: PackedScene = preload("res://scenes/world/zones/Z07_CatacumbasSecretas.tscn")


func before_each() -> void:
	SaveSystem.reset_state()
	ZoneRouter.reset_router()
	TimeCycleManager.reset_cycle()


func after_each() -> void:
	SaveSystem.reset_state()
	ZoneRouter.reset_router()
	TimeCycleManager.reset_cycle()


func test_full_progression_chain_z02_to_z07_without_soft_lock() -> void:
	# Z02: Estação Ferroviária
	var z02: Z02EstacaoFerroviaria = add_child_autofree(Z02_SCENE.instantiate() as Z02EstacaoFerroviaria)
	assert_true(z02.manifesto_pickup.interact(z02.player))
	assert_true(z02.transition_to_machines.interact(z02.player))
	assert_eq(ZoneRouter.current_zone_id, &"Z03_CasasDeMaquinas")

	# Z03: Casas de Máquinas
	var z03: Z03CasasDeMaquinas = add_child_autofree(Z03_SCENE.instantiate() as Z03CasasDeMaquinas)
	assert_true(z03.fuse_pickup_a.interact(z03.player))
	assert_true(z03.fuse_pickup_b.interact(z03.player))
	assert_true(z03.blueprint_pickup.interact(z03.player))
	assert_true(z03.fuse_panel.interact(z03.player))
	assert_true(z03.fuse_panel.interact(z03.player))
	assert_true(z03.transition_to_fluvial.interact(z03.player))
	assert_eq(ZoneRouter.current_zone_id, &"Z04_GaleriasFluviais")

	# Z04: Galerias Fluviais
	var z04: Z04GaleriasFluviais = add_child_autofree(Z04_SCENE.instantiate() as Z04GaleriasFluviais)
	assert_true(z04.drainage_valve.interact(z04.player))
	assert_true(z04.transition_to_subterranean.interact(z04.player))
	assert_eq(ZoneRouter.current_zone_id, &"Z05_GaleriasSubterraneas")

	# Z05: Galerias Subterrâneas
	var z05: Z05GaleriasSubterraneas = add_child_autofree(Z05_SCENE.instantiate() as Z05GaleriasSubterraneas)
	assert_true(z05.foreman_diary_pickup.interact(z05.player))
	assert_true(z05.transition_to_bunker.interact(z05.player))
	assert_eq(ZoneRouter.current_zone_id, &"Z06_BunkerMataAtlantica")

	# Z06: Bunker na Mata Atlântica
	var z06: Z06BunkerMataAtlantica = add_child_autofree(Z06_SCENE.instantiate() as Z06BunkerMataAtlantica)
	assert_false(z06.transition_to_catacombs.interact(z06.player), "Catacumbas devem iniciar trancadas")
	assert_false(z06.bunker_lock.submit_code("0000"), "Código errado deve falhar")
	assert_true(z06.bunker_lock.interact(z06.player), "Pista de Z03 deve destrancar o bunker")
	assert_true(z06.bunker_lock.is_unlocked)
	assert_true(z06.access_log_pickup.interact(z06.player))
	assert_true(SaveSystem.has_flag(&"clue_acesso_subsolo_z06"))
	assert_true(z06.transition_to_catacombs.interact(z06.player))
	assert_eq(ZoneRouter.current_zone_id, &"Z07_CatacumbasSecretas")

	# Z07: Catacumbas Secretas + Puzzle do Túnel da Hidrelétrica
	var z07: Z07CatacumbasSecretas = add_child_autofree(Z07_SCENE.instantiate() as Z07CatacumbasSecretas)
	assert_false(z07.transition_to_hydro_lab.interact(z07.player), "Túnel para Z08 deve iniciar bloqueado")
	assert_true(z07.worker_lore_pickup.interact(z07.player))
	assert_true(z07.tunnel_key_pickup.interact(z07.player))
	assert_true(z07.player.inventory.has_item(&"chave_tunel_hidreletrica"))

	# Não abre antes dos 3 nichos
	assert_false(z07.tunnel_puzzle.interact(z07.player))
	assert_true(z07.tunnel_puzzle.activate_seal(0))
	assert_true(z07.tunnel_puzzle.activate_seal(1))
	assert_true(z07.tunnel_puzzle.activate_seal(2))

	watch_signals(z07.tunnel_puzzle)
	assert_true(z07.tunnel_puzzle.interact(z07.player))
	assert_signal_emitted(z07.tunnel_puzzle, "tunnel_opened")
	assert_true(SaveSystem.has_flag(&"z07_hydro_tunnel_open"))
	assert_true(SaveSystem.has_flag(&"zone_unlocked_z08"))

	# Transição final para Z08 liberada sem soft-lock
	assert_true(z07.transition_to_hydro_lab.interact(z07.player))
	assert_eq(ZoneRouter.current_zone_id, &"Z08_LaboratorioHidreletrica")
