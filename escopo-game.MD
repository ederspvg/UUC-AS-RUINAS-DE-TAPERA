# ESCOPO-GAME.MD — UUC: As Ruínas de Tapera (v1.0)

> **INSTRUÇÃO CRÍTICA PARA O AGENTE (ANTIGRAVITY):**
> 1. **SEMPRE** leia `status.MD` antes de executar qualquer ação. Retome exatamente do último checkpoint.
> 2. **SEMPRE** consulte `ferramentas.MD` antes de criar qualquer modelo 3D, textura, animação, trilha sonora ou SFX. Nunca improvise assets fora do pipeline definido.
> 2.1. **SEMPRE** consulte `LORE.MD` ao escrever diálogos, documentos colecionáveis (`LoreDocument`), descrições de pistas, placas de ambiente ou arcos pessoais. Não invente nomes ou fatos que contradigam `LORE.MD`.
> 3. Execute **UM Sprint Atômico (ou sub-tarefa) por vez**. Nunca tente implementar múltiplas fases simultaneamente.
> 4. Ao encontrar qualquer bug, falha de teste GUT ou erro no MCP, **corrija o problema e registre obrigatoriamente** o diagnóstico em `patch-update.MD`.
> 5. Ao final de **CADA micro-tarefa concluída**, atualize `status.MD`. Ao final de **CADA Sprint aprovado nos testes**, execute o protocolo de **Commit & Push no GitHub**.

---

## 1. VISÃO GERAL, IDENTIDADE E LORE DO PROJETO

* **Franquia:** Urbex Underground Club (UUC)
* **Título do Jogo (v1):** *UUC: As Ruínas de Tapera*
* **Gênero:** Exploração Urbana (Urbex), Investigação Sistêmica e Terror de Sobrevivência em 3ª Pessoa (*Over-the-Shoulder*).
* **Engine:** Godot 4.x (GDScript com tipagem estrita).
* **Integração:** Antigravity + Godot MCP + Blender MCP + Ferramentas FLOSS Python (`ferramentas.MD`).
* **Repositório Oficial:** `https://github.com/ederspvg/UUC-AS-RUINAS-DE-TAPERA`

### 1.1. Resumo do Contexto Geológico e Histórico (Detalhes Completos em `LORE.MD`)
**Tapera** (do tupi antigo: aldeia/construção abandonada e tomada pelo mato) é uma cidade fictícia encravada na Serra do Mar, no Estado de São Paulo, inspirada na atmosfera ferroviária e neblinosa de **Paranapiacaba**.
* Assentada sobre o escudo cristalino Pré-Cambriano (tão antigo quanto os Apalaches) e cercada pela **Mata Atlântica** (floresta tropical com ~65 milhões de anos), Tapera prosperou em torno de um ramal ferroviário de carga até ser assumida pelo **Projeto Serra Negra (1969–1986)**.
* **O Segredo Central (A Conspiração):** Vagões de carga lacrados traziam espécimes biológicos e reagentes pela ferrovia rumo a um **Laboratório Biológico Secreto do Exército**, camuflado na mata fechada sob a fachada de uma **Pequena Central Hidrelétrica** (cujas turbinas serviam apenas para alimentar as câmaras subterrâneas). Trabalhadores silenciados foram enterrados em **catacumbas clandestinas** ligadas às galerias pluviais. Após o *Incidente da Quaresma (1986)*, a área foi evacuada e engolida pela mata.
* **O Chamado do UUC:** O *Urbex Underground Club* vazou dossiês parciais sobre Tapera. Exploradores convergem para a vila sobrevivente vizinha (**Vila Nova de Tapera**, `Z01`) para investigar as ruínas. Toda a cronologia, nomes oficiais, documentos e diálogos devem seguir estritamente `LORE.MD`.

---

## 2. RESTRIÇÕES DE HARDWARE, RENDERIZAÇÃO E DIREÇÃO DE ARTE

