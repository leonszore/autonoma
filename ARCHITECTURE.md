# ARCHITECTURE.md — AUTONOMA (working title FRONTIER DOMINION)

How the game is put together and how its systems talk to each other. Update this file whenever a module, remote, data field or system boundary changes. Last updated: 2026-12-07 (v0.3.0, branch feature/ui-design-system).

## 1. Stack

| Layer | Choice |
| --- | --- |
| Engine / language | Roblox, Luau (`--!strict` not yet used) |
| Source of truth | Files in `src/`, synced into Studio by Rojo 7.7.1 (D1, D16) |
| Packages | Wally 0.3.2 → `ServerPackages/` (ProfileStore 1.0.3) |
| Tools | Rokit-pinned: rojo, wally, selene, StyLua, lune (`rokit.toml`) |
| Version control | GitHub `leonszore/autonoma` (public, `main` protected), git: `main` = stable, `development` = integration, `feature/*` = work in progress (D17) |

## 2. Code map (≈ 4,990 lines of Luau, 15 files)

```
src/
├─ ReplicatedStorage/Shared/        (server + client)
│   ├─ Config.lua       225  all data: nations, fields, ranks, parts, rarities, investors, Robux IDs, Version
│   ├─ ARC.lua          313  prompt analysis → Prompt Score, draft, evaluate, explain, name (pure logic)
│   ├─ UnitBuilder.lua  187  builds a unit Model from a design (shapes per field, detail parts, tags)
│   ├─ RobotArm.lua          shared 4-joint robot arm: build (server) + pose (client) (D28)
│   └─ spr.lua          860  vendored spring animation library (MIT)
├─ ServerScriptService/Autonoma/    (server only)
│   ├─ Main.server.lua  247  entry point: creates remotes, `guarded()` wrapper, ctx, join/leave flow
│   ├─ PlayerData.lua   228  ProfileStore adapter (DataStore fallback), Get/Add/Touch/Save/Public
│   ├─ Workshop.lua     332  plots/bays, ARC draft + build, design library, calibration timers
│   ├─ GarageTiers.lua    tier names, rank thresholds, Workshop (aero lab) / Factory kits (D26)
│   ├─ CityBuilder.lua    capital city dressing, biome trees, rocks, skyline (D30)
│   ├─ TestRange.lua    215  scripted test runs, telemetry, medals, rewards
│   ├─ Economy.lua      527  nations + influence, daily login, missions, contracts, licensing, expos, investors
│   ├─ Monetization.lua 139  game passes, developer products, ProcessReceipt (idempotent via Purchases list)
│   └─ WorldBuilder.lua 403  procedural map: 6 continents, ocean/trench, capitals, ranges
├─ StarterPlayer/StarterPlayerScripts/ (client only)
│   ├─ Client.client.lua     shell: rail / bottom bar, garage HUD, overlay + top stats, toasts, dialogs, network events (D22)
│   ├─ UI/Theme.lua          design tokens: colours, fonts, sizes, spacing (from the UI Design System canvas)
│   ├─ UI/Kit.lua            components: label roles, buttons (primary/secondary/ghost/danger + press feedback), chips, bars, tables, columns, notices
│   ├─ UI/Screens/*.lua      Engineering, Company, Contracts, Exhibitions, Country, Marketplace, Settings (Build(ctx, page))
│   ├─ AssemblyFX.lua      build cinematic v3: cable-lowered chassis, arm-fed parts, welds, systems check (D29)
│   ├─ StyleFX.lua         comic-style accents: impact frames, action lines, halftone, glitch, kinetic type (D31)
│   ├─ IntroFX.lua         intro cinematic, once per session (D31)
│   ├─ GarageFX.lua        client garage life: robot arms, holo ring, fan, picture walls, wind tunnel runs (D28)
│   ├─ UpgradeFX.lua      client-only garage upgrade transformation + unlock card (D26)
│   └─ IdleFX.client.lua  68 spins/blinks tagged parts near the camera
plugin/AutonomaDevTools.plugin.lua 142  Studio tools: Generate/Clear World, Balance Report, Prompt Lab
```

## 3. Runtime flow

