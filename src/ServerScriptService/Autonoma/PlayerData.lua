-- Player save data with session cache, autosave and safe shutdown.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local PlayerData = {}
PlayerData.Cache = {}
PlayerData.Changed = Instance.new("BindableEvent")

local store = nil
local ok = pcall(function()
	store = DataStoreService:GetDataStore(Config.DataStoreName)
end)
if not ok then
	warn("[AUTONOMA] DataStore unavailable (enable Studio API access to save). Running without saves.")
end

local function defaults()
	return {
		Version = 1,
		Credits = Config.StartingCredits,
		RP = 0,
		Rep = 0,
		Focuses = {},
		Nation = nil,
		Designs = {},
		NextDesignId = 1,
		PromptXP = 0,
		RangePasses = {},
		Contracts = {},
		Licenses = {},
		Streak = 0,
		LastLoginDay = 0,
		Missions = {},
		MissionDay = 0,
		Purchases = {},
		Influence = 0,
		Tutorial = 0,
	}
end

local function reconcile(data, template)
	for k, v in pairs(template) do
		if data[k] == nil then
			data[k] = (type(v) == "table") and HttpService:JSONDecode(HttpService:JSONEncode(v)) or v
		end
	end
	return data
end

-- ProfileStore (session locking, recommended for launch). If the package is installed
-- at ServerStorage.Packages.ProfileStore (via Wally, see wally.toml) it is used automatically.
local ProfileStore = nil
local profileStore = nil
local profiles = {}
do
	local packages = game:GetService("ServerStorage"):FindFirstChild("Packages")
	local mod = packages and packages:FindFirstChild("ProfileStore")
	if mod then
		local okReq, lib = pcall(require, mod)
		if okReq then
			ProfileStore = lib
			profileStore = ProfileStore.New(Config.DataStoreName .. "_PS", defaults())
		end
	end
end

local function loadWithProfileStore(player)
	local profile = profileStore:StartSessionAsync("u_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		player:Kick("Your save couldn't load. Please rejoin.")
		return nil
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		PlayerData.Cache[player] = nil
		if player.Parent == Players then
			player:Kick("Your save was opened on another server. Please rejoin.")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return nil
	end
	profiles[player] = profile
	PlayerData.Cache[player] = profile.Data
	return profile.Data
end

function PlayerData.Load(player)
	if profileStore then
		return loadWithProfileStore(player)
	end
	local data = nil
	if store then
		for attempt = 1, 3 do
			local success, result = pcall(function()
				return store:GetAsync("u_" .. player.UserId)
			end)
			if success then
				data = result
				break
			end
			task.wait(attempt)
		end
	end
	data = reconcile(data or {}, defaults())
	PlayerData.Cache[player] = data
	return data
end

function PlayerData.Get(player)
	return PlayerData.Cache[player]
end

function PlayerData.Release(player)
	local profile = profiles[player]
	if profile then
		profile:EndSession()
		profiles[player] = nil
	else
		PlayerData.Save(player)
	end
	PlayerData.Cache[player] = nil
end

function PlayerData.Save(player)
	if profiles[player] then
		profiles[player]:Save()
		return
	end
	local data = PlayerData.Cache[player]
	if not data or not store then
		return
	end
	pcall(function()
		store:UpdateAsync("u_" .. player.UserId, function()
			return data
		end)
	end)
end

function PlayerData.RankIndex(data)
	local idx = 1
	for i, r in ipairs(Config.Ranks) do
		if data.Rep >= r.RepNeeded then
			idx = i
		end
	end
	return idx
end

function PlayerData.Rank(data)
	return Config.Ranks[PlayerData.RankIndex(data)]
end

-- Adds currencies and fires Changed. amounts = {Credits=, RP=, Rep=, PromptXP=, Influence=}
function PlayerData.Add(player, amounts)
	local data = PlayerData.Cache[player]
	if not data then
		return
	end
	local before = PlayerData.RankIndex(data)
	for k, v in pairs(amounts) do
		data[k] = (data[k] or 0) + v
	end
	local after = PlayerData.RankIndex(data)
	PlayerData.Changed:Fire(player, data, after > before and after or nil)
end

function PlayerData.Touch(player)
	local data = PlayerData.Cache[player]
	if data then
		PlayerData.Changed:Fire(player, data, nil)
	end
end

-- Snapshot sent to the client for the HUD and menus.
function PlayerData.Public(data)
	local rankIdx = PlayerData.RankIndex(data)
	local nextRank = Config.Ranks[rankIdx + 1]
	return {
		Credits = data.Credits,
		RP = data.RP,
		Rep = data.Rep,
		RankIndex = rankIdx,
		RankName = Config.Ranks[rankIdx].Name,
		NextRep = nextRank and nextRank.RepNeeded or nil,
		Focuses = data.Focuses,
		Nation = data.Nation,
		Designs = data.Designs,
		PromptXP = data.PromptXP,
		Contracts = data.Contracts,
		Missions = data.Missions,
		Streak = data.Streak,
		Influence = data.Influence,
		RangePasses = data.RangePasses,
		MaxTier = Config.Ranks[rankIdx].MaxTier,
		Bays = Config.Ranks[rankIdx].Bays,
	}
end

task.spawn(function()
	while true do
		task.wait(120)
		for _, p in ipairs(Players:GetPlayers()) do
			PlayerData.Save(p)
		end
	end
end)

game:BindToClose(function()
	for _, p in ipairs(Players:GetPlayers()) do
		PlayerData.Save(p)
	end
	task.wait(2)
end)

return PlayerData
