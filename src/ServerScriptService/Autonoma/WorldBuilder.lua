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
	t.FontFace = Font.fromName("RobotoCondensed", Enum.FontWeight.Bold)
	t.TextColor3 = color or Color3.fromRGB(236, 232, 225)
	t.Parent = gui
	return gui
end

local function billboard(parent, text, height)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 40)
	bb.StudsOffset = Vector3.new(0, height or 12, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 140 -- readable when you walk up, not across the map
	bb.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.FontFace = Font.fromName("RobotoCondensed", Enum.FontWeight.Bold)
	t.TextColor3 = Color3.fromRGB(236, 232, 225)
	t.TextStrokeTransparency = 0.6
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
-- Palette from the art direction (Visual Audit & Art Direction doc)
local COL = {
	Slab = Color3.fromRGB(138, 133, 125), Floor = Color3.fromRGB(110, 106, 100), Brick = Color3.fromRGB(122, 74, 58),
	Plaster = Color3.fromRGB(207, 202, 193), Steel = Color3.fromRGB(51, 54, 58), Roof = Color3.fromRGB(74, 78, 84),
	Orange = Color3.fromRGB(232, 102, 42), Yellow = Color3.fromRGB(229, 179, 0), Bay = Color3.fromRGB(74, 78, 84),
	Wood = Color3.fromRGB(107, 79, 54), Peg = Color3.fromRGB(160, 122, 82), Lamp = Color3.fromRGB(255, 215, 161),
	Crate = Color3.fromRGB(150, 118, 80), Graphite = Color3.fromRGB(30, 33, 37),
}
WorldBuilder.Colors = COL

-- One garage: a converted workshop unit. Local +Z = back wall, -Z = open front (roll-up door).
-- Keeps the names Workshop.lua relies on: Bay1..6, Sign (SurfaceGui), Terminal, Owner attribute.
local function buildPlot(folder, cf, index)
	local plot = Instance.new("Model")
	plot.Name = "Plot" .. index
	plot:SetAttribute("Owner", 0)
	local function at(x, y, z)
		return cf * CFrame.new(x, y, z)
	end
	local M = Enum.Material
	-- foundation and floor
	part(plot, "Foundation", Vector3.new(64, 1.4, 64), at(0, -0.2, 0), COL.Slab, M.Concrete)
	part(plot, "Floor", Vector3.new(58, 0.2, 58), at(0, 0.6, 0), COL.Floor, M.SmoothPlastic)
	part(plot, "Threshold", Vector3.new(58, 0.08, 1), at(0, 0.74, -29), COL.Yellow, M.SmoothPlastic, { CanCollide = false })
	-- walls: brick plinth, plaster above
	for _, w in ipairs({ { "Back", Vector3.new(60, 1, 1), 0, 30 }, { "Left", Vector3.new(1, 1, 60), -30, 0 }, { "Right", Vector3.new(1, 1, 60), 30, 0 } }) do
		part(plot, w[1] .. "Plinth", Vector3.new(w[2].X, 8, w[2].Z), at(w[3], 4.7, w[4]), COL.Brick, M.Brick)
		part(plot, w[1] .. "Wall", Vector3.new(w[2].X, 11.6, w[2].Z), at(w[3], 14.5, w[4]), COL.Plaster, M.Plaster)
	end
	-- front frame + rolled-up door
	part(plot, "PillarL", Vector3.new(1.6, 20, 1.6), at(-29.6, 10.5, -29.6), COL.Steel, M.Metal)
	part(plot, "PillarR", Vector3.new(1.6, 20, 1.6), at(29.6, 10.5, -29.6), COL.Steel, M.Metal)
	part(plot, "Header", Vector3.new(60, 2.4, 1.6), at(0, 19.3, -29.6), COL.Steel, M.Metal)
	part(plot, "DoorRoll", Vector3.new(54, 2.2, 2.2), at(0, 17.2, -28.4), COL.Roof, M.Metal, { Shape = Enum.PartType.Cylinder })
	-- roof with skylights, carried by three I-beams
	part(plot, "Roof", Vector3.new(62, 1, 62), at(0, 21, 0), COL.Roof, M.Metal)
	part(plot, "SkylightA", Vector3.new(6, 1.1, 40), at(-12, 21.05, 2), Color3.fromRGB(190, 205, 215), M.Glass, { Transparency = 0.55 })
	part(plot, "SkylightB", Vector3.new(6, 1.1, 40), at(12, 21.05, 2), Color3.fromRGB(190, 205, 215), M.Glass, { Transparency = 0.55 })
	for i, z in ipairs({ -18, 2, 22 }) do
		part(plot, "Beam" .. i, Vector3.new(58, 1.6, 0.8), at(0, 19.6, z), COL.Steel, M.Metal)
	end
	-- gantry crane: two rails, bridge, hoist
	part(plot, "RailL", Vector3.new(1, 1, 56), at(-27.5, 16.5, 0), COL.Steel, M.Metal)
	part(plot, "RailR", Vector3.new(1, 1, 56), at(27.5, 16.5, 0), COL.Steel, M.Metal)
	part(plot, "Gantry", Vector3.new(56, 1.4, 1.8), at(0, 17.6, 2), COL.Orange, M.SmoothPlastic)
	part(plot, "Hoist", Vector3.new(2.6, 2, 2.6), at(0, 16, 2), COL.Steel, M.Metal)
	part(plot, "HoistCable", Vector3.new(0.2, 4, 0.2), at(0, 13, 2), COL.Steel, M.Metal, { CanCollide = false })
	part(plot, "Hook", Vector3.new(1, 0.6, 1), at(0, 10.8, 2), COL.Yellow, M.Metal, { CanCollide = false })
	-- work lamps: housing + warm lens, light points down, no shadows (performance)
	for i, z in ipairs({ -10, 14 }) do
		part(plot, "LampHousing" .. i, Vector3.new(3, 0.6, 3), at(0, 19.9, z), COL.Steel, M.Metal)
		local lens = part(plot, "LampLens" .. i, Vector3.new(2.4, 0.15, 2.4), at(0, 19.53, z), COL.Lamp, M.Neon, { CanCollide = false })
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Bottom
		light.Angle = 110
		light.Range = 34
		light.Brightness = 2.4
		light.Color = Color3.fromRGB(255, 196, 130)
		light.Shadows = false
		light.Parent = lens
	end
	-- workbench, pegboard and tools along the left wall
	part(plot, "Bench", Vector3.new(3.6, 0.4, 14), at(-27.4, 3.6, 12), COL.Wood, M.Wood)
	part(plot, "BenchCabinet", Vector3.new(3.2, 2.8, 13.4), at(-27.4, 2.1, 12), COL.Steel, M.Metal)
	part(plot, "Pegboard", Vector3.new(0.3, 6, 14), at(-29.3, 8, 12), COL.Peg, M.Wood)
	part(plot, "ToolA", Vector3.new(0.3, 2.4, 0.5), at(-29.0, 8.4, 7.5), COL.Orange, M.SmoothPlastic, { CanCollide = false })
	part(plot, "ToolB", Vector3.new(0.3, 0.5, 2.2), at(-29.0, 9.6, 11), COL.Steel, M.Metal, { CanCollide = false })
	part(plot, "ToolC", Vector3.new(0.3, 1.8, 1.2), at(-29.0, 7.4, 15), COL.Graphite, M.SmoothPlastic, { CanCollide = false })
	-- ARC terminal next to the bench
	local terminal = part(plot, "Terminal", Vector3.new(2, 4, 2), at(-26.5, 2.7, -4), COL.Graphite, M.Metal)
	local screen = part(plot, "TerminalScreen", Vector3.new(2.8, 1.8, 0.2), at(-26.5, 5.4, -4) * CFrame.Angles(math.rad(-20), math.rad(90), 0),
		Color3.fromRGB(24, 27, 31), M.SmoothPlastic, { CanCollide = false })
	label(screen, "ARC", Vector2.new(300, 180), Color3.fromRGB(94, 143, 184))
	terminal:SetAttribute("Kind", "ARC")
	-- parts racks with crates against the back wall
	for r, x in ipairs({ -14, 14 }) do
		part(plot, "Rack" .. r .. "L", Vector3.new(0.4, 10, 3), at(x - 5, 5.6, 27.6), COL.Steel, M.Metal)
		part(plot, "Rack" .. r .. "R", Vector3.new(0.4, 10, 3), at(x + 5, 5.6, 27.6), COL.Steel, M.Metal)
		for sh = 1, 3 do
			part(plot, "Rack" .. r .. "Shelf" .. sh, Vector3.new(10, 0.3, 3), at(x, 0.7 + sh * 3, 27.6), COL.Orange, M.Metal)
		end
		part(plot, "Crate" .. r .. "a", Vector3.new(3, 2.2, 2.4), at(x - 2.5, 4.95, 27.6), COL.Crate, M.Cardboard)
		part(plot, "Crate" .. r .. "b", Vector3.new(2.4, 1.6, 2.2), at(x + 2.6, 7.65, 27.6), COL.Crate, M.Cardboard)
	end
	-- safety kit by the right pillar
	part(plot, "Extinguisher", Vector3.new(1.6, 0.7, 0.7), at(28.6, 2.2, -26), Color3.fromRGB(190, 40, 35), M.SmoothPlastic,
		{ Shape = Enum.PartType.Cylinder, Orientation = Vector3.new(0, 0, 90), CanCollide = false })
	part(plot, "FirstAid", Vector3.new(0.4, 1.4, 1.8), at(29.3, 6, -22), Color3.fromRGB(236, 232, 225), M.SmoothPlastic, { CanCollide = false })
	-- build bays: painted pads with yellow outlines (no glow). Workshop.lua uses Bay1..6 and the Locked/Busy attributes.
	for b = 1, 6 do
		local x = ((b - 1) % 3 - 1) * 18
		local z = b <= 3 and 8 or -12
		local bay = part(plot, "Bay" .. b, Vector3.new(12, 0.1, 12), at(x, 0.75, z), COL.Bay, M.SmoothPlastic, { CanCollide = false })
		bay:SetAttribute("Locked", b > 1)
		bay:SetAttribute("Busy", false)
		for e, off in ipairs({ { 0, 6, 12.4, 0.3 }, { 0, -6, 12.4, 0.3 }, { 6, 0, 0.3, 12 }, { -6, 0, 0.3, 12 } }) do
			part(plot, "Bay" .. b .. "Line" .. e, Vector3.new(off[3], 0.06, off[4]), at(x + off[1], 0.82, z + off[2]), COL.Yellow, M.SmoothPlastic, { CanCollide = false })
		end
	end
	-- company sign above the door
	local sign = part(plot, "Sign", Vector3.new(26, 4, 0.4), at(0, 23.6, -30.6), COL.Graphite, M.SmoothPlastic)
	label(sign, "FREE GARAGE", Vector2.new(800, 120))
	plot.Parent = folder
	return plot
end

-- Clears hills out of a capital site and lays a solid, flat, paved base.
-- Terraces step outward so the surrounding terrain slopes away instead of being cut off as a wall.
local function prepareSite(center, groundMaterial)
	local terrain = workspace.Terrain
	local function cyl(y, height, radius, material)
		local ok = pcall(function()
			terrain:FillCylinder(CFrame.new(center.X, y, center.Z), height, radius, material)
		end)
		if not ok then -- very large calls can fail: fall back to tiles
			for x = -radius, radius, 160 do
				for z = -radius, radius, 160 do
					if x * x + z * z <= radius * radius then
						terrain:FillBlock(CFrame.new(center.X + x, y, center.Z + z), Vector3.new(170, height, 170), material)
					end
				end
			end
		end
	end
	-- Terrain is stored in 4-stud voxels, so every layer boundary here sits on the grid (LAND_TOP = 8).
	-- A boundary off the grid gets rounded up and the terrain pokes through the plaza and garage floors.
	for k = 6, 0, -1 do
		cyl(LAND_TOP + 16 * k + 96, 192, 300 + 40 * k, Enum.Material.Air) -- clear from LAND_TOP + 16k upward
	end
	cyl(LAND_TOP - 8, 16, 300, groundMaterial) -- solid natural ground, top exactly at LAND_TOP (plaza bottom)
end

local function buildCapital(world, continent, nationName, cf, teamColor)
	local cap = Instance.new("Model")
	cap.Name = nationName
	cap:SetAttribute("Continent", continent.Id)

	prepareSite(cf.Position, continent.Material)
	-- A 4-stud slab from the ground (LAND_TOP) to cf.Y + 1: terrain bumps stay hidden inside it, so no
	-- snow, sand or grass shows through the concrete.
	part(cap, "Plaza", Vector3.new(420, 4, 420), cf * CFrame.new(0, -1, 0), Color3.fromRGB(143, 138, 131), Enum.Material.Concrete)
	-- roads: central boulevard (spawn to expo) and service roads in front of each garage row
	part(cap, "Boulevard", Vector3.new(36, 0.2, 400), cf * CFrame.new(0, 1.1, 0), Color3.fromRGB(58, 60, 63), Enum.Material.Asphalt)
	part(cap, "ServiceRoadL", Vector3.new(30, 0.2, 400), cf * CFrame.new(-190, 1.1, 0), Color3.fromRGB(58, 60, 63), Enum.Material.Asphalt)
	part(cap, "ServiceRoadR", Vector3.new(30, 0.2, 400), cf * CFrame.new(190, 1.1, 0), Color3.fromRGB(58, 60, 63), Enum.Material.Asphalt)
	for i = -4, 4 do
		part(cap, "LaneMark" .. i, Vector3.new(0.6, 0.06, 10), cf * CFrame.new(0, 1.22, i * 44), COL.Plaster, Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	for i, z in ipairs({ -150, -50, 50 }) do
		for _, x in ipairs({ -24, 24 }) do
			part(cap, "LampPost" .. i .. x, Vector3.new(0.8, 16, 0.8), cf * CFrame.new(x, 9, z), COL.Steel, Enum.Material.Metal)
			local head = part(cap, "LampHead" .. i .. x, Vector3.new(3, 0.5, 1.4), cf * CFrame.new(x * 0.9, 17, z), COL.Lamp, Enum.Material.Neon)
			local pl = Instance.new("PointLight")
			pl.Range = 28
			pl.Brightness = 1.2
			pl.Color = Color3.fromRGB(255, 196, 130)
			pl.Shadows = false
			pl.Parent = head
		end
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(16, 1, 16)
	spawn.CFrame = cf * CFrame.new(0, 1.5, 0)
	spawn.Anchored = true
	spawn.Neutral = false
	spawn.TeamColor = teamColor
	spawn.BrickColor = teamColor
	spawn.Material = Enum.Material.SmoothPlastic -- team colour shows, no glow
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

	local pad = part(cap, "TravelPad", Vector3.new(14, 1, 14), cf * CFrame.new(0, 1.3, -60), COL.Orange, Enum.Material.SmoothPlastic)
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
	Lighting.ClockTime = 16.9
	Lighting.Brightness = 2.2
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atm = Instance.new("Atmosphere")
		atm.Density = 0.28
		atm.Haze = 1.2
		atm.Color = Color3.fromRGB(214, 204, 188)
		atm.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.3
		bloom.Size = 24
		bloom.Threshold = 2
		bloom.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Contrast = 0.06
		cc.Saturation = -0.02
		cc.TintColor = Color3.fromRGB(255, 247, 238)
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
			local pos = center + side * (i == 1 and -450 or 450) + Vector3.new(0, LAND_TOP + 3, 0) -- plaza top at LAND_TOP + 4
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
