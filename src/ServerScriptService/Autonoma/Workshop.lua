-- Workshop: garage plots, ARC drafts, fabrication into build bays, scrapping.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ARC = require(Shared:WaitForChild("ARC"))
local UnitBuilder = require(Shared:WaitForChild("UnitBuilder"))
local GarageTiers = require(script.Parent:WaitForChild("GarageTiers"))

local Workshop = {}
local ctx
local drafts = {} -- player -> { Prompt, Analysis, Parts, Eval, Lines, Name, Passes }
local plots = {} -- player -> plot Model
local bayUnits = {} -- plot -> { [bayIndex] = model }
local plotTier = {} -- player -> current garage tier (1 Garage, 2 Workshop, 3 Factory)
local MAX_DESIGNS = 40
local ANIMATION_SECONDS = 9.5

local function continentOf(nation)
	for _, c in ipairs(Config.Continents) do
		for _, n in ipairs(c.Nations) do
			if n == nation then
				return c
			end
		end
	end
	return Config.Continents[1]
end
Workshop.ContinentOf = continentOf

function Workshop.GetPlot(player)
	return plots[player]
end

---------------------------------------------------------------- Plots
function Workshop.ClaimPlot(player, nation)
	local world = workspace:WaitForChild("AutonomaWorld")
	local cap = world.Capitals:FindFirstChild(nation)
	if not cap then
		return nil
	end
	for _, plot in ipairs(cap.Plots:GetChildren()) do
		if plot:GetAttribute("Owner") == 0 then
			plot:SetAttribute("Owner", player.UserId)
			local gui = plot.Sign:FindFirstChildOfClass("SurfaceGui")
			if gui then
				gui.TextLabel.Text = string.upper(player.DisplayName) .. "'S GARAGE"
			end
			plots[player] = plot
			bayUnits[plot] = {}
			-- the garage starts at the tier the player has already earned (no animation on join)
			local data = ctx.PlayerData.Get(player)
			plotTier[player] = data and GarageTiers.ForRank(ctx.PlayerData.RankIndex(data)) or 1
			GarageTiers.Apply(plot, plotTier[player])
			Workshop.RefreshBays(player)
			return plot
		end
	end
	return nil -- capital full: player still plays, builds appear at the capital spawn
end

function Workshop.ReleasePlot(player)
	local plot = plots[player]
	if plot then
		plot:SetAttribute("Owner", 0)
		local gui = plot.Sign:FindFirstChildOfClass("SurfaceGui")
		if gui then
			gui.TextLabel.Text = "FREE GARAGE"
		end
		for _, m in pairs(bayUnits[plot] or {}) do
			if m then
				m:Destroy()
			end
		end
		bayUnits[plot] = nil
		GarageTiers.Apply(plot, 1)
		for b = 1, 6 do
			local bay = plot:FindFirstChild("Bay" .. b)
			if bay then
				bay:SetAttribute("Busy", false)
				bay:SetAttribute("Locked", b > 1)
				bay.Color = Color3.fromRGB(36, 39, 44)
				for e = 1, 4 do
					local line = plot:FindFirstChild("Bay" .. b .. "Line" .. e)
					if line then
						line.Color = Color3.fromRGB(51, 54, 58)
						line.Material = Enum.Material.SmoothPlastic
					end
				end
			end
		end
	end
	plots[player] = nil
	plotTier[player] = nil
	drafts[player] = nil
end

-- Grow the player's garage to a new tier. Clients play UpgradeFX; the server swaps the geometry
-- 0.6 s in, while the old building is already flying apart on screen.
function Workshop.UpgradeGarage(player, toTier)
	local plot = plots[player]
	local from = plotTier[player] or 1
	if not plot or toTier == from then
		return false
	end
	plotTier[player] = toTier
	if toTier < from then -- only used by the Studio test hook: reset without animation
		GarageTiers.Apply(plot, toTier)
		return true
	end
	ctx.Remotes.UpgradeFX:FireAllClients({ Owner = player.UserId, Plot = plot, From = from, To = toTier,
		Name = GarageTiers.Names[toTier], Unlocks = GarageTiers.Unlocks[toTier] })
	task.delay(0.6, function()
		if plots[player] == plot then
			GarageTiers.Apply(plot, toTier)
		end
	end)
	return true
end

function Workshop.BayCount(player)
	local data = ctx.PlayerData.Get(player)
	local n = ctx.PlayerData.Rank(data).Bays
	if ctx.Monetization.Has(player, "SecondBay") then
		n = n + 1
	end
	return math.min(n, 6)
end

