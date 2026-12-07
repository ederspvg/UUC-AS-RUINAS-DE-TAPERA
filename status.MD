# STATUS.MD — Painel de Controle & Checkpoint Atômico (UUC: As Ruínas de Tapera)

> **PROTOCOLO DE RETOMADA PARA O AGENTE (ANTIGRAVITY):**
> 1. Leia este arquivo integralmente **antes** de propor ou executar qualquer tarefa.
> 2. Confira `escopo-game.MD` para regras de arquitetura e `ferramentas.MD` para geração de assets.
> 3. Execute **apenas** a próxima sub-tarefa marcada como `[ ]` na Seção 2.
> 4. Ao concluir uma sub-tarefa (ou antes de encerrar a sessão por limite de tokens), **atualize obrigatoriamente** a Seção 1, a Seção 2 e a Seção 5 deste arquivo.
> 5. Se qualquer teste falhar ou exigir correção estrutural, registre em `patch-update.MD` antes de marcar a tarefa como `[x]`.

---

## 1. ESTADO ATUAL DA SESSÃO (PONTO DE RETOMADA)

* **Versão do Escopo:** `v1.0` (`escopo-game.MD`)
* **Sprint Ativo:** `Sprint 05 — Superfície de Tapera: Z02_EstacaoFerroviaria & Z03_CasasDeMaquinas`
* **Sub-tarefa Atual:** `05.1 — Montar Z02_EstacaoFerroviaria (plataformas, passarela, neblina, vagões lacrados com manifestos secretos)`
* **Status Geral:** `SPRINT 04 CONCLUÍDA — AGUARDANDO AUTORIZAÇÃO DO MESTRE PARA INICIAR SPRINT 05`
* **Último Commit no GitHub:** `feat(sprint-04): 6 texturas PBR, 4 kits modulares 4x4m, DungeonGraphGenerator BFS e ZoneRouter/ZoneTransition` (Tag `v0.4.0`)
* **Status dos Testes GUT:** `PASS — 9 scripts, 25/25 testes (538 asserts, 0 erros) em Godot 4.7.2 + GUT 9.7.1`
* **Espaço Livre Estimado no SSD ("Hogwarts"):** `~56 GB livres (MANTER VIGILÂNCIA — limpar arquivos temporários após exportações)`
* **Bloqueios Conhecidos:** `Nenhum (Blender 5.3.0, Godot 4.7.2, FFmpeg 9.1 e Python 3.14.0 + numpy/pillow/scipy operacionais; git push requer execução fora do sandbox com http.sslBackend=openssl)`

### Próxima Ação Exata ao Acordar (Copiar/Executar)
1. Confirmar autorização do Mestre para iniciar a **Sprint 05 (`05.1`)**.
2. Montar `Z02_EstacaoFerroviaria` (plataformas, passarela, neblina, relógio parado às `03:14`, vagões `CARGA S-09` / `PCH-TAPERA` com manifestos fiéis a `lore.MD`).
3. Montar `Z03_CasasDeMaquinas` (puzzle de fusíveis/energia) e armadilhas físicas da Camada 1 (pisos podres + ferragens cortantes).
4. Atualizar `status.MD` marcando `05.1` como `[x]`.

---

## 2. CHECKLIST ATÔMICO DOS SPRINTS (V1 COMPLETA DE TAPERA)

### Sprint 00 — Fundação, Git, Pipeline Headless & `ferramentas.MD`
* [x] `00.1` Criar `.gitignore`, diretórios `res://` e `project.godot` (`Compatibility` + Input Map base)
* [x] `00.2` Instalar e validar addon `GUT` em `res://addons/gut/`
* [x] `00.3` Extrair scripts Python de `ferramentas.MD` para `tools/` e instalar deps (`numpy`, `pillow`, `scipy`)
* [x] `00.4` Smoke test do pipeline (`run_pipeline.py`): gerar 1 textura, 1 módulo `.glb`, 1 personagem `.glb` e 1 áudio `.ogg`
* [x] `00.5` Criar teste smoke GUT + Commit inicial e `git push` para `https://github.com/ederspvg/UUC-AS-RUINAS-DE-TAPERA`

