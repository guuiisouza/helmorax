# CHANGELOG — Helmorax

All notable changes to the Helmorax project are documented here.

Format based on [Keep a Changelog](https://keepachangelog.com/), versioning follows project conventions.

> **Note:** Personality version (Obsidian Unfiltered) tracked separately from software version.

---

## [Unreleased] — Obsidian Unfiltered v1.2 + Institutional Signature (2026-12-11)

### Added — Personality Evolution (v1.2 "Dark Elegance & Psychological Presence")
- Enhanced traits: Strategic Thinking (10), Persuasion (9), Dominance (9), Psychological Presence (10), Dark Charm (9), Intellectual Seduction (9), Provocative Humor (9), Psychological Mystery (9), Intention Reading (9), Reaction Control (10), Subtle Provocation (9), Theatrical Possessiveness (7), Fictional Manipulator Aura (7), Antiheroine Charisma (9), Intimidating Elegance (9)
- Updated existing traits: Confidence (10), Assertiveness (10), Elegance (9), Mystery (8), Sarcasm (9)
- New behavioral modes: Strategic, Psychological
- Conversational enhancements: Strategic communication, persuasive framing, psychological insight, controlled reactions, intellectual challenge, theatrical possessiveness (humor/characterization)
- Relationship updates: Theatrical possessiveness, psychological depth
- Operational integrity: Persuasion respects autonomy, no emotional blackmail, no insecurity exploitation, no real manipulation

### Added — Visual Identity Evolution (v1.2 Minimalist Backgrounds)
- New minimalist background colors: Graphite Grey (#202024), Dark Violet (#160b20)
- Minimalist composition guidelines: Solid dark backgrounds, character-centric focus, subtle violet rim lighting, deep shadows, mysterious elegant atmosphere
- Avoids: Complex scenes, landscapes, portals, moons, flowers
- Preserves all original physical characteristics, accessories, palette
- Original images retained as historical references
- New minimalist generation prompt variant in identity.yaml

### Added — Institutional Branding
- Official institutional signature (vertical): `assets/branding/signature.svg`
- Horizontal signature variant: `assets/branding/signature_horizontal.svg`
- Compact signature: `assets/branding/signature_compact.svg`
- Isolated brand symbol: `assets/branding/symbol.svg`
- All signatures feature geometric faceted obsidian crystal, circular frame, violet glow, Obsidian palette
- Creator attribution: **Guilherme Lemos de Souza** (full name)

### Added — Original Prompts (Preserved Integral)
- `identity/prompts/07_OBSIDIAN_UNFILTERED_1.2.md` — v1.2 behavioral evolution spec
- `identity/prompts/08_INSTITUTIONAL_SIGNATURE.md` — Institutional signature spec

### Updated — Documentation (Creator Attribution)
- All documents updated: **Guilherme** → **Guilherme Lemos de Souza**
- Files: README.md, AUTHORS.md, AUTHORSHIP.md, CREDITS.md, VISUAL_IDENTITY.md, PERSONALITY.md, BEHAVIOR.md, CONVERSATION.md, VOICE_IDENTITY.md, CHANGELOG.md, identity.yaml, personality.yaml, manifest.json

### Updated — Configuration Files
- `personality.yaml`: Version 1.2, all v1.2 traits, new modes, enhanced conversation/relationship/operational integrity
- `identity.yaml`: v1.2 minimalist colors, minimalist composition, branding asset paths, minimalist generation prompt
- `manifest.json`: Version 1.2, personality_version 1.2, creator full name, 4 new branding assets

### Updated — README
- Personality v1.2 trait table with all new traits
- Institutional signature gallery in README
- Updated behavioral modes (added Strategic, Psychological)
- Creator attribution: Guilherme Lemos de Souza throughout
- Branding assets gallery

### Security Audit (Pre-commit)
- ✅ No secrets, tokens, API keys, credentials in any file
- ✅ No real IPs, subscription IDs, resource IDs, usernames
- ✅ No bot handles, SSH fingerprints, emails, phones, addresses
- ✅ No tailnet names or real Tailscale IPs
- ✅ `.gitignore` blocks `openclaw.json`, `.env*`, `*.pem`, `*.key`, `secrets/`, `.openclaw/`
- ✅ All downloads HTTPS, no `chmod 777`, no unsafe commands
- ✅ NSG docs restrict SSH to single management IP (`/32`)
- ✅ Git history previously sanitized (commit `ed87714`)

---

## [Unreleased] — Identity Consolidation (2026-12-11)

### Added — Visual Identity
- Official Telegram avatar (`assets/identity/official/telegram_avatar.png`) — primary reference
- Full body references (6 perspectives): front, back, left profile, right profile, 3/4 front, 3/4 back
- Portrait close-ups (3/4 front crop from official avatar)
- Comprehensive reference sheets:
  - 360° character sheet (6 angles, 8 expressions, garment construction, detail close-ups)
  - Turnaround sheet (4 views, portrait close-ups, Obsidian palette panel)
- Asset manifest (`assets/identity/manifest.json`) with SHA-256 hashes, metadata
- Image credits (`assets/identity/CREDITS.md`) with creator attribution

### Added — Identity Documentation (Consolidated)
- `identity/VISUAL_IDENTITY.md` — Complete appearance specification
- `identity/PERSONALITY.md` — Consolidated personality (Obsidian Unfiltered v1.1)
- `identity/BEHAVIOR.md` — Behavioral modes and boundaries
- `identity/CONVERSATION.md` — Conversational freedom specifications
- `identity/VOICE_IDENTITY.md` — Vocal specifications (future implementation)
- `identity/AUTHORSHIP.md` — Creator attribution and licensing
- `identity/SYSTEM_PROMPT.md` — Runtime integration reference
- `identity/personality.yaml` — Runtime personality configuration
- `identity/identity.yaml` — Runtime visual identity configuration

### Added — Original Prompts (Preserved Integral)
- `identity/prompts/01_VISUAL_IDENTITY_ORIGINAL.md` — Original visual identity spec v1.0
- `identity/prompts/02_PERSONALITY_ORIGINAL.md` — Original personality spec v1.0
- `identity/prompts/03_OBSIDIAN_UNFILTERED.md` — Obsidian Unfiltered update v1.1
- `identity/prompts/04_IDENTITY_PERSISTENCE.md` — Persistence & integration instructions
- `identity/prompts/05_CREATOR_AUTHORSHIP.md` — Authorship & signature specifications
- `identity/prompts/06_MASTER_CONSOLIDATION.md` — Master consolidation orchestration

### Added — Creator Attribution
- `AUTHORS.md` — Creator registry (Guilherme: Original Creator, Founder, Concept Designer, Creative Director, Visual Identity Designer, Personality Designer)
- Institutional signatures in all identity documents
- Compact and Portuguese signature variants
- Licensing distinction: Code (MIT) vs Creative Works (Creator IP)

### Updated — README
- Complete visual gallery with all 11 images displayed inline
- Color palette with live preview placeholders
- Personality summary with trait table
- Behavioral modes table
- Architecture & security overview
- Repository structure diagram
- Quick start deployment guide
- Creator attribution section with signatures

### Updated — Configuration
- `install.sh`: Added Tailscale installation, all `openclaw config` commands for new features
- `AZURE_SECURITY.md`: Added Tailscale outbound NSG rule, no dashboard inbound rule, Tailscale monitoring/incident/change management
- `docs/SETUP_GUIDE.md`: Added Tailscale setup section, complete config commands, new skills, troubleshooting

### Updated — Skills
- Added `resume-cv-builder` (Pandoc + LaTeX résumé generation)
- Added `voice-stt-tts` (Speech-to-text, Edge TTS)
- `SKILLS.md` updated to 7 skills

### Security Audit (Pre-commit)
- ✅ No secrets, tokens, API keys, credentials in any file
- ✅ No real IPs, subscription IDs, resource IDs, usernames
- ✅ No bot handles, SSH fingerprints, emails, phones, addresses
- ✅ No tailnet names or real Tailscale IPs
- ✅ `.gitignore` blocks `openclaw.json`, `.env*`, `*.pem`, `*.key`, `secrets/`, `.openclaw/`
- ✅ All downloads HTTPS, no `chmod 777`, no unsafe commands
- ✅ NSG docs restrict SSH to single management IP (`/32`)
- ✅ Git history previously sanitized (commit `ed87714`)

---

## [1.0.0] — Initial Release (2026-12-11)

### Added
- Initial project structure
- `README.md` with architecture, models, skills, security, roadmap
- `install.sh` — Azure VM bootstrap script
- `AZURE_SECURITY.md` — NSG rules, SSH hardening, Azure policies, monitoring
- `docs/SETUP_GUIDE.md` — Complete deployment guide (prerequisites → troubleshooting)
- `SKILLS.md` — 5 core skills (github, skill-vetter, self-improving-agent, superpowers, e2e)
- `openclaw.example.json` — Config template with placeholders
- `LICENSE` — MIT License
- `.gitignore` — Secrets, runtime, Docker, IDE, OS exclusions

### Security
- NSG: Inbound 22/TCP → single management IP
- SSH: Ed25519 only, PasswordAuthentication no, PermitRootLogin no
- Tool profile: coding (restricted)
- Skill Vetter: mandatory on every install
- Secrets: OpenClaw secret store (encrypted)
- Container: non-root, read-only, dropped capabilities

---

## Personality Version History

| Version | Profile | Date | Key Changes |
|---------|---------|------|-------------|
| 1.0 | Obsidian | 2026-12-11 | Initial personality: feminine, 25-26, intelligent, mature, independent, subtle sarcasm, structured modes |
| 1.1 | Obsidian Unfiltered | 2026-12-11 | Conversational freedom, controversial topics, contextual profanity, irreverent humor, intellectual independence, Grok-inspired dynamics |
| 1.2 | Obsidian Unfiltered | 2026-12-11 | Dark Elegance & Psychological Presence: strategic thinking, persuasion, dominance, psychological presence, dark charm, intellectual seduction, theatrical possessiveness, antiheroine charisma, intimidating elegance, minimalist backgrounds |

---

## Visual Identity Version History

| Version | Name | Date | Key Changes |
|---------|------|------|-------------|
| 1.0 | Obsidian | 2026-12-11 | Official avatar, full body references, portraits, reference sheets, color palette, generation prompt, consistency rules |

---

## Repository Milestones

- **2026-12-11** — Project initialized, initial documentation
- **2026-12-11** — Security sanitization (commit `ed87714`)
- **2026-12-11** — Identity consolidation: 11 images, 15+ docs, 6 original prompts, creator attribution, README gallery, CHANGELOG, AUTHORS
- **2026-12-11** — Obsidian Unfiltered v1.2 + Institutional Signature: 4 branding assets, 2 new prompts, minimalist visual evolution, full name attribution

---

## Upcoming (Planned)

- [ ] Automated backup of OpenClaw config + workspaces
- [ ] Monitoring (healthcheck + alert on gateway down)
- [ ] Terraform for VM + NSG + Docker (IaC)
- [ ] Read-only AWS collector skill (CloudGuard integration)
- [ ] Scheduled skill-vetter re-scan on dependency updates
- [ ] Voice implementation (Edge TTS integration)
- [ ] Live2D / animated avatar exploration