# Template de Task Brief Shift-Left (NotebookLM / Stitch -> Antigravity)
Preencher na Camada 1 (0 cota IDE) e colar em um **chat novo** no Antigravity (1 ticket = 1 sessão limpa).

<task_brief id="<ID_TICKET>" target_engine="Godot 4.7.x / GDScript 2.0 Strict">

## Ticket: <ID> — <Título Curto>
- **Agente:** </core | /ui | /3d | /net | /qa | /arquiteto | /pm>
- **Nível / Modelo sugerido:** <Nível 1: Neon High/Opus | Nível 2: Sonnet/Carbon | Nível 3: Hydrogen/GPT-OSS>
- **Branch:** <main ou feat/nome-ticket>

### Objetivo Atômico
<1 a 2 frases definindo a mudança cirúrgica e o critério de aceite.>

### Reference Cards Obrigatórios (ler ANTES de abrir scripts longos)
- `docs/cards/<caminho_card>.md`
- `docs/cards/SYMBOL_MAP.md` (consultar símbolos: `<lista_de_simbolos>`)

### Whitelist Estrita de Arquivos (ler e editar EXCLUSIVAMENTE estes)
- [EDIT] `<caminho/arquivo_1.gd>` (linhas `<inicio>-<fim>`)
- [EDIT] `<caminho/arquivo_2.gd>` (linhas `<inicio>-<fim>`)
- [NO-READ-UNLESS-FAIL | READ-ONLY] `tests/<test_alvo>.gd` (NÃO abrir antes de rodar verify_godot.ps1; ler apenas se alguma asserção falhar; PROIBIDO editar)

### Alvos Afirmativos e Diretrizes de Edição
1. Tipar 100% de variáveis, argumentos, lambdas e retornos respeitando os 5 erros fatais (`=2`) de `project.godot`.
2. Em arquivos com >300 linhas (`GameManager.gd`, `GameHUD.gd`, `SetupScreen.gd`, `Board3D.gd`), é PROIBIDA reescrita integral (`Whole File`) ou diff numérico `@@` cego. Usar exclusivamente `Search/Replace` cirúrgico com âncoras contextuais únicas.
3. Preservar assinaturas públicas, sinais autoritativos e transições da FSM `GameManager.TurnState`.

### Exemplo Contrastivo GDScript 2.0
```gdscript
# EVITAR (Variant implícita, integer_division, retorno omitido):
func calcula_valor(base, fator):
	return base * (fator / 100)

# APLICAR (tipagem estrita e utilitário Godot 4):
func calcula_valor(base: int, fator_pct: int) -> int:
	return floori(float(base) * (float(fator_pct) / 100.0))
```

### Fronteiras Inegociáveis (Exclusões Duras)
- PROIBIDO abrir ou editar arquivos fora da Whitelist.
- PROIBIDO modificar qualquer arquivo em `tests/` para forçar passagem de teste.
- PROIBIDO referenciar `Node`, `SceneTree`, `get_tree()` ou Autoloads em `core/services/`.
- PROIBIDO referenciar `PlatformConfig` diretamente em `ui/` (usar `PlatformProfileAdapter`).
- PROIBIDO usar `R$` (apenas `P$` / `"Pilas"`) ou adicionar `@warning_ignore` sem autorização.

### Validação Shift-Left e Critério de Pronto
- **Parse-Gate:** `powershell -ExecutionPolicy Bypass -File .\tools\gates\verify_godot.ps1 -ChangedFiles "<arquivo_1.gd>,<arquivo_2.gd>" -TestScript "res://tests/<test_alvo>.gd"`
- **Dual-Profile (obrigatório quando tocar em `ui/`):** `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit`
- **Critério de Aceite:** Exit code 0, zero `SCRIPT ERROR`/`Parse Error`/`ERROR:`, asserções aprovadas (e JSON `{"ok": true}` após `INFRA-OPT-02`).

### Circuit Breaker de Reparo
- Máximo de **3 tentativas** na sessão para erros de compilação/tipagem GDScript 2.0.
- Máximo de **2 tentativas** na sessão para falhas de asserção lógica.
- Ao atingir o limite: PARAR imediatamente, gravar diagnóstico curto em `.ai/failure_brief.md` e encerrar a sessão para ajuste do Task Brief na Camada 1.

</task_brief>
