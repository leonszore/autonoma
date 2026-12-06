-- Economy: expos and investor deals, contracts, daily missions, login streak,
-- nation influence (cross-server), blueprint licensing between players.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UnitBuilder = require(Shared:WaitForChild("UnitBuilder"))

local Economy = {}
local ctx

local exhibits = {} -- nation -> { {Player, Design, Booth, Model} }
Economy.NextExpoAt = 0

local function seasonId()
	return math.floor(os.time() / (Config.SeasonLengthDays * 86400))
end
Economy.SeasonId = seasonId

---------------------------------------------------------------- Nation influence
local nationStore, royaltyStore
pcall(function()
	nationStore = DataStoreService:GetDataStore("AutonomaNations")
	royaltyStore = DataStoreService:GetDataStore("AutonomaRoyalties")
end)
local influenceCache = {} -- nation -> number
local pendingInfluence = {} -- nation -> number not yet written
local contribCache = {} -- nation -> { {UserId, Name, Value} }

function Economy.AddInfluence(player, amount)
	local data = ctx.PlayerData.Get(player)
	if not data or not data.Nation then
		return
	end
	ctx.PlayerData.Add(player, { Influence = amount })
	pendingInfluence[data.Nation] = (pendingInfluence[data.Nation] or 0) + amount
	influenceCache[data.Nation] = (influenceCache[data.Nation] or 0) + amount
end

local function flushInfluence()
	local s = seasonId()
	for nation, amount in pairs(pendingInfluence) do
		pendingInfluence[nation] = nil
		if nationStore then
			pcall(function()
				nationStore:IncrementAsync("S" .. s .. "_" .. nation, amount)
			end)
		end
	end
	for _, c in ipairs(Config.Continents) do
		for _, n in ipairs(c.Nations) do
			if nationStore then
				local okGet, v = pcall(function()
					return nationStore:GetAsync("S" .. s .. "_" .. n)
				end)
				if okGet then
					influenceCache[n] = v or 0
				end
			end
			task.wait(0.2)
		end
	end
	-- contributors from this server (per nation)
	for _, c in ipairs(Config.Continents) do
		for _, n in ipairs(c.Nations) do
			local list = {}
			for _, p in ipairs(Players:GetPlayers()) do
				local d = ctx.PlayerData.Get(p)
				if d and d.Nation == n then
					table.insert(list, { UserId = p.UserId, Name = p.DisplayName, Value = d.Influence })
				end
			end
			table.sort(list, function(a, b)
				return a.Value > b.Value
			end)
			contribCache[n] = list
		end
	end
end

function Economy.NationReport(player)
	local data = ctx.PlayerData.Get(player)
	local rows = {}
	for _, c in ipairs(Config.Continents) do
		for _, n in ipairs(c.Nations) do
			table.insert(rows, { Nation = n, Continent = c.Id, Influence = influenceCache[n] or 0 })
		end
	end
	table.sort(rows, function(a, b)
		return a.Influence > b.Influence
	end)
	local secondsLeft = (seasonId() + 1) * Config.SeasonLengthDays * 86400 - os.time()
	return { Season = seasonId(), SecondsLeft = secondsLeft, Nations = rows,
		Contributors = contribCache[data and data.Nation or ""] or {}, MyNation = data and data.Nation,
		NextExpo = math.max(0, Economy.NextExpoAt - os.time()) }
end

---------------------------------------------------------------- Nation assignment
function Economy.AssignNation(player, data)
	if data.Nation then
		return data.Nation
	end
	local counts = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local d = ctx.PlayerData.Get(p)
		if d and d.Nation then
			counts[d.Nation] = (counts[d.Nation] or 0) + 1
		end
	end
	local best, bestN = nil, math.huge
	for _, c in ipairs(Config.Continents) do
		for _, n in ipairs(c.Nations) do
			local k = (counts[n] or 0) + Random.new():NextNumber() * 0.5
			if k < bestN then
				best, bestN = n, k
			end
		end
	end
	data.Nation = best
	return best
