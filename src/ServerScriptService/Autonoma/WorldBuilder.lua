-- Generates the AUTONOMA world: six continents around the Abyssal Reach ocean,
-- twelve nation capitals (garage row, expo hall, contract board, command screen)
-- and five test ranges per continent.
--
-- Run once from the AUTONOMA Dev Tools plugin ("Generate World") and save the place,
-- or let the server build it on first start if workspace.AutonomaWorld is missing.

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local WorldBuilder = {}

local CONTINENT_DISTANCE = 3600
local CONTINENT_RADIUS = 1400
local LAND_TOP = 8
local PLOTS_PER_CAPITAL = 8

local function part(parent, name, size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color or Color3.fromRGB(150, 150, 150)
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in pairs(props) do
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function label(parent, text, size, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(size and size.X or 800, size and size.Y or 200)
	gui.LightInfluence = 0
	gui.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Parent = gui
	return gui
end

local function billboard(parent, text, height)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(300, 60)
	bb.StudsOffset = Vector3.new(0, height or 12, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 600
	bb.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.4
	t.Parent = bb
	return bb
end

local function continentCenter(c)
	local a = math.rad(c.Angle)
	return Vector3.new(math.cos(a) * CONTINENT_DISTANCE, 0, math.sin(a) * CONTINENT_DISTANCE)
end
WorldBuilder.ContinentCenter = continentCenter

---------------------------------------------------------------- Terrain
-- Fills a large disc with overlapping small cylinders (keeps each terrain call small
-- and gives organic coastlines).
local function fillDisc(center, radius, topY, depth, material, jitterSeed)
	local terrain = workspace.Terrain
	local step = 360
	local rng = Random.new(jitterSeed or 1)
	for x = -radius, radius, step do
		for z = -radius, radius, step do
			local d = math.sqrt(x * x + z * z)
			if d <= radius then
				local r = 260 + rng:NextNumber(0, 60)
				terrain:FillCylinder(CFrame.new(center + Vector3.new(x, topY - depth / 2, z)), depth, r, material)
			end
		end
	end
end

local function buildTerrain()
	local terrain = workspace.Terrain
	terrain:Clear()
	-- The Abyssal Reach: sea floor, then water above it
	fillDisc(Vector3.zero, Config.OceanRadius + 600, -60, 20, Enum.Material.Sand, 1)
	fillDisc(Vector3.zero, Config.OceanRadius + 600, 0, 60, Enum.Material.Water, 2)
	-- Trench: a deep channel through the middle, in 400-stud segments
	for z = -1600, 1600, 400 do
		terrain:FillBlock(CFrame.new(0, -150, z), Vector3.new(320, 180, 400), Enum.Material.Water)
		terrain:FillBlock(CFrame.new(0, -250, z), Vector3.new(360, 20, 400), Enum.Material.Basalt)
	end

	for ci, c in ipairs(Config.Continents) do
		local center = continentCenter(c)
		fillDisc(center, CONTINENT_RADIUS, LAND_TOP, 60, c.Material, 10 + ci)
		-- Hills / ridges for variety
		local rng = Random.new(#c.Id * 7919)
		for i = 1, 14 do
			local off = Vector3.new(rng:NextNumber(-900, 900), 0, rng:NextNumber(-900, 900))
			local r = rng:NextNumber(90, 220)
			local h = rng:NextNumber(30, 120)
			local mat = c.Biome == "Volcanic" and Enum.Material.Rock or (c.Biome == "Tundra" and Enum.Material.Glacier or Enum.Material.Rock)
			terrain:FillBall(center + off + Vector3.new(0, LAND_TOP - r + h, 0), r, mat)
		end
		task.wait()
	end
end

---------------------------------------------------------------- Capitals
local function buildPlot(folder, cf, index)
	local plot = Instance.new("Model")
	plot.Name = "Plot" .. index
	plot:SetAttribute("Owner", 0)
	part(plot, "Floor", Vector3.new(60, 1, 60), cf, Color3.fromRGB(70, 72, 78), Enum.Material.Concrete)
	part(plot, "BackWall", Vector3.new(60, 20, 1), cf * CFrame.new(0, 10, 30), Color3.fromRGB(90, 92, 100), Enum.Material.Metal)
	part(plot, "SideWallL", Vector3.new(1, 20, 60), cf * CFrame.new(-30, 10, 0), Color3.fromRGB(90, 92, 100), Enum.Material.Metal)
	part(plot, "SideWallR", Vector3.new(1, 20, 60), cf * CFrame.new(30, 10, 0), Color3.fromRGB(90, 92, 100), Enum.Material.Metal)
	part(plot, "Roof", Vector3.new(60, 1, 60), cf * CFrame.new(0, 20.5, 0), Color3.fromRGB(60, 60, 66), Enum.Material.Metal, { Transparency = 0.6 })
	for b = 1, 6 do
		local x = ((b - 1) % 3 - 1) * 18
		local z = b <= 3 and 8 or -12
		local bay = part(plot, "Bay" .. b, Vector3.new(12, 0.4, 12), cf * CFrame.new(x, 0.7, z), Color3.fromRGB(0, 180, 220), Enum.Material.Neon,
			{ Transparency = 0.7, CanCollide = false })
		bay:SetAttribute("Locked", b > 1)
		bay:SetAttribute("Busy", false)
	end
	local sign = part(plot, "Sign", Vector3.new(30, 6, 0.5), cf * CFrame.new(0, 24, 30), Color3.fromRGB(20, 20, 24))
	label(sign, "FREE GARAGE")
	part(plot, "Terminal", Vector3.new(4, 5, 2), cf * CFrame.new(-24, 3, 24), Color3.fromRGB(25, 25, 30), Enum.Material.Metal)
	plot.Parent = folder
	return plot
end

local function buildCapital(world, continent, nationName, cf, teamColor)
	local cap = Instance.new("Model")
	cap.Name = nationName
	cap:SetAttribute("Continent", continent.Id)

	part(cap, "Plaza", Vector3.new(420, 2, 420), cf, Color3.fromRGB(120, 124, 132), Enum.Material.Concrete)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(16, 1, 16)
	spawn.CFrame = cf * CFrame.new(0, 1.5, 0)
	spawn.Anchored = true
	spawn.Neutral = false
	spawn.TeamColor = teamColor
	spawn.BrickColor = teamColor
	spawn.Material = Enum.Material.Neon
	spawn.Duration = 0
	spawn.Parent = cap

	-- Garage Row
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = cap
	for i = 1, PLOTS_PER_CAPITAL do
		local side = i <= 4 and -1 or 1
		local idx = (i - 1) % 4
		buildPlot(plots, cf * CFrame.new(side * 140, 1.5, -150 + idx * 75) * CFrame.Angles(0, math.rad(side * -90), 0), i)
	end

	-- Expo Hall
	local expo = Instance.new("Model")
	expo.Name = "ExpoHall"
	local ecf = cf * CFrame.new(0, 1.5, 150)
	part(expo, "Floor", Vector3.new(140, 1, 70), ecf, Color3.fromRGB(235, 235, 240), Enum.Material.Marble)
	part(expo, "Back", Vector3.new(140, 30, 2), ecf * CFrame.new(0, 15, 35), Color3.fromRGB(20, 22, 28), Enum.Material.Glass)
	local banner = part(expo, "Banner", Vector3.new(80, 10, 1), ecf * CFrame.new(0, 34, 34), Color3.fromRGB(15, 15, 20))
	label(banner, nationName:upper() .. " DEFENSE EXPO", nil, Color3.fromRGB(0, 220, 255))
	for b = 1, 8 do
		local booth = part(expo, "Booth" .. b, Vector3.new(14, 2, 14), ecf * CFrame.new(-56 + (b - 1) * 16, 1.5, 0), Color3.fromRGB(30, 30, 36), Enum.Material.Metal)
		booth:SetAttribute("Owner", 0)
	end
	expo.Parent = cap

	-- Contract board + Nation Command screen + ARC terminal
	local board = part(cap, "ContractBoard", Vector3.new(24, 14, 1), cf * CFrame.new(-60, 8.5, 60), Color3.fromRGB(15, 18, 24))
	label(board, "CONTRACT BOARD", nil, Color3.fromRGB(255, 200, 60))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenContracts"
	prompt.ActionText = "Open contracts"
	prompt.ObjectText = "Contract Board"
	prompt.Parent = board

	local command = part(cap, "NationCommand", Vector3.new(36, 16, 1), cf * CFrame.new(60, 9.5, 60), Color3.fromRGB(8, 10, 14))
	label(command, nationName:upper() .. " COMMAND", nil, Color3.fromRGB(80, 255, 140))
	local p2 = Instance.new("ProximityPrompt")
	p2.Name = "OpenCommand"
	p2.ActionText = "Open Nation Command"
	p2.ObjectText = "Nation Command"
	p2.Parent = command

	local pad = part(cap, "TravelPad", Vector3.new(14, 1, 14), cf * CFrame.new(0, 1.6, -60), Color3.fromRGB(255, 120, 40), Enum.Material.Neon)
	local p3 = Instance.new("ProximityPrompt")
	p3.Name = "Travel"
	p3.ActionText = "Fast travel"
	p3.ObjectText = "Test Ranges"
	p3.Parent = pad
	billboard(pad, "TEST RANGES", 6)

	cap.Parent = world
	return cap
end

---------------------------------------------------------------- Test ranges
local function buildRanges(world, continent, center)
	local ranges = Instance.new("Folder")
	ranges.Name = continent.Id .. "_Ranges"
	local outward = center.Unit
	local base = center + outward * 700

	local function rangeRoot(name, offset)
		local m = Instance.new("Model")
		m.Name = name
		local cf = CFrame.lookAt(base + offset + Vector3.new(0, LAND_TOP, 0), base + offset + Vector3.new(0, LAND_TOP, 0) + outward)
		local pad = part(m, "Start", Vector3.new(20, 1, 20), cf, Color3.fromRGB(255, 255, 255), Enum.Material.Neon, { Transparency = 0.5 })
		billboard(pad, name, 10)
		local view = part(m, "Viewpoint", Vector3.new(2, 2, 2), cf * CFrame.new(0, 30, 60), Color3.new(1, 1, 1), nil, { Transparency = 1, CanCollide = false })
		view.Name = "Viewpoint"
		m.Parent = ranges
		return m, cf
	end

	local side = outward:Cross(Vector3.yAxis).Unit

	-- Drone canyon rings
	local drone, dcf = rangeRoot("DroneCourse", side * -300)
	for i = 1, 8 do
		local ring = part(drone, "Ring" .. i, Vector3.new(2, 24, 24), dcf * CFrame.new(math.sin(i) * 40, 30 + (i % 3) * 15, -i * 60) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(0, 220, 255), Enum.Material.Neon, { Shape = Enum.PartType.Cylinder, Transparency = 0.5, CanCollide = false })
		ring:SetAttribute("Waypoint", i)
	end

	-- Missile target field
	local missile, mcf = rangeRoot("MissileField", side * -150)
	for i = 1, 3 do
		local t = part(missile, "Target" .. i, Vector3.new(16, 16, 2), mcf * CFrame.new((i - 2) * 40, 8, -300 - i * 120), Color3.fromRGB(220, 40, 40), Enum.Material.Neon)
		t:SetAttribute("Waypoint", i)
	end

	-- Robot obstacle arena
	local robot, rcf = rangeRoot("RobotArena", Vector3.zero)
	for i = 1, 10 do
		part(robot, "Obstacle" .. i, Vector3.new(6, 3 + (i % 3) * 2, 6), rcf * CFrame.new(((i % 2) * 2 - 1) * 12, 2, -i * 18), Color3.fromRGB(240, 170, 40), Enum.Material.Metal)
		local wp = part(robot, "WP" .. i, Vector3.new(1, 1, 1), rcf * CFrame.new(((i % 2) * 2 - 1) * -10, 1, -i * 18), Color3.new(1, 1, 1), nil, { Transparency = 1, CanCollide = false })
		wp:SetAttribute("Waypoint", i)
	end

	-- Tank proving ground
	local tank, tcf = rangeRoot("ProvingGround", side * 150)
	for i = 1, 6 do
		part(tank, "Ramp" .. i, Vector3.new(20, 2, 16), tcf * CFrame.new(0, 2, -i * 50) * CFrame.Angles(math.rad(i % 2 == 0 and 12 or -12), 0, 0), Color3.fromRGB(110, 90, 60), Enum.Material.Ground)
		local wp = part(tank, "WP" .. i, Vector3.new(1, 1, 1), tcf * CFrame.new(math.sin(i) * 15, 2, -i * 50 - 25), Color3.new(1, 1, 1), nil, { Transparency = 1, CanCollide = false })
		wp:SetAttribute("Waypoint", i)
	end

	-- Sub trench: starts on the coast, runs into the Abyssal Reach
	local sub = Instance.new("Model")
	sub.Name = "SubTrench"
	local coast = center - outward * (CONTINENT_RADIUS + 80)
	local scf = CFrame.lookAt(coast + Vector3.new(0, -10, 0), coast - outward * 10 + Vector3.new(0, -10, 0))
	local spad = part(sub, "Start", Vector3.new(20, 1, 20), scf * CFrame.new(0, 12, 0), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, { Transparency = 0.5 })
	billboard(spad, "SubTrench", 10)
	part(sub, "Viewpoint", Vector3.new(2, 2, 2), scf * CFrame.new(0, 50, 60), Color3.new(1, 1, 1), nil, { Transparency = 1, CanCollide = false })
	for i = 1, 6 do
		local gate = part(sub, "Gate" .. i, Vector3.new(2, 30, 30), scf * CFrame.new(0, -12 - i * 5, -i * 90) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(80, 255, 140), Enum.Material.Neon, { Shape = Enum.PartType.Cylinder, Transparency = 0.6, CanCollide = false })
		gate:SetAttribute("Waypoint", i)
	end
	sub.Parent = ranges

	ranges.Parent = world
	return ranges
end

---------------------------------------------------------------- Frontier outposts + ocean landmarks
local function buildOcean(world)
	local ocean = Instance.new("Model")
	ocean.Name = "AbyssalReach"
	local rng = Random.new(42)
	-- Island outposts (capturable later)
	for i = 1, 6 do
		local a = math.rad(i * 60 + 15)
		local pos = Vector3.new(math.cos(a) * 1300, 2, math.sin(a) * 1300)
		local isl = part(ocean, "Outpost" .. i, Vector3.new(120, 6, 120), CFrame.new(pos), Color3.fromRGB(200, 190, 150), Enum.Material.Sand)
		isl:SetAttribute("ControlledBy", "")
		billboard(isl, "OUTPOST " .. i, 20)
	end
	-- Sunken city ruin
	for i = 1, 20 do
		part(ocean, "Ruin" .. i, Vector3.new(rng:NextNumber(10, 30), rng:NextNumber(20, 80), rng:NextNumber(10, 30)),
			CFrame.new(rng:NextNumber(-500, 500), -60, rng:NextNumber(-400, 400)) * CFrame.Angles(0, rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)),
			Color3.fromRGB(70, 90, 95), Enum.Material.Slate)
	end
	ocean.Parent = world
end

---------------------------------------------------------------- Lighting / atmosphere
local function buildLighting()
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 16.5
	Lighting.Brightness = 2.5
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atm = Instance.new("Atmosphere")
		atm.Density = 0.32
		atm.Haze = 1.4
		atm.Color = Color3.fromRGB(200, 215, 230)
		atm.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.6
		bloom.Size = 30
		bloom.Threshold = 1.6
		bloom.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Contrast = 0.08
		cc.Saturation = 0.06
		cc.Parent = Lighting
	end
end

---------------------------------------------------------------- Teams
function WorldBuilder.EnsureTeams()
	local Teams = game:GetService("Teams")
	local colors = { "Bright blue", "Bright red", "Bright green", "Bright yellow", "Bright orange", "Bright violet",
		"Cyan", "Hot pink", "Lime green", "Really red", "Deep blue", "Gold" }
	local i = 0
	for _, c in ipairs(Config.Continents) do
		for _, n in ipairs(c.Nations) do
			i = i + 1
			if not Teams:FindFirstChild(n) then
				local t = Instance.new("Team")
				t.Name = n
				t.TeamColor = BrickColor.new(colors[i])
				t.AutoAssignable = false
				t:SetAttribute("Continent", c.Id)
				t.Parent = Teams
			end
		end
	end
end

function WorldBuilder.Build()
	-- big map: stream only what is near the player (smooth on phones). Only settable from Studio (plugin/command bar).
	pcall(function()
		workspace.StreamingEnabled = true
	end)
	local old = workspace:FindFirstChild("AutonomaWorld")
	if old then
		old:Destroy()
	end
	WorldBuilder.EnsureTeams()
	buildTerrain()
	buildLighting()
	local world = Instance.new("Folder")
	world.Name = "AutonomaWorld"
	local capitals = Instance.new("Folder")
	capitals.Name = "Capitals"
	capitals.Parent = world
	local Teams = game:GetService("Teams")
	for _, c in ipairs(Config.Continents) do
		local center = continentCenter(c)
		local side = center.Unit:Cross(Vector3.yAxis).Unit
		for i, n in ipairs(c.Nations) do
			local pos = center + side * (i == 1 and -450 or 450) + Vector3.new(0, LAND_TOP + 1, 0)
			buildCapital(capitals, c, n, CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)), Teams[n].TeamColor)
		end
		buildRanges(world, c, center)
	end
	buildOcean(world)
	world.Parent = workspace
	return world
end

function WorldBuilder.EnsureBuilt()
	WorldBuilder.EnsureTeams()
	if not workspace:FindFirstChild("AutonomaWorld") then
		WorldBuilder.Build()
	end
	return workspace.AutonomaWorld
end

return WorldBuilder
