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
* **Sprint Ativo:** `Sprint 00 — Fundação, Git, Pipeline Headless & ferramentas.MD`
* **Sub-tarefa Atual:** `00.1 — Inicializar repositório Git, .gitignore e estrutura de pastas Godot 4`
* **Status Geral:** `AGUARDANDO INÍCIO DA EXECUÇÃO PELO ANTIGRAVITY`
* **Último Commit no GitHub:** `Nenhum ainda (repositório alvo: https://github.com/ederspvg/UUC-AS-RUINAS-DE-TAPERA)`
* **Status dos Testes GUT:** `Não executado (GUT ainda não instalado)`
* **Espaço Livre Estimado no SSD ("Hogwarts"):** `~58 GB (MANTER VIGILÂNCIA — limpar arquivos temporários após exportações)`
* **Bloqueios Conhecidos:** `Nenhum`

### Próxima Ação Exata ao Acordar (Copiar/Executar)
1. Verificar versões instaladas no ambiente via terminal: `godot --version`, `blender --version`, `python --version`, `ffmpeg -version`, `git --version`.
2. Criar `.gitignore`, estrutura de diretórios `res://` conforme Seção 3.1 de `escopo-game.MD` e `project.godot` com renderer `Compatibility`.
3. Criar os scripts Python da pasta `tools/` extraindo-os fielmente de `ferramentas.MD`.
4. Atualizar este `status.MD` marcando `00.1` como `[x]`.

---

## 2. CHECKLIST ATÔMICO DOS SPRINTS (V1 COMPLETA DE TAPERA)

### Sprint 00 — Fundação, Git, Pipeline Headless & `ferramentas.MD`
* [ ] `00.1` Criar `.gitignore`, diretórios `res://` e `project.godot` (`Compatibility` + Input Map base)
* [ ] `00.2` Instalar e validar addon `GUT` em `res://addons/gut/`
* [ ] `00.3` Extrair scripts Python de `ferramentas.MD` para `tools/` e instalar deps (`numpy`, `pillow`, `scipy`)
* [ ] `00.4` Smoke test do pipeline (`run_pipeline.py`): gerar 1 textura, 1 módulo `.glb`, 1 personagem `.glb` e 1 áudio `.ogg`
* [ ] `00.5` Criar teste smoke GUT + Commit inicial e `git push` para `https://github.com/ederspvg/UUC-AS-RUINAS-DE-TAPERA`

### Sprint 01 — Controlador 3ª Pessoa *Over-the-Shoulder*, Câmera Híbrida & Iluminação *Alan Wake 1*
* [ ] `01.1` Implementar `EventBus.gd` (Autoload) e `StateMachine.gd` + `State.gd` base
* [ ] `01.2` Implementar `Player.tscn` (3ª Pessoa *Over-the-Shoulder* + `SpringArm3D` + estamina + status fisiológicos)
* [ ] `01.3` Implementar Modo Ferramenta (1ª Pessoa ao segurar câmera/inspeção) + Lanterna com shader de cone volumétrico falso
* [ ] `01.4` Configurar `WorldEnvironment` estilo *Alan Wake 1* (neblina fria + contraste térmico)
* [ ] `01.5` Testes GUT (FSM do jogador, estamina, lanterna, câmera) + Commit & Push (`v0.1.0`)

### Sprint 02 — Sistema de Personagens (9 Perfis), Inventário & Ciclo Dia/Noite
* [ ] `02.1` Criar Resources `CharacterProfile.gd`, `ItemData.gd`, `LoreDocument.gd`
* [ ] `02.2` Gerar via `tools/gen_character.py` os 9 personagens + NPCs `.glb` e criar os 9 `.tres` em `res://data/characters/`
* [ ] `02.3` Implementar Sistema de Inventário + Tela de Seleção de Personagem estilo UUC
* [ ] `02.4` Implementar `TimeCycleManager.gd` (Dia/Entardecer/Noite/Madrugada) e `SaveSystem.gd` (JSON/Resource)
* [ ] `02.5` Testes GUT (9 perfis, inventário, save/load, ciclos de tempo) + Commit & Push (`v0.2.0`)

### Sprint 03 — `Z01_CidadeSegura` (Hub) & Sistema de Pistas/NPCs
* [ ] `03.1` Construir cena `Z01_CidadeSegura` (Base UUC, Armazém, Enfermaria, Saída para a Serra)
* [ ] `03.2` Implementar Sistema de Diálogos + Entrevistas desbloqueando flags de pistas/rotas
* [ ] `03.3` Implementar UI do Diário UUC (Mapa de Tapera, Pistas, Troféus por personagem, Loja/Descanso)
* [ ] `03.4` Testes GUT (economia de suprimentos, diálogos/flags, descanso/cura) + Commit & Push (`v0.3.0`)

### Sprint 04 — Kits Modulares (`ferramentas.MD`) & Gerador Procedural em Grafo
* [ ] `04.1` Executar `tools/gen_modules.py --kit all` gerando os 4 kits modulares `4m x 4m`
* [ ] `04.2` Implementar `DungeonGraphGenerator.gd` (geração determinística por *seed* + variações de deterioração)
* [ ] `04.3` Implementar `ZoneTransition.gd` preservando estado do jogador entre as 8 zonas
* [ ] `04.4` Testes GUT (conectividade BFS/DFS garantida para múltiplas seeds + tempo < 500ms) + Commit & Push (`v0.4.0`)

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
| Texturas PBR `512x512` (6 presets) | `tools/gen_textures.py` | `[ ] Pendente` | `res://assets/textures/` |
| Kits Modulares 4x4m (4 biomas) | `tools/gen_modules.py` | `[ ] Pendente` | `res://assets/models/kits/` |
| Personagens UUC + Criaturas (13 rigs) | `tools/gen_character.py` | `[ ] Pendente` | `res://assets/models/characters/` |
| Trilhas e SFX Matemáticos (`.ogg`) | `tools/gen_audio.py` | `[ ] Pendente` | `res://assets/audio/` |

---

## 4. REGISTRO DE TESTES & SAÚDE DO REPOSITÓRIO

* **Comando Padrão GUT (Headless):**
  ```bash
  godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
  ```
* **Último Resultado GUT:** `N/A`
* **Patches Registrados em `patch-update.MD`:** `0`

---

## 5. HISTÓRICO RECENTE DE SESSÕES (MANTER AS 5 ÚLTIMAS)

| Data/Hora | Sprint/Tarefa | Resumo do Que Foi Feito | Próximo Passo Deixado |
| :--- | :--- | :--- | :--- |
| `Inicial` | `Sprint 00 (Setup)` | Documentos base `escopo-game.MD`, `ferramentas.MD` e `status.MD` criados. | Executar `00.1` (Git init, pastas, `.gitignore` e `project.godot`). |