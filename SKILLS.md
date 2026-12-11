<!-- Autor: Guilherme Lemos de Souza — Licença MIT -->
# Installed Skills

This file documents all skills installed in the helmorax OpenClaw gateway. Every skill is verified by **skill-vetter** before being enabled.

| Skill | Version | Publisher | Purpose | Verified |
|-------|---------|-----------|---------|----------|
| `github` | 1.0.0 | OpenClaw Core | `gh` CLI wrapper for PRs, issues, API, CI | ✅ |
| `skill-vetter` | 1.0.0 | OpenClaw Core | Reviews skill manifests, permissions, supply chain | ✅ (bootstrap) |
| `self-improving-agent` | 1.0.0 | OpenClaw Core | Experimental: agent that proposes improvements to its own skills | ✅ |
| `superpowers` | 1.0.0 | OpenClaw Core | Extended tooling for gateway (diagnostics, portals, etc.) | ✅ |
| `e2e` | 1.0.0 | OpenClaw Core | End-to-end testing helpers for gateway workflows | ✅ |
| `resume-cv-builder` | 1.0.0 | OpenClaw Core | Build résumés/CVs with Pandoc + LaTeX templates | ✅ |
| `voice-stt-tts` | 1.0.0 | OpenClaw Core | Speech-to-text (audio transcription) and text-to-speech (Edge TTS) | ✅ |

## Installation Policy

```bash
# Every skill install goes through skill-vetter:
openclaw skills install <skill-id>
# → skill-vetter runs automatically
# → only enabled if vetter passes
```

### What skill-vetter checks

1. **Manifest validity** — required fields, schema compliance
2. **Declared permissions** — network, shell, filesystem, secrets; no undeclared access
3. **Supply chain** — pinned versions, known publishers, no typosquatting
4. **No secrets in code** — API keys, tokens, credentials
5. **Entry point safety** — no obfuscated code, reasonable dependencies

### Adding a new skill

```bash
# 1. Search available skills
openclaw skills search "query"

# 2. Read skill details
openclaw skills read <skill-id>

# 3. Install (triggers skill-vetter)
openclaw skills install <skill-id>

# 4. Verify it's enabled
openclaw skills list
```

### Removing a skill

```bash
openclaw skills remove <skill-id>
```

## Skill Development

To create a custom skill for this gateway:

```bash
openclaw skill-creator init my-skill
# Edit my-skill/SKILL.md, implement entry points
openclaw skills install ./my-skill  # runs skill-vetter locally
```

---

*Generated on: $(date -u +"%Y-%m-%d %H:%M UTC")*
*Gateway: helmorax (main agent)*