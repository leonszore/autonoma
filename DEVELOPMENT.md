# DEVELOPMENT.md — AUTONOMA / Frontier Dominion

The single source of truth for how this project is built. **Update this file in the same change as any code, dependency, plugin or decision change.** Before adding a system, search this file for an existing one.

Last updated: 2026-12-07 (toolchain installed)

Related docs: `README.md` (setup), `RESEARCH.md` (repository research), `THIRD_PARTY_NOTICES.md` (licences), `CLAUDE.md` + `.claude/skills/autonoma-roblox/SKILL.md` (rules for AI-assisted work). Design: GDD and Studio Plan v1 (Claude Docs).

---

## 1. Architectural decisions

Numbered, never deleted. To reverse one, add a new decision that supersedes it.

| # | Date | Decision | Why | Status |
| --- | --- | --- | --- | --- |
| D1 | 2026-12-06 | Rojo file layout (`src/` mirrors Studio services) | Version control, AI editing, live sync | Active |
| D2 | 2026-12-06 | Server-authoritative: client sends intents, server validates and owns all numbers | Anti-exploit | Active |
| D3 | 2026-12-06 | All remotes go through `guarded()` in Main (rate limit + pcall + `{Ok, Error}` result shape) | One place for security and error handling | Active |
| D4 | 2026-12-06 | ARC is a rule engine in shared Luau; an LLM is an optional, server-only add-on returning numbers only | Works free, offline, filter-safe | Active |
| D5 | 2026-12-06 | UI built in code (Client.client.lua helpers + THEME) | Editable by AI; revisit with D11 | Active, under review |
| D6 | 2026-12-06 | All visual effects client-side; server only moves units during tests | Performance, bandwidth | Active |
| D7 | 2026-12-06 | ProfileStore for saves when installed; raw DataStore fallback | Session locking prevents duplication | Active (fallback in use) |
| D8 | 2026-12-06 | Fictional nations, companies and organisations only; payloads abstract, no real weapon specs | Copyright, Roblox policy, ads | Active |
| D9 | 2026-12-06 | StreamingEnabled on; test units `ModelStreamingMode = Persistent` | Phone performance on a large map | Active |
| D10 | 2026-12-06 | spr for spring animation (vendored) | Smooth, physically based motion; MIT | Active |
| D11 | 2026-12-07 | Reactive UI library to be chosen by spike (Vide vs Fusion) before engineer mode | Engineer mode is too complex for imperative UI | Pending |
| D12 | 2026-12-07 | Scope: drones-only MVP; one field per later update; world later split into places via TeleportService | Quality over feature count; performance | Active |
| D13 | 2026-12-07 | Knit and TestEZ not used (archived / superseded) | See RESEARCH.md | Active |
| D14 | 2026-12-07 | AUTONOMA Sync plugin as stop-gap code sync until Rojo is installed | No terminal on the dev machine yet | Superseded by D16 (plugin removed 2026-12-07) |
| D16 | 2026-12-07 | Rojo live sync is the only way code enters Studio; edit files in `src/`, never scripts inside Studio | One source of truth, no drift | Active |
| D15 | 2026-12-07 | Rokit (not Homebrew) manages tools, versions pinned in `rokit.toml` | Same tool versions for every session, months later | Active |

## 2. Dependencies and licences

| Dependency | Version | How included | Licence | Attribution | Status |
| --- | --- | --- | --- | --- | --- |
| spr (Fraktality) | commit of 2024-07-30 | Vendored `src/ReplicatedStorage/Shared/spr.lua` | MIT | Header kept in file; listed in THIRD_PARTY_NOTICES.md | In use |
| ProfileStore (MadStudio) | 1.0.3 | Wally → `ServerPackages/` (locked in `wally.lock`) | Apache-2.0 | Keep LICENSE with package | Installed 2026-12-07; save test pending (needs published place) |

Planned (see RESEARCH.md for evaluation): `sleitnick/trove@1.8.0`, `sleitnick/shake@1.1.0` (MIT), Vide or Fusion (MIT), Jest Lua (MIT), Blink (MIT, later), jecs (MIT, later).

## 3. Plugins and tools

