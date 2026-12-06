# Open-source research report — AUTONOMA / Frontier Dominion

Last updated: 2026-12-06. Method: each repository below was shallow-cloned from GitHub on 2026-12-06; the licence file, the last commit date and the source were read directly, and all Lua/Luau files were scanned for remote-code patterns (`loadstring`, `getfenv`/`setfenv`, `require(<assetId>)`).

**Limits of this pass (not checked):** GitHub stars, open issues, security advisories and the official "archived" flag (the GitHub API was not available in this environment; archive status comes from each README). The Roblox Creator Store was not searched. Treat the "maintenance" column as "last commit on the default branch".

Scan result: no remote asset loading or obfuscated code in any repo. The only matches were `getfenv` inside test files of Fusion, TestEZ, Jest Lua and selene (test frameworks swap globals there; not shipped to the game).

## Category 1 — Essential

| Repository | What it does | Licence | Last commit | Fit for AUTONOMA | Recommendation |
| --- | --- | --- | --- | --- | --- |
| [rojo-rbx/rojo](https://github.com/rojo-rbx/rojo) | Syncs files on disk into Studio | MPL-2.0 (tool only; our game code is not affected) | 2026-10-30 | Project is already in Rojo layout | Install (`brew install rojo`), use `rojo serve` |
| [UpliftGames/wally](https://github.com/UpliftGames/wally) | Luau package manager | MPL-2.0 (tool only) | 2026-10-12 | Needed to pull ProfileStore and RbxUtil modules | Install (`brew install wally`) |
| [MadStudioRoblox/ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | Session-locked player saves, GDPR user-id tagging | Apache-2.0: keep its LICENSE with the code; note modifications | 2025-07-31 (v1.0.3, stable) | Prevents item duplication across servers. Our adapter already matches its API (`New`, `StartSessionAsync`, `OnSessionEnd`, `Reconcile`, `AddUserId`, `EndSession`) | Install via Wally (`lm-loleris/profilestore@1.0.3`, already in wally.toml) |
| [JohnnyMorganz/luau-lsp](https://github.com/JohnnyMorganz/luau-lsp) | Luau type checker / language server | MIT | 2026-11-17 | Catches type and API errors the current syntax check misses | Use in VS Code and in Claude's checks |
| [Kampfkarren/selene](https://github.com/Kampfkarren/selene) | Luau linter | MPL-2.0 (tool only) | 2026-11-30 | Finds shadowing, unused vars, deprecated APIs | Add `selene.toml` |
| [JohnnyMorganz/StyLua](https://github.com/JohnnyMorganz/StyLua) | Formatter | MPL-2.0 (tool only) | 2026-10-11 | Consistent style across AI and human edits | Add `stylua.toml` |
| [Fraktality/spr](https://github.com/Fraktality/spr) | Spring animation for Roblox properties | MIT: keep copyright notice | 2024-07-30 (single file, stable) | Already integrated: build cinematic, UI springs | Keep (already vendored with licence header) |

## Category 2 — Highly beneficial

| Repository | What it does | Licence | Last commit | Benefit | Recommendation |
| --- | --- | --- | --- | --- | --- |
| [Sleitnick/RbxUtil](https://github.com/Sleitnick/RbxUtil) | Collection of small modules (Trove, Signal, Shake, TableUtil, Timer, Comm…) | MIT | 2026-11-20 | **Trove** fixes manual connection cleanup in AssemblyFX/Client (leak risk); **Shake** gives better camera shake | Install only `sleitnick/trove@1.8.0` and `sleitnick/shake@1.1.0`, not the whole repo |
| [centau/vide](https://github.com/centau/vide) | Small reactive UI library | MIT | 2026-10-26 | Engineer mode (drag parts, live stats) needs reactive UI; current UI is imperative | Spike test against Fusion before choosing |
| [Elttob/Fusion](https://github.com/Elttob/Fusion) | Reactive UI library, larger community | MIT | 2026-02-01 | Same as Vide, more docs/tutorials | Alternative to Vide; choose one only |
| [1Axen/blink](https://github.com/1Axen/blink) | IDL compiler: typed, validated, buffer-packed remotes | MIT | 2026-09-19 | Type-checked remote arguments (security) and less bandwidth when unit counts grow | Adopt in phase 4c (multiplayer battles); not needed for MVP's low-frequency calls |
| [red-blox/zap](https://github.com/red-blox/zap) | Same category as Blink | MIT | 2026-06-23 | Same | Compared with Blink: both fine; Blink chosen for more recent activity |
| [lune-org/lune](https://github.com/lune-org/lune) | Standalone Luau runtime | MPL-2.0 (tool only) | 2026-11-30 | Run unit tests for pure modules (ARC, Config, balance) outside Studio and in CI | Use for automated balance and logic tests |
| [jsdotlua/jest-lua](https://github.com/jsdotlua/jest-lua) | Jest-style test framework (used by Roblox internally) | MIT | 2024-12-23 | In-Studio integration tests (remotes, saves, economy) | Use for tests that need the Roblox engine; README says it runs only inside Roblox |
| [1ForeverHD/TopbarPlus](https://github.com/1ForeverHD/TopbarPlus) | Top-bar icons and menus, mobile friendly | MPL-2.0 **plus a credit condition**: keep its attribute unchanged, or credit TopbarPlus in the game description | 2026-11-14 | Cleaner mobile HUD than our left dock | Optional HUD rework; if used, add the credit line to the game description |

## Category 3 — Optional (future)

| Repository | What it does | Licence | Last commit | When it would help |
| --- | --- | --- | --- | --- |
| [Ukendio/jecs](https://github.com/Ukendio/jecs) | Entity Component System, very fast | MIT | 2026-12-04 | Frontier battles with hundreds of autonomous units |
| [matter-ecs/matter](https://github.com/matter-ecs/matter) | ECS with debugger | MIT | 2024-11-24 | Same; jecs preferred (more active) |
| [1ForeverHD/ZonePlus](https://github.com/1ForeverHD/ZonePlus) | Detects players entering regions | MIT | 2024-02-02 | Test-range entry, capture zones; simple distance checks may be enough |
| [evaera/roblox-lua-promise](https://github.com/evaera/roblox-lua-promise) | Promises for async code | MIT | 2023-10-15 (stable) | Cleaner async chains in expo/contract flows |

## Category 4 — Not recommended

| Repository | Reason |
| --- | --- |
| [Sleitnick/Knit](https://github.com/Sleitnick/Knit) | README: "No Longer Maintained", archived. Our module pattern already covers what Knit gave. |
| [Roblox/testez](https://github.com/Roblox/testez) | Last commit 2023-01-30; Roblox uses Jest Lua instead. |
| [jsdotlua/react-lua](https://github.com/jsdotlua/react-lua) | 335 source files; far heavier than Vide/Fusion for our UI needs. |

## Engine features to use instead of libraries

| Need | Built-in | Notes |
| --- | --- | --- |
| Robotic arms in the build bay | `IKControl` | Must be parented to a Humanoid or AnimationController with an Animator. Build the arm as a rig with an AnimationController. |
| Flight and buoyancy feel | Aerodynamics (`Workspace.FluidForces = Experimental`, `BasePart.EnableFluidForces`) | Includes buoyancy; behaviour may change while in beta; toggle in Studio. Keep **scored** tests deterministic (scripted), use fluid forces only for free-flight sandbox. |
| Cinematic camera, spring motion | Camera + spr | Already in use. |
| Large world | StreamingEnabled, ModelStreamingMode | Already enabled; later split into places with TeleportService. |

## Integration plan (one system at a time, each tested before the next)

1. **Tooling (no game change):** install Rojo, Wally, selene, StyLua, luau-lsp. Test: `rojo build` succeeds; selene and luau-lsp report zero errors (fix what they find).
2. **ProfileStore:** `wally install`, publish a private test place, enable API access. Test: rejoin keeps credits/designs; joining from a second server kicks the first session cleanly.
3. **Trove + Shake:** replace manual connection tables in AssemblyFX, Client, IdleFX. Test: 20 builds in a row, client memory stays flat (Developer Console > Memory).
4. **Automated tests:** Lune runner for ARC/Config/balance (port the current lupa balance script); Jest Lua for remote validation and economy. Test: suite runs green before every sync.
5. **UI library spike (Vide vs Fusion):** build engineer mode's slot panel in both, choose one, then build engineer mode with it.
6. **IKControl robotic arms** in the build bay as a second layer of the cinematic.
7. Later phases: Blink (network), jecs (battles), TopbarPlus (HUD), ZonePlus (zones).
