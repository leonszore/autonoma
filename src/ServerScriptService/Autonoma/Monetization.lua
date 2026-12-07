-- Robux: game passes (cached ownership) and developer products (idempotent receipts).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Monetization = {}
local ctx
local owned = {} -- player -> { PassKey = true }

function Monetization.Has(player, passKey)
	local cache = owned[player]
	return cache ~= nil and cache[passKey] == true
end

local function refresh(player)
	owned[player] = owned[player] or {}
	for key, pass in pairs(Config.GamePasses) do
		if pass.Id ~= 0 then
			local okOwn, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
			end)
			if okOwn and has then
				owned[player][key] = true
			end
		end
	end
end

local function grantPass(player, key)
	owned[player] = owned[player] or {}
	owned[player][key] = true
	local data = ctx.PlayerData.Get(player)
	if key == "StarterLab" and data and not data.StarterLabClaimed then
		data.StarterLabClaimed = true
		ctx.PlayerData.Add(player, { Credits = 5000 })
		ctx.Toast(player, "Starter Lab unlocked: +5,000 credits")
	end
	if key == "SecondBay" then
		ctx.Workshop.RefreshBays(player)
	end
end

function Monetization.PlayerAdded(player)
	refresh(player)
	if Monetization.Has(player, "StarterLab") then
		grantPass(player, "StarterLab")
	end
end

function Monetization.PromptPass(player, key)
	local pass = Config.GamePasses[key]
	if pass and pass.Id ~= 0 then
		MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		return { Ok = true }
	end
	return { Ok = false, Error = "This pass isn't set up yet (add its ID in Config)" }
end

function Monetization.PromptProduct(player, key)
	local prod = Config.Products[key]
	if prod and prod.Id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, prod.Id)
		return { Ok = true }
	end
	return { Ok = false, Error = "This product isn't set up yet (add its ID in Config)" }
end

local function productKey(id)
	for key, prod in pairs(Config.Products) do
		if prod.Id == id then
			return key, prod
		end
	end
	return nil, nil
end

local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and ctx.PlayerData.Get(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(data.Purchases, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local key, prod = productKey(receipt.ProductId)
	if not key then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if prod.Credits then
		ctx.PlayerData.Add(player, { Credits = prod.Credits })
		ctx.Toast(player, "+" .. prod.Credits .. " credits. Thanks for supporting " .. Config.GameName .. ".")
	elseif key == "ExpoSpotlight" then
		ctx.Economy.Spotlight(player)
		ctx.Toast(player, "Your booth is in the spotlight at the next expo")
	elseif key == "FinishBuild" then
		local latest = nil
		for _, d in ipairs(data.Designs) do
			if (d.ReadyAt or 0) > os.time() and (not latest or d.ReadyAt > latest.ReadyAt) then
				latest = d
			end
		end
		if latest then
			latest.ReadyAt = os.time()
			ctx.Toast(player, latest.Name .. " calibrated instantly")
		end
	end
	table.insert(data.Purchases, receipt.PurchaseId)
	while #data.Purchases > 50 do
		table.remove(data.Purchases, 1)
	end
	ctx.PlayerData.Touch(player)
	ctx.PlayerData.Save(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Monetization.Init(context)
	ctx = context
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for key, pass in pairs(Config.GamePasses) do
			if pass.Id == passId then
				grantPass(player, key)
			end
		end
		ctx.PlayerData.Touch(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		owned[p] = nil
	end)
end

return Monetization
