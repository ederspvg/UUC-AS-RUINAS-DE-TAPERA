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

---

## 4. PROTOCOLO DE FUSÃO (`escopo-game.MD` + `patch-update.MD` -> `escopo-game-v2.MD`)

Quando o Mestre Éder e o Arquiteto (Goblin/Faísca) decidirem consolidar a **v2** (seja após a `Sprint 12` ou ao atingir um marco importante):
1. Ler todos os itens da Seção 5 (*Regra Preventiva*) de cada `[PATCH-XXX]` acima.
2. Incorporar as regras novas na **Seção 3 (Constituição de Engenharia)** e atualizar os scripts da pasta `tools/` no **`ferramentas.MD`**.
3. Arquivar os patches absorvidos com tag `[ABSORVIDO NA V2]` para manter o histórico limpo e enxuto para a janela de contexto do Antigravity.