---
name: "Magnata do Pampa — Design System"
description: "Sistema de design campeiro contemporâneo e flat luxo para o lobby e setup do jogo Magnata do Pampa, com suporte nativo a Desktop 16:9 e Android Retrato 9:16."
---

## Overview

**Magnata do Pampa** combina sofisticação contemporânea com a tradição estanceira do Rio Grande do Sul em uma estética **Flat Luxo / Campeiro Moderno**. A interface rejeita clichês retrô, pixel art ou texturas kitsch, apostando em superfícies sólidas e estratificadas em tons de verde-campo profundo e couro escuro, contornos nítidos (`StyleBoxFlat`), cantos suavemente arredondados (`6px` a `10px`) e acentos em Ouro Campeiro para guiar a atenção do jogador.

### Do's and Don'ts
- **DO:** Usar superfícies sólidas em camadas (`surface`, `surface-dim`, `surface-container-low`, `surface-container`) com contornos nítidos de `1px` em `outline` (`#3A4D3E`) ou `2px` em `primary` (`#D4A017`) para estados selecionados.
- **DO:** Manter sigilo absoluto sobre arquétipos de IA — exibir exclusivamente o rótulo `[BOT]` sem revelar personalidade ou estratégia.
- **DO:** Garantir alvos táteis mínimos de `48px` na versão Android Retrato e omitir completamente atalhos de teclado na interface mobile.
- **DON'T:** ZERO Pixel Art, ZERO estética retrô 8/16-bit, ZERO texturas kitsch de madeira/pergaminho, ZERO `backdrop-blur` ou glassmorfismo.
- **DON'T:** Nunca usar `#000000` puro ou gradientes neon.

## Colors

A paleta ancora-se no **Verde-Pampa Profundo** (`#132519`) e no **Couro Campeiro Escuro** (`#1A1412`), criando um palco escuro e sóbrio onde o **Ouro Campeiro** (`#D4A017`) e a **Mostarda Nobre** (`#E5B32B`) destacam ações primárias e seleções ativas. O **Vermelho Lenço Farroupilha** (`#8A1C14`) sinaliza ações destrutivas, cancelamentos e facção Maragata, enquanto o **Branco Gelo** (`#EAEAEA`) assegura legibilidade imediata.

```yaml
colors:
  primary: "#D4A017"
  on-primary: "#1A1412"
  primary-hover: "#E5B32B"
  secondary: "#8A1C14"
  on-secondary: "#EAEAEA"
  surface: "#132519"
  on-surface: "#EAEAEA"
  surface-dim: "#1A1412"
  surface-container-low: "#1E2D22"
  surface-container: "#24201E"
  surface-container-high: "#223428"
  on-surface-variant: "#B6CCBA"
  outline: "#3A4D3E"
  outline-variant: "#4F6354"
  faction-farrapos: "#2D6A4F"
  faction-maragatos: "#8A1C14"
  faction-chimangos: "#2B5B84"
  success: "#2D6A4F"
  on-success: "#EAEAEA"
  error: "#BA1A1A"
  on-error: "#FFFFFF"
  balance-fair: "#2E7D32"
  balance-warn: "#F57F17"
  balance-blocked: "#B71C1C"
```

## Typography

A tipografia une **Yrsa** (serifada transicional contemporânea) para títulos e brasão, **Commissioner** (sans-serif humanista de alta legibilidade) para controles, cartões e botões de ação primária em negrito, e **Spline Sans Mono** para valores monetários (`P$ 2.558`), contadores de rodadas e códigos de sala.

```yaml
typography:
  display-lg:
    fontFamily: "Yrsa"
    fontSize: 40px
    fontWeight: 700
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Yrsa"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Yrsa"
    fontSize: 32px
    fontWeight: 700
    lineHeight: 38px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Yrsa"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 30px
    letterSpacing: 0px
  title-lg:
    fontFamily: "Commissioner"
    fontSize: 20px
    fontWeight: 700
    lineHeight: 26px
    letterSpacing: 0px
  title-md:
    fontFamily: "Commissioner"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Commissioner"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Commissioner"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.25px
  label-lg:
    fontFamily: "Commissioner"
    fontSize: 15px
    fontWeight: 700
    lineHeight: 20px
    letterSpacing: 0.5px
  label-md:
    fontFamily: "Commissioner"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0.25px
  label-sm:
    fontFamily: "Commissioner"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.5px
  mono-md:
    fontFamily: "Spline Sans Mono"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Spline Sans Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

O sistema utiliza escala estrita de `4px` / `8px`. No **Desktop (1920x1080 — 16:9 Landscape)**, a tela preenche 100% da viewport sem rolagem externa, dividida em 3 faixas fixas: Cabeçalho Superior (`90px`), Bloco Central Dinâmico em grid horizontal de 2 a 3 colunas e Barra Inferior de Ações (`80px`). No **Android Retrato (540x960 — 9:16 Vertical)**, o layout adota coluna única touch-first com Cabeçalho Compacto (`64px`), área central com rolagem vertical nativa e Dock Inferior Fixo de Polegar (`84px`).

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 24px
  gutter-xl: 32px
  section: 48px
  page-margin: 24px
```

## Elevation & Depth

A hierarquia visual segue a lógica de **camadas tonais planas com contornos nítidos (`StyleBoxFlat`)**, sem sombras pesadas ou desfoques. O fundo base (`surface` / `surface-dim`) sustenta painéis (`surface-container-low` `#1E2D22` e `surface-container` `#24201E`) delimitados por bordas sólidas de `1px` (`outline` `#3A4D3E`). Estados selecionados elevam o contraste trocando a borda para `2px` em `primary` (`#D4A017`) e o fundo para `surface-container-high` (`#223428`).

## Shapes

Cantos arredondados sutis e consistentes entre `6px` e `10px`, evitando tanto cantos vivos quanto pílulas exageradas em cartões principais.

```yaml
rounded:
  sm: 6px
  DEFAULT: 8px
  md: 10px
  lg: 10px
  full: 9999px
```

## Motion & Micro-interaction

Transições secas, precisas e sem exageros decorativos, respeitando `prefers-reduced-motion`. Apenas `transform`, `opacity` e cores são animados.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 140ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tom de voz:** Sóbrio, hospitaleiro e autenticamente gaúcho, sem caricaturas ou gírias forçadas. Termos regionais aparecem de forma natural e elegante ("Estância Dinâmica", "Tropeiro Express", "Estanceiros", "Iniciar Peleia!").
- **Capitalização:** Title Case em títulos de modos e botões principais; Sentence case em descrições e regras.
- **Números e Moeda:** Sempre usar prefixo `P$` (Patacões) com `tabular-nums` (ex.: `P$ 2.558`).
- **Botões:** Verbos de ação claros no Desktop (`Iniciar Peleia!`, `Avançar`, `Retomar Partida Salva`) com atalhos indicados apenas no Desktop (`[Espaço]`, `[ESC]`), e rótulos curtos e diretos no Mobile (`AVANÇAR`, `INICIAR PARTIDA`) sem menções a teclas.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Tabs** → `@components/tabs.html` — `tabs-horizontal`, `tabs-with-icon`
- **Toggle** → `@components/toggle.html` — `toggle-standard`, `toggle-label`, `toggle-description`