### 2.1. Ambiente Alvo ("Hogwarts" — Notebook do Mestre)
* **CPU:** Intel Core i5-1235U (12ª Geração)
* **RAM:** 16 GB (compartilhada com GPU)
* **GPU:** Intel Iris Xe Graphics (Integrada)
* **SO:** Windows x64
* **Alerta Crítico de Disco:** Espaço livre limitado (~58 GB livres). É **PROIBIDO** salvar texturas 4K, arquivos `.blend` duplicados sem compressão, renders intermediários ou builds no controle de versão.

### 2.2. Estética Alvo: *"Alan Wake 1" (2010) na Serra do Mar*
* **Renderer Obrigatório da Godot 4:** `Compatibility` (OpenGL 3.3 — máxima estabilidade em Intel Iris Xe e portabilidade futura; suporta SSAO em Godot 4.6+) ou `Mobile` (caso testado sem falhas de driver). **Não usar `Forward+` com SDFGI ou Volumetric Fog pesado.**
* **Técnicas Visuais Econômicas:**
  1. **Neblina Exponencial Densa (`Fog`):** Visibilidade limitada entre `35m` e `70m` nas áreas externas e mata, criando claustrofobia e reduzindo *draw calls*.
  2. **Cone Volumétrico Falso na Lanterna:** Malha cônica aninhada à `SpotLight3D` com shader aditivo de poeira/neblina em movimento.
  3. **Contraste Térmico de Luz:** Luar/neblina em azul-ardósia frio (`#3b526b`) contra lanternas halógenas, sinalizadores vermelhos (`#d9381e`) e lâmpadas industriais âmbar (`#e39d3b`).
  4. **Orçamento de Assets:** Texturas procedurais no máximo `512x512` (Albedo, Normal, Roughness). Peças arquitetônicas modulares em grid `4m x 4m` com *low-poly* angular e silhuetas marcantes.

---

## 3. CONSTITUIÇÃO DE ENGENHARIA (LEIS PARA O ANTIGRAVITY)

1. **Tipagem Estrita Obrigatória:** Todo script `.gd` deve declarar tipos em variáveis, parâmetros e retornos (`var stamina: float = 100.0`, `func apply_damage(amount: float) -> void:`).
2. **Proibição de Caminhos Frágeis:** É **proibido** usar `get_node("../../../Algo")`. Use `@export`, injeção de dependência, grupos claros ou sinais via `EventBus`.
3. **Arquitetura Orientada a Dados (`Resource`):** Personagens, itens, documentos de lore, perfis de ameaça e definições de zonas devem ser `.tres` / subclasses de `Resource`.
4. **Máquinas de Estado Explícitas (FSM):** O Jogador, cada Inimigo/Ameaça e o `ThreatDirector` devem operar via classes de Estado (`StateMachine` + nós `State`), nunca via `if/elif` gigantes no `_physics_process`.
5. **Câmera Única Híbrida:**
   * **Padrão:** Terceira Pessoa *Over-the-Shoulder* (estilo *Alan Wake 1* / *RE2 Remake*) com suavização e colisão de `SpringArm3D`.
   * **Modo Ferramenta (1ª Pessoa Contextual):** Ativado exclusivamente ao mirar com Câmera Fotográfica, Filmadora, Binóculo ou Inspecionar Painéis/Documentos.
6. **Limpeza de Disco:** Assets intermediários gerados pelo Blender ou Python devem ser limpos após exportação para `res://assets/` em formato `.glb` e `.ogg`/`.png`.

