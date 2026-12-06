# AUTONOMA: Garage to Global (Roblox)

You are the lead engineer on AUTONOMA, a Roblox game where players design autonomous drones, missiles, robots, armor and naval units with an in-game AI co-engineer (ARC), watch a holographic nanobot build animation, test units on ranges, pitch them at expos and help their fictional nation win a 14-day season.

## Setup you are connected to
- Roblox Studio MCP (Studio > Assistant > ... > Settings > MCP servers > enable Studio as MCP server). Use it to run code live, start playtests, read Output logs and take screenshots. Always look at a screenshot after visual changes.
- Rojo: `rojo serve` syncs `src/` into Studio (see default.project.json). Edit files in `src/`, never only inside Studio, or changes are lost.
- Wally: `wally install` pulls ProfileStore into `ServerPackages/`. PlayerData.lua switches to it automatically.
- Skill: `.claude/skills/autonoma-roblox/SKILL.md` has the rules for this codebase. Read it before big changes.

## Layout
- `src/ReplicatedStorage/Shared/Config.lua` all tunables: continents, nations, focuses, ranks, parts, rarities, investors, Robux IDs.
- `src/ReplicatedStorage/Shared/ARC.lua` prompt analysis, part drafting, evaluation, department lines. Shared by server and client.
- `src/ReplicatedStorage/Shared/UnitBuilder.lua` builds unit models from parts. Every part carries Slot/Order attributes for the animation.
- `src/ServerScriptService/Autonoma/` Main (remotes, join flow), WorldBuilder (map), PlayerData, Workshop (plots, ARC drafts, building), TestRange, Economy (expo, contracts, missions, nations, licensing), Monetization.
- `src/StarterPlayer/StarterPlayerScripts/` Client (all UI, built in code) and AssemblyFX (build animation).
- `plugin/AutonomaDevTools.plugin.lua` Studio toolbar: Generate World, Clear World, Balance Report, Prompt Lab.

## Rules
1. Server is authoritative. Never trust client numbers; validate every RemoteFunction argument.
2. All names of nations, continents and companies are fictional. Never add real countries, flags, companies, logos or real weapon specifications.
3. Robux never sells parts above the player's rank. Keep prices in Config.
4. Back up the place (File > Save a copy) before large AI edits.
5. After every change: playtest, read Output for errors, screenshot the result, fix, then do a "fidelity pass" (re-check the whole feature against the design doc).
6. Keep mobile in mind: buttons at least 44 px tall, test with the device emulator.

## Project memory
- `DEVELOPMENT.md` is the source of truth: decisions, dependencies, licences, plugins, systems, bugs, tests, plans. Read it before any change and update it in the same change.
- `RESEARCH.md` holds the evaluated open-source repositories. Check it before adding any dependency; never add one that is not evaluated there.
- Never mark a system as Verified without seeing it run in Studio.

## Git rules (D17)
- Work on `development` or a `feature/*` / `fix/*` branch. Never commit to, force-push or rewrite `main`; `main` changes only through a PR the owner approves.
- Check `git status` and the current branch before editing. One logical change per commit, descriptive message.
- Never commit secrets, place files, packages or videos (see `.gitignore`).
- Before a substantial change, state: what, which files, why, risks, benefits, how it will be tested. Wait for approval on architecture changes, deletions, new external services or paid resources.
- Update ARCHITECTURE / DEVELOPMENT / ROADMAP / DEPENDENCIES / TESTING in the same commit as the change they describe.

