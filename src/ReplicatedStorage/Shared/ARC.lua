-- ARC: Adaptive Research Companion
-- Turns a player's prompt into a blueprint. Pure logic, used by the server
-- (authoritative) and the client (live Prompt Score preview while typing).

local Config = require(script.Parent:WaitForChild("Config"))

local ARC = {}

local ROLES = {
	recon = { "recon", "scout", "surveil", "spy", "observe", "map" },
	strike = { "strike", "attack", "assault", "hit", "destroy" },
	cargo = { "cargo", "deliver", "supply", "carry", "transport", "logistic" },
	escort = { "escort", "guard", "defend", "protect", "patrol" },
	interceptor = { "intercept", "hunter", "counter", "chase" },
	jammer = { "jam", "electronic", "disrupt", "ew" },
}

local ENVIRONMENTS = {
	mountain = { "mountain", "canyon", "highland", "cliff" },
	desert = { "desert", "sand", "dune", "hot" },
	arctic = { "arctic", "snow", "ice", "cold", "tundra", "frozen" },
	jungle = { "jungle", "forest", "rain", "river" },
	ocean = { "ocean", "sea", "water", "naval", "coast", "harbor" },
	deep = { "deep", "trench", "underwater", "abyss" },
	urban = { "city", "urban", "street", "building" },
}

-- trait -> stat weights
local TRAITS = {
	quiet = { Stealth = 2 }, stealth = { Stealth = 2 }, silent = { Stealth = 2 }, hidden = { Stealth = 1.5 },
	fast = { Speed = 2 }, quick = { Speed = 1.5 }, speed = { Speed = 2 }, agile = { Speed = 1.5 },
	["long-range"] = { Range = 2 }, range = { Range = 2 }, endurance = { Range = 2 }, battery = { Range = 1.5 },
	armored = { Durability = 2 }, armor = { Durability = 2 }, tough = { Durability = 1.5 }, durable = { Durability = 2 },
	smart = { Autonomy = 2 }, autonomous = { Autonomy = 2 }, ai = { Autonomy = 1.5 }, swarm = { Autonomy = 2 },
	heavy = { Payload = 2 }, powerful = { Payload = 1.5 }, payload = { Payload = 2 },
	cheap = { _Cheap = 1 }, affordable = { _Cheap = 1 }, ["low-cost"] = { _Cheap = 1 },
}

local CONTRADICTIONS = {
	{ "cheap", "best" }, { "cheap", "heaviest" }, { "fast", "heaviest" }, { "quiet", "loudest" },
	{ "light", "heavy" }, { "cheap", "premium" },
}

local function lower(s)
	return string.lower(s or "")
end

local function hasAny(text, words)
	for _, w in ipairs(words) do
		if string.find(text, w, 1, true) then
			return true
		end
	end
	return false
end