### 3.1. Estrutura Oficial de Diretórios (`raiz` e `res://`)
```text
raiz/
├── escopo-game.MD            # Constituição técnica e plano de sprints
├── LORE.MD                   # Bíblia narrativa, cronologia e fichas UUC
├── ferramentas.MD            # Pipeline Python/Blender/DSP para assets
├── status.MD                 # Checkpoint atômico contra expiração de tokens
├── patch-update.MD           # Log cirúrgico de bugs e regras preventivas
├── tools/                    # Scripts Python extraídos de ferramentas.MD
├── addons/
│   └── gut/                  # Framework Godot Unit Testing
├── assets/
│   ├── audio/
│   │   ├── sfx/              # Efeitos gerados via ferramentas.MD (.ogg)
│   │   └── music/            # Drones e trilhas algorítmicas (.ogg)
│   ├── models/
│   │   ├── characters/       # Rigs e malhas paramétricas (.glb)
│   │   ├── kits/             # Módulos 4x4m: ferrovia, galeria, mata, lab (.glb)
│   │   └── props/            # Lanternas, câmeras, vagões, jaulas, mesas (.glb)
│   ├── shaders/              # Cone de lanterna, água turva, aberração/medo
│   └── textures/             # Mapas procedurais 512x512 (.png)
├── data/
│   ├── characters/           # Perfis .tres (CharacterProfile: 01-03 completos + slots 04-09)
│   ├── items/                # Equipamentos, consumíveis, chaves (.tres)
│   ├── lore/                 # Documentos, manifestos, fotos reveláveis (.tres)
│   └── zones/                # Configurações de geração e ameaças por zona (.tres)
├── scenes/
│   ├── autoloads/            # EventBus, TimeCycleManager, SaveSystem, ThreatDirector
│   ├── player/               # Player.tscn, CameraRig, StateMachine, Inventory
│   ├── npcs/                 # Vigias, Animais, Monstros, Aliados UUC
│   ├── world/
│   │   ├── hub/              # Z01_CidadeSegura (Vila Nova de Tapera)
│   │   ├── zones/            # Z02 a Z08 (Macro + Conectores Modulares)
│   │   └── generator/        # DungeonGraphGenerator + Salas Modulares
│   └── ui/                   # Seleção de Personagem, HUD, Diário UUC, Mapas
├── scripts/                  # Scripts base reutilizáveis (FSM, Interfaces, Resources)
└── tests/
    ├── unit/                 # Testes GUT de lógica pura
    └── integration/          # Testes GUT de cenas, saves, ameaças e geração
```

---

## 4. PROTOCOLO GIT E GITHUB (OBRIGATÓRIO)

* **Remoto Oficial:** `https://github.com/ederspvg/UUC-AS-RUINAS-DE-TAPERA.git`
* **Branch Principal:** `main` (opcionalmente branches `sprint/XX-nome` mergeadas na `main` após testes).

### 4.1. Regras do `.gitignore` (Criar na Sprint 00)
```gitignore
# Godot 4
.godot/
*.tmp
*.log
export_presets.cfg
builds/

# Blender & Python Intermediários (Economia de SSD)
*.blend1
*.blend2
__pycache__/
*.pyc
temp_assets/
.venv/

# OS
Thumbs.db
Desktop.ini
```

### 4.2. Protocolo de Commit Inicial (Sprint 00)
```bash
git init
git branch -M main
git remote add origin https://github.com/ederspvg/UUC-AS-RUINAS-DE-TAPERA.git
git add .gitignore project.godot escopo-game.MD ferramentas.MD status.MD patch-update.MD LORE.MD
git commit -m "chore(init): estrutura base Godot 4, escopo, lore, ferramentas e docs de controle"
git push -u origin main
```

### 4.3. Protocolo ao Final de Cada Sprint Aprovado
Só execute `commit` e `push` após **100% dos testes GUT do sprint passarem** e `status.MD` estar atualizado:
```bash
git status
git add .
git commit -m "feat(sprint-XX): <resumo objetivo do que foi entregue e testado>"
git tag -a "v0.XX.0" -m "Sprint XX concluída e validada no GUT"
git push origin main --tags
```

---

## 5. ARQUITETURA DE SISTEMAS E MECÂNICAS (V1 COMPLETA)

