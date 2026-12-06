-- AUTONOMA Dev Tools (Roblox Studio plugin)
-- Install: save this file as "AutonomaDevTools.lua" in your Studio Plugins folder
-- (Studio > Plugins tab > Plugins Folder), then restart Studio.
--
-- Buttons:
--   Generate World   builds the full map in edit mode so you can save it with the place
--   Clear World      removes the generated map and terrain
--   Balance Report   prints ARC designs for every field x sample prompts to Output
--   Prompt Lab       type a prompt in the Command Bar style box and see its ARC score

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local toolbar = plugin:CreateToolbar("AUTONOMA")
local genBtn = toolbar:CreateButton("Generate World", "Build the AUTONOMA map in edit mode", "rbxassetid://0")
local clearBtn = toolbar:CreateButton("Clear World", "Remove the generated map", "rbxassetid://0")
local balanceBtn = toolbar:CreateButton("Balance Report", "Print ARC designs per field to Output", "rbxassetid://0")
local labBtn = toolbar:CreateButton("Prompt Lab", "Score a prompt like ARC does", "rbxassetid://0")

local function freshRequire(moduleScript)
	-- Clone so edits to the module are picked up without restarting Studio
	local clone = moduleScript:Clone()
	clone.Parent = moduleScript.Parent
	local ok, result = pcall(require, clone)
	clone:Destroy()
	if not ok then
		warn("[AUTONOMA] " .. tostring(result))
		return nil
	end
	return result
end

local function worldBuilderModule()
	local folder = ServerScriptService:FindFirstChild("Autonoma")
	return folder and folder:FindFirstChild("WorldBuilder")
end

genBtn.Click:Connect(function()
	local mod = worldBuilderModule()
	if not mod then
		warn("[AUTONOMA] ServerScriptService.Autonoma.WorldBuilder not found")
		return
	end
	local recording = ChangeHistoryService:TryBeginRecording("AUTONOMA Generate World")
	local WorldBuilder = freshRequire(mod)
	if WorldBuilder then
		local t0 = os.clock()
		WorldBuilder.Build()
		print(string.format("[AUTONOMA] World generated in %.1fs. Save the place to keep it.", os.clock() - t0))
	end
	if recording then
		ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
	end
end)

clearBtn.Click:Connect(function()
	local recording = ChangeHistoryService:TryBeginRecording("AUTONOMA Clear World")
	local w = workspace:FindFirstChild("AutonomaWorld")
	if w then
		w:Destroy()
	end
	workspace.Terrain:Clear()
	print("[AUTONOMA] World cleared")
	if recording then
		ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
	end
end)

local SAMPLE_PROMPTS = {
	"make a good one",
	"fast strike unit",
	"Build a quiet long-range recon unit for mountain canyons, stealth over speed, under 2000 credits",
	"Armored escort for arctic convoys, durability over speed, budget 3000, smart autonomous navigation",
	"cheap and best armor, fastest and heaviest",
}

balanceBtn.Click:Connect(function()
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local arcMod = shared and shared:FindFirstChild("ARC")
	if not arcMod then
		warn("[AUTONOMA] ReplicatedStorage.Shared.ARC not found")
		return
	end
	local ARC = freshRequire(arcMod)
	local Config = freshRequire(shared.Config)
	if not ARC or not Config then
		return
	end
	print("========== AUTONOMA BALANCE REPORT ==========")
	for _, focus in ipairs(Config.FocusOrder) do
		for tier = 1, 5, 2 do
			for _, prompt in ipairs(SAMPLE_PROMPTS) do
				local a = ARC.Analyze(prompt)
				local parts = ARC.Draft(a, focus, tier, 1e9)
				local e = ARC.Evaluate(parts, focus, { PromptScore = a.Score })
				local s = e.Stats
				print(string.format("%-9s T%d  score %3d  overall %3d %-9s cost %6d  build %4ds | Spd %3d Rng %3d Stl %3d Dur %3d Aut %3d Pay %3d | %s",
					focus, tier, a.Score, e.Overall, e.Rarity, e.Cost, e.BuildTime, s.Speed, s.Range, s.Stealth, s.Durability, s.Autonomy, s.Payload,
					string.sub(prompt, 1, 40)))
			end
		end
	end
	print("Tip: Gold test needs 65 in both checked stats. Tune part stats in Config.Parts.")
end)

-- Prompt Lab dock widget
local widget = plugin:CreateDockWidgetPluginGui("AutonomaPromptLab",
	DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float, false, false, 420, 300, 320, 240))
widget.Title = "AUTONOMA Prompt Lab"
local box = Instance.new("TextBox")
box.Size = UDim2.new(1, -16, 0, 80)
box.Position = UDim2.new(0, 8, 0, 8)
box.MultiLine = true
box.TextWrapped = true
box.ClearTextOnFocus = false
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.PlaceholderText = "Type a player prompt..."
box.Text = ""
box.Parent = widget
local out = Instance.new("TextLabel")
out.Size = UDim2.new(1, -16, 1, -100)
out.Position = UDim2.new(0, 8, 0, 96)
out.TextWrapped = true
out.TextXAlignment = Enum.TextXAlignment.Left
out.TextYAlignment = Enum.TextYAlignment.Top
out.BackgroundTransparency = 1
out.Text = ""
out.Parent = widget
box:GetPropertyChangedSignal("Text"):Connect(function()
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	if not shared or not shared:FindFirstChild("ARC") then
		return
	end
	local ARC = require(shared.ARC)
	local a = ARC.Analyze(box.Text)
	out.Text = "Score " .. a.Score .. "\n" .. table.concat(a.Signals, ", ") .. "\n\n" .. table.concat(a.Notes, "\n")
end)
labBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)
