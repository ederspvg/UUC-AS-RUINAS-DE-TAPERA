# PATCH-UPDATE.MD — Registro de Correções, Refatorações & Lições Aprendidas

> **PROTOCOLO OBRIGATÓRIO PARA O ANTIGRAVITY:**
> 1. Sempre que um teste **GUT** falhar, um comando do `ferramentas.MD` quebrar, ou o **Godot MCP / Blender MCP** acusar erro de cena, tipagem, performance ou colisão, **registre a correção aqui antes de avançar no `status.MD`**.
> 2. **NUNCA** apague ou sobrescreva patches anteriores; sempre anexe um novo bloco em ordem crescente (`PATCH-001`, `PATCH-002`, ...).
> 3. Cada entrada deve incluir obrigatoriamente a **Regra Preventiva para `escopo-game-v2.MD`**, permitindo unificar `escopo-game.MD` + `patch-update.MD` na próxima versão do projeto sem repetir os mesmos erros.
> 4. Se o bug exigir alteração em algum script Python da pasta `tools/`, documente aqui o ajuste aplicado e sinalize que `ferramentas.MD` deve ser sincronizado na revisão v2.

---

## 1. ÍNDICE RÁPIDO DE PATCHES

| ID | Data | Sprint | Categoria | Resumo do Problema & Correção | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `PATCH-000` | `Exemplo` | `Sprint 00` | `Template` | Modelo de referência (não conta como bug real) | `Referência` |
| `PATCH-001` | `2026-12-07` | `Sprint 00` | `Blender/Tools` | `ReferenceError` de `Material` removido após `reset_scene()` em `tools/gen_modules.py` + guarda `use_nodes` | `Aplicado` |
| `PATCH-002` | `2026-12-07` | `Sprint 00` | `Áudio/Textura` | `ValueError` em `tools/gen_audio.py` ao passar vetor LFO como `cutoff` escalar no filtro `butter` | `Aplicado` |
| `PATCH-003` | `2026-12-07` | `Sprint 01` | `GDScript` | Polling de `inspect_camera` no `_physics_process` de `Player.gd` sobrescrevia `set_first_person_mode()` + timing de `Input.action_press` no teste GUT | `Aplicado` |
| `PATCH-004` | `2026-12-07` | `Sprint 10` | `GDScript` | `_on_flash_detected` em `ThreatActorBase.gd` sobrescrevia estado `Flee` do `ChupacabraNPC` ao usar sinalizador + `await physics_frame` em `RigidBody3D` | `Aplicado` |
| `PATCH-005` | `2026-12-07` | `Sprint 11` | `Áudio/Textura` | Extensão de `tools/gen_audio.py` adicionando `sfx_footstep_metal.ogg` e `sfx_radio_static.ogg` (sincronizar com `ferramentas.MD` na v2) | `Aplicado` |

---

## 2. TEMPLATE OFICIAL DE REGISTRO (COPIAR E PREENCHER)

```markdown
### [PATCH-XXX] <Título Curto e Objetivo do Problema>
* **Data/Hora:** YYYY-MM-DD HH:MM
* **Sprint / Sub-tarefa:** Sprint XX — XX.Y
* **Categoria:** `GDScript` | `Cena/MCP` | `Blender/Tools` | `Áudio/Textura` | `GUT` | `Performance/Iris Xe` | `Arquitetura`
* **Commit Relacionado:** `<hash ou pendente até fim do sprint>`

#### 1. Sintoma Observado
* Descreva exatamente o erro (cole a mensagem de erro do console Godot/GUT/Blender ou comportamento errado no playtest).

#### 2. Causa Raiz
* Explique tecnicamente por que o erro aconteceu (ex.: caminho de nó inválido, API alterada no Blender 4.x, `null` antes do `_ready()`, gargalo de draw call na Iris Xe).

#### 3. Correção Aplicada (Arquivos & Scripts)
* **Arquivos modificados:**
  * `res://caminho/do/script.gd`
  * `tools/script_afetado.py` (se aplicável)
* **Resumo técnico / Trecho corrigido:**
  ```gdscript
  # Cole aqui apenas a função ou trecho crítico corrigido para rastreabilidade
  ```

