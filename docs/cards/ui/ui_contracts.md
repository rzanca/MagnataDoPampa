# Reference Card: Contratos de UI/UX Híbrida (`ui/`)

> **Fonte autoritativa:** `ui/shared/PlatformProfileAdapter.gd`, `ui/shared/UIStyleTokens.gd`, `ui/GameHUD.gd`, `ui/android/AndroidGameHUD.gd`.

## 1. Regra de Ouro de Desacoplamento

- **PROIBIDO** referenciar `PlatformConfig` diretamente em qualquer script de `ui/` (`ui/GameHUD.gd`, `ui/SetupScreen.gd`, `ui/android/*`, `ui/desktop/*`, `ui/modals/*`).
- **OBRIGATÓRIO** usar exclusivamente:
  ```gdscript
  var is_mobile: bool = PlatformProfileAdapter.resolve_is_mobile(get_tree())
  ```
- Comunicação com `core/` ocorre **somente** via sinais e snapshots (`hud_state_synced`, `turn_state_changed`, etc.).

## 2. Matriz de Ergonomia: Android vs Desktop

| Dimensão | Android Retrato (`540x960`) | Desktop Panorâmico (`1920x1080`) |
|---|---|---|
| Alvos táteis principais | Altura `>= 72px` na zona do polegar (secundários `>= 48px`) | Botões compactos em painel lateral / barra |
| Espaçamento entre ações | `>= 12px` (`scroll_deadzone = 18px` via `UIStyleTokens`) | `8px`–`12px` |
| Atalhos de teclado | **ZERO** rótulos e **ZERO** atalhos (`[R]`, `[C]`, `[ESC]` ocultos) | Atalhos discretos (`[Espaço]`, `[C]`, `[H]`, `[N]`, `[R]`, `[1..4]`, `[ESC]`) |
| Carta do Lote | Bottom Sheet `520px` + Seletor 6 Degraus (`72x64px`) | Painel lateral direito `480px` |
| Feira de Negócios | Gaveta inferior *touch-first* (~80% da tela) | Modal centralizado (`~920x620`) |
| Pós-Partida | Fluxo vertical único rolável + botões fixos no polegar | Modal 2 colunas (`1380x820`) + `NetWorthGraph` |

## 3. Paleta Flat Luxo & Identidade Visual

| Token | Hex | Uso Principal |
|---|---|---|
| Verde-Pampa | `#132519` | Superfícies primárias, cards e painéis (`StyleBoxFlat`) |
| Couro Escuro | `#1A1412` | Fundos secundários, modais e contrastes de madeira/couro |
| Ouro | `#D4A017` | Bordas de destaque, títulos, badges e Passe de Porteira |
| Vermelho | `#8A1C14` | Alertas, hipotecas, demolição e ações destrutivas |

## 4. Invariantes de HUD e Acessibilidade

- **Fonte única por dado:** Rodada, Estação e Estoque do Banco exibidos apenas no Painel de Status da Mesa; histórico completo apenas na aba `Diário`.
- **Triplo Sinal de Hipoteca:** Arte esmaecida (`alpha 0.45`), faixa diagonal hachurada e botão primário contextual `Desipotecar`.
- **Oráculo do Pampa (Espectador):** Pontua exclusivamente em **Pontos de Chimarrão** (`+100 pts`), 100% isolado de `P$`.