### 5.1. Core Loop de Jogo
1. **Preparação (Cidade Segura — Dia/Noite):** Escolher personagem $\rightarrow$ Consultar quadro do UUC $\rightarrow$ Comprar/repor suprimentos (bateria, filtros de máscara, curativos, filme/munição ou sinalizadores) $\rightarrow$ Entrevistar moradores/aliados para desbloquear pistas e acessos $\rightarrow$ Descansar/Avançar turno (Dia $\leftrightarrow$ Noite).
2. **Incursão (Ruínas de Tapera):** Entrar por rotas disponíveis $\rightarrow$ Navegar perigos físicos (desabamentos, alagamentos, gás tóxico) e ameaças dinâmicas (`ThreatDirector`) $\rightarrow$ Resolver puzzles ambientais $\rightarrow$ Fotografar anomalias / Coletar documentos e troféus de lore.
3. **Extração & Progresso:** Retornar vivo à Cidade Segura (ou ser escoltado/multado se capturado pela Guarda Florestal) $\rightarrow$ Registrar descobertas no Diário do UUC $\rightarrow$ Liberar novas áreas subterrâneas rumo ao Laboratório Secreto.

### 5.2. Elenco UUC (`CharacterProfile` — 3 Pilotos + 6 Slots Expansíveis na v1)
Todos compartilham a mesma interface `CharacterProfile` (`id`, `codename`, `archetype`, `bio`, `is_playable_unlocked`, `mesh_config`, `starting_items`, `stats: {stamina, stealth, sanity_res, carry_slots}`, `passive_skill`, `personal_quest_flags`, `npc_dialogue_set`). Quando um personagem **não** está sendo controlado pelo jogador, pode aparecer como **NPC colaborador** na cidade (`Z01`) ou em pontos das ruínas (trocando itens, abrindo atalhos ou compartilhando pistas de `LORE.MD`).

* **Trio Inicial Completo (Arquetipagem e Missões Detalhadas em `LORE.MD` Seção 3):**
  1. **Clara "Pixel" Mendes (`clara_youtuber`) — A YouTuber Urbex:** Câmera DSLR (Flash tático que revela espectros e atordoa brevemente, mas gera alerta luminoso) + Microfone direcional. Busca gravar anomalias e descobrir o paradeiro de seu primo/editor Daniel.
  2. **Sebastião "Tião" Braga (`sebastiao_cacador`) — O Caçador Veterano:** Espingarda antiga / Facão + Kit de rastreamento (destaca pegadas e sangue) + Sinalizador. Busca abater a fera que o feriu há 4 anos, descobrindo sua origem militar.
  3. **Léo Tavares (`leo_espectro`) — Os "Irmãos Sobrenaturais":** Medidor EMF + Gravador EVP + Lanterna UV, com suporte remoto por rádio VHF dos irmãos Rafael e Bia na Cidade Segura.

* **Slots Expansíveis na v1 (`LORE.MD` Seção 4 — Arquitetura pronta para ativação incremental sem alterar código-núcleo):**
  4. **Prof. Arnaldo Viana (`arnaldo_folclore`)** — O Folclorista
  5. **Bruno "Ferrugem" Souza (`bruno_punk`)** — O Punk Rebelde
  6. **Eng. Helena Costa (`helena_eng`)** — A Espeleóloga / Engenheira Estrutural
  7. **Seu Joaquim Ferreira (`joaquim_ferrovia`)** — O Ex-Ferroviário
  8. **Dra. Camila Nogueira (`camila_biologa`)** — A Bióloga de Campo
  9. **Mateus "Prata" Alves (`mateus_arquivista`)** — O Arquivista Analógico do UUC

### 5.3. Hierarquia Completa das 8 Zonas de Tapera (v1)
Todas as zonas conectam-se via `ZoneTransition` (portões, escadas, bueiros, túneis) formando um grafo explorável contínuo:

