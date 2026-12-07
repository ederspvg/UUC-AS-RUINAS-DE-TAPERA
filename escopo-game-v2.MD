# ESCOPO-GAME-V2.MD — UUC: As Ruínas de Tapera (Base Consolidada Pós-v1.0)

> **Documento gerado na conclusão da Sprint 12 (Release `v1.0.0`)** aplicando o Protocolo de Fusão (`escopo-game.MD` + `patch-update.MD` `PATCH-001`..`PATCH-005`).

---

## 1. ESTADO CONSOLIDADO DA V1.0 (ENTREGUE & VALIDADA)

* **Engine & Renderer:** Godot `4.7.2` (`gl_compatibility`, OpenGL 3.3 — otimizado para Intel Iris Xe).
* **Autoloads Ativos:** `EventBus`, `TimeCycleManager`, `SaveSystem`, `ZoneRouter`, `ThreatDirector`, `SettingsManager`, `AudioDirector`.
* **Cena Inicial:** `res://scenes/ui/MainMenu.tscn` (integra `CharacterSelectUI.tscn`, `OptionsMenuUI.tscn` e entrada para `Z01_CidadeSegura.tscn`).
* **Zonas Jogáveis (`Z01`–`Z08`):** `Z01_CidadeSegura` (Hub), `Z02_EstacaoFerroviaria`, `Z03_CasasDeMaquinas`, `Z04_GaleriasFluviais`, `Z05_GaleriasSubterraneas` (procedural via `DungeonGraphGenerator`), `Z06_BunkerMataAtlantica`, `Z07_CatacumbasSecretas`, `Z08_LaboratorioHidreletrica`.
* **Elenco UUC:** 3 pilotos iniciais (`clara_youtuber`, `sebastiao_cacador`, `leo_espectro`) + 6 slots expansíveis (`04`–`09` fiéis a `lore.MD`) com 13 modelos `.glb` gerados em Blender `5.3.0`.
* **Áudio & Assets:** 18 PNGs PBR (`512x512`), 15 módulos `.glb` em 4 kits (`4m x 4m`), 13 `.ogg` sintetizados via Python/FFmpeg `9.1`.

---

## 2. CONSTITUIÇÃO DE ENGENHARIA V2 (REGRAS PREVENTIVAS ABSORVIDAS)

Mantêm-se integralmente as 6 leis originais de `escopo-game.MD` (tipagem estrita, proibição de caminhos frágeis, `Resource`, FSM explícita, câmera híbrida e limpeza de disco), acrescidas das **5 regras preventivas aprendidas durante a v1**:

1. **[PATCH-001] Blender Headless & Datablocks:** Nunca manter referências diretas a datablocks (`Material`, `Image`, `Mesh`) através de chamadas a `bpy.ops.wm.read_factory_settings(...)`; sempre instanciar via fábrica após `reset_scene()`, e usar guarda `if not mat.use_nodes:` no Blender 5.x+.
2. **[PATCH-002] DSP com `scipy.signal.butter`:** Utilizar apenas frequências de corte escalares constantes por estágio IIR e aplicar modulação LFO via crossfade entre bandas pré-filtradas.
3. **[PATCH-003] Input Orientado a Eventos vs. API Pública:** Ações de toggle/hold que também possuam API pública (`set_first_person_mode`, `set_enabled`, `toggle_mask`) devem ser tratadas via `_unhandled_input()` em vez de polling contínuo no `_physics_process()`.
4. **[PATCH-004] Prioridade de Estados na FSM de IA & Física `RigidBody3D`:** Reações sensoriais secundárias (`_on_flash_detected`, `_on_sound_heard`) nunca devem interromper estados de prioridade superior (`Chase`, `Flee`, `Stunned`). Ao aplicar impulsos telecinéticos em `RigidBody3D`, garantir `sleeping = false`, presença de `CollisionShape3D` e aguardar `physics_frame` em testes.
5. **[PATCH-005] Paridade do Banco de Áudio em `ferramentas.MD`:** Sincronizar a versão v2 de `ferramentas.MD` Seção 5 com `tools/gen_audio.py` incluindo `sfx_footstep_metal.ogg` e `sfx_radio_static.ogg` (13 faixas `.ogg`).

---

## 3. PRÓXIMOS HORIZONTES SUGERIDOS PARA A V2 (EXPANSÃO PÓS-V1.0)

1. Ativar incrementalmente os arcos jogáveis, itens exclusivos e finais próprios dos slots **04 a 09** (`Prof. Arnaldo`, `Bruno "Ferrugem"`, `Eng. Helena`, `Seu Joaquim`, `Dra. Camila`, `Mateus "Prata"`).
2. Adicionar sistema de fotografia revelável em tempo real para Clara (`ViewportTexture` + álbum de evidências no Diário UUC).
3. Expandir variações modulares do `DungeonGraphGenerator` com salas verticais (escadas/alçapões) e novas trilhas adaptativas por sub-bioma.
4. Exportação oficial de builds Windows/Linux via `export_presets.cfg` (mantendo `builds/` fora do Git).
