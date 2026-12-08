# TESTING.md — procedures, coverage, results

Rule: a system is **Verified** only after it was seen working in a real run (CLAUDE.md). Never record a test that did not run. Last updated: 2026-12-07.

## 1. How to test

| Level | Tool | What | When |
| --- | --- | --- | --- |
| Static | selene, StyLua `--check`, luau-lsp | Lint, format, types | Every commit (CI once GitHub is connected) |
| Unit | Lune (`tests/*.luau`) | Pure modules: ARC, Config balance, UnitBuilder part lists | Every commit to `development` |
| Integration | Studio playtest (Rojo connected) | Remotes, UI, server flow, FX | Every feature branch before PR |
| Multiplayer | Studio Test → Clients and Servers (2 players) | Licensing, expo, nations | Before merging features that touch other players |
| Live services | Published **private** test place, API access on | Saves, rejoin, receipts, session lock | Before every release to `main` |
| Device | Studio device emulator (phone, tablet) | UI fit, performance | Before every release |
| Performance | MicroProfiler, Developer Console memory | Frame time, memory over 10 builds | Before every release |

### Pre-merge checklist (feature → development)
1. Rojo connected, no errors in Output on Play.
2. Join → field → ARC → draft → build → cinematic.
3. The changed system's own test rows below.
4. Docs updated (DEVELOPMENT changelog, this file).

### Release checklist (development → main)
All of the above + live-services row + device row + performance row, and no open bug of severity High.

## 2. Coverage

| System | Static | Unit | Studio | Multiplayer | Live |
| --- | --- | --- | --- | --- | --- |
| World generation | parse | — | ✅ | — | — |
| Nation assignment | parse | — | ✅ | ⬜ | — |
| Field picker, ARC score, draft, 3D preview | parse | balance sim (one-off) | ✅ | — | — |
| UI shell + 7 screens (render) | Studio | — | ✅ | ⬜ | — |
| Build + cinematic | parse | — | ✅ | — | — |
| Test ranges | parse | — | ⬜ | — | — |
| Expo / investors | parse | — | ⬜ | ⬜ | — |
| Contracts, missions, streak | parse | — | ⬜ | — | ⬜ |
| Licensing + royalties | parse | — | ⬜ | ⬜ | ⬜ |
| Nation influence | parse | — | ⬜ | ⬜ | ⬜ |
| Saves (ProfileStore) | parse | — | mock only | — | ⬜ |
| Robux receipts | parse | — | ⬜ | — | ⬜ |
| IdleFX | parse | — | ⬜ | — | — |

✅ passed · ⬜ not yet run · — not applicable

## 3. Results log

| Date | Test | Method | Result |
| --- | --- | --- | --- |
| 2026-12-06 | All Luau files parse (except spr) | luaparser in Claude's workspace | Pass |
| 2026-12-06 | ARC balance across 5 fields × 5 tiers × 6 prompts | Lua 5.4 simulation of ARC.lua | Pass after rebalance |
| 2026-12-06 | World generation | Studio command bar | Pass, 1.6 s |
| 2026-12-06 | Join → nation → field picker → ARC → draft → build | Studio playtest | Pass |
| 2026-12-06 | ARC window on small screen | Studio playtest | Fail → fixed (UIScale) → Pass |
| 2026-12-07 | Build cinematic v2 | Studio playtest, frame captures | Pass (issues B1, B4) |
| 2026-12-07 | Unit exists in bay after build | Server-side query | Pass (29 parts) |
| 2026-12-07 | Rojo live sync | Edited Config.lua, checked Studio | Pass (< 2 s) |
| 2026-12-07 | ProfileStore loads, join still works | Studio playtest | Pass (mock mode, expected before publishing) |
| 2026-12-07 | Git baseline contains no secrets | `git grep` for key/token/password patterns | Pass (no matches in code) |
| 2026-12-07 | UI v0.3: all 10 UI modules sync via Rojo | Studio command bar check | Pass |
| 2026-12-07 | UI v0.3: field picker → Drones → Engineering → brief → Ask ARC → 3D preview → Build → cinematic → garage HUD countdown | Studio playtest, compact layout | Pass (credits 1,700 → 630) |
| 2026-12-07 | UI v0.3: Company, Contracts, Exhibitions, Country, Marketplace, Settings, Library, Test dialog | Studio playtest, wide layout (interface size Small) | Pass after fixes (KPI strip layout, scale fill, rail overflow, Contracts refresh loop, scroll reset) |
| 2026-12-07 | Chat window alignment via ChatWindowConfiguration | Runtime and edit-mode property change | Fail (ignored by current chat UI) → replaced by hiding core chat in menus: Pass |
| 2026-12-07 | Luau syntax check outside Studio | luau-compile download | Not run (tool execution blocked in Claude's workspace); Studio compiled all scripts with no errors |
| 2026-12-08 | World rebuild (fresh module clone, see B17) | Studio command bar | Pass, 2.9 s, no errors |
| 2026-12-08 | Capitals clear of terrain, solid concrete ground, no terrain showing through | Playtest overview camera in Isenmark (snow) and Tor Velen (basalt) | Pass after B16 fix |
| 2026-12-08 | Workshop garage interior and front | Playtest eye-level camera | Pass (visual) |
| 2026-12-08 | Garage upgrade FX tier 1→2 and 1→3 (lift, swirl, fade, landing, camera, HUD restore, unlock card, tier kit applied) | Studio playtest via `DevUpgradeGarage`, slow motion via `workspace.FXTimeScale`; card verified by polling `PlayerGui.UpgradeCard` | Pass, no errors. Skip (tap/Space) not yet tested by hand |
| 2026-12-08 | World rebuild v0.4 (garages, tiers, city, ranges, nature) | Studio command bar, fresh module clone | Pass, 3.4 s, 35,242 parts, no errors |
| 2026-12-08 | Garage interior: arms idle/park, bay outline states, holo table, light bars | Playtest, scripted camera | Pass (visual) |
| 2026-12-08 | Picture wall shows latest design (3D viewport, name, OVR, stats); empty screens say "No design yet" | Playtest after a real build | Pass |
| 2026-12-08 | Workshop wind tunnel exterior + run (model on sting, streamlines, fan, readout, display) | `workspace:SetAttribute("DevRunTunnel", ...)` | Pass after fix (Glass material hid the beams → transparent SmoothPlastic) |
| 2026-12-08 | Build sequence v3: chassis drop, per-slot install + weld, systems check, spec card | Real build through Engineering | Pass; fixed chat showing in the cinematic and arm clipping the camera |
| 2026-12-08 | City dressing and lighting (overview + street level) | Playtest, scripted camera | Pass after fixes (magenta spawn → concrete with team edge, leaf material, tree blocking a kiosk) |
| 2026-12-08 | Intro cinematic: boot glitch, ink frames + lightning, stepped flythrough, garage words, FRONTIER / DOMINION title | Auto on join + `DevIntro` / `DevIntroAt` hooks | Pass after fixes (in-world signs hidden during the intro, lighter halftone) |
| 2026-12-08 | Rank-up beat with new field: slam + halftone, then field picker | `DevRankUp` hook | Pass |

## Note on rebuilding the world in Studio
The command bar caches modules. Use: `local m=game.ServerScriptService.Autonoma.WorldBuilder:Clone() m.Parent=game.ServerScriptService.Autonoma require(m).Build() m:Destroy()`, then File › Save to File.

## 4. Not yet run (next)
Test-range run · expo cycle · contract delivery · licence offer between 2 players · rejoin persistence · purchase receipts · 2-server session lock · phone emulator pass.