#### 4. Validação Pós-Correção
* **Comando executado:** `godot --headless -s addons/gut/gut_cmdln.gd ...` (ou comando Blender/Python)
* **Resultado:** `PASS (X/X testes verdes, 0 erros)`

#### 5. Regra Preventiva para `escopo-game-v2.MD`
* O que deve ser alterado ou adicionado no texto do `escopo-game-v2.MD` (ou `ferramentas.MD`) para que este problema nunca mais ocorra em futuros sprints ou continuações da franquia UUC.
```

---

## 3. HISTÓRICO DE PATCHES APLICADOS

*(Abaixo desta linha o Antigravity deve anexar cronologicamente todos os patches reais encontrados durante o desenvolvimento da v1.)*

### [PATCH-001] `ReferenceError` de `Material` em `tools/gen_modules.py` após `reset_scene()`
* **Data/Hora:** 2026-12-07 00:45
* **Sprint / Sub-tarefa:** Sprint 00 — 00.4 (Smoke test do pipeline)
* **Categoria:** `Blender/Tools`
* **Commit Relacionado:** `pendente até fim do sprint`

#### 1. Sintoma Observado
* Ao executar `blender -b -P tools/gen_modules.py -- --kit ferrovia --out assets/models/kits --tex assets/textures` no Blender 5.3.0:
  ```text
  C:\DEV\GITHUB\UCC-TAPERA\tools\gen_modules.py:30: DeprecationWarning: 'Material.use_nodes' is expected to be removed in Blender 6.0
    mat.use_nodes = True
  Traceback (most recent call last):
    File "C:\DEV\GITHUB\UCC-TAPERA\tools\gen_modules.py", line 257, in <module>
      main()
    File "C:\DEV\GITHUB\UCC-TAPERA\tools\gen_modules.py", line 111, in build_ferrovia
      obj = build_mesh_obj("floor_rail_4x4", mat_wood, lambda bm: add_box(bm, (0, 0, -0.1), (4.0, 4.0, 0.2)))
    File "C:\DEV\GITHUB\UCC-TAPERA\tools\gen_modules.py", line 97, in build_mesh_obj
      obj.data.materials.append(mat)
  ReferenceError: StructRNA of type Material has been removed
  ```

#### 2. Causa Raiz
* As funções `build_ferrovia`, `build_galeria`, `build_mata` e `build_lab_catacumba` instanciavam os materiais (`make_pbr_material(...)`) em `bpy.data.materials` *antes* de chamar `build_mesh_obj(...)`.
* Como `build_mesh_obj(...)` chama `reset_scene()` (`bpy.ops.wm.read_factory_settings(use_empty=True)`), todos os datablocks de materiais criados previamente eram destruídos, invalidando a referência `StructRNA` passada por parâmetro.
* Adicionalmente, no Blender 5.3+, atribuir diretamente `mat.use_nodes = True` emite `DeprecationWarning` (já vem ativo por padrão).

#### 3. Correção Aplicada (Arquivos & Scripts)
* **Arquivos modificados:**
  * `tools/gen_modules.py` *(sincronizar com `ferramentas.MD` na revisão v2)*
  * `tools/gen_character.py` *(guarda preventiva `if not mat.use_nodes: mat.use_nodes = True`)*
* **Resumo técnico / Trecho corrigido:**
  * `make_pbr_material(...)` passou a retornar uma função fábrica (`_create`) que instancia o `Material` apenas após `reset_scene()` dentro de `build_mesh_obj(...)`, além de checar `if not mat.use_nodes:`.
  ```python
  def make_pbr_material(...):
      def _create() -> bpy.types.Material:
          mat = bpy.data.materials.new(name=name)
          if not mat.use_nodes:
              mat.use_nodes = True
          ...
          return mat
      return _create

  def build_mesh_obj(name: str, mat_or_factory, builder_fn) -> bpy.types.Object:
      reset_scene()
      mat = mat_or_factory() if callable(mat_or_factory) else mat_or_factory
      ...
  ```

#### 4. Validação Pós-Correção
* **Comando executado:** `blender -b -P tools/gen_modules.py -- --kit ferrovia --out assets/models/kits --tex assets/textures`
* **Resultado:** `PASS (5/5 arquivos .glb do kit ferrovia exportados com sucesso, exit code 0)`

#### 5. Regra Preventiva para `escopo-game-v2.MD`
* Nunca manter referências diretas a datablocks do Blender (`Material`, `Image`, `Mesh`) através de chamadas a `bpy.ops.wm.read_factory_settings(...)`; sempre criar datablocks via fábrica/callback após o reset de cena. Atualizar `ferramentas.MD` Seção 3 e 4 na v2.

---

### [PATCH-002] `ValueError` em `tools/gen_audio.py` ao modular cutoff com array NumPy
* **Data/Hora:** 2026-12-07 00:45
* **Sprint / Sub-tarefa:** Sprint 00 — 00.4 (Smoke test do pipeline)
* **Categoria:** `Áudio/Textura`
* **Commit Relacionado:** `pendente até fim do sprint`

#### 1. Sintoma Observado
* Ao executar `python tools/gen_audio.py --all --out assets/audio`:
  ```text
  File "C:\DEV\GITHUB\UCC-TAPERA\tools\gen_audio.py", line 65, in gen_drone_mist
    wind = lowpass(rng.normal(0, 0.25, len(t)), 280.0 + 180.0 * lfo)
  File "C:\DEV\GITHUB\UCC-TAPERA\tools\gen_audio.py", line 46, in lowpass
    b, a = butter(3, min(cutoff / (SR * 0.5), 0.95), btype="low")
  ValueError: The truth value of an array with more than one element is ambiguous. Use a.any() or a.all()
  ```

#### 2. Causa Raiz
* Em `gen_drone_mist()`, `lfo` é um `np.ndarray` de comprimento `len(t)`, logo `280.0 + 180.0 * lfo` também é um vetor NumPy.
* `lowpass()` utilizava `min(cutoff / (SR * 0.5), 0.95)` e `scipy.signal.butter()`, ambos exigindo frequência de corte escalar fixa (um filtro IIR `butter` não aceita vetor variante no tempo diretamente).

#### 3. Correção Aplicada (Arquivos & Scripts)
* **Arquivos modificados:**
  * `tools/gen_audio.py` *(sincronizar com `ferramentas.MD` na revisão v2)*
* **Resumo técnico / Trecho corrigido:**
  * Substituída a chamada com vetor por interpolação controlada pelo `lfo` entre duas bandas filtradas (`180 Hz` e `460 Hz`) em `gen_drone_mist()`, além de normalização segura de `cutoff` em `lowpass()`.
  ```python
  def lowpass(sig: np.ndarray, cutoff: float) -> np.ndarray:
      cutoff_val = float(np.mean(cutoff)) if isinstance(cutoff, np.ndarray) else float(cutoff)
      b, a = butter(3, min(cutoff_val / (SR * 0.5), 0.95), btype="low")
      return lfilter(b, a, sig)

  # Em gen_drone_mist:
  wind_raw = rng.normal(0, 0.25, len(t))
  wind_dark = lowpass(wind_raw, 180.0)
  wind_airy = lowpass(wind_raw, 460.0)
  wind = wind_dark * (1.0 - lfo) + wind_airy * lfo
  ```

#### 4. Validação Pós-Correção
* **Comando executado:** `python tools/gen_audio.py --all --out assets/audio`
* **Resultado:** `PASS (11/11 arquivos .ogg gerados via FFmpeg 9.1, exit code 0)`

#### 5. Regra Preventiva para `escopo-game-v2.MD`
* Em síntese DSP com `scipy.signal.butter`, usar apenas cutoffs escalares constantes por estágio de filtro e aplicar modulação de LFO via crossfade/VCA entre bandas pré-filtradas. Atualizar `ferramentas.MD` Seção 5 na v2.

---

### [PATCH-003] Polling de `inspect_camera` sobrescrevendo `set_first_person_mode()` em `Player.gd`
* **Data/Hora:** 2026-12-07 09:44
* **Sprint / Sub-tarefa:** Sprint 01 — 01.5 (Testes GUT)
* **Categoria:** `GDScript`
* **Commit Relacionado:** `pendente até fim do sprint`

#### 1. Sintoma Observado
* Ao executar a suíte GUT headless do Sprint 01 (`res://tests/integration/test_sprint01_player_and_world.gd`):
  * `test_hybrid_camera_ots_and_first_person_tool_mode` falhou porque `player.set_first_person_mode(true)` voltava para `false` após `_physics_process(0.05)` (`spring_length` permaneceu `2.15`, `fov` em `70.0`).
  * `test_player_fsm_transitions_and_crouch_collision` falhou ao aguardar `await get_tree().physics_frame` após `Input.action_press(&"crouch")`, perdendo a janela de `is_action_just_pressed`.