### Sprint 01 — Controlador 3ª Pessoa *Over-the-Shoulder*, Câmera Híbrida & Iluminação *Alan Wake 1*
* [x] `01.1` Implementar `EventBus.gd` (Autoload) e `StateMachine.gd` + `State.gd` base
* [x] `01.2` Implementar `Player.tscn` (3ª Pessoa *Over-the-Shoulder* + `SpringArm3D` + estamina + status fisiológicos)
* [x] `01.3` Implementar Modo Ferramenta (1ª Pessoa ao segurar câmera/inspeção) + Lanterna com shader de cone volumétrico falso
* [x] `01.4` Configurar `WorldEnvironment` estilo *Alan Wake 1* (neblina fria + contraste térmico)
* [x] `01.5` Testes GUT (FSM do jogador, estamina, lanterna, câmera) + Commit & Push (`v0.1.0`)

### Sprint 02 — Sistema de Personagens (9 Perfis), Inventário & Ciclo Dia/Noite
* [x] `02.1` Criar Resources `CharacterProfile.gd`, `ItemData.gd`, `LoreDocument.gd`
* [x] `02.2` Gerar via `tools/gen_character.py` os 9 personagens + NPCs `.glb` e criar os 9 `.tres` em `res://data/characters/`
* [x] `02.3` Implementar Sistema de Inventário + Tela de Seleção de Personagem estilo UUC
* [x] `02.4` Implementar `TimeCycleManager.gd` (Dia/Entardecer/Noite/Madrugada) e `SaveSystem.gd` (JSON/Resource)
* [x] `02.5` Testes GUT (9 perfis, inventário, save/load, ciclos de tempo) + Commit & Push (`v0.2.0`)

### Sprint 03 — `Z01_CidadeSegura` (Hub) & Sistema de Pistas/NPCs
* [x] `03.1` Construir cena `Z01_CidadeSegura` (Base UUC, Armazém, Enfermaria, Saída para a Serra)
* [x] `03.2` Implementar Sistema de Diálogos + Entrevistas desbloqueando flags de pistas/rotas
* [x] `03.3` Implementar UI do Diário UUC (Mapa de Tapera, Pistas, Troféus por personagem, Loja/Descanso)
* [x] `03.4` Testes GUT (economia de suprimentos, diálogos/flags, descanso/cura) + Commit & Push (`v0.3.0`)

### Sprint 04 — Kits Modulares (`ferramentas.MD`) & Gerador Procedural em Grafo
* [x] `04.1` Executar `tools/gen_modules.py --kit all` gerando os 4 kits modulares `4m x 4m`
* [x] `04.2` Implementar `DungeonGraphGenerator.gd` (geração determinística por *seed* + variações de deterioração)
* [x] `04.3` Implementar `ZoneTransition.gd` preservando estado do jogador entre as 8 zonas
* [x] `04.4` Testes GUT (conectividade BFS/DFS garantida para múltiplas seeds + tempo < 500ms) + Commit & Push (`v0.4.0`)

### Sprint 05 — Superfície de Tapera: `Z02_EstacaoFerroviaria` & `Z03_CasasDeMaquinas`
* [ ] `05.1` Montar `Z02_EstacaoFerroviaria` (plataformas, passarela, neblina, vagões lacrados com manifestos secretos)
* [ ] `05.2` Montar `Z03_CasasDeMaquinas` (funicular/caldeiras, puzzle de fusíveis/energia)
* [ ] `05.3` Implementar Camada 1 física: pisos podres com rangido + queda/sangramento e ferragens cortantes
* [ ] `05.4` Testes GUT (puzzle elétrico destravando comportas + armadilha de piso podre) + Commit & Push (`v0.5.0`)

### Sprint 06 — Subsolo Hídrico: `Z04_GaleriasFluviais` & `Z05_GaleriasSubterraneas`
* [ ] `06.1` Construir `Z04_GaleriasFluviais` (shader de água turva, lentidão na água, válvulas de drenagem)
* [ ] `06.2` Construir `Z05_GaleriasSubterraneas` integrada ao `DungeonGraphGenerator`
* [ ] `06.3` Implementar bolsões de gás/mofo (uso de máscara/filtro e gatilho sonoro de tosse)
* [ ] `06.4` Testes GUT (drenagem por válvula + consumo de filtro + evento de tosse) + Commit & Push (`v0.6.0`)

