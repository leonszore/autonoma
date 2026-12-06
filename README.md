# AUTONOMA: Garage to Global — starter place

## Play it in 5 minutes
1. Open `AUTONOMA.rbxlx` in Roblox Studio (File > Open from File).
2. Home > Game Settings > Security: turn on **Enable Studio Access to API Services** (saves work in Studio). Publish the place once first if Studio asks.
3. Install the plugin: Plugins tab > **Plugins Folder**, copy `AutonomaDevTools.plugin.lua` there (rename to `AutonomaDevTools.lua`), restart Studio.
4. Click **AUTONOMA > Generate World**, wait for "World generated", then save the place. (If you skip this, the server builds the world on first Play, which takes a few seconds.)
5. Press **Play**. Pick a field, open ARC, write a prompt, Build, then Test from the Design Library. In Studio the expo runs every 3 minutes.

## Keep building with Claude (the setup from the videos)
- **Roblox Studio MCP**: Studio > Assistant > ... > Settings > MCP servers > enable Studio as MCP server, then connect Claude (Claude Desktop: Extensions > Edit config, paste the JSON Studio shows). Claude can then run code live, playtest, read logs and take screenshots.
- **Rojo**: install Rojo, run `rojo serve` in this folder and connect from the Rojo Studio plugin. Claude edits files in `src/` and they sync into Studio.
- **Wally + ProfileStore**: run `wally install`. PlayerData switches to ProfileStore (session-locked saves) automatically. Check the latest ProfileStore version on wally.run first.
- **Claude skill**: `.claude/skills/autonoma-roblox/SKILL.md` plus `CLAUDE.md` give Claude Code the project rules, the playtest checklist and the balance targets. Open this folder in Claude Code and it loads them.

## Before you publish
- Create the 5 game passes and 6 developer products in the Creator Dashboard and paste their IDs into `Config.GamePasses` / `Config.Products`.
- Fill the questionnaire for content maturity (stylised combat, no blood).
- Add sounds and icons from the Creator Store (`rbxassetid://0` placeholders in AssemblyFX and Config).
- Test on phone and tablet with the Studio device emulator.

## Files
- `src/` game code (Rojo layout): Shared config/ARC/unit builder, server modules, client UI and build animation.
- `plugin/` Studio dev tools: Generate World, Clear World, Balance Report, Prompt Lab.
- `default.project.json`, `wally.toml` tooling.