| Tool | Where | Purpose | Status |
| --- | --- | --- | --- |
| Roblox Studio | Mac (`/Applications`) | Engine/editor | Installed 2026-12-06 |
| AUTONOMA Dev Tools (our plugin) | `~/Documents/Roblox/Plugins/AutonomaDevTools.lua` | Generate World, Clear World, Balance Report, Prompt Lab | Installed, working |
| AUTONOMA Sync (our plugin, generated) | removed | Stop-gap code sync | Removed 2026-12-07 (replaced by Rojo) |
| Rojo Studio plugin | Installed by `rojo plugin install` | Live sync from `src/` | Connected 2026-12-07 (localhost:34872) |
| Roblox Studio MCP | Studio Assistant settings | Lets Claude run code, playtest, read logs | Not yet enabled ("MCP off") |
| Rokit (toolchain manager) | `~/.rokit` on the Mac | Installs and pins project tools (`rokit.toml`) | Installed 2026-12-07 |
| Rojo 7.7.1, Wally 0.3.2, selene 0.33.0, StyLua 2.6.0, Lune 0.11.2 | Pinned in `rokit.toml` | Sync, packages, lint, format, tests | Installed 2026-12-07; Rojo connected and live sync verified |
| luau-lsp | VS Code extension (not via Rokit) | Type checking | Not installed |

## 4. Implemented systems

Status key: **Verified** = seen working in a Studio playtest; **Written** = code exists and parses, not yet seen running.

| System | Files | Status |
| --- | --- | --- |
| World generation (6 continents, ocean + trench, 12 capitals, 30 ranges) | WorldBuilder.lua | Verified (1.6 s, no errors) |
| Teams / nation assignment | Main.server.lua, Economy.lua | Verified |
| Field (focus) picker | Client.client.lua | Verified |
| ARC prompt analysis + live Prompt Score | ARC.lua, Client | Verified |
| ARC drafting, evaluation, department lines | ARC.lua, Workshop.lua | Verified |
| Build + credit deduction + unit placed in bay | Workshop.lua | Verified (server confirmed 29-part unit) |
| Build cinematic v2 (letterbox, title, fabricator drones, lasers, swarm trails, reveal card) | AssemblyFX.lua, spr | Verified |
| UI scaling for small screens, centred windows | Client | Verified |
| Unit detail parts, rotor/wheel spin, blinking lights | UnitBuilder.lua, IdleFX.client.lua | Written |
| Test ranges + telemetry + rewards | TestRange.lua | Written |
| Expo every 20 min (3 min in Studio), investors | Economy.lua | Written |
| Contracts, daily missions, login streak | Economy.lua | Written |
| Licensing between players + offline royalties | Economy.lua | Written |
| Nation influence (cross-server DataStore) + Nation Command UI | Economy.lua, Client | Written |
| Saves (DataStore fallback / ProfileStore adapter) | PlayerData.lua | Written (needs published place) |
| Robux passes and products | Monetization.lua, Config | Written (IDs are 0 placeholders) |

## 5. Outstanding bugs and gaps

| # | Found | Issue | Severity | Status |
| --- | --- | --- | --- | --- |
| B1 | 2026-12-06 | After the build cinematic the camera returns behind the player and the new unit can be off-screen | Medium (UX) | Open — frame the unit for 1 s before returning |
| B2 | 2026-12-06 | In one playtest the typed prompt registered as score 0 (text went into the placeholder area) | Low, possibly test-harness input only | Needs re-test with real keyboard |
| B3 | 2026-12-06 | Saves unavailable in unpublished place ("DataStore unavailable") | Expected | Publish private test place + enable API access |
| B4 | 2026-12-07 | Fabricator drone bodies can pass very close to the camera and block the view | Low | Open — keep drones outside orbit radius |
| B5 | 2026-12-07 | `spr.lua` cannot be checked by the current syntax checker (Luau type annotations) | Tooling | Fix with luau-lsp |
| B6 | 2026-12-07 | Leftover `src_update.tar` in project root | Cosmetic | Fixed 2026-12-07 (deleted) |
| B7 | 2026-12-06 | Untested systems listed as "Written" in section 4 | — | Test one by one |
| B8 | 2026-12-06 | Sound and icon asset IDs are placeholders | Low | Add Creator Store assets |