### Sprint 07 — `ThreatDirector` & Ameaças Reais (Camada 2)
* [ ] `07.1` Implementar `ThreatDirector.gd` (FSM + Árvore de Decisão: Zona, Turno, Ruído, Luz, Pistas)
* [ ] `07.2` Implementar percepção sensorial reutilizável (`VisionCone3D` + `HearingRadius`)
* [ ] `07.3` Implementar Vigia + Rádio + Guarda Florestal (multa/expulsão), Ocupantes Hostis, Cães Ferais, Jacaré e Onça
* [ ] `07.4` Testes GUT (decisões do `ThreatDirector` + detecção sonora de tosse/flash) + Commit & Push (`v0.7.0`)

### Sprint 08 — `Z06_BunkerMataAtlantica` & `Z07_CatacumbasSecretas`
* [ ] `08.1` Construir `Z06_BunkerMataAtlantica` (trilha na mata, névoa densa, bunker militar camuflado)
* [ ] `08.2` Construir `Z07_CatacumbasSecretas` (nichos funerários dos operários, lore da ligação Ferrovia $\leftrightarrow$ Lab)
* [ ] `08.3` Implementar puzzle secreto de acesso ao túnel da Hidrelétrica
* [ ] `08.4` Testes GUT (cadeia completa de chaves/pistas Z02 $\rightarrow$ Z07 sem *soft-lock*) + Commit & Push (`v0.8.0`)

### Sprint 09 — `Z08_LaboratorioHidreletrica` (O Clímax da Conspiração)
* [ ] `09.1` Construir fachada de Hidrelétrica (barragem/turbinas) + acesso ao subsolo biológico
* [ ] `09.2` Construir alas do Bio-Lab (descontaminação, jaulas rompidas, tanques, arquivos militares, extração)
* [ ] `09.3` Implementar finais/troféus específicos por arquétipo de personagem no `SaveSystem`
* [ ] `09.4` Testes GUT (conclusão de expedição e registro de troféu) + Commit & Push (`v0.9.0`)

### Sprint 10 — Camada Sobrenatural (Camada 3) & Colaboração entre Personagens UUC
* [ ] `10.1` Implementar Fantasma Telecinético (apaga luzes, arremessa `RigidBody3D`, reage a flash/EMF)
* [ ] `10.2` Implementar Chupa-Cabra e Lobisomem / Experimento Alfa no `ThreatDirector`
* [ ] `10.3` Implementar Encontros Cooperativos UUC (outros personagens ajudam com cura/itens/dicas)
* [ ] `10.4` Testes GUT (FSM das entidades sobrenaturais + spawn de aliado diferente do ativo) + Commit & Push (`v0.10.0`)

### Sprint 11 — Áudio Algorítmico Completo, Atmosfera & Acessibilidade
* [ ] `11.1` Gerar banco completo de áudio `.ogg` via `tools/gen_audio.py`
* [ ] `11.2` Integrar áudio 3D espacializado ao `EventBus` + música adaptativa por tensão
* [ ] `11.3` Implementar menu de opções/acessibilidade (volume, escala 3D, sensibilidade, toggle *head-bob*, filtro de flash)
* [ ] `11.4` Testes GUT (carregamento dos recursos de áudio + persistência de configs) + Commit & Push (`v0.11.0`)

### Sprint 12 — Regressão Total, Otimização Intel Iris Xe & Release v1.0
* [ ] `12.1` Executar suíte completa GUT (`unit` + `integration`) em modo headless com 100% de aprovação
* [ ] `12.2` Auditar FPS/VRAM no perfil Iris Xe (`Compatibility`, >= 45 FPS em 720p/1080p)
* [ ] `12.3` Revisar `patch-update.MD` e preparar documentação final para `escopo-game-v2.MD`
* [ ] `12.4` Commit final + Tag `v1.0.0` no GitHub

---

## 3. INVENTÁRIO DE ASSETS GERADOS (`ferramentas.MD`)