#### 2. Causa Raiz
* Em `Player.gd`, `_update_tool_mode_input()` fazia polling contínuo de `Input.is_action_pressed(&"inspect_camera")` dentro de `_physics_process`, sobrescrevendo chamadas programáticas à API `set_first_person_mode()`.
* No teste de agachamento, `await get_tree().physics_frame` avançava o frame após a janela síncrona de `Input.action_press` em modo headless.

#### 3. Correção Aplicada (Arquivos & Scripts)
* **Arquivos modificados:**
  * `res://scenes/player/Player.gd`
  * `res://tests/integration/test_sprint01_player_and_world.gd`
* **Resumo técnico / Trecho corrigido:**
  ```gdscript
  func _unhandled_input(event: InputEvent) -> void:
  	if event is InputEventMouseMotion:
  		var mouse_motion: InputEventMouseMotion = event as InputEventMouseMotion
  		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
  			rotate_camera(mouse_motion.relative)
  	elif event.is_action_pressed(&"inspect_camera"):
  		set_first_person_mode(true)
  	elif event.is_action_released(&"inspect_camera"):
  		set_first_person_mode(false)
  ```

#### 4. Validação Pós-Correção
* **Comando executado:** `Godot_v4.7.2-stable_win64_console.exe --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`
* **Resultado:** `PASS (3 scripts, 11/11 testes verdes, 125 asserts, 0.454s)`

