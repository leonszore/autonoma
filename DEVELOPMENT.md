# DEVELOPMENT.md — AUTONOMA / Frontier Dominion

The single source of truth for how this project is built. **Update this file in the same change as any code, dependency, plugin or decision change.** Before adding a system, search this file for an existing one.

Last updated: 2026-12-07 (git + docs set)

Related docs: `README.md` (setup), `ARCHITECTURE.md` (systems and how they connect), `ROADMAP.md` (milestones), `DEPENDENCIES.md` (all external code, tools, plugins), `TESTING.md` (procedures, coverage, results), `RESEARCH.md` (repository research), `THIRD_PARTY_NOTICES.md` (licence notices), `CLAUDE.md` + `.claude/skills/autonoma-roblox/SKILL.md` (rules for AI-assisted work). Design: GDD and Studio Plan v1 (Claude Docs); Visual Audit & Art Direction (https://claude.ai/artifact/A79SrdNV9sccfznWCwCA6b) and UI Design System & Mockups (https://claude.ai/artifact/BxsFLhXCVnLg9KmsU6wAtB) — proposed, awaiting approval.

---

## 1. Architectural decisions

Numbered, never deleted. To reverse one, add a new decision that supersedes it.

| # | Date | Decision | Why | Status |
| --- | --- | --- | --- | --- |
| D1 | 2026-12-06 | Rojo file layout (`src/` mirrors Studio services) | Version control, AI editing, live sync | Active |
| D2 | 2026-12-06 | Server-authoritative: client sends intents, server validates and owns all numbers | Anti-exploit | Active |
| D3 | 2026-12-06 | All remotes go through `guarded()` in Main (rate limit + pcall + `{Ok, Error}` result shape) | One place for security and error handling | Active |
| D4 | 2026-12-06 | ARC is a rule engine in shared Luau; an LLM is an optional, server-only add-on returning numbers only | Works free, offline, filter-safe | Active |
| D5 | 2026-12-06 | UI built in code (Client.client.lua helpers + THEME) | Editable by AI; revisit with D11 | Superseded by D22 |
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
| D17 | 2026-12-07 | git with `main` (stable, release-only, never force-pushed), `development` (integration), `feature/*` / `fix/*` branches; merge to `main` only with Leon's approval via pull request | Protect working builds | Active |
| D18 | 2026-12-07 | Place files (`*.rbxlx`), Wally packages and videos are git-ignored; the place is rebuilt from `src/` + WorldBuilder, packages from `wally.lock` | Small, reviewable repo; no binary merge conflicts | Active |
| D19 | 2026-12-07 | Docs split: DEPENDENCIES.md and TESTING.md are canonical for their topics; this file links to them instead of duplicating | No duplicated, drifting tables | Active |
| D20 | 2026-12-07 | `main` is protected by process, not by GitHub: branch protection needs GitHub Pro for private repos (HTTP 403). Rule: no direct commits or force-pushes to `main`; merges only via PR Leon approves. Revisit if the repo goes Pro or public | Free plan | Superseded by D21 |
| D21 | 2026-12-07 | Repo made public (owner's choice); GitHub branch protection on `main`: PR required, no force-push, no deletion. Code stays all rights reserved (no licence file) | Real protection on the free plan; free CI minutes | Active |
| D22 | 2026-12-07 | Client UI = `UI/Theme.lua` (tokens) + `UI/Kit.lua` (the only place tokens become instances) + one module per screen in `UI/Screens/` + `Client.client.lua` shell (rail, compact bottom bar, garage HUD, overlay, toasts, dialogs). Screens never hard-code colours or fonts | One look everywhere; screens stay small; fixes most of W2 | Active |
| D23 | 2026-12-07 | Display name is FRONTIER DOMINION (`Config.GameName`). Internal names (`Autonoma` folders, DataStore `AUTONOMA_Player_v1`, repo `autonoma`) stay unchanged | Renaming the DataStore would wipe saves; renaming folders churns every require for no player benefit | Active |
| D25 | 2026-12-08 | Capital sites: hills cleared by terraced air cylinders (radius 300 + 40k, 16-stud steps), natural ground to LAND_TOP, plaza = 4-stud concrete slab on top; terrain boundaries always on the 4-stud grid. Billboards only visible within 140 studs | Flat, solid, authentic ground; no z-fighting; no map-wide labels | Active |
| D24 | 2026-12-07 | Core chat is hidden while a full-screen menu is open (`SetCoreGuiEnabled(Chat)`), shown again in the garage view | Roblox's chat window covers the rail and ignores `ChatWindowConfiguration` alignment at runtime (tested) | Active |
| D26 | 2026-12-08 | Garage tiers (Garage → Workshop at rank 3 → Factory at rank 5) live in `GarageTiers.lua`; the upgrade transformation is client-only (`UpgradeFX.lua`): the server fires `UpgradeFX` to all clients, then swaps real geometry 0.6 s later. Clients animate copies and hide real parts with `LocalTransparencyModifier`; non-owners further than 300 studs skip it. Studio-only `DevUpgradeGarage` RemoteFunction and `workspace.FXTimeScale` attribute exist for testing | Zero server cost, no replication of moving parts, skippable, safe if a client drops | Active |
| D27 | 2026-12-08 | Art direction v2 "near-future realistic" (owner request): dark composite + white robotics + cool structural light lines (`Theme.Color.Line`), amber still the only action colour, sharp UI corners, HUD corner brackets, mono labels. Supersedes the "no glow, grounded industrial" rule of v1 for structure lighting only | Owner wants a futuristic yet realistic look | Active |
| D28 | 2026-12-08 | Garage life is client-only: `Shared/RobotArm.lua` (server builds, clients pose via `BulkMoveTo`), `GarageFX.lua` (arms idle/park/weld from bay attributes, holo ring, tunnel fan, picture walls, wind tunnel runs). Plots tagged `GaragePlot`, arms tagged `RobotArm`. Only within 150 studs of the camera | Zero network and server cost; works with StreamingEnabled | Active |
| D29 | 2026-12-08 | Build sequence v3 (`AssemblyFX.lua`): chassis lowered on the gantry cable, parts handed in from the bay's robot arm and welded, systems check, themed spec card. Replaces v2 (holograms, fabricator drones, nanobot swarm). Same API and ~9.5 s timing | Owner asked for a realistic build; v2 kept in git history | Active |
| D30 | 2026-12-08 | World realism: Future lighting with soft shadows, Atmosphere, Clouds, Bloom/SunRays/ColorCorrection always set by `buildLighting`; `CityBuilder.lua` dresses each capital (sidewalks, markings, street lights, biome trees, benches, trucks, perimeter wall, high-rise skyline); expo pavilion, kiosks, travel pad, range hardware restyled; nature scatter on continents. ~35k parts total with streaming | Owner asked for a more realistic world; part budget checked | Active |
| D31 | 2026-12-08 | Stylised cinematic language (`StyleFX.lua`), inspired by comic-style animation the owner referenced: ink/impact frames via ColorCorrection (saturation -1, contrast +/-25000), "on twos" stepped camera (12 fps), action lines, halftone, glitch, RGB-split kinetic type, panel wipes, lightning arcs. No image assets. Used for the intro (`IntroFX.lua`, once per session, skippable, respects Skip cinematics), build reveal accent, garage unlock and rank-up / new-field beats. Original content only: no characters, logos or text from the reference | Owner asked for that animation style; techniques are free to use, the reference's IP is not | Active |

## 2. Dependencies and licences

Moved to **DEPENDENCIES.md** (D19).

## 3. Plugins and tools

Moved to **DEPENDENCIES.md** (D19).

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
| UI scaling for small screens, centred windows | Client | Superseded by the v0.3 shell below |
| UI shell v0.3: rail (wide), bottom bar + More (compact), top stats, garage HUD with calibration status, toasts, dialogs, interface size setting | Client.client.lua, UI/Theme, UI/Kit | Verified (Studio, wide via Small scale and compact) |
| Field picker (onboarding dialog) | Client.client.lua | Verified |
| Engineering: ARC brief, live Prompt Score, draft with rotating 3D preview (ViewportFrame + UnitBuilder), spec bars, components table, Build | UI/Screens/Engineering.lua, Workshop (PartIds added to draft) | Verified (2 builds) |
| Engineering library table + Test level dialog | UI/Screens/Engineering.lua | Verified (render, dialog); Exhibit/License/Scrap actions Written |
| Company, Contracts, Exhibitions, Country, Marketplace, Settings screens | UI/Screens/*.lua | Verified (render with live data); Deliver, Claim, Exhibit, Buy actions Written |
| Test result, expo results, licence offer dialogs (new design) | Client.client.lua | Written |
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
| B9 | 2026-12-07 | `guarded()` rate-limit table keeps entries after players leave (W6) | Low (memory) | Open |
| B10 | 2026-12-07 | Country screen shows the raw season id ("season 1485") | Low (UX) | Open — show a season number relative to launch |
| B11 | 2026-12-07 | Some garage plots sit partly inside mountain terrain (seen in Corvalia, Tor Velen); the build cinematic camera can clip into rock there | Medium (looks broken) | Fixed 2026-12-08 (sites cleared with terraced bowls; checked in Saffrane, Isenmark, Tor Velen). Cinematic camera collision still to check |
| B16 | 2026-12-08 | Terrain layers off the 4-stud voxel grid rounded up through the plaza and garage floors (flickering, patchy ground) | High | Fixed 2026-12-08: layer boundaries on the grid, plaza is a 4-stud slab from the ground up |
| B17 | 2026-12-08 | Studio command bar caches `require`: re-running WorldBuilder.Build() after a code change silently used the old code | Tooling | Workaround: require a fresh `:Clone()` of the module (documented in TESTING.md) |
| B12 | 2026-12-07 | Unit models use cyan Neon accents, against the art direction | Low | Open — stage 3 |
| B13 | 2026-12-07 | Nav has text only, no icons (Roblox needs uploaded images) | Low | Open — upload icon set via Asset Manager (needs owner OK) |
| B14 | 2026-12-07 | On very short screens (< 520 px) a notification can touch the top garage button | Low | Open |
| B15 | 2026-12-07 | Contracts screen re-fetched itself in a loop (GetContracts → Data push → re-render) | High | Fixed 2026-12-07 (not LiveData; per-render page; debounced refresh) |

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

Moved to **TESTING.md** (procedures, coverage matrix, results log) (D19).

## 8. Planned features (priority order)

Milestone view: **ROADMAP.md**. Architecture weaknesses W1–W9: **ARCHITECTURE.md** §6.

1. Fix B1 and B4; test the range run and expo cycle.
2. Tooling: Rojo, Wally, Lune installed; next: `selene.toml`, `stylua.toml`, luau-lsp, CI.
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
| 2026-12-08 | Stylised cinematics: StyleFX toolkit, intro cinematic, build reveal accent, garage unlock beat, rank-up / new-field beat that opens the field picker |
| 2026-12-08 | Futuristic + realistic pass: new garage shell, robot arm at every bay, picture walls, wind tunnel aero lab (Workshop), white factory + flagship wall (Factory), UI v0.4 (brackets, grid, mono labels, sharp corners), build sequence v3, Future lighting, city dressing, range hardware, nature scatter |
| 2026-12-08 | Garage upgrade transformation (UpgradeFX) + GarageTiers (Workshop, Factory kits with robot arms, conveyor, andon lights) |
| 2026-12-06 | Project created: shared Config/ARC/UnitBuilder, server modules, client UI, AssemblyFX v1, Dev Tools plugin, place file |
| 2026-12-06 | Rebalanced parts (new chassis/propulsion/payload parts), fixed "budget" keyword bug, prompt multiplier 0.25 |
| 2026-12-06 | Installed on Mac: Roblox Studio, project in `~/Projects/AUTONOMA`, plugin; world generated |
| 2026-12-06 | UI fit fix, dock position, StreamingEnabled, persistent test units, missing-sound warning removed |
| 2026-12-07 | AssemblyFX v2 with spr; unit detail parts; IdleFX; AUTONOMA Sync plugin; cinematic camera/DOF fixes |
| 2026-12-07 | Research of 23 repositories (RESEARCH.md); THIRD_PARTY_NOTICES.md; this file created |
| 2026-12-07 | Rojo connected in Studio; AUTONOMA Sync plugin removed; Config.Version = 0.2.0 added |
| 2026-12-07 | Toolchain via Rokit: rojo 7.7.1, wally 0.3.2, selene 0.33.0, StyLua 2.6.0, lune 0.11.2; `wally install` pulled ProfileStore 1.0.3 |
| 2026-12-07 | git initialised: baseline commit on `main`, `development` branch; `.gitignore`; added ARCHITECTURE, ROADMAP, DEPENDENCIES, TESTING; D17–D19; B9 |
| 2026-12-07 | GitHub remote: private repo `leonszore/autonoma`; `main` and `development` pushed |
| 2026-12-07 | Commit identity set to GitHub noreply address; branch protection refused on free plan → D20 |
| 2026-12-07 | Repo `leonszore/autonoma` made public; branch protection on `main` confirmed via API (protected: true) → D21; README rights notice |
| 2026-12-07 | Visual overhaul stage 1: audit of v0.2.0 (Studio playtest + code), art direction doc, UI design system + 6 screen mockups + phone HUD. No game code changed; implementation waits for approval |
| 2026-12-07 | v0.3.0 on `feature/ui-design-system`: new UI shell + design system (Theme/Kit/Screens), 7 screens, field picker, dialogs; display name FRONTIER DOMINION; draft returns PartIds for preview; prompt bonus text corrected (score/4 %, was score/5); core chat hidden in menus; D22–D24; B10–B15 |
| 2026-12-08 | WIP on `feature/garage-world` (branched from `feature/ui-design-system`): capital sites cleared of hills with terraced bowls, solid ground and pavement kept below the plaza top (fixes ground z-fighting), garages rebuilt as workshops, roads + street lamps, lighting retuned. Rebuild runs in Studio (2.9 s, no errors); full visual review pending (B11) |
| 2026-12-08 | World: grid-aligned terrain under capitals, 4-stud plaza slab, close-range billboards; world regenerated and saved to AUTONOMA.rbxlx; B11/B16 fixed, B17 noted, D25 |
