# Template de Task Brief (NotebookLM / Stitch -> Antigravity)

> Preencha no NotebookLM ou Gemini Web (0 cota IDE) e cole no início de um **chat novo** no Antigravity.

```markdown
## Ticket: <ID - Título curto>
- **Agente:** </core | /ui | /3d | /net | /qa | /arquiteto | /pm>
- **Nível / Modelo sugerido:** <Nível 1: Neon High / Opus | Nível 2: Sonnet / Carbon | Nível 3: Hydrogen / GPT-OSS>
- **Branch:** <main ou feat/dominio-nome>

### Objetivo (1-2 frases)
<O que precisa mudar e por quê.>

### Whitelist de Arquivos (editar APENAS estes)
- `<caminho/arquivo_1>`
- `<caminho/arquivo_2>`

### Contrato & Restrições
- Sinais / payloads afetados: `<nomes exatos ou "nenhum">`
- Regras obrigatórias: `<tipagem estática, sigilo [BOT], Desktop vs Android, etc.>`
- Spec visual (Google Stitch): `<docs/ui_specs/<tela>/ ou "N/A">`

### Validação e Critério de Pronto
- Comando: `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit`
- Pronto quando: `<critério objetivo de aceite>`
```