1. **`Z01_CidadeSegura` (Vila Nova de Tapera):** Pousada/Base do UUC, Armazém de Suprimentos, Posto Médico Informal, Quadro de Pistas, NPCs entrevistáveis (ex-moradores e outros membros do UUC), Ponto de Descanso (alterna Dia/Noite e salva).
2. **`Z02_EstacaoFerroviaria` (Estilo Paranapiacaba):** Plataforma coberta na neblina, passarela de ferro sobre os trilhos, bilheteria em ruínas, pátio de manobras e **vagões de carga lacrados** contendo manifestos codificados do transporte secreto.
3. **`Z03_CasasDeMaquinas`:** Galpões de tijolo aparente, engrenagens de funicular, caldeiras, subestação elétrica auxiliar (puzzle de religamento parcial para abrir comportas).
4. **`Z04_GaleriasFluviais`:** Rede de drenagem sob a estação e vila. Água na altura da cintura reduz velocidade; válvulas mecânicas drenam setores alagados; risco real de **jacarés gigantes** e correnteza súbita.
5. **`Z05_GaleriasSubterraneas`:** Túneis de serviço e mineração antiga gerados de forma **modular procedural por seed**. Contém bolsões de gás/mofo (exige máscara com filtro) e desmoronamentos dinâmicos.
6. **`Z06_BunkerMataAtlantica`:** Trilha isolada na Mata Atlântica densa sob neblina fechada levando a um posto militar avançado camuflado por raízes e musgo. Risco de **onças/sussuaranas** à noite e armadilhas de poço.
7. **`Z07_CatacumbasSecretas`:** Acessadas por passagem oculta nas galerias/bunker. Nichos funerários clandestinos de trabalhadores da ferrovia e cobaias humanas de 1969–1986. Revela a verdade entre a carga dos vagões e o laboratório. Alta atividade espectral.
8. **`Z08_LaboratorioHidreletrica` (O Clímax):** Acesso por túnel profundo a partir das catacumbas. Exterior lembra uma pequena usina hidrelétrica abandonada na serra; subsolo revela geradores pesados, jaulas estouradas, câmaras de contenção biológica, arquivos militares do *Projeto Serra Negra* e o confronto/evasão contra o perigo supremo do complexo.

### 5.4. `ThreatDirector`: Máquina de Estados & Árvore de Decisão em 3 Camadas
O `ThreatDirector` avalia a cada ciclo (`Zona`, `Periodo: Dia/Noite`, `NivelDePistas`, `RuidoJogador`, `LuzJogador`):

* **Camada 1 — Perigos Ambientais e Físicos (Sempre ativos conforme bioma):**
  * Pisos podres (aviso sonoro de rangido 0.8s antes de ceder), ferragens enferrujadas (causam *Sangramento/Mancar*), bolsões de mofo/gás (sem filtro = *Tosse*, que gera ruído alto), alagamento progressivo, incêndios suspeitos bloqueando corredores.
* **Camada 2 — Ameaças Reais (Superfície, Mata e Águas):**
  * *Vigia de Segurança (Dia/Noite em Z02/Z03):* Patrulha com lanterna. Ao confirmar o jogador de perto, inicia barra de rádio; se completar, aciona a **Guarda Florestal / Polícia Ambiental** $\rightarrow$ Cerco na saída, multa em dinheiro do jogo, perda temporária de itens ilegais/tempo ou detenção (avança dia/perde turno).
  * *Ocupantes/Criminosos (Z03/Z05):* Hostis territoriais protegendo depósitos clandestinos.
  * *Fauna Perigosa:* Cães ferais (Z02/Z03), Onça-pintada / Sussuarana (Z06 à noite, caça silenciosa por emboscada), Jacaré-de-papo-amarelo gigante (Z04 em trechos não drenados).
* **Camada 3 — Ameaças Sobrenaturais (Desbloqueadas por Pistas, Profundidade e Horário):**
  * *Fantasmas Telecinéticos (Z07/Z08 e eventos raros noturnos):* Arremessam objetos físicos, apagam lanternas, distorcem áudio; vulneráveis ao flash da câmera/EMF ou evasão sem contato visual.
  * *Chupa-Cabra (Z06/Z08):* Criatura ágil furtiva; ataca pelo flanco, drena estamina/sangue, foge de fogo/sinalizador.
  * *Lobisomem / Experimento Alfa (Z06 à noite após pistas / Z08):* Predador implacável guiado por som (tosse/tiro) e rastro de sangue; exige fuga tática, bloqueio de portas ou armadilhas ambientais do laboratório.

---

## 6. PLANO DE SPRINTS ATÔMICOS E TESTES (GUT + MCP)

> **Regra de Execução:** Nenhum Sprint é considerado pronto sem passar por `godot --headless -s addons/gut/gut_cmdln.gd` e validação visual/cena via Godot MCP.

