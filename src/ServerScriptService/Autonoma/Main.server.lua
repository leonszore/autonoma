-- AUTONOMA server entry point.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Workshop = require(script.Parent:WaitForChild("Workshop"))
local TestRange = require(script.Parent:WaitForChild("TestRange"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local Monetization = require(script.Parent:WaitForChild("Monetization"))

WorldBuilder.EnsureBuilt()

---------------------------------------------------------------- Remotes
local remotesFolder = Instance.new("Folder")
remotesFolder.Name = "Remotes"
local Remotes = {}
local function remote(className, name)
	local r = Instance.new(className)
	r.Name = name
	r.Parent = remotesFolder
	Remotes[name] = r
	return r
end
for _, n in ipairs({ "ChooseFocus", "ArcDraft", "BuildDesign", "RunTest", "Exhibit", "GetContracts", "Deliver",
	"OfferLicense", "RespondLicense", "GetNation", "ClaimMission", "Scrap", "BuyPass", "BuyProduct", "Travel" }) do
	remote("RemoteFunction", n)
end
for _, n in ipairs({ "Data", "BuildFX", "TestFX", "TestResult", "Toast", "ExpoResult", "LicenseOffer", "OpenUI", "UpgradeFX" }) do
	remote("RemoteEvent", n)
end
remotesFolder.Parent = ReplicatedStorage

local joinedAt = {}
local function toast(player, msg)
	-- messages sent in the first seconds after joining wait until the UI exists
	local wait = (joinedAt[player] or 0) + 6 - os.clock()
	if wait > 0 then
		task.delay(wait, function()
			if player.Parent then
				Remotes.Toast:FireClient(player, msg)
			end
		end)
	else
		Remotes.Toast:FireClient(player, msg)
	end
end

local ctx = {
	Remotes = Remotes,
	PlayerData = PlayerData,
	Workshop = Workshop,
	TestRange = TestRange,
	Economy = Economy,
	Monetization = Monetization,
	Toast = toast,
}
Monetization.Init(ctx)
Workshop.Init(ctx)
TestRange.Init(ctx)
Economy.Init(ctx)

---------------------------------------------------------------- Data sync
PlayerData.Changed.Event:Connect(function(player, data, newRank)
	if player.Parent then
		Remotes.Data:FireClient(player, PlayerData.Public(data))
		if newRank then
			toast(player, "RANK UP: " .. Config.Ranks[newRank].Name .. "!")
			Workshop.RefreshBays(player)
		end
	end
end)

---------------------------------------------------------------- Rate limit wrapper
local lastCall = {}
local function guarded(name, cooldown, fn)
	Remotes[name].OnServerInvoke = function(player, ...)
		local key = player.UserId .. name
		local now = os.clock()
		if lastCall[key] and now - lastCall[key] < cooldown then
			return { Ok = false, Error = "Slow down a little" }
		end
		lastCall[key] = now
		if not PlayerData.Get(player) then
			return { Ok = false, Error = "Still loading" }
		end
		local okCall, result = pcall(fn, player, ...)
		if not okCall then
			warn("[AUTONOMA] " .. name .. " error: " .. tostring(result))
			return { Ok = false, Error = "Something went wrong" }
		end
		if type(result) == "table" and result.Ok then
			PlayerData.Touch(player)
		end
		return result
	end
end

guarded("ChooseFocus", 0.5, function(player, focus)
	local data = PlayerData.Get(player)
	if not Config.Focuses[focus] then
		return { Ok = false, Error = "Unknown focus" }
	end
	if table.find(data.Focuses, focus) then
		return { Ok = false, Error = "Already unlocked" }
	end
	if #data.Focuses >= PlayerData.Rank(data).Focuses then
		return { Ok = false, Error = "Rank up to unlock another focus" }
	end
	table.insert(data.Focuses, focus)
	return { Ok = true }
end)
guarded("ArcDraft", 1, function(player, prompt, focus, refine)
	return Workshop.Draft(player, prompt, focus, refine)
end)
guarded("BuildDesign", 1, function(player)
	return Workshop.Build(player)
end)
guarded("RunTest", 2, function(player, designId, level)
	return TestRange.Run(player, designId, level)
end)
guarded("Exhibit", 1, function(player, designId)
	return Economy.Exhibit(player, designId)
end)
guarded("GetContracts", 0.5, function(player)
	return { Ok = true, Contracts = Economy.RefreshContracts(player) }
end)
guarded("Deliver", 1, function(player, contractId, designId)
	return Economy.Deliver(player, contractId, designId)
end)
guarded("OfferLicense", 3, function(player, targetUserId, designId, pct)
	return Economy.OfferLicense(player, targetUserId, designId, pct)
end)
guarded("RespondLicense", 0.5, function(player, offerId, accept)
	return Economy.RespondLicense(player, offerId, accept)
end)
guarded("GetNation", 1, function(player)
	local r = Economy.NationReport(player)
	r.Ok = true
	return r
end)
guarded("ClaimMission", 0.5, function(player, index)
	return Economy.ClaimMission(player, index)
end)
guarded("Scrap", 0.5, function(player, designId)
	return Workshop.Scrap(player, designId)
end)
guarded("BuyPass", 1, function(player, key)
	return Monetization.PromptPass(player, key)
end)
guarded("BuyProduct", 1, function(player, key)
	return Monetization.PromptProduct(player, key)
end)
guarded("Travel", 1, function(player, where)
	local data = PlayerData.Get(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return { Ok = false, Error = "No character" }
	end
	local target
	if where == "Garage" then
		local plot = Workshop.GetPlot(player)
		target = plot and plot.Floor.CFrame * CFrame.new(0, 5, -20)
	elseif where == "Expo" then
		local cap = workspace.AutonomaWorld.Capitals:FindFirstChild(data.Nation)
		target = cap and cap.ExpoHall.Floor.CFrame * CFrame.new(0, 5, -25)
	elseif Config.Focuses[where] then
		local c = Workshop.ContinentOf(data.Nation)
		local range = TestRange.GetRange(c.Id, Config.Focuses[where].Range)
		target = range and range.Start.CFrame * CFrame.new(0, 5, 18)
	end
	if not target then
		return { Ok = false, Error = "Unknown destination" }
	end
	char:PivotTo(target)
	return { Ok = true }
end)

---------------------------------------------------------------- Proximity prompts in capitals
for _, cap in ipairs(workspace.AutonomaWorld.Capitals:GetChildren()) do
	for _, prompt in ipairs(cap:GetDescendants()) do
		if prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function(player)
				Remotes.OpenUI:FireClient(player, prompt.Name)
			end)
		end
	end
end

---------------------------------------------------------------- Join / leave
local function onPlayerAdded(player)
	joinedAt[player] = os.clock()
	local data = PlayerData.Load(player)
	if not data or not player.Parent then
		return
	end
	local nation = Economy.AssignNation(player, data)
	player.Team = Teams:FindFirstChild(nation)
	Monetization.PlayerAdded(player)
	Workshop.ClaimPlot(player, nation)
	Economy.DailyLogin(player, data)

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local rank = Instance.new("StringValue")
	rank.Name = "Rank"
	rank.Value = PlayerData.Rank(data).Name
	rank.Parent = ls
	local inf = Instance.new("IntValue")
	inf.Name = "Influence"
	inf.Value = data.Influence
	inf.Parent = ls
	ls.Parent = player
	PlayerData.Changed.Event:Connect(function(p, d)
		if p == player then
			rank.Value = PlayerData.Rank(d).Name
			inf.Value = d.Influence
		end
	end)

	player.CharacterAdded:Connect(function(char)
		task.wait(0.2)
		local plot = Workshop.GetPlot(player)
		if plot and #data.Designs == 0 then
			char:PivotTo(plot.Floor.CFrame * CFrame.new(0, 5, -20))
		end
	end)
	if player.Character == nil then
		player:LoadCharacter()
	end
	Remotes.Data:FireClient(player, PlayerData.Public(data))
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end
Players.PlayerRemoving:Connect(function(player)
	PlayerData.Release(player)
	joinedAt[player] = nil
end)
