# STATUS.MD — Painel de Controle & Checkpoint Atômico (UUC: As Ruínas de Tapera)

> **PROTOCOLO DE RETOMADA PARA O AGENTE (ANTIGRAVITY):**
> 1. Leia este arquivo integralmente **antes** de propor ou executar qualquer tarefa.
> 2. Confira `escopo-game.MD` para regras de arquitetura e `ferramentas.MD` para geração de assets.
> 3. Execute **apenas** a próxima sub-tarefa marcada como `[ ]` na Seção 2.
> 4. Ao concluir uma sub-tarefa (ou antes de encerrar a sessão por limite de tokens), **atualize obrigatoriamente** a Seção 1, a Seção 2 e a Seção 5 deste arquivo.
> 5. Se qualquer teste falhar ou exigir correção estrutural, registre em `patch-update.MD` antes de marcar a tarefa como `[x]`.

---

## 1. ESTADO ATUAL DA SESSÃO (PONTO DE RETOMADA)

* **Versão do Escopo:** `v2.0` (`escopo-game-v2.MD`)
* **Sprint Ativo:** `Sprint 12 — Regressão Total, Otimização Intel Iris Xe & Release v1.0`
* **Sub-tarefa Atual:** `12.4 — Commit final + Tag v1.0.0 no GitHub`
* **Status Geral:** `RELEASE V1.0.0 CONCLUÍDA — TODAS AS 12 SPRINTS IMPLEMENTADAS E VALIDADAS`
* **Último Commit no GitHub:** `feat(sprint-12): MainMenu v1.0, auditoria Intel Iris Xe, escopo-game-v2 e regressao total GUT` (Tag `v1.0.0`)
* **Status dos Testes GUT:** `PASS — 18 scripts, 47/47 testes (917 asserts, 0 erros) em Godot 4.7.2 + GUT 9.7.1`
* **Espaço Livre Estimado no SSD ("Hogwarts"):** `~56 GB livres (assets/ consolidados em 17.7 MB sem arquivos intermediários)`
* **Bloqueios Conhecidos:** `Nenhum (Blender 5.3.0, Godot 4.7.2, FFmpeg 9.1 e Python 3.14.0 + numpy/pillow/scipy operacionais; git push requer execução fora do sandbox com http.sslBackend=openssl)`

### Próxima Ação Exata ao Acordar (Copiar/Executar)
1. Projeto `v1.0.0` concluído e consolidado em `escopo-game-v2.MD`.
2. Para iniciar eventual **v2.0** (conteúdo extra, co-op ou novos arcos de investigação UUC), abrir nova sessão referenciando `escopo-game-v2.MD` e `status.MD`.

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
* [x] `05.1` Montar `Z02_EstacaoFerroviaria` (plataformas, passarela, neblina, vagões lacrados com manifestos secretos)
* [x] `05.2` Montar `Z03_CasasDeMaquinas` (funicular/caldeiras, puzzle de fusíveis/energia)
* [x] `05.3` Implementar Camada 1 física: pisos podres com rangido + queda/sangramento e ferragens cortantes
* [x] `05.4` Testes GUT (puzzle elétrico destravando comportas + armadilha de piso podre) + Commit & Push (`v0.5.0`)

### Sprint 06 — Subsolo Hídrico: `Z04_GaleriasFluviais` & `Z05_GaleriasSubterraneas`
* [x] `06.1` Construir `Z04_GaleriasFluviais` (shader de água turva, lentidão na água, válvulas de drenagem)
* [x] `06.2` Construir `Z05_GaleriasSubterraneas` integrada ao `DungeonGraphGenerator`
* [x] `06.3` Implementar bolsões de gás/mofo (uso de máscara/filtro e gatilho sonoro de tosse)
* [x] `06.4` Testes GUT (drenagem por válvula + consumo de filtro + evento de tosse) + Commit & Push (`v0.6.0`)