### Sprint 00 — Fundação, Git, Pipeline Headless & `ferramentas.MD`
* **Tarefas:**
  1. Configurar `project.godot` (Godot 4, renderer `Compatibility`, input actions padrão: `move_*`, `sprint`, `crouch`, `flashlight`, `inspect_camera`, `interact`, `use_mask`, `inventory`).
  2. Instalar addon `GUT` em `res://addons/gut/`.
  3. Criar `status.MD` e `patch-update.MD` na raiz (e garantir `LORE.MD` presente).
  4. Validar execução de pelo menos 1 script de cada categoria de `ferramentas.MD` (1 textura procedural, 1 bloco modular `.glb`, 1 personagem base `.glb`, 1 áudio `.ogg`).
* **Testes:** Teste smoke GUT verificando autoloads e carregamento sem erros dos assets gerados.
* **Git:** Commit inicial (`chore(init)...`) e push para `ederspvg/UUC-AS-RUINAS-DE-TAPERA`.

### Sprint 01 — Controlador 3ª Pessoa *Over-the-Shoulder*, Câmera Híbrida & Iluminação *Alan Wake 1*
* **Tarefas:**
  1. Implementar `EventBus.gd` (Autoload) e `StateMachine.gd` genérica.
  2. Criar `Player.tscn` com `CharacterBody3D`, `SpringArm3D` sobre o ombro direito, movimento suave, estamina, agachar e status fisiológicos (Sangramento, Tosse, Intoxicação).
  3. Implementar **Modo Ferramenta (1ª Pessoa)** ao segurar botão direito (câmera fotográfica / binóculo / inspeção de objetos).
  4. Configurar `WorldEnvironment` estilo *Alan Wake 1* (neblina densa fria + shader de cone volumétrico falso na lanterna).
* **Testes GUT:** FSM do jogador (Idle $\leftrightarrow$ Walk $\leftrightarrow$ Sprint $\leftrightarrow$ Crouch), consumo/regeneração de estamina, toggle de câmera e lanterna.

### Sprint 02 — Sistema de Personagens (3 Pilotos + 6 Slots), Inventário & Ciclo Dia/Noite
* **Tarefas:**
  1. Criar `CharacterProfile.gd`, `ItemData.gd` e `LoreDocument.gd` (Resources).
  2. Gerar via `ferramentas.MD` as variações visuais `.glb` dos personagens (compartilhando `Skeleton3D` e animações) e criar os `.tres` em `res://data/characters/` espelhando exatamente `LORE.MD` (01–03 jogáveis completos + 04–09 como slots expansíveis prontos).
  3. Criar tela de seleção estilo arcade/dossiê UUC (mostrando slots ativos e bloqueados/em expansão).
  4. Implementar `TimeCycleManager.gd` (Dia / Entardecer / Noite / Madrugada) e `SaveSystem.gd` (JSON/Resource persistindo inventário, pistas, troféus e estado das zonas).
* **Testes GUT:** Carregamento dos `.tres`, validação de compatibilidade para adição dinâmica de novos personagens nos slots 04–09, serialização/desserialização do `SaveSystem`, transição de turnos no `TimeCycleManager`.

### Sprint 03 — `Z01_CidadeSegura` (Hub) & Sistema de Pistas/NPCs
* **Tarefas:**
  1. Construir cenário modular da `Z01_CidadeSegura` (Vila Nova de Tapera: Base UUC, Armazém, Enfermaria, Ponto de Saída para a Serra).
  2. Implementar sistema de diálogo leve em JSON/Resource fiel a `LORE.MD` para entrevistar moradores (como Seu Joaquim) e outros membros do UUC, desbloqueando marcadores de mapa/chaves de lore.
  3. Implementar UI do Diário do UUC (Mapa de Tapera, Pistas, Troféus por personagem, Economia simples para comprar bateria/filtros/curativos).
* **Testes GUT:** Transação de compra/venda no inventário, desbloqueio de flag de pista após diálogo, descanso avançando ciclo Dia/Noite e restaurando vida/estamina.

