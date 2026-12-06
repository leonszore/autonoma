---
name: autonoma-roblox
description: Build, extend, debug and balance the AUTONOMA Roblox game (autonomous warfare tycoon with ARC co-engineer). Use for any change to its Luau code, map, UI, economy, build animation or Robux setup, and for playtesting it through the Roblox Studio MCP.
---

# AUTONOMA Roblox development

## Before you change anything
1. Read CLAUDE.md and the part of `Config.lua` you will touch.
2. Make sure Rojo is serving (`rojo serve`) and Studio is connected through the Studio MCP. If not, tell the user the one step that's missing.
3. Ask the user to save a backup copy of the place if the change spans more than two files.

## Current Luau practices to follow
- `task.wait/task.spawn/task.delay`, never `wait/spawn/delay`.
- `game:GetService(...)` at the top of each script; `:WaitForChild` for anything replicated.
- Use `Instance.new(class)` then set properties then set `Parent` last.
- RemoteFunctions return `{ Ok = bool, Error = string? , ... }`. Wrap server handlers with the `guarded()` helper in Main.server.lua (rate limit + pcall).
- DataStore calls always inside `pcall`, with retries. Prefer ProfileStore when installed.
- Never store Instances or CFrames in player data; store ids and plain tables.
- Text typed by players is never shown to other players unless filtered with `TextService:FilterStringAsync`.
- Client UI is built in code in Client.client.lua using the `window/button/text` helpers and the THEME table. Keep that style.

## Adding a part
Add an entry to `Config.Parts` with Id, Slot, Tier, Focus, Name, Stats, Cost, Build, Shape. If it's a new Shape, add a builder in UnitBuilder.lua (chassis shapes go in `builders`, others in `extras`, and every part must call `mk(model, slot, order, ...)` so AssemblyFX can animate it). Then run the plugin's Balance Report and check that Gold (65) is reachable at Tier 3 for each field.

## Adding a feature
1. Write the server side in the right module and expose it through a guarded remote in Main.
2. Add the client window in Client.client.lua.
3. Playtest through the MCP: start a play session, trigger the feature, read Output, take a screenshot.
4. Fidelity pass: check every menu has a close button, mobile sizing, no errors in Output, data saves after rejoin.

## Balancing targets
- First design in under 2 minutes; first Bronze pass in under 5 minutes.
- Rank 2 in about 30 minutes, Prime Contractor in about 25 hours, Global Command in about 80 hours.
- A vague prompt (score about 20) should build a Common or Uncommon design. A strong prompt (80+) with the same parts should be one rarity higher.

## Playtest checklist (have Claude run it with computer use or the MCP)
- Join: focus picker opens, nation shown, garage claimed.
- ARC: live Prompt Score updates while typing; Ask ARC returns a draft; Build plays the animation and the unit appears in the bay.
- Test: Bronze run moves the unit through the course; telemetry window shows; rewards apply.
- Expo: exhibit, wait for the expo (3 minutes in Studio), results window shows.
- Contracts: board opens from the ProximityPrompt; deliver works when stats meet the minimum.
- Rejoin: credits, designs and focus are still there.