end

---------------------------------------------------------------- Missions + streak
local MISSION_POOL = {
	{ Key = "build", Goal = 2, Text = "Build 2 designs", Credits = 400, RP = 20 },
	{ Key = "test", Goal = 1, Text = "Pass a test range run", Credits = 500, RP = 30 },
	{ Key = "exhibit", Goal = 1, Text = "Exhibit a design at an expo", Credits = 400, RP = 20 },
	{ Key = "prompt80", Goal = 1, Text = "Get a Prompt Score of 80+", Credits = 600, RP = 40 },
	{ Key = "contract", Goal = 1, Text = "Deliver a contract", Credits = 800, RP = 40 },
	{ Key = "build", Goal = 4, Text = "Build 4 designs", Credits = 900, RP = 50 },
}

function Economy.DailyLogin(player, data)
	local today = math.floor(os.time() / 86400)
	if data.LastLoginDay ~= today then
		data.Streak = (data.LastLoginDay == today - 1) and (data.Streak + 1) or 1
		data.LastLoginDay = today
		local reward = 200 * math.min(data.Streak, 7)
		data.Credits = data.Credits + reward
		ctx.Toast(player, "Day " .. data.Streak .. " streak: +" .. reward .. " credits")
	end
	if data.MissionDay ~= today then
		data.MissionDay = today
		data.Missions = {}
		local rng = Random.new(today + player.UserId)
		local used = {}
		while #data.Missions < 3 do
			local i = rng:NextInteger(1, #MISSION_POOL)
			if not used[i] then
				used[i] = true
				local m = MISSION_POOL[i]
				table.insert(data.Missions, { Key = m.Key, Goal = m.Goal, Text = m.Text, Credits = m.Credits, RP = m.RP, Progress = 0, Claimed = false })
			end
		end
	end
	-- collect royalties earned while away
	if royaltyStore then
		local got = 0
		pcall(function()
			royaltyStore:UpdateAsync("r_" .. player.UserId, function(v)
				got = v or 0
				return 0
			end)
		end)
		if got > 0 then
			data.Credits = data.Credits + got
			ctx.Toast(player, "License royalties while you were away: +" .. got .. " credits")
		end
	end
end

function Economy.Progress(player, key, amount)
	local data = ctx.PlayerData.Get(player)
	if not data then
		return
	end
	for _, m in ipairs(data.Missions) do
		if m.Key == key and not m.Claimed then
			m.Progress = math.min(m.Goal, m.Progress + amount)
		end
	end
end

function Economy.ClaimMission(player, index)
	local data = ctx.PlayerData.Get(player)
	local m = data and data.Missions[index]
	if not m or m.Claimed or m.Progress < m.Goal then
		return { Ok = false, Error = "Not complete yet" }
	end
	m.Claimed = true
	ctx.PlayerData.Add(player, { Credits = m.Credits, RP = m.RP, Rep = 15 })
	return { Ok = true }
end

---------------------------------------------------------------- Contracts
local CONTRACT_CLIENTS = { "Halvorn Dynamics", "Skyline Vector", "Orca Deepworks", "Ferrum Robotics", "Stratos Launch Co.", "Nation Council" }

local function makeContract(data, rng)
	local focus = data.Focuses[rng:NextInteger(1, #data.Focuses)]
	local rankIdx = ctx.PlayerData.RankIndex(data)
	local stat = Config.Stats[rng:NextInteger(1, #Config.Stats)]
	local min = math.clamp(20 + rankIdx * 8 + rng:NextInteger(-5, 10), 15, 90)
	local units = rng:NextInteger(2, 3 + rankIdx)
	local reward = math.floor((min * 18 + units * 120) * (1 + rankIdx * 0.35))
	return {
		Id = HttpService:GenerateGUID(false),
		Client = CONTRACT_CLIENTS[rng:NextInteger(1, #CONTRACT_CLIENTS)],
		Focus = focus, Stat = stat, Min = min, Units = units,
		Reward = reward, Rep = 20 + rankIdx * 15, Influence = 10 + rankIdx * 5,
		Expires = os.time() + 3 * 3600,
	}
end

function Economy.RefreshContracts(player)
	local data = ctx.PlayerData.Get(player)
	if not data or #data.Focuses == 0 then
		return {}
	end
	local now = os.time()
	local kept = {}
	for _, c in ipairs(data.Contracts) do
		if c.Expires > now then
			table.insert(kept, c)
		end
	end
	data.Contracts = kept
	local rng = Random.new()
	while #data.Contracts < 3 do
		table.insert(data.Contracts, makeContract(data, rng))
	end
	ctx.PlayerData.Touch(player)
	return data.Contracts
end

function Economy.Deliver(player, contractId, designId)
	local data = ctx.PlayerData.Get(player)
	local contract, ci = nil, nil
	for i, c in ipairs(data.Contracts) do
		if c.Id == contractId then
			contract, ci = c, i
		end
	end
	local design = ctx.Workshop.FindDesign(data, designId)
	if not contract or not design then
		return { Ok = false, Error = "Pick a contract and a design" }
	end
	if design.Focus ~= contract.Focus then
		return { Ok = false, Error = "This contract needs a " .. Config.Focuses[contract.Focus].Display .. " design" }
	end
	if (design.Eval.Stats[contract.Stat] or 0) < contract.Min then
		return { Ok = false, Error = contract.Stat .. " must be at least " .. contract.Min }
	end
	if os.time() < (design.ReadyAt or 0) then
		return { Ok = false, Error = "Design still calibrating" }
	end
	local production = math.floor(design.Eval.Cost * 0.35 * contract.Units)
	if data.Credits < production then
		return { Ok = false, Error = "Production costs " .. production .. " credits" }
	end
	table.remove(data.Contracts, ci)
	data.Credits = data.Credits - production
	local payout = contract.Reward
	if design.LicensedFrom then
		local royalty = math.floor(payout * (design.RoyaltyPct or 10) / 100)
		payout = payout - royalty
		local owner = Players:GetPlayerByUserId(design.LicensedFrom)
		if owner and ctx.PlayerData.Get(owner) then
			ctx.PlayerData.Add(owner, { Credits = royalty })
			ctx.Toast(owner, player.DisplayName .. " delivered your licensed " .. design.Name .. ": +" .. royalty .. " royalty")
		elseif royaltyStore then
			pcall(function()
				royaltyStore:IncrementAsync("r_" .. design.LicensedFrom, royalty)
			end)
		end
	end
	ctx.PlayerData.Add(player, { Credits = payout, Rep = contract.Rep })
	Economy.AddInfluence(player, contract.Influence)
	Economy.Progress(player, "contract", 1)
	return { Ok = true, Payout = payout, Production = production }
end

---------------------------------------------------------------- Licensing
local offers = {} -- offerId -> offer

function Economy.OfferLicense(player, targetUserId, designId, pct)
	local data = ctx.PlayerData.Get(player)
	local target = Players:GetPlayerByUserId(tonumber(targetUserId) or 0)
	local tdata = target and ctx.PlayerData.Get(target)
	local design = data and ctx.Workshop.FindDesign(data, designId)
	if not design or not tdata or target == player then
		return { Ok = false, Error = "Pick an online player and one of your designs" }
	end
	if design.LicensedFrom then
		return { Ok = false, Error = "You can't re-license a licensed design" }
	end
	local sameNation = tdata.Nation == data.Nation
	local sameContinent = ctx.Workshop.ContinentOf(tdata.Nation).Id == ctx.Workshop.ContinentOf(data.Nation).Id
	if not sameNation and not (sameContinent and ctx.PlayerData.RankIndex(data) >= 5) then
		return { Ok = false, Error = "Deals: same nation, or same continent from Prime Contractor rank" }
	end
	pct = math.clamp(math.floor(tonumber(pct) or 10), 5, 30)
	local id = HttpService:GenerateGUID(false)
	offers[id] = { From = player, To = target, Design = design, Pct = pct, Expires = os.time() + 60 }
	ctx.Remotes.LicenseOffer:FireClient(target, { OfferId = id, From = player.DisplayName, Name = design.Name,
		Focus = design.Focus, Overall = design.Eval.Overall, Rarity = design.Eval.Rarity, Pct = pct })
	return { Ok = true }
end

function Economy.RespondLicense(player, offerId, accept)
	local o = offers[offerId]
	offers[offerId] = nil
	if not o or o.To ~= player or os.time() > o.Expires then
		return { Ok = false, Error = "Offer expired" }
	end
	if not accept then
		ctx.Toast(o.From, player.DisplayName .. " declined your license offer")
		return { Ok = true }
	end
	local data = ctx.PlayerData.Get(player)
	if #data.Designs >= 40 then
		return { Ok = false, Error = "Your design library is full" }
	end
	local copy = HttpService:JSONDecode(HttpService:JSONEncode(o.Design))
	copy.Id = data.NextDesignId
	data.NextDesignId = data.NextDesignId + 1
	copy.LicensedFrom = o.From.UserId
	copy.RoyaltyPct = o.Pct
	copy.Name = copy.Name .. " (lic.)"
	copy.Tests = {}
	table.insert(data.Designs, copy)
	ctx.PlayerData.Touch(player)
	ctx.Toast(o.From, player.DisplayName .. " licensed " .. o.Design.Name .. " at " .. o.Pct .. "% royalty")
	ctx.PlayerData.Add(o.From, { Rep = 25 })
	return { Ok = true }
end

---------------------------------------------------------------- Expo
function Economy.Exhibit(player, designId)
	local data = ctx.PlayerData.Get(player)
	local design = data and ctx.Workshop.FindDesign(data, designId)
	if not design then
		return { Ok = false, Error = "Design not found" }
	end
	exhibits[data.Nation] = exhibits[data.Nation] or {}
	local list = exhibits[data.Nation]
	local mine = 0
	for _, e in ipairs(list) do
		if e.Player == player then
			mine = mine + 1
			if e.Design.Id == designId then
				return { Ok = false, Error = "Already on display" }
			end
		end
	end
	if mine >= 2 then
		return { Ok = false, Error = "Max 2 designs per expo" }
	end
	local cap = workspace.AutonomaWorld.Capitals:FindFirstChild(data.Nation)
	local booth = nil
	for _, b in ipairs(cap.ExpoHall:GetChildren()) do
		if b.Name:sub(1, 5) == "Booth" and b:GetAttribute("Owner") == 0 then
			booth = b
			break
		end
	end
	if not booth then
		return { Ok = false, Error = "All booths are taken for this expo" }
	end
	booth:SetAttribute("Owner", player.UserId)
	local model = UnitBuilder.Build(design.Parts, design.Focus, booth.CFrame * CFrame.new(0, 4, 0))
	model.Name = "Exhibit"
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 50)
	bb.StudsOffset = Vector3.new(0, 7, 0)
	bb.Adornee = booth
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Text = design.Name .. "\n" .. design.Eval.Rarity .. " · by " .. player.DisplayName
	t.Parent = bb
	bb.Parent = model
	model.Parent = cap.ExpoHall
	table.insert(list, { Player = player, Design = design, Booth = booth, Model = model })
	Economy.Progress(player, "exhibit", 1)
	return { Ok = true, NextExpo = Economy.NextExpoAt - os.time() }
end

local function noveltyScore(design, all)
	local same = 0
	for _, e in ipairs(all) do
		if e.Design ~= design and e.Design.Parts.Chassis == design.Parts.Chassis and e.Design.Parts.Brain == design.Parts.Brain then
			same = same + 1
		end
	end
	return math.max(0, 15 - same * 5)
end

function Economy.RunExpo()
	Economy.NextExpoAt = os.time() + (RunService:IsStudio() and 180 or Config.ExpoIntervalSeconds)
	for nation, list in pairs(exhibits) do
		local scored = {}
		for _, e in ipairs(list) do
			if e.Player.Parent then
				local best, bestInv = -1, nil
				for _, inv in ipairs(Config.Investors) do
					local s = 0
					for _, stat in ipairs(inv.Likes) do
						s = s + (e.Design.Eval.Stats[stat] or 0)
					end
					if inv.Focus == e.Design.Focus then
						s = s * 1.25
					end
					if s > best then
						best, bestInv = s, inv
					end
				end
				local passes = 0
				for _, r in pairs(e.Design.Tests) do
					if r == "PASS" then
						passes = passes + 1
					end
				end
				local score = e.Design.Eval.Overall + best * 0.3 + passes * 6 + noveltyScore(e.Design, list) + (e.Design.PromptScore or 0) * 0.1
				if e.Spotlight then
					score = score + 5
				end
				table.insert(scored, { E = e, Score = score, Investor = bestInv })
			end
		end
		table.sort(scored, function(a, b)
			return a.Score > b.Score
		end)
		local results = {}
		for place, s in ipairs(scored) do
			local p = s.E.Player
			local data = ctx.PlayerData.Get(p)
			local rankIdx = data and ctx.PlayerData.RankIndex(data) or 1
			local mult = rankIdx >= 3 and 1 or 0.5
			local reward
			if place <= 3 then
				reward = { Credits = math.floor((600 + s.E.Design.Eval.Overall * 25) * mult / place), Rep = math.floor(({ 80, 50, 30 })[place] * (rankIdx >= 3 and 1 or 0.7)), RP = 25 }
				Economy.AddInfluence(p, ({ 40, 25, 15 })[place])
				if data and place == 1 and rankIdx >= 3 then
					table.insert(data.Contracts, 1, {
						Id = HttpService:GenerateGUID(false), Client = s.Investor.Name, Focus = s.E.Design.Focus,
						Stat = s.Investor.Likes[1], Min = math.max(15, (s.E.Design.Eval.Stats[s.Investor.Likes[1]] or 20) - 5),
						Units = 5, Reward = 6000 + rankIdx * 1500, Rep = 150, Influence = 60, Expires = os.time() + 24 * 3600,
					})
				end
			else
				reward = { Credits = 100, Rep = 15, RP = 10 }
			end
			ctx.PlayerData.Add(p, reward)
			table.insert(results, { Place = place, Player = p.DisplayName, Design = s.E.Design.Name, Investor = s.Investor.Name,
				Credits = reward.Credits })
		end
		for _, p in ipairs(Players:GetPlayers()) do
			local d = ctx.PlayerData.Get(p)
			if d and d.Nation == nation and #results > 0 then
				ctx.Remotes.ExpoResult:FireClient(p, { Nation = nation, Results = results })
			end
		end
		for _, e in ipairs(list) do
			if e.Model then
				e.Model:Destroy()
			end
			e.Booth:SetAttribute("Owner", 0)
		end
	end
	exhibits = {}
end

function Economy.Spotlight(player)
	local data = ctx.PlayerData.Get(player)
	for _, e in ipairs(exhibits[data.Nation] or {}) do
		if e.Player == player then
			e.Spotlight = true
		end
	end
end

function Economy.Init(context)
	ctx = context
	Economy.NextExpoAt = os.time() + (RunService:IsStudio() and 180 or Config.ExpoIntervalSeconds)
	task.spawn(function()
		while true do
			task.wait(5)
			if os.time() >= Economy.NextExpoAt then
				local okRun, err = pcall(Economy.RunExpo)
				if not okRun then
					warn("[AUTONOMA] Expo error: " .. tostring(err))
					Economy.NextExpoAt = os.time() + 60
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			pcall(flushInfluence)
			task.wait(90)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		for _, list in pairs(exhibits) do
			for i = #list, 1, -1 do
				if list[i].Player == p then
					if list[i].Model then
						list[i].Model:Destroy()
					end
					list[i].Booth:SetAttribute("Owner", 0)
					table.remove(list, i)
				end
			end
		end
	end)
end

return Economy