## 6. Performance improvements

| Date | Change | Effect |
| --- | --- | --- |
| 2026-12-06 | StreamingEnabled (target radius 1024, min 256) | Clients load only nearby world |
| 2026-12-06 | Test units set to Persistent streaming | Owner always sees their test unit |
| 2026-12-06 | Terrain filled in small tiles | Avoids large-region terrain calls |
| 2026-12-06 | All FX client-side; IdleFX animates only within 260 studs | Server and network untouched by cosmetics |
| 2026-12-07 | Cinematic hides HUD and player list | Cleaner frame, less UI work during FX |

Not yet measured: no frame-time or memory numbers recorded. Next: record MicroProfiler and memory during 10 back-to-back builds.

## 7. Tests completed

| Date | Test | Method | Result |
| --- | --- | --- | --- |
| 2026-12-06 | All Luau files parse (except spr) | luaparser in Claude's workspace | Pass |
| 2026-12-06 | ARC balance across 5 fields × 5 tiers × 6 prompts | Lua 5.4 simulation (lupa) of ARC.lua | Pass after rebalance: vague prompt fails Bronze at T1, skilled prompt passes; Gold reachable at T3 |
| 2026-12-06 | World generation | Studio command bar | Pass, 1.6 s |
| 2026-12-06 | Join → nation → field picker → ARC → draft → build | Studio playtest via computer use | Pass |
| 2026-12-06 | ARC window on small screen | Studio playtest | Fail → fixed (UIScale) → Pass |
| 2026-12-07 | Build cinematic v2 | Studio playtest, frame captures | Pass (issues B1, B4) |
| 2026-12-07 | Unit exists in bay after build | Server-side query | Pass (29 parts) |
| 2026-12-07 | Rojo live sync | Edited Config.lua on disk, checked Source in Studio | Pass (change visible within 2 s) |
| 2026-12-07 | ProfileStore loads and join still works | Studio playtest | Pass (mock mode: "Roblox API services unavailable", expected before publishing) |

Defined but not yet run: test-range run, expo cycle, contract delivery, licence offer between 2 players, rejoin persistence, purchase receipts, 2-server session lock, phone emulator pass.

## 8. Planned features (priority order)

1. Fix B1 and B4; test the range run and expo cycle.
2. Tooling: Rojo, Wally, selene, StyLua, luau-lsp, Lune (see RESEARCH.md plan).
3. ProfileStore installed + published test place.
4. Trove/Shake cleanup refactor.
5. Automated tests (Lune for logic, Jest Lua for integration).
6. UI library spike (D11), then **engineer mode** (drag parts into slots, compatibility rules).
7. ARC test debrief + design briefs.
8. IKControl robotic arms in the build bay.
9. Onboarding tutorial (first 5 minutes guided).
10. Phase 4: naval place, company stage, nations/diplomacy, Blink networking, jecs battles.

## 9. Changelog

| Date | Change |
| --- | --- |
| 2026-12-06 | Project created: shared Config/ARC/UnitBuilder, server modules, client UI, AssemblyFX v1, Dev Tools plugin, place file |
| 2026-12-06 | Rebalanced parts (new chassis/propulsion/payload parts), fixed "budget" keyword bug, prompt multiplier 0.25 |
| 2026-12-06 | Installed on Mac: Roblox Studio, project in `~/Projects/AUTONOMA`, plugin; world generated |
| 2026-12-06 | UI fit fix, dock position, StreamingEnabled, persistent test units, missing-sound warning removed |
| 2026-12-07 | AssemblyFX v2 with spr; unit detail parts; IdleFX; AUTONOMA Sync plugin; cinematic camera/DOF fixes |
| 2026-12-07 | Research of 23 repositories (RESEARCH.md); THIRD_PARTY_NOTICES.md; this file created |
| 2026-12-07 | Rojo connected in Studio; AUTONOMA Sync plugin removed; Config.Version = 0.2.0 added |
| 2026-12-07 | Toolchain via Rokit: rojo 7.7.1, wally 0.3.2, selene 0.33.0, StyLua 2.6.0, lune 0.11.2; `wally install` pulled ProfileStore 1.0.3 |