### Sprint 07 — `ThreatDirector` & Ameaças Reais (Camada 2)
* [x] `07.1` Implementar `ThreatDirector.gd` (FSM + Árvore de Decisão: Zona, Turno, Ruído, Luz, Pistas)
* [x] `07.2` Implementar percepção sensorial reutilizável (`VisionCone3D` + `HearingRadius`)
* [x] `07.3` Implementar Vigia + Rádio + Guarda Florestal (multa/expulsão), Ocupantes Hostis, Cães Ferais, Jacaré e Onça
* [x] `07.4` Testes GUT (decisões do `ThreatDirector` + detecção sonora de tosse/flash) + Commit & Push (`v0.7.0`)

### Sprint 08 — `Z06_BunkerMataAtlantica` & `Z07_CatacumbasSecretas`
* [x] `08.1` Construir `Z06_BunkerMataAtlantica` (trilha na mata, névoa densa, bunker militar camuflado)
* [x] `08.2` Construir `Z07_CatacumbasSecretas` (nichos funerários dos operários, lore da ligação Ferrovia $\leftrightarrow$ Lab)
* [x] `08.3` Implementar puzzle secreto de acesso ao túnel da Hidrelétrica
* [x] `08.4` Testes GUT (cadeia completa de chaves/pistas Z02 $\rightarrow$ Z07 sem *soft-lock*) + Commit & Push (`v0.8.0`)

### Sprint 09 — `Z08_LaboratorioHidreletrica` (O Clímax da Conspiração)
* [x] `09.1` Construir fachada de Hidrelétrica (barragem/turbinas) + acesso ao subsolo biológico
* [x] `09.2` Construir alas do Bio-Lab (descontaminação, jaulas rompidas, tanques, arquivos militares, extração)
* [x] `09.3` Implementar finais/troféus específicos por arquétipo de personagem no `SaveSystem`
* [x] `09.4` Testes GUT (conclusão de expedição e registro de troféu) + Commit & Push (`v0.9.0`)

### Sprint 10 — Camada Sobrenatural (Camada 3) & Colaboração entre Personagens UUC
* [x] `10.1` Implementar Fantasma Telecinético (apaga luzes, arremessa `RigidBody3D`, reage a flash/EMF)
* [x] `10.2` Implementar Chupa-Cabra e Lobisomem / Experimento Alfa no `ThreatDirector`
* [x] `10.3` Implementar Encontros Cooperativos UUC (outros personagens ajudam com cura/itens/dicas)
* [x] `10.4` Testes GUT (FSM das entidades sobrenaturais + spawn de aliado diferente do ativo) + Commit & Push (`v0.10.0`)

### Sprint 11 — Áudio Algorítmico Completo, Atmosfera & Acessibilidade
* [x] `11.1` Gerar banco completo de áudio `.ogg` via `tools/gen_audio.py`
* [x] `11.2` Integrar áudio 3D espacializado ao `EventBus` + música adaptativa por tensão
* [x] `11.3` Implementar menu de opções/acessibilidade (volume, escala 3D, sensibilidade, toggle *head-bob*, filtro de flash)
* [x] `11.4` Testes GUT (carregamento dos recursos de áudio + persistência de configs) + Commit & Push (`v0.11.0`)

### Sprint 12 — Regressão Total, Otimização Intel Iris Xe & Release v1.0
* [x] `12.1` Executar suíte completa GUT (`unit` + `integration`) em modo headless com 100% de aprovação
* [x] `12.2` Auditar FPS/VRAM no perfil Iris Xe (`Compatibility`, >= 45 FPS em 720p/1080p)
* [x] `12.3` Revisar `patch-update.MD` e preparar documentação final para `escopo-game-v2.MD`
* [x] `12.4` Commit final + Tag `v1.0.0` no GitHub

---

## 3. INVENTÁRIO DE ASSETS GERADOS (`ferramentas.MD`)