#### 5. Regra Preventiva para `escopo-game-v2.MD`
* Ações de toggle/hold que também possuam API pública (`set_first_person_mode`, `set_enabled`) devem ser tratadas via eventos em `_unhandled_input()` em vez de polling contínuo em `_physics_process()`, evitando conflito entre input do usuário, cutscenes e testes GUT.

---

### [PATCH-004] Luz do sinalizador sobrescrevendo estado `Flee` em `ThreatActorBase.gd`
* **Data/Hora:** 2026-12-07 12:44
* **Sprint / Sub-tarefa:** Sprint 10 — 10.4 (Testes GUT)
* **Categoria:** `GDScript`
* **Commit Relacionado:** `pendente até fim do sprint`

#### 1. Sintoma Observado
* Em `test_sprint10_supernatural_and_allies.gd`:
  * `test_chupacabra_flee_from_flare_and_werewolf_blood_and_sound_hunt`: `ChupacabraNPC` terminava em `&"Investigate"` em vez de `&"Flee"` após usar o sinalizador (`flare`).
  * `test_telekinetic_ghost_lights_rigidbody_and_flash_stun`: `prop.linear_velocity` ainda era `0.0` no mesmo frame síncrono de `apply_central_impulse()`.

#### 2. Causa Raiz
* Ao usar `flare`, `InventorySystem.gd` emitia `EventBus.noise_emitted(&"flare_ignited")` (que colocava o Chupa-Cabra em `&"Flee"`) e logo em seguida emitia `EventBus.light_exposure_changed`. `ThreatActorBase._on_flash_detected()` só checava `!= &"Chase"`, sobrescrevendo `&"Flee"` para `&"Investigate"`.
* Em Godot 4, `RigidBody3D.apply_central_impulse()` integra `linear_velocity` no próximo tick de física (`physics_frame`) e requer `CollisionShape3D`.