function Workshop.RefreshBays(player)
	local plot = plots[player]
	if not plot then
		return
	end
	local n = Workshop.BayCount(player)
	for b = 1, 6 do
		local bay = plot:FindFirstChild("Bay" .. b)
		if bay then
			bay:SetAttribute("Locked", b > n)
			-- dark pads; open bays get an amber light outline, locked bays a plain grey one
			bay.Transparency = 0
			bay.Color = b > n and Color3.fromRGB(30, 33, 37) or Color3.fromRGB(40, 44, 50)
			for e = 1, 4 do
				local line = plot:FindFirstChild("Bay" .. b .. "Line" .. e)
				if line then
					line.Color = b > n and Color3.fromRGB(70, 76, 84) or Color3.fromRGB(242, 162, 58)
					line.Material = b > n and Enum.Material.SmoothPlastic or Enum.Material.Neon
				end
			end
		end
	end
end

local function pickBay(player)
	local plot = plots[player]
	if not plot then
		return nil, nil
	end
	local n = Workshop.BayCount(player)
	local oldestIdx, oldestT = nil, math.huge
	for b = 1, n do
		local bay = plot["Bay" .. b]
		if not bay:GetAttribute("Busy") then
			local unit = bayUnits[plot][b]
			if not unit then
				return b, bay
			end
			local t = unit:GetAttribute("Built") or 0
			if t < oldestT then
				oldestIdx, oldestT = b, t
			end
		end
	end
	if oldestIdx then
		return oldestIdx, plot["Bay" .. oldestIdx]
	end
	return nil, nil
end

---------------------------------------------------------------- ARC
local function llmWeights(prompt, focus)
	if not Config.ARC_LLM.Enabled then
		return nil
	end
	local okPost, res = pcall(function()
		return HttpService:PostAsync(Config.ARC_LLM.Url, HttpService:JSONEncode({ prompt = prompt, focus = focus }),
			Enum.HttpContentType.ApplicationJson)
	end)
	if not okPost then
		return nil
	end
	local okDecode, decoded = pcall(function()
		return HttpService:JSONDecode(res)
	end)
	if okDecode and type(decoded) == "table" and type(decoded.weights) == "table" then
		return decoded.weights
	end
	return nil
end

local function bonusesFor(player, data, promptScore)
	local c = continentOf(data.Nation)
	local buildMult = 1
	if c.Bonus.Stat == "BuildSpeed" then
		buildMult = buildMult / c.Bonus.Mult
	end
	if ctx.Monetization.Has(player, "FastFab") then
		buildMult = buildMult * 0.5
	end
	return { PromptScore = promptScore, NationBonus = c.Bonus, BuildSpeedMult = buildMult }
end

local function refinePasses(player)
	return 1 + (ctx.Monetization.Has(player, "ArcPro") and 2 or 0) + (ctx.PlayerData.RankIndex(ctx.PlayerData.Get(player)) >= 4 and 1 or 0)
end

-- prompt: text; focus: which focus; refine: optional follow-up text to adjust the last draft
function Workshop.Draft(player, prompt, focus, refine)
	local data = ctx.PlayerData.Get(player)
	if not data then
		return { Ok = false, Error = "Data not loaded" }
	end
	if type(prompt) ~= "string" or #prompt > 300 then
		return { Ok = false, Error = "Prompt must be under 300 characters" }
	end
	if not table.find(data.Focuses, focus) then
		return { Ok = false, Error = "You haven't unlocked that focus yet" }
	end
	local passes = 0
	local prev = drafts[player]
	if type(refine) == "string" and refine ~= "" and prev and prev.Focus == focus then
		if prev.Passes >= refinePasses(player) then
			return { Ok = false, Error = "No refinement passes left for this design (ARC Pro adds more)" }
		end
		prompt = prev.Prompt .. ". " .. string.sub(refine, 1, 150)
		passes = prev.Passes + 1
	end

	local analysis = ARC.Analyze(prompt)
	local extra = llmWeights(prompt, focus)
	if extra then
		for stat, w in pairs(extra) do
			if analysis.Weights[stat] and type(w) == "number" then
				analysis.Weights[stat] = analysis.Weights[stat] + math.clamp(w, -2, 3)
			end
		end
	end
	local maxTier = ctx.PlayerData.Rank(data).MaxTier
	local budget = analysis.Budget and math.min(analysis.Budget, data.Credits) or data.Credits
	local parts = ARC.Draft(analysis, focus, maxTier, budget)
	local eval = ARC.Evaluate(parts, focus, bonusesFor(player, data, analysis.Score))
	local lines = ARC.Explain(analysis, eval, focus)
	local name = ARC.Name(os.clock() * 1000 + player.UserId)
	drafts[player] = { Prompt = prompt, Analysis = analysis, Parts = parts, Eval = eval, Lines = lines, Name = name,
		Focus = focus, Passes = passes }

	local partNames = {}
	for _, slot in ipairs(Config.Slots) do
		local p = Config.PartsById[parts[slot] or ""]
		table.insert(partNames, { Slot = slot, Name = p and p.Name or "-", Tier = p and p.Tier or 0 })
	end
	return { Ok = true, Name = name, Focus = focus, Score = analysis.Score, Signals = analysis.Signals, Notes = analysis.Notes,
		Parts = partNames, PartIds = parts, Eval = eval, Lines = lines, PassesLeft = refinePasses(player) - passes }