-- Returns analysis table: { Score, Role, Environment, Weights, Budget, Notes = {...} }
function ARC.Analyze(prompt)
	local text = " " .. lower(prompt) .. " "
	local result = { Score = 0, Weights = {}, Notes = {}, Signals = {} }
	for _, stat in ipairs(Config.Stats) do
		result.Weights[stat] = 1
	end

	-- Role
	for role, words in pairs(ROLES) do
		if hasAny(text, words) then
			result.Role = role
			break
		end
	end
	if result.Role then
		result.Score = result.Score + 20
		table.insert(result.Signals, "Role: " .. result.Role)
	else
		table.insert(result.Notes, "Tip: name a role (recon, strike, cargo, escort...)")
	end

	-- Environment
	for env, words in pairs(ENVIRONMENTS) do
		if hasAny(text, words) then
			result.Environment = env
			break
		end
	end
	if result.Environment then
		result.Score = result.Score + 20
		table.insert(result.Signals, "Environment: " .. result.Environment)
	else
		table.insert(result.Notes, "Tip: say where it operates (desert, arctic, deep ocean...)")
	end

	-- Priority ("x over y", "prioritize", "must", "focus on")
	local over1, over2 = string.match(text, "(%a+[%-]?%a*) over (%a+[%-]?%a*)")
	if over1 or hasAny(text, { "prioriti", " must ", "focus on", "most important" }) then
		result.Score = result.Score + 20
		table.insert(result.Signals, "Priority stated")
		if over1 and TRAITS[over1] then
			for stat, w in pairs(TRAITS[over1]) do
				if result.Weights[stat] then
					result.Weights[stat] = result.Weights[stat] + w
				end
			end
		end
		if over2 and TRAITS[over2] then
			for stat, w in pairs(TRAITS[over2]) do
				if result.Weights[stat] then
					result.Weights[stat] = math.max(0.3, result.Weights[stat] - w * 0.5)
				end
			end
		end
	else
		table.insert(result.Notes, "Tip: state a priority, e.g. 'stealth over speed'")
	end

	-- Numeric constraint
	local budget = string.match(text, "under (%d+)") or string.match(text, "budget (%d+)") or string.match(text, "max (%d+)")
	local anyNumber = string.match(text, "%d+")
	if anyNumber then
		result.Score = result.Score + 20
		table.insert(result.Signals, "Numeric constraint")
		if budget then
			result.Budget = tonumber(budget)
		end
	else
		table.insert(result.Notes, "Tip: add a number (budget, range, depth)")
	end

	-- Traits
	local traitCount = 0
	for word, weights in pairs(TRAITS) do
		if string.find(text, word, 1, true) then
			traitCount = traitCount + 1
			for stat, w in pairs(weights) do
				if stat == "_Cheap" then
					result.Cheap = true
				elseif result.Weights[stat] then
					result.Weights[stat] = result.Weights[stat] + w
				end
			end
		end
	end
	if traitCount >= 2 then
		result.Score = result.Score + 20
		table.insert(result.Signals, traitCount .. " traits")
	else
		table.insert(result.Notes, "Tip: describe at least two traits (quiet, armored, fast...)")
	end

	-- Contradictions
	for _, pair in ipairs(CONTRADICTIONS) do
		if string.find(text, pair[1], 1, true) and string.find(text, pair[2], 1, true) then
			result.Score = result.Score - 15
			table.insert(result.Notes, "Red Team: '" .. pair[1] .. "' and '" .. pair[2] .. "' pull against each other")
		end
	end

	-- Role/environment shape the weights too
	local roleBias = {
		recon = { Stealth = 1, Range = 1 }, strike = { Payload = 1.5, Speed = 0.5 },
		cargo = { Payload = 1, Range = 1 }, escort = { Durability = 1, Autonomy = 0.5 },
		interceptor = { Speed = 1.5, Autonomy = 0.5 }, jammer = { Stealth = 0.5, Payload = 1 },
	}
	local envBias = {
		mountain = { Autonomy = 0.5, Range = 0.5 }, desert = { Range = 1 }, arctic = { Durability = 1 },
		jungle = { Autonomy = 1 }, ocean = { Range = 0.5 }, deep = { Stealth = 1, Durability = 0.5 },
		urban = { Autonomy = 1, Stealth = 0.5 },
	}
	for _, bias in ipairs({ roleBias[result.Role or ""], envBias[result.Environment or ""] }) do
		if bias then
			for stat, w in pairs(bias) do
				result.Weights[stat] = result.Weights[stat] + w
			end
		end
	end

	result.Score = math.clamp(result.Score, 0, 100)
	return result
end

local function partAllowed(part, focus, maxTier)
	return part.Tier <= maxTier and (part.Focus == "Any" or part.Focus == focus)
end

local function partValue(part, weights, cheap)
	local v = 0
	for stat, amount in pairs(part.Stats) do
		v = v + amount * (weights[stat] or 1)
	end
	if cheap then
		v = v / math.sqrt(part.Cost)
	else
		v = v / (part.Cost ^ 0.25)
	end
	return v
end

