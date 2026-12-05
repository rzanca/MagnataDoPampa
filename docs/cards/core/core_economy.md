# Reference Card: Economia & Invariantes (`core/`)

> **Fonte autoritativa:** `data/board_data.json`, `core/GameManager.gd` e `ui/shared/TradeAndAuctionHelper.gd`.

## 1. Parâmetros Econômicos Base

| Parâmetro | Valor Oficial | Regra / Observação |
|---|---|---|
| Moeda oficial | `P$` / `"Pilas"` | Proibido usar `R$` em HUD, cartas, logs ou testes |
| Saldo inicial | `P$ 2.558` | Bônus do Galpão Central (Casa 0): `+P$ 200` |
| Estoque do Banco | `32` casas / `12` hotéis | Limite rígido (`BANK_MAX_HOUSES`, `BANK_MAX_HOTELS`) |
| Terrenos | `P$ 60` a `P$ 400` | Monopólio sem obras dobra o aluguel base (`2x`) |
| Companhias | `dice_sum * multiplier` | Multiplicador escala conforme posse do conjunto |
| Missão Secreta | `+P$ 600` | Exclusiva do modo **Estância Dinâmica** |

## 2. Regras de Construção, Liquidação e Hipoteca

- **Construção Uniforme:** Diferença máxima de `1` nível entre lotes do mesmo grupo de cor; bloqueada se houver lote hipotecado no grupo.
- **Demolição / Liquidação de Obras:** Devolve `floori(float(house_cost) * 0.5)` (`50%` do custo da obra).
- **Hipoteca e Desipoteca:** Hipoteca injeta `50%` do valor do lote; desipoteca cobra valor da hipoteca com **acréscimo de `+10%`** (`unmortgage_interest_rate`).
- **Patrimônio de Liquidação:** Lotes livres a `100%`, lotes hipotecados a `50%` e obras a `50%`.
- **Falência Automática (Soma Zero):** Se `saldo + liquidação máxima < 0`, a falência é decretada automaticamente (obras devolvidas ao banco, escrituras transferidas ao credor com estado de hipoteca ou devolvidas livres em dívida pública).

## 3. Mecânicas Especiais da Estância Dinâmica

- **Fim de Safra (Opcional, Rodada `25+`):**
  - Suspende o bônus de `+P$ 200` ao passar pela Casa 0.
  - Aplica imposto progressivo sobre aluguéis recebidos (`+10%` a cada `3` rodadas, teto de `50%`, retido pelo Banco).
  - Concede `5` rodadas para quitar hipotecas antes de Leilão Bancário compulsório (bloqueado no Clássico).
- **Passes de Porteira (`PASSE_PORTEIRA_VALUATION = 150`):**
  - Concedidos (`+2` fichas por estanceiro) ao firmar Parceria Campeira (`rent_waiver_rounds > 0`); bloqueados no Clássico.
  - Valoração fixa de **`P$ 150`** por ficha na Balança Campeira da Feira de Negócios (`TradeAndAuctionHelper`).
- **Leilão Dinâmico & 20 de Setembro:** Lance inicial em `50%`, relógio de `5.0s` (`+P$ 20 / +50 / +100 / Pular`). Feriadão da Casa 20 ativo em todos os modos.