end

---------------------------------------------------------------- Fabrication
function Workshop.PlaceUnit(player, design, bayIndex)
	local plot = plots[player]
	if not plot then
		return
	end
	local bay = plot:FindFirstChild("Bay" .. bayIndex)
	if not bay then
		return
	end
	local old = bayUnits[plot][bayIndex]
	if old then
		old:Destroy()
	end
	local model = UnitBuilder.Build(design.Parts, design.Focus, bay.CFrame * CFrame.new(0, 3, 0))
	model.Name = design.Name
	model:SetAttribute("DesignId", design.Id)
	model:SetAttribute("Owner", player.UserId)
	model:SetAttribute("Built", os.time())
	model.Parent = plot
	bayUnits[plot][bayIndex] = model
end

function Workshop.Build(player)
	local data = ctx.PlayerData.Get(player)
	local d = drafts[player]
	if not data or not d then
		return { Ok = false, Error = "Ask ARC for a design first" }
	end
	if #data.Designs >= MAX_DESIGNS then
		return { Ok = false, Error = "Design library full (40). Scrap an old design first." }
	end
	if data.Credits < d.Eval.Cost then
		return { Ok = false, Error = "Not enough credits (" .. d.Eval.Cost .. " needed)" }
	end
	local bayIndex, bay = pickBay(player)
	if not bayIndex then
		return { Ok = false, Error = "All build bays are busy" }
	end
	data.Credits = data.Credits - d.Eval.Cost
	local design = {
		Id = data.NextDesignId,
		Name = d.Name,
		Focus = d.Focus,
		Parts = d.Parts,
		PromptScore = d.Analysis.Score,
		Eval = d.Eval,
		ReadyAt = os.time() + d.Eval.BuildTime,
		Created = os.time(),
		Tests = {},
	}
	data.NextDesignId = data.NextDesignId + 1
	table.insert(data.Designs, design)
	drafts[player] = nil

	-- prompt mastery
	local xp = math.floor(d.Analysis.Score / 4)
	ctx.PlayerData.Add(player, { PromptXP = xp, RP = 5 })
	ctx.Economy.Progress(player, "build", 1)
	if d.Analysis.Score >= 80 then
		ctx.Economy.Progress(player, "prompt80", 1)
	end

	bay:SetAttribute("Busy", true)
	ctx.Remotes.BuildFX:FireAllClients({
		Owner = player.UserId,
		Parts = design.Parts,
		Focus = design.Focus,
		Rarity = design.Eval.Rarity,
		Name = design.Name,
		CFrame = bay.CFrame * CFrame.new(0, 3, 0),
		Overall = design.Eval.Overall,
		Stats = design.Eval.Stats,
		Score = design.PromptScore,
	})
	task.delay(ANIMATION_SECONDS, function()
		if player.Parent then
			Workshop.PlaceUnit(player, design, bayIndex)
		end
		bay:SetAttribute("Busy", false)
	end)
	ctx.PlayerData.Touch(player)
	return { Ok = true, Design = design }
end

function Workshop.FindDesign(data, designId)
	for i, d in ipairs(data.Designs) do
		if d.Id == designId then
			return d, i
		end
	end
	return nil, nil
end

function Workshop.Scrap(player, designId)
	local data = ctx.PlayerData.Get(player)
	local d, i = Workshop.FindDesign(data, designId)
	if not d then
		return { Ok = false, Error = "Design not found" }
	end
	table.remove(data.Designs, i)
	local refund = d.LicensedFrom and 0 or math.floor(d.Eval.Cost * 0.3)
	ctx.PlayerData.Add(player, { Credits = refund })
	return { Ok = true, Refund = refund }
end

function Workshop.Init(context)
	ctx = context
	Players.PlayerRemoving:Connect(Workshop.ReleasePlot)
	-- rank changes come through PlayerData.Changed; upgrade the garage when a new tier is reached
	ctx.PlayerData.Changed.Event:Connect(function(player, data)
		if not plots[player] or not data then
			return
		end
		local tier = GarageTiers.ForRank(ctx.PlayerData.RankIndex(data))
		if tier > (plotTier[player] or 1) then
			Workshop.UpgradeGarage(player, tier)
		end
	end)
	-- Studio-only test hook (never exists on live servers):
	-- client command bar: game.ReplicatedStorage.DevUpgradeGarage:InvokeServer(2)
	if game:GetService("RunService"):IsStudio() then
		local hook = Instance.new("RemoteFunction")
		hook.Name = "DevUpgradeGarage"
		hook.OnServerInvoke = function(player, tier)
			return Workshop.UpgradeGarage(player, math.clamp(tonumber(tier) or 2, 1, 3))
		end
		hook.Parent = ReplicatedStorage
	end
end

return Workshop