### Sprint 04 — Kits Modulares (`ferramentas.MD`) & Gerador Procedural em Grafo
* **Tarefas:**
  1. Gerar via Blender MCP / `ferramentas.MD` os 4 kits modulares `4m x 4m` (Ferroviário, Subterrâneo/Fluvial, Mata, Lab/Catacumba).
  2. Implementar `DungeonGraphGenerator.gd`: gera layout determinístico por *seed* (garantindo caminho válido da entrada até a saída/objetivo) aplicando variações de deterioração (bloqueios, poças, pontos de gás).
  3. Implementar `ZoneTransition` entre cenas mantendo estado do jogador.
* **Testes GUT:** Validação BFS/DFS garantindo que o grafo gerado por qualquer *seed* é sempre conexo entre Entrada e Saída; tempo de geração < 500ms.

### Sprint 05 — Superfície de Tapera: `Z02_EstacaoFerroviaria` & `Z03_CasasDeMaquinas`
* **Tarefas:**
  1. Montar `Z02_EstacaoFerroviaria` (plataformas, passarela, neblina, vagões de carga lacrados `CARGA S-09` / `PCH-TAPERA` com manifestos secretos de `LORE.MD`).
  2. Montar `Z03_CasasDeMaquinas` (painéis elétricos, fusíveis faltantes, planta de desvio de alta tensão, puzzle de energia que destrava portões para as galerias).
  3. Implementar armadilhas físicas da Camada 1: pisos podres com aviso sonoro/visual e queda com dano/sangramento, ferragens cortantes.
* **Testes GUT:** Puzzle de fusíveis alterando estado global da comporta; disparo determinístico de piso podre ao exceder peso/tempo.

### Sprint 06 — Subsolo Hídrico: `Z04_GaleriasFluviais` & `Z05_GaleriasSubterraneas`
* **Tarefas:**
  1. Construir `Z04_GaleriasFluviais` com shader de água turva, redução de velocidade ao caminhar alagado e válvulas que drenam o nível da água.
  2. Construir `Z05_GaleriasSubterraneas` acoplando o `DungeonGraphGenerator` aos túneis de conexão (incluindo documentos do capataz de `LORE.MD`).
  3. Implementar zonas de gás tóxico/mofo (exigem máscara com filtro consumível; sem máscara dispara estado de Tosse com emissão de evento sonoro no `EventBus`).
* **Testes GUT:** Drenagem por válvula alterando altura da água e desbloqueando passagem; consumo de filtro da máscara e gatilho de tosse.

### Sprint 07 — `ThreatDirector` & Ameaças Reais (Camada 2)
* **Tarefas:**
  1. Implementar `ThreatDirector.gd` (FSM + Árvore de Decisão lendo Zona, Horário, Ruído, Luz, Pistas).
  2. Implementar IA Base de Percepção (`VisionCone3D` + `HearingRadius` escutando `EventBus.noise_emitted`).
  3. Implementar **Vigia** (alerta $\rightarrow$ chamada de rádio $\rightarrow$ **Guarda Florestal** com cena de abordagem/multa/expulsão para Z01), **Ocupante Hostil**, **Cão Feral**, **Jacaré** (em água não drenada) e **Onça** (emboscada noturna).
* **Testes GUT:** Árvore de decisão do `ThreatDirector` retornando spawn correto por turno/zona; detecção de ruído de tosse/flash por inimigos.

### Sprint 08 — `Z06_BunkerMataAtlantica` & `Z07_CatacumbasSecretas`
* **Tarefas:**
  1. Construir `Z06_BunkerMataAtlantica` (trilha na mata densa, névoa pesada, bunker militar coberto por vegetação com senha encontrada na Ferrovia/Máquinas).
  2. Construir `Z07_CatacumbasSecretas` abaixo do bunker/galerias: nichos funerários, placas de trabalhadores desaparecidos, ossários e documentos de `LORE.MD` revelando a conexão Ferrovia $\rightarrow$ Laboratório.
  3. Criar puzzle de acesso secreto ao túnel profundo que leva à "Hidrelétrica".
