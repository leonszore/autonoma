-- Test ranges: spawns the real unit and flies/drives/dives it through the course.
-- Pass/fail comes from the design's stats versus the course level, with a little
-- "field conditions" luck. Failing units stop where their weak stat gave out.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UnitBuilder = require(Shared:WaitForChild("UnitBuilder"))

local TestRange = {}
local ctx
local busy = {} -- range model -> true
local running = {} -- player -> true

TestRange.Levels = {
	{ Name = "Bronze", Threshold = 25, Credits = 300, Rep = 40, RP = 20 },
	{ Name = "Silver", Threshold = 45, Credits = 800, Rep = 90, RP = 45 },
	{ Name = "Gold", Threshold = 65, Credits = 2000, Rep = 200, RP = 100 },
}

-- Which stats each range checks
TestRange.Requirements = {
	DroneCourse = { "Range", "Autonomy" },
	MissileField = { "Speed", "Autonomy" },
	RobotArena = { "Autonomy", "Durability" },
	ProvingGround = { "Durability", "Speed" },
	SubTrench = { "Stealth", "Range" },
}

local function getRange(continentId, rangeName)
	local world = workspace:FindFirstChild("AutonomaWorld")
	local folder = world and world:FindFirstChild(continentId .. "_Ranges")
	return folder and folder:FindFirstChild(rangeName)
end
TestRange.GetRange = getRange