#### 3. Correção Aplicada (Arquivos & Scripts)
* **Arquivos modificados:**
  * `res://scenes/npcs/ThreatActorBase.gd`
  * `res://scenes/npcs/TelekineticGhostNPC.gd`
  * `res://tests/integration/test_sprint10_supernatural_and_allies.gd`
* **Resumo técnico / Trecho corrigido:**
  ```gdscript
  func _on_flash_detected(origin: Vector3, _intensity: float) -> void:
  	if not is_threat_active:
  		return
  	var curr: StringName = get_current_state_name()
  	if curr == &"Chase" or curr == &"Flee" or curr == &"Stunned":
  		return
  	investigate_target = origin
  	if state_machine != null and state_machine.has_state(&"Investigate"):
  		state_machine.transition_to(&"Investigate")
  ```

#### 4. Validação Pós-Correção
* **Comando executado:** `Godot_v4.7.2-stable_win64_console.exe --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`
* **Resultado:** `PASS (16 scripts, 41/41 testes verdes, 785 asserts, 0.901s)`

#### 5. Regra Preventiva para `escopo-game-v2.MD`
* Reações sensoriais secundárias (`_on_flash_detected`, `_on_sound_heard`) na FSM de IA nunca devem interromper estados de prioridade superior (`Chase`, `Flee`, `Stunned`). Para testes de `RigidBody3D` no GUT, sempre incluir `CollisionShape3D` e aguardar `physics_frame`.

---

### [PATCH-005] Expansão do Banco Sonoro em `tools/gen_audio.py` (Metal & Rádio)
* **Data/Hora:** 2026-12-07 12:55
* **Sprint / Sub-tarefa:** Sprint 11 — 11.1 (Banco completo `.ogg`)
* **Categoria:** `Áudio/Textura`
* **Commit Relacionado:** `7f063af`

#### 1. Sintoma Observado
* `tools/gen_audio.py` original gerava 11 arquivos `.ogg`, sem os efeitos dedicados de passos metálicos (`Z02` passarela) e estática de rádio (`SecurityGuardNPC` / VHF).

#### 2. Causa Raiz
* O script extraído na Sprint 00 cobria apenas `wood`, `water` e `gravel`.

#### 3. Correção Aplicada (Arquivos & Scripts)
* **Arquivos modificados:**
  * `tools/gen_audio.py` *(sincronizar com `ferramentas.MD` na revisão v2)*
* **Resumo técnico:** Adicionados `gen_footstep("metal")` e `gen_radio_static()` totalizando 13 arquivos `.ogg`.

#### 4. Validação Pós-Correção
* **Comando executado:** `python tools/gen_audio.py --all --out assets/audio` + GUT `test_sprint11_audio_and_settings.gd`
* **Resultado:** `PASS (13/13 .ogg gerados via FFmpeg 9.1 e carregados pelo AudioDirector)`

#### 5. Regra Preventiva para `escopo-game-v2.MD`
* Manter paridade entre os eventos de áudio definidos na Constituição/Sprints e o dicionário `bank` de `tools/gen_audio.py` em `ferramentas.MD`.

---

## 4. PROTOCOLO DE FUSÃO (`escopo-game.MD` + `patch-update.MD` -> `escopo-game-v2.MD`)

Quando o Mestre Éder e o Arquiteto (Goblin/Faísca) decidirem consolidar a **v2** (seja após a `Sprint 12` ou ao atingir um marco importante):
1. Ler todos os itens da Seção 5 (*Regra Preventiva*) de cada `[PATCH-XXX]` acima.
2. Incorporar as regras novas na **Seção 3 (Constituição de Engenharia)** e atualizar os scripts da pasta `tools/` no **`ferramentas.MD`**.
3. Arquivar os patches absorvidos com tag `[ABSORVIDO NA V2]` para manter o histórico limpo e enxuto para a janela de contexto do Antigravity.

**Estado na Release v1.0.0:** Documento preparado para consolidação em [`escopo-game-v2.MD`](file:///d:/EDER/DEV/PROJETOS_GITHUB/UUC-AS-RUINAS-DE-TAPERA/escopo-game-v2.MD) absorvendo `PATCH-001` a `PATCH-005`.