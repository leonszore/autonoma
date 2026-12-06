# DEPENDENCIES.md — external code, tools, plugins, licences

Canonical list. Add a row **before** adding any dependency; evaluation lives in RESEARCH.md, legal notices in THIRD_PARTY_NOTICES.md. Last updated: 2026-12-07.

## Shipped in the game

| Dependency | Version | How included | Licence | Obligation | Status |
| --- | --- | --- | --- | --- | --- |
| spr (Fraktality) | commit of 2024-07-30 | Vendored `src/ReplicatedStorage/Shared/spr.lua`, unmodified | MIT | Keep header in file | In use |
| ProfileStore (MadStudio) | 1.0.3 | Wally → `ServerPackages/` (git-ignored, pinned in `wally.lock`) | Apache-2.0 | Keep its LICENSE; mark modifications | Installed; real-save test pending (W8) |

## Development tools (not shipped, no obligation on the game)

| Tool | Version | Managed by | Licence | Status |
| --- | --- | --- | --- | --- |
| Rojo | 7.7.1 | Rokit | MPL-2.0 | In use, live sync verified |
| Wally | 0.3.2 | Rokit | MPL-2.0 | In use |
| selene | 0.33.0 | Rokit | MPL-2.0 | Installed, no config yet |
| StyLua | 2.6.0 | Rokit | MPL-2.0 | Installed, no config yet |
| Lune | 0.11.2 | Rokit | MPL-2.0 | Installed, no tests yet |
| luau-lsp | — | VS Code extension | MIT | Not installed |
| git | 2.x | macOS | GPL-2.0 | In use |

## Studio plugins

| Plugin | Source | Status |
| --- | --- | --- |
| Rojo plugin | `rojo plugin install` | Connected (localhost:34872) |
| AUTONOMA Dev Tools | ours, `plugin/` | Installed |
| Roblox Studio MCP | built into Studio | Not enabled |

## Planned (evaluated in RESEARCH.md, not yet added)

`sleitnick/trove@1.8.0`, `sleitnick/shake@1.1.0` (MIT) · Vide **or** Fusion (MIT, one only) · Jest Lua (MIT) · Blink (MIT, M7) · jecs (MIT, M7) · CI: `CompeyDev/setup-rokit` GitHub Action (to verify licence before use).

Rejected: Knit (archived), TestEZ (unmaintained), react-lua (too heavy). TopbarPlus only with its credit condition.