local function waypoints(range)
	local list = {}
	for _, p in ipairs(range:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Waypoint") then
			table.insert(list, p)
		end
	end
	table.sort(list, function(a, b)
		return a:GetAttribute("Waypoint") < b:GetAttribute("Waypoint")
	end)
	local pts = {}
	for _, p in ipairs(list) do
		table.insert(pts, p.Position)
	end
	return pts
end

local function boom(pos)
	local e = Instance.new("Explosion")
	e.Position = pos
	e.BlastPressure = 0
	e.BlastRadius = 6
	e.DestroyJointRadiusPercent = 0
	e.Parent = workspace
end

-- Moves model along points; stops at `stopFraction` (1 = full course).
local function runPath(model, startCF, points, speedStat, stopFraction, flavor)
	local path = { startCF.Position }
	for _, p in ipairs(points) do
		table.insert(path, p)
	end
	local total = 0
	for i = 2, #path do
		total = total + (path[i] - path[i - 1]).Magnitude
	end
	local studsPerSecond = 25 + speedStat * 1.1
	if flavor == "Missile" then
		studsPerSecond = studsPerSecond * 2.2
	end
	local stopAt = total * stopFraction
	local traveled = 0
	local seg = 2
	local segStart = 0
	local lastPos = path[1]
	while seg <= #path and traveled < stopAt do
		local dt = RunService.Heartbeat:Wait()
		traveled = math.min(stopAt, traveled + studsPerSecond * dt)
		local a, b = path[seg - 1], path[seg]
		local segLen = (b - a).Magnitude
		while traveled - segStart > segLen and seg < #path do
			segStart = segStart + segLen
			seg = seg + 1
			a, b = path[seg - 1], path[seg]
			segLen = (b - a).Magnitude
		end
		local t = segLen > 0 and math.clamp((traveled - segStart) / segLen, 0, 1) or 1
		local pos = a:Lerp(b, t)
		if flavor == "Missile" then
			pos = pos + Vector3.new(0, math.sin(t * math.pi) * segLen * 0.25, 0)
		elseif flavor == "Drone" then
			pos = pos + Vector3.new(0, math.sin(os.clock() * 4) * 0.4, 0)
		end
		local dir = pos - lastPos
		if dir.Magnitude > 0.01 then
			model:PivotTo(CFrame.lookAt(pos, pos + dir))
		end
		lastPos = pos
		if traveled >= stopAt then
			break
		end
		if seg == #path and t >= 1 then
			break
		end
	end
	return lastPos
end

function TestRange.Run(player, designId, levelIndex)
	local data = ctx.PlayerData.Get(player)
	local design = data and ctx.Workshop.FindDesign(data, designId)
	local level = TestRange.Levels[levelIndex or 1]
	if not design or not level then
		return { Ok = false, Error = "Pick a design and a level" }
	end
	if os.time() < (design.ReadyAt or 0) then
		return { Ok = false, Error = "Still calibrating: " .. (design.ReadyAt - os.time()) .. "s left" }
	end
	if running[player] then
		return { Ok = false, Error = "You already have a test running" }
	end
	local focus = Config.Focuses[design.Focus]
	local continent = ctx.Workshop.ContinentOf(data.Nation)
	local range = getRange(continent.Id, focus.Range)
	if not range then
		return { Ok = false, Error = "Range not found" }
	end
	local private = ctx.Monetization.Has(player, "PrivateRange")
	if busy[range] and not private then
		return { Ok = false, Error = "Range busy, try again in a few seconds (Private Test Range skips the queue)" }
	end

	-- Decide outcome
	local req = TestRange.Requirements[focus.Range]
	local rng = Random.new()
	local worstRatio, failedStat = 99, nil
	local report = {}
	for _, stat in ipairs(req) do
		local value = design.Eval.Stats[stat] + rng:NextInteger(-4, 4)
		local ratio = value / level.Threshold
		table.insert(report, { Stat = stat, Value = design.Eval.Stats[stat], Needed = level.Threshold })
		if ratio < worstRatio then
			worstRatio, failedStat = ratio, stat
		end
	end
	local passed = worstRatio >= 1
	local stopFraction = passed and 1 or math.clamp(worstRatio, 0.2, 0.92)

	running[player] = true
	if not private then
		busy[range] = true
	end
	local start = range:FindFirstChild("Start")
	local laneOffset = private and CFrame.new(40, 0, 0) or CFrame.new()
	local startCF = start.CFrame * laneOffset * CFrame.new(0, 4, 0)
	local model = UnitBuilder.Build(design.Parts, design.Focus, startCF)
	model.Name = "Test_" .. design.Name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- always visible to the tester with StreamingEnabled
	model.Parent = workspace
	local view = range:FindFirstChild("Viewpoint")
	ctx.Remotes.TestFX:FireClient(player, { Model = model, View = view and view.CFrame or startCF * CFrame.new(0, 30, 60),
		Name = design.Name, Level = level.Name })

	local flavor = (design.Focus == "Missiles" and "Missile") or (design.Focus == "Drones" and "Drone") or "Ground"
	local pts = waypoints(range)
	if private then
		for i, p in ipairs(pts) do
			pts[i] = p + (start.CFrame.RightVector * 40)
		end
	end
	task.wait(1.5)
	local endPos = runPath(model, startCF, pts, design.Eval.Stats.Speed, stopFraction, flavor)
	if flavor == "Missile" or not passed then
		boom(endPos)
	end
	task.wait(1.5)
	model:Destroy()
	busy[range] = nil
	running[player] = nil

	-- Rewards
	design.Tests[focus.Range .. "_" .. level.Name] = passed and "PASS" or "FAIL"
	local key = design.Focus .. "_" .. level.Name
	local reward = { RP = 10 }
	local firstPass = false
	if passed then
		ctx.Economy.Progress(player, "test", 1)
		if not data.RangePasses[key] then
			data.RangePasses[key] = true
			firstPass = true
			reward = { Credits = level.Credits, Rep = level.Rep, RP = level.RP }
		else
			reward = { Credits = math.floor(level.Credits * 0.1), RP = math.floor(level.RP * 0.5) }
		end
	end
	ctx.PlayerData.Add(player, reward)
	local result = { Ok = true, Passed = passed, FailedStat = (not passed) and failedStat or nil, Report = report,
		Reward = reward, FirstPass = firstPass, Level = level.Name, Name = design.Name }
	ctx.Remotes.TestResult:FireClient(player, result)
	return result
end

function TestRange.Init(context)
	ctx = context
end

return TestRange