-- Picks one part per slot for the focus within tier and (soft) budget.
function ARC.Draft(analysis, focus, maxTier, budget)
	budget = budget or analysis.Budget or math.huge
	local chosen = {}
	local remaining = budget
	for i, slot in ipairs(Config.Slots) do
		local slotsLeft = #Config.Slots - i
		local best, bestV = nil, -math.huge
		local cheapest = nil
		for _, part in ipairs(Config.Parts) do
			if part.Slot == slot and partAllowed(part, focus, maxTier) then
				if not cheapest or part.Cost < cheapest.Cost then
					cheapest = part
				end
				-- keep ~150 credits per remaining slot so the budget can finish the design
				if part.Cost <= remaining - slotsLeft * 150 then
					local v = partValue(part, analysis.Weights, analysis.Cheap)
					if v > bestV then
						best, bestV = part, v
					end
				end
			end
		end
		best = best or cheapest
		if best then
			chosen[slot] = best.Id
			remaining = remaining - best.Cost
		end
	end
	return chosen
end

-- Computes final stats, cost, build time, overall score and rarity.
-- bonuses: { PromptScore = 0..100, NationBonus = {Stat=..., Mult=...}, BuildSpeedMult = n }
function ARC.Evaluate(partIds, focus, bonuses)
	bonuses = bonuses or {}
	local stats = {}
	for _, s in ipairs(Config.Stats) do
		stats[s] = 0
	end
	local cost, build = 0, 0
	for _, slot in ipairs(Config.Slots) do
		local part = Config.PartsById[partIds[slot] or ""]
		if part then
			for s, v in pairs(part.Stats) do
				stats[s] = (stats[s] or 0) + v
			end
			cost = cost + part.Cost
			build = build + part.Build
		end
	end
	local promptMult = 1 + 0.25 * ((bonuses.PromptScore or 0) / 100)
	local nb = bonuses.NationBonus
	for _, s in ipairs(Config.Stats) do
		local v = stats[s] * promptMult
		if nb and nb.Stat == s then
			v = v * nb.Mult
		end
		stats[s] = math.clamp(math.floor(v * 1.6 + 0.5), 0, 100)
	end
	if nb and nb.Stat == "ArmorCost" and focus == "Armor" then
		cost = math.floor(cost * nb.Mult)
	end
	build = math.floor(build * (bonuses.BuildSpeedMult or 1))

	-- overall = average of top 4 stats (specialists beat generalists slightly)
	local list = {}
	for _, s in ipairs(Config.Stats) do
		table.insert(list, stats[s])
	end
	table.sort(list, function(a, b)
		return a > b
	end)
	local overall = math.floor((list[1] + list[2] + list[3] + list[4]) / 4 + 0.5)

	local rarity = Config.Rarities[1]
	for _, r in ipairs(Config.Rarities) do
		if overall >= r.Min then
			rarity = r
		end
	end
	return { Stats = stats, Cost = cost, BuildTime = math.max(5, build), Overall = overall, Rarity = rarity.Name }
end

-- The department lines ARC says about a design.
function ARC.Explain(analysis, evaluation, focus)
	local lines = {}
	local s = evaluation.Stats
	local bestStat, bestV, worstStat, worstV = nil, -1, nil, 999
	for _, k in ipairs(Config.Stats) do
		if s[k] > bestV then
			bestStat, bestV = k, s[k]
		end
		if s[k] < worstV then
			worstStat, worstV = k, s[k]
		end
	end
	table.insert(lines, "Systems: built around " .. string.lower(bestStat) .. " (" .. bestV .. ").")
	table.insert(lines, "Simulation: expected " .. (evaluation.Overall >= 45 and "PASS" or "borderline") .. " on the "
		.. Config.Focuses[focus].Display .. " range.")
	table.insert(lines, "Cost: " .. evaluation.Cost .. " credits, fabrication " .. evaluation.BuildTime .. "s.")
	table.insert(lines, "Red Team: weakest at " .. string.lower(worstStat) .. " (" .. worstV .. ").")
	if analysis.Score < 60 and analysis.Notes[1] then
		table.insert(lines, "ARC: " .. analysis.Notes[1])
	end
	return lines
end

-- Auto-generated design name, e.g. "Valkreth Wraith-7"
local NAME_A = { "Wraith", "Kestrel", "Atlas", "Nomad", "Viper", "Halo", "Orca", "Rook", "Specter", "Talon", "Mako", "Ember" }
function ARC.Name(seed)
	local rng = Random.new(seed)
	return NAME_A[rng:NextInteger(1, #NAME_A)] .. "-" .. rng:NextInteger(1, 99)
end

return ARC
