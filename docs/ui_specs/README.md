# Especificações Visuais (Google Stitch -> `/ui`)

Esta pasta armazena referências visuais definidas no **Google Stitch** (0 cota do Antigravity) antes da implementação no Godot.

## Convenção de Pastas

```text
docs/ui_specs/
└── <nome_da_tela>/
    ├── desktop.png      # Referência 1920x1080
    ├── mobile.png       # Referência 540x960 retrato
    └── spec.md          # Hierarquia, cores/tokens (UIStyleTokens), textos e estados
```

## Como usar com `/ui`

1. Defina e valide o layout no Google Stitch até aprovar hierarquia, espaçamento e contraste.
2. Salve os prints (`desktop.png`, `mobile.png`) e um `spec.md` curto aqui.
3. No Task Brief para o agente `/ui`, aponte `docs/ui_specs/<nome_da_tela>/` para eliminar iterações de layout no escuro.