```
Player joins
  → Main: PlayerData.Load (ProfileStore session lock)
  → Economy.AssignNation → Team, DailyLogin, RefreshContracts
  → Remotes.Data:FireClient(Public(data))        ← client renders UI
Client intent (button) → RemoteFunction → guarded(name, cooldown, fn)
  → rate limit → "still loading" check → pcall(fn) → {Ok, Error, ...}
  → on Ok: PlayerData.Touch → pushes fresh Public data to client
Build:  ArcDraft (ARC.Analyze/Draft) → BuildDesign (credits, UnitBuilder in bay)
        → client plays AssemblyFX locally (server never animates, D6)
Test:   RunTest → TestRange moves the unit server-side, returns telemetry → medals/credits
Expo:   server loop every 20 min (3 in Studio) → Economy.RunExpo → investors → payouts
Saves:  autosave every 120 s, on leave (Release), BindToClose
```

### Remotes (all RemoteFunctions go through `guarded`)

| Remote | Server handler | Cooldown |
| --- | --- | --- |
| ChooseFocus | Main → data.Focus | 0.5 s |
| ArcDraft / BuildDesign | Workshop | 1 s |
| RunTest | TestRange.Run | 2 s |
| Exhibit / GetContracts / Deliver / ClaimMission / Scrap | Economy / Workshop | 0.5–1 s |
| OfferLicense / RespondLicense | Economy | 3 s / 0.5 s |
| GetNation | Economy.NationReport | 1 s |
| BuyPass / BuyProduct | Monetization (prompts only; grants happen in ProcessReceipt / pass events) | 1 s |
| Travel | Main | 1 s |
| Events (server → client): Data, Toast, LicenseOffer, … | — | — |

### How modules communicate

`Main` builds one context table `ctx = {Remotes, PlayerData, Workshop, TestRange, Economy, Monetization, Toast, …}` and calls `X.Init(ctx)` on each module. Modules call each other through `ctx` (e.g. `ctx.Workshop.FindDesign`). This avoids require cycles but means dependencies are implicit; see weakness W4.

## 4. Data model (per player, ProfileStore)

Credits, Focus, Nation, PromptXP/rank, Designs[] (Id, Name, Focus, Tier, Parts, Eval{Overall, Rarity, stats}, ReadyAt, LicensedFrom), Contracts[], Missions[], Streak, Influence, RangePasses, Purchases[] (last 50 receipt IDs). Global: nation influence per season in a DataStore (cross-server, flushed periodically).

## 5. Security model

- Server owns every number (credits, stats, rewards); the client only sends intents (D2).
- Arguments are resolved by lookup (`FindDesign`, contract id, `Config` keys); unknown ids fail safely. Numeric inputs are clamped (licence % 5–30, prompt ≤ 300 chars).
- Robux grants only in `ProcessReceipt`, idempotent by PurchaseId, saved immediately.
- No secrets in the repo. The optional ARC LLM proxy URL/key must live in a server-only secret (Roblox Secrets store), never in `src/`.

## 6. Known architectural weaknesses (tracked in DEVELOPMENT.md and ROADMAP.md)

| # | Weakness | Impact | Planned fix |
| --- | --- | --- | --- |
| W1 | No automated tests; 8 systems only "Written" | Regressions go unnoticed | Lune unit tests for ARC/Config/balance; Studio test checklist; Jest Lua later |
| W2 | ~~`Client.client.lua` is a 671-line monolith~~ Split in v0.3 (D22); UI is still imperative | Engineer mode's drag-and-drop may still need reactive state | Reactive UI library spike (D11) before engineer mode |
| W3 | `Economy.lua` mixes 6 systems (nations, missions, contracts, licensing, expo, investors) | Hard to change one without breaking another | Split into Nations / Missions / Contracts / Licensing / Expo modules, same ctx pattern |
| W4 | Implicit `ctx` dependencies, no type annotations | Errors appear only at runtime | Add `--!strict` + exported types module, luau-lsp in CI |
| W5 | Connection/instance cleanup is manual in AssemblyFX/Client | Leaks over long sessions | Trove (RESEARCH.md Cat. 2) |
| W6 | `guarded()` keeps `lastCall` entries after players leave | Small memory growth on long-running servers | Clear keys on PlayerRemoving |
| W7 | Single place file; naval zone and battles will exceed one server's budget | Performance ceiling | Split into places with TeleportService (D12), data via ProfileStore |
| W8 | Saves, receipts, licensing, expo never run against real services | Unknown failure modes at launch | Published private test place with API access |
| W9 | No linter/formatter config or CI yet (tools installed, not wired) | Style drift between AI and human edits | `selene.toml`, `stylua.toml`, GitHub Actions with setup-rokit |