* **Testes GUT:** Validação de progressão de chaves/pistas (Z02 $\rightarrow$ Z03 $\rightarrow$ Z04/Z05 $\rightarrow$ Z06 $\rightarrow$ Z07) sem *soft-lock*.

### Sprint 09 — `Z08_LaboratorioHidreletrica` (O Clímax da Conspiração)
* **Tarefas:**
  1. Construir fachada da "Hidrelétrica" (barragem, dutos e sala de turbinas decrépita) com elevador de carga/escadaria oculta descendo ao complexo biológico.
  2. Construir alas do Bio-Lab: corredor de descontaminação, jaulas rompidas, tanques de contenção quebrados, sala de arquivos do *Projeto Serra Negra* (`LORE.MD`) e rota de extração de emergência.
  3. Implementar documentos finais e troféus de encerramento específicos por arquétipo de personagem (Clara, Sebastião, Léo).
* **Testes GUT:** Fluxo completo de conclusão de investigação e desbloqueio de troféu no `SaveSystem`.

### Sprint 10 — Camada Sobrenatural (Camada 3) & Colaboração entre Personagens UUC
* **Tarefas:**
  1. Implementar **Fantasma Telecinético** (apaga luzes, arremessa props via `RigidBody3D`, reage ao flash da câmera / medidor EMF).
  2. Implementar **Chupa-Cabra** (emboscada rápida, foge de sinalizadores/fogo) e **Lobisomem / Experimento Alfa** (perseguidor de alto risco guiado por sangue/som em Z06 noite e Z08).
  3. Implementar sistema de **Encontro Cooperativo UUC**: personagens não escolhidos (incluindo os arquétipos 04–09 de `LORE.MD`) aparecem em pontos-chave das ruínas ou no rádio oferecendo ajuda (cura, bateria, dica de puzzle ou distração de ameaça).
* **Testes GUT:** Comportamento das 3 entidades sobrenaturais na FSM e spawn condicional de aliado UUC diferente do personagem ativo.

### Sprint 11 — Áudio Algorítmico Completo, Atmosfera & Acessibilidade
* **Tarefas:**
  1. Gerar via `ferramentas.MD` todo o banco sonoro `.ogg` (passos em metal/lama/água, rangido de madeira, tosse, rádio estático, rugidos/uivos distantes, drones dinâmicos por camada de tensão).
  2. Integrar áudio 3D (`AudioStreamPlayer3D`) ligado aos eventos de `EventBus` e transição musical por nível de alerta.
  3. Implementar menu de opções: volume separado, escala de resolução, sensibilidade do mouse, toggle de *head-bob* (acessibilidade contra cinetose) e redução de flashes.
* **Testes GUT:** Verificação de carregamento de todos os recursos de áudio e persistência das preferências do jogador.

### Sprint 12 — Regressão Total, Otimização Intel Iris Xe & Empacotamento v1.0
* **Tarefas:**
  1. Executar bateria completa do GUT (`unit` + `integration`) em modo *headless*.
  2. Auditar *draw calls*, VRAM e FPS no perfil Intel Iris Xe (garantindo >= 45–60 FPS em 720p/1080p na `Compatibility`).
  3. Unificar lições de `patch-update.MD` preparando notas de release e gerar exportação Linux + Windows em `builds/` (fora do Git) ou Release no GitHub.
* **Testes:** Zero erros/warnings críticos no log da Godot; 100% dos testes GUT verdes.

---

## 7. MODELO DE INSTRUÇÃO PARA `status.MD` E `patch-update.MD`

* O agente **nunca** deve encerrar uma sessão sem atualizar `status.MD` com:
  * `Sprint Atual` | `Sub-tarefa Atual` | `Último Commit` | `Próxima Ação Exata` | `Bloqueios`.
* Toda correção registrada em `patch-update.MD` deve conter:
  * `[PATCH-XXX] Data | Sprint | Arquivo(s) | Sintoma | Causa Raiz | Correção Aplicada | Regra Preventiva para escopo-game-v2.MD`.