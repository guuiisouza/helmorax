<!-- Autor: Guilherme Lemos de Souza — Licença MIT -->
# helmorax

**OpenClaw on Azure**: a hardened, single-tenant OpenClaw gateway running on an Ubuntu VM, serving a Telegram bot with NVIDIA Nemotron 3 Ultra for text and Google Gemini 2.5 Flash for images.

![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04-E95420?style=flat-square&logo=ubuntu&logoColor=white)
![Azure](https://img.shields.io/badge/Azure-VM-0078D4?style=flat-square&logo=microsoftazure&logoColor=white)
![OpenClaw](https://img.shields.io/badge/OpenClaw-gateway-6E56CF?style=flat-square)
![Telegram](https://img.shields.io/badge/Telegram-bot-26A5E4?style=flat-square&logo=telegram&logoColor=white)
![NVIDIA](https://img.shields.io/badge/NVIDIA-Nemotron_3_Ultra-76B900?style=flat-square&logo=nvidia&logoColor=white)
![Google](https://img.shields.io/badge/Google-Gemini_2.5_Flash-4285F4?style=flat-square&logo=google&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-containerized-2496ED?style=flat-square&logo=docker&logoColor=white)
![Tailscale](https://img.shields.io/badge/Tailscale-Serve-FF6B35?style=flat-square&logo=tailscale&logoColor=white)

> **Disclaimer.** helmorax is a personal infrastructure project. It documents how I deployed and secured an OpenClaw gateway on Azure for my own use. It is not a managed service, and the configuration here reflects my threat model and requirements.

> **Note.** This README was written by the OpenClaw assistant at my request.

---

## Architecture

```mermaid
flowchart LR
    subgraph AZ["Azure (South Brazil)"]
        direction TB
        VM["Ubuntu 24.04 VM\nStandard_B4ms (4 vCPU, 16 GiB)"]
        Docker["Docker Engine\nOpenClaw Gateway container"]
        GW["OpenClaw Gateway\n(main agent)"]
        TG["Telegram Bot\n(long polling)"]
        TS["Tailscale\n(mesh VPN)"]
    end

    User["📱 Telegram User"] -->|HTTPS / long polling| TG
    TG --> GW
    GW -->|Text| NVIDIA["NVIDIA Nemotron 3 Ultra\n(nvidia/nemotron-3-ultra-550b-a55b)"]
    GW -->|Image| Gemini["Google Gemini 2.5 Flash\n(google/gemini-2.5-flash)"]
    GW --> Skills["Installed Skills\n(github, skill-vetter, self-improving-agent,\nsuperpowers, e2e, resume-cv-builder, voice-stt-tts)"]
    GW --> Tools["Tool Profile: coding\n(restricted, no shell/network by default)"]
    User -.->|Tailscale Serve| Dashboard["OpenClaw Control UI\n(dashboard via TS Serve)"]

    subgraph Security["Security Controls"]
        SSH["SSH key only\n(no password)"]
        FW["NSG: port 22 → my IP only"]
        Vetter["Skill Vetter\nverifies every skill"]
        Profile["Tool profile: coding\n(no exec, no network\nunless explicitly granted)"]
        TSAuth["Tailscale ACLs\nno public Azure ports"]
    end

    VM -.-> SSH
    VM -.-> FW
    Skills -.-> Vetter
    Tools -.-> Profile
    TS -.-> TSAuth
```

**Key architectural decisions:**

| Decision | Rationale |
|----------|-----------|
| **Self-hosted gateway on Azure** | Full control over data, models, and tooling; no SaaS dependency. South Brazil region for latency. |
| **Dockerized gateway** | Reproducible, versioned, easy to roll back; isolates OpenClaw from host. |
| **Telegram long polling** | Simpler than webhooks (no public endpoint, no TLS cert, no Cloudflare Tunnel). Works behind NAT. |
| **Nemotron 3 Ultra (text)** | Strong reasoning, good Portuguese, available via NVIDIA NIM. |
| **Gemini 2.5 Flash (image)** | Fast, multimodal, cost-effective for image understanding/generation. Auto-analyzes received images. |
| **Coding tool profile only** | Default tool set is minimal; powerful tools (exec, network) require explicit grant per session. |
| **Skill Vetter on every install** | Skills are third-party code; Vetter reviews manifest, permissions, and supply chain before enabling. |
| **Tailscale Serve for dashboard** | No public Azure ports; dashboard accessible only over Tailscale mesh VPN with ACLs. |

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| **Cloud** | Azure VM (Ubuntu 24.04 LTS), Standard_B4ms, South Brazil region |
| **Container** | Docker Engine, Docker Compose, OpenClaw Gateway image |
| **Gateway** | OpenClaw (main agent, subagents for delegation) |
| **Models** | NVIDIA Nemotron 3 Ultra 550B (text), Google Gemini 2.5 Flash (image) |
| **Interface** | Telegram Bot API (long polling), private DM only |
| **VPN** | Tailscale (mesh VPN), Tailscale Serve for Control UI |
| **Skills** | `github`, `skill-vetter`, `self-improving-agent`, `superpowers`, `e2e`, `resume-cv-builder`, `voice-stt-tts` |
| **Security** | SSH key auth, Azure NSG (22/tcp → single IP), tool profiles, Skill Vetter, Tailscale ACLs |
| **CI/CD** | Manual (personal infra); config changes via `openclaw config` |

---

## Models

| Role | Model | Provider | Why |
|------|-------|----------|-----|
| **Primary text** | `nvidia/nemotron-3-ultra-550b-a55b` | NVIDIA NIM | Strong reasoning, Portuguese fluency, 128k context |
| **Image understanding / generation** | `google/gemini-2.5-flash` | Google AI Studio | Multimodal, fast, cost-effective, good at OCR/charts; auto-analyzes images |
| **Fallback / specialized** | `nvidia/google/gemma-4-26b-a4b-it` | NVIDIA NIM | Lightweight alternative |
| **Image generation (diffusion)** | `nvidia/google/diffusiongemma-26b-a4b-it` | NVIDIA NIM | When available |

Model config lives in `openclaw.json` (managed via `openclaw config`). No API keys in this repo.

**Default reasoning:** `low` (balanced). Simple questions get direct 1-2 sentence answers. Large tasks (code, projects, multi-step problems): plan first, review reasoning, then deliver complete response.

---

## Installed Skills

| Skill | Purpose | Verified by |
|-------|---------|-------------|
| **github** | `gh` CLI wrapper for PRs, issues, API, CI | Skill Vetter |
| **skill-vetter** | Reviews skill manifests, permissions, supply chain before install | Self (bootstrap) |
| **self-improving-agent** | Experimental: agent that proposes improvements to its own skills | Skill Vetter |
| **superpowers** | Extended tooling for the gateway (diagnostics, portals, etc.) | Skill Vetter |
| **e2e** | End-to-end testing helpers for gateway workflows | Skill Vetter |
| **resume-cv-builder** | Build résumés/CVs with Pandoc + LaTeX templates | Skill Vetter |
| **voice-stt-tts** | Speech-to-text (audio transcription) and text-to-speech (Edge TTS) | Skill Vetter |

**Installation policy:** every skill passes `skill-vetter` before being enabled. The vetter checks:
- Manifest validity and declared permissions
- No undeclared network/shell access
- Supply chain: pinned versions, known publishers
- No secrets or tokens in skill code

---

## Voice (STT/TTS)

| Feature | Configuration |
|---------|---------------|
| **STT (transcription)** | Audio messages transcribed automatically via `voice-stt-tts` skill |
| **TTS provider** | Microsoft Edge (`tts.providers.microsoft.voice`) |
| **Voice** | `pt-BR-ThalitaMultilingualNeural` |
| **TTS trigger** | Responds in audio **only when receiving audio** (inbound voice message) |
| **Audio formatting** | No emojis in spoken output; clean text for TTS |
| **Summary** | Auto-summary enabled for long TTS (>1500 chars) |

---

## Problems Solved

| Problem | Solution |
|---------|----------|
| **Out of memory (OOM) on B2s (4 GiB)** | Switched to `Standard_B4ms` (4 vCPU, 16 GiB) for the gateway container; added swap file; set Docker memory limit (`--memory=12g --memory-swap=14g`) so the host stays responsive. |
| **Region latency (initially East US)** | Moved VM to **South Brazil** (São Paulo). Round-trip to Telegram and model endpoints dropped from ~180 ms to ~35 ms. |
| **Gateway conflict (two agents on same port)** | Each agent now gets its own Docker network and port mapping (`main`: 8080, `api-integration-engineer`: 8081). `openclaw.json` `entries` map agent IDs to workspaces and ports. |
| **Model unavailable (`gemini-2.5-flash` 404)** | Google deprecated the model name; updated to `google/gemini-3.5-flash-lite` in `openclaw.json` and verified via `view_image` tool. |
| **Skill install 429 (Brave Search)** | Missing `BRAVE_API_KEY`; documented in skill README. Switched web search to **DuckDuckGo** with `web_fetch` enabled. |
| **Telegram webhook vs polling** | Chose long polling: no public IP, no cert, no reverse proxy. Simpler attack surface. |
| **Dashboard exposure** | **Tailscale Serve** exposes Control UI over mesh VPN. **No public Azure ports** opened for dashboard. |

---

## Security

| Control | Implementation |
|---------|----------------|
| **SSH access** | Ed25519 key only; `PasswordAuthentication no`, `PermitRootLogin no`, `PubkeyAuthentication yes`. |
| **Network** | Azure NSG: inbound 22/tcp → **single management IP** (my home/office). No other inbound ports. Outbound unrestricted (models, Telegram, GitHub, skill registries). |
| **Gateway tool profile** | Default profile = `coding` (read, write, edit, ls, dispatch_action, task_tool). `exec`, `process`, `browser`, `network` require explicit grant per session via `openclaw config set tools.exec.allow ...`. |
| **Skill verification** | `skill-vetter` runs on every `openclaw skills install`. Unvetted skills are rejected. |
| **Secrets** | Telegram bot token, model API keys stored in OpenClaw secret store (encrypted at rest). **Never in `openclaw.json`, never in this repo, never in Docker image.** |
| **Container hardening** | OpenClaw image runs non-root, read-only rootfs, dropped capabilities, `no-new-privileges`. |
| **Telegram DM policy** | `dmPolicy: pairing` — only paired contacts can start a conversation. `groupPolicy: allowlist` — groups require explicit allow. |
| **Agent isolation** | Each agent has its own workspace, tool profile, and Docker network. No cross-agent file access. |
| **Dashboard access** | Tailscale Serve + ACLs; no public endpoint, no Azure NSG rule for dashboard port. |

---

## Project Status

| Component | Status |
|-----------|--------|
| Azure VM provisioned (Ubuntu 24.04) | ✅ Done |
| Docker + OpenClaw Gateway installed | ✅ Done |
| Telegram bot paired and working | ✅ Done |
| Nemotron 3 Ultra (text) configured | ✅ Done |
| Gemini 2.5 Flash (image) configured | ✅ Done |
| Core skills installed & vetted | ✅ Done (7 skills) |
| Tool profile restricted to coding | ✅ Done |
| SSH hardened (key-only, NSG) | ✅ Done |
| OOM resolved (VM resize + swap + limits) | ✅ Done |
| Region migrated to South Brazil | ✅ Done |
| Gateway conflict resolved (multi-agent) | ✅ Done |
| Web search: DuckDuckGo + web_fetch | ✅ Done |
| Voice STT/TTS (Edge, pt-BR-ThalitaMultilingualNeural) | ✅ Done |
| Tailscale Serve for dashboard | ✅ Done |
| Documentation (this README) | ✅ Done |

---

## Roadmap

| Item | Status |
|------|--------|
| Automated backup of OpenClaw config + workspaces | Planned |
| Monitoring (healthcheck + alert on gateway down) | Planned |
| Terraform for VM + NSG + Docker (IaC) | Planned |
| Read-only AWS collector skill (for CloudGuard integration) | Planned |
| Scheduled skill-vetter re-scan on dependency updates | Planned |

---

## Limitations

- Single-tenant, personal use only. No multi-user, no tenancy isolation beyond agent workspaces.
- No built-in auth for the gateway API (relies on Telegram pairing + NSG + Tailscale).
- Model endpoints are external (NVIDIA, Google); no local inference fallback.
- Manual ops: no CI/CD pipeline for infra changes (yet).
- Telegram long polling means no real-time push from gateway to user outside of bot replies.

---

## Autor e licença

**Autor:** Guilherme Lemos de Souza (GitHub: [guuiisouza](https://github.com/guuiisouza))

**Licença:** MIT — veja o arquivo [LICENSE](LICENSE) para detalhes.

---

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

Third-party components (OpenClaw, Docker, NVIDIA NIM, Google AI, Telegram Bot API, Tailscale) keep their own licenses.