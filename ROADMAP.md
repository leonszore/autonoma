# ROADMAP.md — AUTONOMA / FRONTIER DOMINION

Milestones in order. Each milestone is done only when its tests in TESTING.md pass. Feature branches are named in brackets. Last updated: 2026-12-07.

| Milestone | Goal | Content | Branch(es) | Status |
| --- | --- | --- | --- | --- |
| **M0 Foundation** | Professional project base | git + `main`/`development`, docs set, GitHub remote, `.gitignore`, selene/StyLua configs, CI (lint + format check + Lune tests) | `development`, `chore/tooling` | In progress (git, docs and GitHub remote done; next: branch protection, linter/formatter configs, CI) |
| **M1 Core loop verified** | Every MVP system seen working | Test-range run, expo cycle, contracts, missions, licensing (2 players), fix B1/B4, published private test place, save + rejoin + receipt tests | `fix/*`, `test/*` | Next |
| **M2 Code health** | Safe to scale | Split Economy (W3), split Client into screens (W2), Trove cleanup (W5), `--!strict` types (W4), Lune unit tests for ARC/balance (W1), guarded cleanup (W6) | `refactor/economy`, `refactor/client-ui` | Planned |
| **M3 Engineering system** | Real engineering depth | UI library spike (Vide vs Fusion), engineer mode: drag parts into slots, compatibility rules, live stats; IKControl arms in the bay | `feature/engineering-system`, `feature/animation-system` | Planned |
| **M4 AI assistant 2.0** | ARC teaches prompt skill | Test debrief, design briefs, prompt challenges; optional server-side LLM via Roblox Secrets | `feature/ai-assistant` | Planned |
| **M3b Visual overhaul** | Coherent premium look | Art direction (done, proposed), UI design system → garage + assembly → loading screen → branding → authenticity audit; each stage gated by owner approval | `feature/ui-design-system`, `feature/garage-assembly`, `feature/loading-screen` | Stage 1 approved; stage 2 (UI) built on `feature/ui-design-system`, PR open for review |
| **M5 Onboarding + launch prep** | First 5 minutes guided, monetised fairly | Tutorial, real pass/product IDs, sounds/icons, phone/tablet pass, performance budget (MicroProfiler) | `feature/onboarding`, `feature/economy` | Planned |
| **M6 Soft launch** | Real players | Publish, analytics funnel, ads from devlog footage | `release/1.0` → `main` | Planned |
| **M7 World expansion** | The full vision | Naval place (submarines), company stage, diplomacy between nations, multiplayer battles (Blink networking, jecs) | `feature/vehicle-physics`, `feature/world-generation`, `feature/multiplayer` | Later |

Scope rule (D12): drones-only MVP; one new field per update after launch.