| Categoria | Script Gerador | Status | Destino |
| :--- | :--- | :---: | :--- |
| Texturas PBR `512x512` (6 presets) | `tools/gen_textures.py` | `[x] 18/18 PNGs (6 presets)` | `res://assets/textures/` |
| Kits Modulares 4x4m (4 biomas) | `tools/gen_modules.py` | `[x] 15/15 .glb (4 kits)` | `res://assets/models/kits/` |
| Personagens UUC + Criaturas (13 rigs) | `tools/gen_character.py` | `[x] 13/13 .glb gerados` | `res://assets/models/characters/` |
| Trilhas e SFX Matemáticos (`.ogg`) | `tools/gen_audio.py` | `[x] 13/13 .ogg gerados` | `res://assets/audio/` |

---

## 4. REGISTRO DE TESTES & SAÚDE DO REPOSITÓRIO

* **Comando Padrão GUT (Headless):**
  ```bash
  godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
  ```
* **Último Resultado GUT:** `PASS — 18 scripts, 47/47 testes, 917 asserts, 0 erros (1.695s)`
* **Patches Registrados em `patch-update.MD`:** `5 (PATCH-001, PATCH-002, PATCH-003, PATCH-004, PATCH-005)`

---

## 5. HISTÓRICO RECENTE DE SESSÕES (MANTER AS 5 ÚLTIMAS)

| Data/Hora | Sprint/Tarefa | Resumo do Que Foi Feito | Próximo Passo Deixado |
| :--- | :--- | :--- | :--- |
| `2026-12-07 12:20` | `Sprint 08 (08.1–08.4)` | Construídas `Z06_BunkerMataAtlantica.tscn` (`BunkerKeypadLock`, `JaguarPredatorNPC`), `Z07_CatacumbasSecretas.tscn` (`CatacombTunnelPuzzle` 3 nichos + chave/lápide operários) e validação Z02->Z07->Z08 sem *soft-lock* (GUT 36/36 verdes). | Iniciar `09.1` (`Z08_LaboratorioHidreletrica`) após autorização do Mestre. |
| `2026-12-07 12:32` | `Sprint 09 (09.1–09.4)` | Construída `Z08_LaboratorioHidreletrica.tscn` (fachada, `HydroCargoElevator`, jaulas rompidas, arquivos militares, `ExtractionPoint`) + finais/troféus por arquétipo no `SaveSystem` com GUT 38/38 verdes. | Iniciar `10.1` (`Fantasma Telecinético`) após autorização do Mestre. |
| `2026-12-07 12:48` | `Sprint 10 (10.1–10.4)` | Implementadas 3 entidades Camada 3 (`TelekineticGhostNPC`, `ChupacabraNPC`, `WerewolfAlphaNPC`), `UUCAllyEncounterManager` + `UUCAllyNPC`, `PATCH-004` e GUT 41/41 verdes. | Iniciar `11.1` (`tools/gen_audio.py`) após autorização do Mestre. |
| `2026-12-07 13:02` | `Sprint 11 (11.1–11.4)` | Gerados 13 `.ogg` via `gen_audio.py` + FFmpeg 9.1; implementados `AudioDirector` (SFX 3D + música adaptativa), `SettingsManager` e `OptionsMenuUI.tscn` (Iris Xe + acessibilidade) com GUT 43/43 verdes. | Iniciar `12.1` (Regressão Total, Intel Iris Xe & v1.0.0) após autorização do Mestre. |
| `2026-12-07 15:10` | `Sprint 12 (12.1–12.4)` | Implementado `MainMenu.tscn` como `main_scene`, consolidado `escopo-game-v2.MD` (`PATCH-001`..`PATCH-005`), auditado orçamento Intel Iris Xe (`gl_compatibility`, `<=512px`, `assets/` `17.7 MB`) e validada regressão total GUT 47/47 (917 asserts) + Release `v1.0.0`. | Manutenção ou eventual expansão para `v2.0` conforme `escopo-game-v2.MD`. |