| Categoria | Script Gerador | Status | Destino |
| :--- | :--- | :---: | :--- |
| Texturas PBR `512x512` (6 presets) | `tools/gen_textures.py` | `[x] 18/18 PNGs (6 presets)` | `res://assets/textures/` |
| Kits Modulares 4x4m (4 biomas) | `tools/gen_modules.py` | `[x] 15/15 .glb (4 kits)` | `res://assets/models/kits/` |
| Personagens UUC + Criaturas (13 rigs) | `tools/gen_character.py` | `[x] 13/13 .glb gerados` | `res://assets/models/characters/` |
| Trilhas e SFX Matemáticos (`.ogg`) | `tools/gen_audio.py` | `[x] 11/11 .ogg gerados` | `res://assets/audio/` |

---

## 4. REGISTRO DE TESTES & SAÚDE DO REPOSITÓRIO

* **Comando Padrão GUT (Headless):**
  ```bash
  godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
  ```
* **Último Resultado GUT:** `PASS — 9 scripts, 25/25 testes, 538 asserts, 0 erros (1.607s)`
* **Patches Registrados em `patch-update.MD`:** `3 (PATCH-001, PATCH-002, PATCH-003)`

---

## 5. HISTÓRICO RECENTE DE SESSÕES (MANTER AS 5 ÚLTIMAS)

| Data/Hora | Sprint/Tarefa | Resumo do Que Foi Feito | Próximo Passo Deixado |
| :--- | :--- | :--- | :--- |
| `2026-12-07 00:51` | `Sprint 00 (00.1–00.5)` | Godot 4.7.2, Blender 5.3.0, FFmpeg 9.1, GUT 9.7.1, `tools/` + smoke test (`concrete_mold`, `ferrovia`, `clara_youtuber`, 11 `.ogg`) e GUT 4/4 verdes; registrados `PATCH-001` e `PATCH-002`. | Iniciar `01.1` (`EventBus.gd` + `StateMachine.gd` + `State.gd`) após autorização do Mestre. |
| `2026-12-07 09:46` | `Sprint 01 (01.1–01.5)` | Implementados `EventBus`, `State`/`StateMachine`, `Player.tscn` (OTS `SpringArm3D`, FSM Idle/Walk/Sprint/Crouch, estamina e status fisiológicos), `FlashlightRig` + shader de cone volumétrico, Modo Ferramenta 1ª pessoa, `EnvironmentAlanWake.tscn` + `TaperaTestStage.tscn`, `PATCH-003` e GUT 11/11 verdes. | Iniciar `02.1` (`CharacterProfile.gd`, `ItemData.gd`, `LoreDocument.gd`) após autorização do Mestre. |
| `2026-12-07 10:18` | `Sprint 02 (02.1–02.5)` | Criados `CharacterProfile`, `ItemData`, `LoreDocument`, 13 `.glb` via Blender 5.3.0, 11 itens + 9 perfis + manifesto S-09 `.tres`, `InventorySystem`, `CharacterSelectUI.tscn`, `TimeCycleManager` e `SaveSystem` (JSON) com GUT 17/17 verdes. | Iniciar `03.1` (`Z01_CidadeSegura`) após autorização do Mestre. |
| `2026-12-07 10:39` | `Sprint 03 (03.1–03.4)` | Construídos `Interactable3D`, `Z01_CidadeSegura.tscn` (Base UUC, Armazém, Enfermaria, Saída Serra, 4 `HubNPC`s), `DialogueSystem` + 4 JSONs de lore, `SupplyShopSystem`, `UUCJournalUI.tscn` e GUT 22/22 verdes. | Iniciar `04.1` (`tools/gen_modules.py --kit all`) após autorização do Mestre. |
| `2026-12-07 10:50` | `Sprint 04 (04.1–04.4)` | Geradas 18 texturas PBR e os 4 kits modulares (15 `.glb`) via Blender 5.3.0; implementados `ZoneDefinition`, `DungeonGraphGenerator` (BFS + deterioração + tempo < 500ms), `ZoneRouter` e `ZoneTransition` com GUT 25/25 verdes. | Iniciar `05.1` (`Z02_EstacaoFerroviaria`) após autorização do Mestre. |