-- Generates the AUTONOMA world: six continents around the Abyssal Reach ocean,
-- twelve nation capitals (garage row, expo hall, contract board, command screen)
-- and five test ranges per continent.
--
-- Run once from the AUTONOMA Dev Tools plugin ("Generate World") and save the place,
-- or let the server build it on first start if workspace.AutonomaWorld is missing.

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local RobotArm = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("RobotArm"))
local CityBuilder = require(script.Parent:WaitForChild("CityBuilder"))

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
-- Palette: art direction v2 ("near-future industrial"): dark composite shell, white robotics,
-- cool structural light lines, amber only where something is interactive.
local COL = {
	Slab = Color3.fromRGB(58, 62, 68), Floor = Color3.fromRGB(62, 66, 72), FloorLine = Color3.fromRGB(84, 90, 99),
	Panel = Color3.fromRGB(43, 47, 53), PanelUp = Color3.fromRGB(70, 76, 84), Plaster = Color3.fromRGB(207, 202, 193),
	Steel = Color3.fromRGB(51, 54, 58), Roof = Color3.fromRGB(38, 41, 46), Orange = Color3.fromRGB(232, 102, 42),
	Yellow = Color3.fromRGB(229, 179, 0), Amber = Color3.fromRGB(242, 162, 58), Bay = Color3.fromRGB(36, 39, 44),
	Line = Color3.fromRGB(170, 212, 232), Holo = Color3.fromRGB(94, 170, 214), White = Color3.fromRGB(226, 224, 219),
	Lamp = Color3.fromRGB(236, 240, 244), Crate = Color3.fromRGB(58, 62, 68), Graphite = Color3.fromRGB(30, 33, 37),
	Glass = Color3.fromRGB(150, 180, 200),
}
WorldBuilder.Colors = COL

local function lightBar(parent, name, cf, length, lit)
	local bar = part(parent, name, Vector3.new(length, 0.25, 1), cf, COL.Lamp, Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	part(parent, name .. "Housing", Vector3.new(length + 0.6, 0.35, 1.6), cf * CFrame.new(0, 0.3, 0), COL.Graphite, Enum.Material.Metal, { CanCollide = false })
	if lit then
		local l = Instance.new("SurfaceLight")
		l.Face = Enum.NormalId.Bottom
		l.Angle = 120
		l.Range = 26
		l.Brightness = 1.8
		l.Color = Color3.fromRGB(225, 236, 248)
		l.Shadows = false
		l.Parent = bar
	end
	return bar
end

-- One garage: a near-future workshop unit. Local +Z = back wall, -Z = open front (blast doors parked).
-- Keeps the names other scripts rely on: Bay1..6 (+ Bay{n}Line{e}), Sign (SurfaceGui), Terminal, Floor,
-- BackWall/LeftWall/RightWall (GarageTiers recolours them), Owner attribute.
local function buildPlot(folder, cf, index)
	local plot = Instance.new("Model")
	plot.Name = "Plot" .. index
	plot:SetAttribute("Owner", 0)
	game:GetService("CollectionService"):AddTag(plot, "GaragePlot") -- GarageFX finds plots by tag
	local function at(x, y, z)
		return cf * CFrame.new(x, y, z)
	end
	local M = Enum.Material
	local noCol = { CanCollide = false }
	-- foundation, polished floor with a faint grid, light strip along the walls
	part(plot, "Foundation", Vector3.new(66, 1.4, 64), at(0, -0.2, 0), COL.Slab, M.Concrete)
	part(plot, "Floor", Vector3.new(58, 0.2, 58), at(0, 0.6, 0), COL.Floor, M.SmoothPlastic, { Reflectance = 0.05 })
	for i = -2, 2 do
		part(plot, "GridX" .. i, Vector3.new(58, 0.04, 0.12), at(0, 0.72, i * 12 - 2), COL.FloorLine, M.SmoothPlastic, noCol)
		part(plot, "GridZ" .. i, Vector3.new(0.12, 0.04, 58), at(i * 12, 0.72, 0), COL.FloorLine, M.SmoothPlastic, noCol)
	end
	part(plot, "Threshold", Vector3.new(58, 0.08, 0.6), at(0, 0.74, -29), COL.Amber, M.Neon, noCol)
	part(plot, "EdgeLightL", Vector3.new(0.25, 0.08, 57), at(-28.6, 0.74, 0.5), COL.Line, M.Neon, noCol)
	part(plot, "EdgeLightR", Vector3.new(0.25, 0.08, 57), at(28.6, 0.74, 0.5), COL.Line, M.Neon, noCol)
	part(plot, "EdgeLightB", Vector3.new(57, 0.08, 0.25), at(0, 0.74, 28.6), COL.Line, M.Neon, noCol)
	-- walls: dark composite plinth, upper panels with a light seam
	for _, w in ipairs({ { "Back", Vector3.new(60, 1, 1), 0, 30 }, { "Left", Vector3.new(1, 1, 60), -30, 0 }, { "Right", Vector3.new(1, 1, 60), 30, 0 } }) do
		part(plot, w[1] .. "Plinth", Vector3.new(w[2].X, 8, w[2].Z), at(w[3], 4.7, w[4]), COL.Panel, M.Metal)
		part(plot, w[1] .. "Wall", Vector3.new(w[2].X, 11.6, w[2].Z), at(w[3], 14.5, w[4]), COL.PanelUp, M.Metal)
		local inset = w[3] == 0 and Vector3.new(0, 0, -0.55) or Vector3.new(-math.sign(w[3]) * 0.55, 0, 0)
		part(plot, w[1] .. "Seam", Vector3.new(w[2].X == 1 and 0.12 or 58, 0.2, w[2].Z == 1 and 0.12 or 58), at(w[3] + inset.X, 8.75, w[4] + inset.Z),
			COL.Line, M.Neon, noCol)
	end
	-- front: angled fins, header with a light line, blast doors parked in their housings
	for s = -1, 1, 2 do
		part(plot, s < 0 and "PillarL" or "PillarR", Vector3.new(2.2, 21, 2.4), at(s * 30.2, 10.6, -29.8) * CFrame.Angles(0, 0, math.rad(-s * 4)), COL.Graphite, M.Metal)
		part(plot, s < 0 and "DoorL" or "DoorR", Vector3.new(1.4, 18.6, 7), at(s * 32.2, 9.9, -26.4), COL.PanelUp, M.DiamondPlate)
		part(plot, s < 0 and "DoorEdgeL" or "DoorEdgeR", Vector3.new(1.5, 18.6, 0.5), at(s * 32.2, 9.9, -29.9), COL.Amber, M.SmoothPlastic)
		part(plot, s < 0 and "FinLightL" or "FinLightR", Vector3.new(0.2, 17, 0.2), at(s * 29.0, 10.2, -31.05) * CFrame.Angles(0, 0, math.rad(-s * 4)), COL.Line, M.Neon, noCol)
	end
	part(plot, "Header", Vector3.new(62, 2.4, 1.8), at(0, 19.6, -29.8), COL.Graphite, M.Metal)
	part(plot, "HeaderLight", Vector3.new(58, 0.18, 0.2), at(0, 18.35, -30.75), COL.Line, M.Neon, noCol)
	-- roof, glass ridge, overhanging canopy at the front
	part(plot, "Roof", Vector3.new(64, 1, 62), at(0, 21, 0), COL.Roof, M.Metal)
	part(plot, "Skylight", Vector3.new(10, 1.1, 46), at(0, 21.05, 3), COL.Glass, M.Glass, { Transparency = 0.5 })
	part(plot, "SkylightEdgeL", Vector3.new(0.2, 1.15, 46), at(-5.1, 21.05, 3), COL.Line, M.Neon, noCol)
	part(plot, "SkylightEdgeR", Vector3.new(0.2, 1.15, 46), at(5.1, 21.05, 3), COL.Line, M.Neon, noCol)
	part(plot, "Canopy", Vector3.new(66, 0.8, 9), at(0, 21.9, -34) * CFrame.Angles(math.rad(-9), 0, 0), COL.Roof, M.Metal)
	part(plot, "CanopyLight", Vector3.new(60, 0.12, 0.3), at(0, 21.4, -37.4) * CFrame.Angles(math.rad(-9), 0, 0), COL.Line, M.Neon, noCol)
	for i, z in ipairs({ -18, 2, 22 }) do
		part(plot, "Beam" .. i, Vector3.new(58, 1.6, 0.8), at(0, 19.6, z), COL.Graphite, M.Metal)
	end
	-- linear light bars instead of lamp housings
	lightBar(plot, "LightBarA", at(0, 19.0, -10), 40, true)
	lightBar(plot, "LightBarB", at(0, 19.0, 12), 40, true)
	-- gantry crane: two rails, bridge, hoist
	part(plot, "RailL", Vector3.new(1, 1, 56), at(-27.5, 16.5, 0), COL.Graphite, M.Metal)
	part(plot, "RailR", Vector3.new(1, 1, 56), at(27.5, 16.5, 0), COL.Graphite, M.Metal)
	part(plot, "Gantry", Vector3.new(56, 1.4, 1.8), at(0, 17.6, 2), COL.White, M.SmoothPlastic)
	part(plot, "GantryStripe", Vector3.new(54, 0.2, 1.85), at(0, 16.95, 2), COL.Amber, M.Neon, noCol)
	part(plot, "Hoist", Vector3.new(2.6, 2, 2.6), at(0, 16, 2), COL.Graphite, M.Metal)
	part(plot, "HoistCable", Vector3.new(0.2, 4, 0.2), at(0, 13, 2), COL.Steel, M.Metal, noCol)
	part(plot, "Hook", Vector3.new(1, 0.6, 1), at(0, 10.8, 2), COL.Amber, M.Metal, noCol)
	-- holo table along the left wall: console, glass top, rotating holo ring (GarageFX spins HoloRing)
	part(plot, "Bench", Vector3.new(3.6, 3.2, 12), at(-26.8, 2.3, 12), COL.Graphite, M.Metal)
	part(plot, "BenchGlass", Vector3.new(3.4, 0.15, 11.6), at(-26.8, 3.95, 12), COL.Holo, M.Glass, { Transparency = 0.4 })
	part(plot, "BenchLight", Vector3.new(0.15, 0.15, 11.8), at(-25.0, 3.0, 12), COL.Line, M.Neon, noCol)
	part(plot, "HoloBeam", Vector3.new(3.2, 0.1, 3.2), at(-26.8, 5.6, 12), COL.Holo, M.Neon,
		{ Shape = Enum.PartType.Cylinder, Orientation = Vector3.new(0, 0, 90), Size = Vector3.new(3.2, 2.6, 2.6), Transparency = 0.82, CanCollide = false, CastShadow = false })
	part(plot, "HoloRing", Vector3.new(0.12, 3, 3), at(-26.8, 5.2, 12) * CFrame.Angles(0, 0, math.rad(90)), COL.Holo, M.Neon,
		{ Shape = Enum.PartType.Cylinder, Transparency = 0.35, CanCollide = false, CastShadow = false })
	-- tool wall: dark panel with a light frame
	part(plot, "ToolWall", Vector3.new(0.3, 6, 12), at(-29.3, 9, 12), COL.Graphite, M.Metal)
	part(plot, "ToolWallFrame", Vector3.new(0.32, 0.15, 12), at(-29.28, 12.05, 12), COL.Line, M.Neon, noCol)
	part(plot, "ToolA", Vector3.new(0.3, 2.4, 0.5), at(-29.0, 9.4, 8), COL.Amber, M.SmoothPlastic, noCol)
	part(plot, "ToolB", Vector3.new(0.3, 0.5, 2.2), at(-29.0, 10.6, 11.5), COL.White, M.SmoothPlastic, noCol)
	part(plot, "ToolC", Vector3.new(0.3, 1.8, 1.2), at(-29.0, 8.4, 15.5), COL.Steel, M.Metal, noCol)
	-- ARC terminal: slim pillar with a floating screen
	local terminal = part(plot, "Terminal", Vector3.new(1.6, 4, 1.6), at(-26.5, 2.7, -4), COL.Graphite, M.Metal)
	part(plot, "TerminalLight", Vector3.new(1.65, 0.15, 1.65), at(-26.5, 4.2, -4), COL.Holo, M.Neon, noCol)
	local screen = part(plot, "TerminalScreen", Vector3.new(3.2, 2, 0.12), at(-26.5, 5.6, -4) * CFrame.Angles(math.rad(-15), math.rad(90), 0),
		Color3.fromRGB(14, 18, 24), M.Glass, { CanCollide = false, Transparency = 0.1 })
	label(screen, "ARC", Vector2.new(300, 180), COL.Holo)
	terminal:SetAttribute("Kind", "ARC")
	-- storage towers with hard cases against the back wall
	for r, x in ipairs({ -14, 14 }) do
		part(plot, "Rack" .. r, Vector3.new(11, 10, 3.2), at(x, 5.7, 27.8), COL.Panel, M.Metal)
		for sh = 1, 3 do
			part(plot, "Rack" .. r .. "Shelf" .. sh, Vector3.new(10.4, 0.12, 0.2), at(x, 0.7 + sh * 3, 26.15), COL.Amber, M.Neon, noCol)
		end
		part(plot, "Crate" .. r .. "a", Vector3.new(3, 1.6, 2.4), at(x - 2.5, 4.6, 25.4), COL.White, M.SmoothPlastic)
		part(plot, "Crate" .. r .. "b", Vector3.new(2.4, 1.4, 2.2), at(x + 2.6, 7.5, 25.5), COL.Crate, M.SmoothPlastic)
	end
	-- safety kit by the right pillar
	part(plot, "Extinguisher", Vector3.new(1.6, 0.7, 0.7), at(28.6, 2.2, -26), Color3.fromRGB(190, 40, 35), M.SmoothPlastic,
		{ Shape = Enum.PartType.Cylinder, Orientation = Vector3.new(0, 0, 90), CanCollide = false })
	part(plot, "FirstAid", Vector3.new(0.4, 1.4, 1.8), at(29.3, 5, -24), COL.White, M.SmoothPlastic, noCol)
	-- picture wall on the right wall: three screens, filled by GarageFX for the owner
	for s, z in ipairs({ -12, 1, 14 }) do
		part(plot, "ScreenBezel" .. s, Vector3.new(0.3, 6.6, 11.2), at(29.35, 10.5, z), COL.Graphite, M.Metal, noCol)
		local scr = part(plot, "Screen" .. s, Vector3.new(0.12, 6, 10.6), at(29.15, 10.5, z), Color3.fromRGB(12, 15, 20), M.SmoothPlastic, noCol)
		local g = label(scr, "FRONTIER DOMINION", Vector2.new(600, 340), Color3.fromRGB(70, 80, 92))
		g.Face = Enum.NormalId.Left
		g.TextLabel.Size = UDim2.fromScale(1, 0.14)
		g.TextLabel.Position = UDim2.fromScale(0, 0.43)
	end
	-- build bays: dark pads with light outlines (Workshop.RefreshBays sets amber = open, grey = locked)
	-- and a robot arm in the gap to the right of each bay, facing the bay centre
	for b = 1, 6 do
		local x = ((b - 1) % 3 - 1) * 18
		local z = b <= 3 and 8 or -12
		local bay = part(plot, "Bay" .. b, Vector3.new(12, 0.1, 12), at(x, 0.75, z), COL.Bay, M.SmoothPlastic, noCol)
		bay:SetAttribute("Locked", b > 1)
		bay:SetAttribute("Busy", false)
		for e, off in ipairs({ { 0, 6, 12.4, 0.3 }, { 0, -6, 12.4, 0.3 }, { 6, 0, 0.3, 12 }, { -6, 0, 0.3, 12 } }) do
			part(plot, "Bay" .. b .. "Line" .. e, Vector3.new(off[3], 0.06, off[4]), at(x + off[1], 0.82, z + off[2]), COL.Steel, M.SmoothPlastic, noCol)
		end
		local arm = RobotArm.Build(plot, "Arm" .. b, at(x + 9, 0.7, z) * CFrame.Angles(0, math.rad(-90), 0))
		arm:SetAttribute("Bay", b)
	end
	-- company sign above the door
	local sign = part(plot, "Sign", Vector3.new(26, 3.4, 0.4), at(0, 23.9, -31.2), COL.Graphite, M.SmoothPlastic)
	part(plot, "SignLine", Vector3.new(26, 0.15, 0.42), at(0, 22.15, -31.2), COL.Amber, M.Neon, noCol)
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
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(16, 1, 16)
	spawn.CFrame = cf * CFrame.new(0, 1.5, 0)
	spawn.Anchored = true
	spawn.Neutral = false
	spawn.TeamColor = teamColor
	spawn.Color = Color3.fromRGB(150, 147, 141) -- concrete pad; the team colour is only a thin edge
	spawn.Material = Enum.Material.Concrete
	spawn.Duration = 0
	spawn.Parent = cap
	for _, e in ipairs({ { 0, 8, 16.4, 0.4 }, { 0, -8, 16.4, 0.4 }, { 8, 0, 0.4, 16.4 }, { -8, 0, 0.4, 16.4 } }) do
		part(cap, "SpawnEdge", Vector3.new(e[3], 0.06, e[4]), cf * CFrame.new(e[1], 2.02, e[2]), teamColor.Color, Enum.Material.SmoothPlastic, { CanCollide = false })
	end

	-- Garage Row
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = cap
	for i = 1, PLOTS_PER_CAPITAL do
		local side = i <= 4 and -1 or 1
		local idx = (i - 1) % 4
		buildPlot(plots, cf * CFrame.new(side * 140, 1.5, -150 + idx * 75) * CFrame.Angles(0, math.rad(side * -90), 0), i)
	end

	-- Expo Hall: an open-front exhibition pavilion. Booth1..8 keep their positions and Owner attribute (Economy.lua).
	local expo = Instance.new("Model")
	expo.Name = "ExpoHall"
	local ecf = cf * CFrame.new(0, 1.5, 150)
	local M = Enum.Material
	part(expo, "Floor", Vector3.new(140, 1, 70), ecf, Color3.fromRGB(196, 194, 190), M.Marble, { Reflectance = 0.06 })
	part(expo, "Back", Vector3.new(140, 30, 1), ecf * CFrame.new(0, 15.5, 35), Color3.fromRGB(70, 88, 102), M.Glass, { Transparency = 0.25, Reflectance = 0.2 })
	for i = -7, 7 do
		part(expo, "Mullion" .. i, Vector3.new(0.6, 30, 1.4), ecf * CFrame.new(i * 10, 15.5, 35), COL.Graphite, M.Metal)
	end
	part(expo, "Transom", Vector3.new(140, 0.8, 1.4), ecf * CFrame.new(0, 10, 35), COL.Graphite, M.Metal)
	part(expo, "Roof", Vector3.new(146, 1.6, 76), ecf * CFrame.new(0, 31.3, 1), Color3.fromRGB(46, 50, 56), M.Metal)
	part(expo, "RoofEdge", Vector3.new(146, 0.2, 0.3), ecf * CFrame.new(0, 30.4, -37.1), COL.Line, M.Neon, { CanCollide = false })
	for i = -3, 3 do
		part(expo, "Truss" .. i, Vector3.new(1.2, 3, 72), ecf * CFrame.new(i * 20, 29, 0), COL.Graphite, M.Metal, { CanCollide = false })
		part(expo, "TrussLight" .. i, Vector3.new(0.6, 0.2, 60), ecf * CFrame.new(i * 20, 27.4, 0), COL.Lamp, M.Neon, { CanCollide = false })
	end
	for _, x in ipairs({ -70, -35, 0, 35, 70 }) do
		part(expo, "Column", Vector3.new(1.8, 30, 1.8), ecf * CFrame.new(x, 15.5, -34), COL.Graphite, M.Metal)
	end
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Range = 34
	light.Angle = 120
	light.Brightness = 1.2
	light.Color = Color3.fromRGB(236, 240, 246)
	light.Parent = expo:FindFirstChild("TrussLight0")
	local banner = part(expo, "Banner", Vector3.new(80, 7, 1), ecf * CFrame.new(0, 35.6, -36), COL.Graphite, M.SmoothPlastic)
	local bl = label(banner, nationName:upper() .. "  //  DEFENSE EXPO", Vector2.new(1200, 100), Color3.fromRGB(236, 232, 225))
	bl.TextLabel.FontFace = Font.fromName("RobotoMono", Enum.FontWeight.Bold)
	part(expo, "BannerLine", Vector3.new(80, 0.25, 1.05), ecf * CFrame.new(0, 32.2, -36), COL.Amber, M.Neon, { CanCollide = false })
	for b = 1, 8 do
		local booth = part(expo, "Booth" .. b, Vector3.new(14, 2, 14), ecf * CFrame.new(-56 + (b - 1) * 16, 1.5, 0), Color3.fromRGB(38, 41, 46), M.Metal)
		booth:SetAttribute("Owner", 0)
		part(expo, "Plinth" .. b .. "Edge", Vector3.new(14.1, 0.15, 14.1), ecf * CFrame.new(-56 + (b - 1) * 16, 2.45, 0), COL.Line, M.Neon, { CanCollide = false })
	end
	expo.Parent = cap

	-- Contract board and Nation Command: framed digital kiosks (prompts stay on the screen parts)
	local function kiosk(name, size, pos, text, color)
		local screen = part(cap, name, size, cf * CFrame.new(pos.X, pos.Y, pos.Z), Color3.fromRGB(12, 15, 20), M.SmoothPlastic)
		local g = label(screen, text, nil, color)
		g.TextLabel.FontFace = Font.fromName("RobotoMono", Enum.FontWeight.Bold)
		local base = cf * CFrame.new(pos.X, 0, pos.Z)
		part(cap, name .. "Frame", Vector3.new(size.X + 1.2, size.Y + 1.2, 1.4), cf * CFrame.new(pos.X, pos.Y, pos.Z + 0.3), COL.Graphite, M.Metal)
		part(cap, name .. "Canopy", Vector3.new(size.X + 4, 0.6, 5), cf * CFrame.new(pos.X, pos.Y + size.Y / 2 + 1.4, pos.Z - 1.6), COL.Graphite, M.Metal)
		part(cap, name .. "CanopyLight", Vector3.new(size.X + 3, 0.12, 0.25), cf * CFrame.new(pos.X, pos.Y + size.Y / 2 + 1.05, pos.Z - 4), color, M.Neon, { CanCollide = false })
		for _, x in ipairs({ -size.X / 2 - 0.4, size.X / 2 + 0.4 }) do
			part(cap, name .. "Leg", Vector3.new(1, pos.Y - size.Y / 2 + 0.2, 1), base * CFrame.new(x, 1 + (pos.Y - size.Y / 2) / 2, 0.3), COL.Graphite, M.Metal)
		end
		part(cap, name .. "Pad", Vector3.new(size.X + 6, 0.3, 8), base * CFrame.new(0, 1.15, -2), Color3.fromRGB(150, 147, 141), M.Concrete)
		return screen
	end
	local board = kiosk("ContractBoard", Vector3.new(24, 12, 1), Vector3.new(-60, 9.5, 60), "CONTRACT BOARD", Color3.fromRGB(242, 162, 58))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenContracts"
	prompt.ActionText = "Open contracts"
	prompt.ObjectText = "Contract Board"
	prompt.Parent = board

	local command = kiosk("NationCommand", Vector3.new(34, 14, 1), Vector3.new(60, 10.5, 60), nationName:upper() .. " COMMAND", COL.Line)
	local p2 = Instance.new("ProximityPrompt")
	p2.Name = "OpenCommand"
	p2.ActionText = "Open Nation Command"
	p2.ObjectText = "Nation Command"
	p2.Parent = command

	-- Travel pad: marked concrete pad with edge lights
	local pad = part(cap, "TravelPad", Vector3.new(14, 1, 14), cf * CFrame.new(0, 1.3, -60), Color3.fromRGB(70, 74, 80), M.Concrete)
	part(cap, "TravelPadRing", Vector3.new(0.1, 11, 11), cf * CFrame.new(0, 1.82, -60) * CFrame.Angles(0, 0, math.rad(90)), COL.Amber, M.SmoothPlastic,
		{ Shape = Enum.PartType.Cylinder, CanCollide = false })
	part(cap, "TravelPadInner", Vector3.new(0.11, 9.6, 9.6), cf * CFrame.new(0, 1.83, -60) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 74, 80), M.Concrete,
		{ Shape = Enum.PartType.Cylinder, CanCollide = false })
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		part(cap, "TravelPadLight" .. i, Vector3.new(0.5, 0.2, 0.5), cf * CFrame.new(math.cos(a) * 6.4, 1.85, -60 + math.sin(a) * 6.4), COL.Line, M.Neon, { CanCollide = false })
	end
	local p3 = Instance.new("ProximityPrompt")
	p3.Name = "Travel"
	p3.ActionText = "Fast travel"
	p3.ObjectText = "Test Ranges"
	p3.Parent = pad
	billboard(pad, "TEST RANGES", 6)

	CityBuilder.Dress(cap, cf, continent.Biome, #nationName * 131 + #continent.Id)

	cap.Parent = world
	return cap
end

---------------------------------------------------------------- Test ranges
-- Steel gate frame (8 beams) around an invisible waypoint ring: reads as real course hardware.
local function gateFrame(parent, cf, radius, color)
	local w = 2 * radius * math.tan(math.rad(22.5)) + 0.6
	for i = 0, 7 do
		local a = math.rad(i * 45)
		part(parent, "GateBeam", Vector3.new(1.2, 1.2, w), cf * CFrame.Angles(a, 0, 0) * CFrame.new(0, radius, 0),
			i % 2 == 0 and color or Color3.fromRGB(236, 232, 225), Enum.Material.Metal, { CanCollide = false })
		part(parent, "GateLight", Vector3.new(0.5, 0.4, 0.5), cf * CFrame.Angles(a, 0, 0) * CFrame.new(-0.7, radius - 0.4, 0), Color3.fromRGB(255, 236, 200),
			Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	end
end

local function launchPad(parent, cf)
	local pad = part(parent, "Start", Vector3.new(20, 1, 20), cf, Color3.fromRGB(150, 147, 141), Enum.Material.Concrete)
	part(parent, "StartRing", Vector3.new(0.1, 16, 16), cf * CFrame.new(0, 0.52, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(229, 179, 0),
		Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	part(parent, "StartInner", Vector3.new(0.11, 14.8, 14.8), cf * CFrame.new(0, 0.53, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 147, 141),
		Enum.Material.Concrete, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		part(parent, "PadLight", Vector3.new(0.6, 0.3, 0.6), cf * CFrame.new(c[1] * 9.3, 0.6, c[2] * 9.3), Color3.fromRGB(150, 205, 230), Enum.Material.Neon,
			{ CanCollide = false })
	end
	return pad
end

local function buildRanges(world, continent, center)
	local ranges = Instance.new("Folder")
	ranges.Name = continent.Id .. "_Ranges"
	local outward = center.Unit
	local base = center + outward * 700

	local function rangeRoot(name, offset)
		local m = Instance.new("Model")
		m.Name = name
		local cf = CFrame.lookAt(base + offset + Vector3.new(0, LAND_TOP, 0), base + offset + Vector3.new(0, LAND_TOP, 0) + outward)
		local pad = launchPad(m, cf)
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
		local rcf = dcf * CFrame.new(math.sin(i) * 40, 30 + (i % 3) * 15, -i * 60) * CFrame.Angles(0, math.rad(90), 0)
		local ring = part(drone, "Ring" .. i, Vector3.new(2, 24, 24), rcf, Color3.fromRGB(242, 162, 58), Enum.Material.SmoothPlastic,
			{ Shape = Enum.PartType.Cylinder, Transparency = 1, CanCollide = false })
		ring:SetAttribute("Waypoint", i)
		gateFrame(drone, rcf, 12, Color3.fromRGB(232, 102, 42))
	end

	-- Missile target field
	local missile, mcf = rangeRoot("MissileField", side * -150)
	for i = 1, 3 do
		local tcf = mcf * CFrame.new((i - 2) * 40, 10, -300 - i * 120)
		local t = part(missile, "Target" .. i, Vector3.new(16, 16, 1), tcf, Color3.fromRGB(236, 232, 225), Enum.Material.Wood)
		t:SetAttribute("Waypoint", i)
		for r, c in ipairs({ { 12, Color3.fromRGB(190, 40, 35) }, { 8, Color3.fromRGB(236, 232, 225) }, { 4, Color3.fromRGB(190, 40, 35) } }) do
			part(missile, "TargetRing" .. r, Vector3.new(0.12, c[1], c[1]), tcf * CFrame.new(0, 0, 0.56 + r * 0.02) * CFrame.Angles(0, math.rad(90), 0), c[2],
				Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder, CanCollide = false })
		end
		for _, x in ipairs({ -6, 6 }) do
			part(missile, "TargetLeg", Vector3.new(0.8, 10, 0.8), tcf * CFrame.new(x, -8, -0.8), Color3.fromRGB(70, 75, 82), Enum.Material.Metal)
		end
		part(missile, "TargetBerm", Vector3.new(30, 6, 10), tcf * CFrame.new(0, -7, -8), Color3.fromRGB(120, 100, 76), Enum.Material.Ground)
	end

	-- Robot obstacle arena
	local robot, rcf = rangeRoot("RobotArena", Vector3.zero)
	for i = 1, 10 do
		local ocf = rcf * CFrame.new(((i % 2) * 2 - 1) * 12, 2, -i * 18)
		part(robot, "Obstacle" .. i, Vector3.new(6, 3 + (i % 3) * 2, 6), ocf, Color3.fromRGB(160, 157, 150), Enum.Material.Concrete)
		part(robot, "ObstacleStripe" .. i, Vector3.new(6.1, 0.6, 6.1), ocf * CFrame.new(0, (3 + (i % 3) * 2) / 2 - 0.6, 0), Color3.fromRGB(242, 162, 58),
			Enum.Material.SmoothPlastic, { CanCollide = false })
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
	local spad = launchPad(sub, scf * CFrame.new(0, 12, 0))
	billboard(spad, "SubTrench", 10)
	part(sub, "Viewpoint", Vector3.new(2, 2, 2), scf * CFrame.new(0, 50, 60), Color3.new(1, 1, 1), nil, { Transparency = 1, CanCollide = false })
	for i = 1, 6 do
		local gcf = scf * CFrame.new(0, -12 - i * 5, -i * 90) * CFrame.Angles(0, math.rad(90), 0)
		local gate = part(sub, "Gate" .. i, Vector3.new(2, 30, 30), gcf, Color3.fromRGB(111, 174, 107), Enum.Material.SmoothPlastic,
			{ Shape = Enum.PartType.Cylinder, Transparency = 1, CanCollide = false })
		gate:SetAttribute("Waypoint", i)
		gateFrame(sub, gcf, 15, Color3.fromRGB(229, 179, 0))
	end
	sub.Parent = ranges

	ranges.Parent = world
	return ranges
end

---------------------------------------------------------------- Nature scatter
-- Trees and rock groups on open land, kept away from capitals and ranges. Raycasts find the ground.
local function scatterNature(world, capitalCenters)
	local folder = Instance.new("Folder")
	folder.Name = "Nature"
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	for ci, c in ipairs(Config.Continents) do
		local center = continentCenter(c)
		local rng = Random.new(ci * 7717)
		local rockMat = c.Biome == "Volcanic" and Enum.Material.Basalt or (c.Biome == "Tundra" and Enum.Material.Slate or Enum.Material.Rock)
		local rockCol = c.Biome == "Desert" and Color3.fromRGB(176, 140, 100) or Color3.fromRGB(112, 110, 106)
		local placed = 0
		for _ = 1, 260 do
			if placed >= 110 then
				break
			end
			local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * (CONTINENT_RADIUS - 120)
			local pos = center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local clear = (pos - (center + center.Unit * 700)).Magnitude > 520 -- range area
			for _, cc in ipairs(capitalCenters) do
				if (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(cc.X, 0, cc.Z)).Magnitude < 340 then
					clear = false
				end
			end
			if clear then
				local hit = workspace:Raycast(pos + Vector3.new(0, 400, 0), Vector3.new(0, -800, 0), params)
				if hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.85 then
					placed += 1
					if rng:NextNumber() < 0.7 and c.Biome ~= "Volcanic" then
						CityBuilder.Tree(folder, CFrame.new(hit.Position) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), c.Biome, rng, true)
					else
						CityBuilder.Rock(folder, hit.Position, rockMat, rockCol, rng)
					end
				end
			end
		end
		task.wait()
	end
	folder.Parent = world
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
-- Realistic look (art direction v2): Future lighting with soft sun shadows, physically tuned sky haze,
-- dynamic clouds, gentle bloom for practical lights, light filmic grade. Properties are always set, so a
-- rebuild updates an old place too.
local function buildLighting()
	local Lighting = game:GetService("Lighting")
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	pcall(function()
		game:GetService("MaterialService").Use2022Materials = true
	end)
	Lighting.ClockTime = 15.4
	Lighting.GeographicLatitude = 38
	Lighting.Brightness = 3
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.Ambient = Color3.fromRGB(58, 60, 66)
	Lighting.OutdoorAmbient = Color3.fromRGB(122, 126, 134)
	Lighting.ExposureCompensation = 0.1
	local function ensure(class, parent)
		local o = (parent or Lighting):FindFirstChildOfClass(class)
		if not o then
			o = Instance.new(class)
			o.Parent = parent or Lighting
		end
		return o
	end
	local atm = ensure("Atmosphere")
	atm.Density = 0.3
	atm.Offset = 0.12
	atm.Color = Color3.fromRGB(199, 208, 218)
	atm.Decay = Color3.fromRGB(104, 112, 124)
	atm.Glare = 0.3
	atm.Haze = 1.4
	local sky = ensure("Sky")
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 9
	sky.StarCount = 1500
	local bloom = ensure("BloomEffect")
	bloom.Intensity = 0.55
	bloom.Size = 28
	bloom.Threshold = 1.5
	local rays = ensure("SunRaysEffect")
	rays.Intensity = 0.05
	rays.Spread = 0.75
	local cc = ensure("ColorCorrectionEffect")
	cc.Brightness = 0.02
	cc.Contrast = 0.12
	cc.Saturation = 0.04
	cc.TintColor = Color3.fromRGB(255, 249, 242)
	local clouds = ensure("Clouds", workspace.Terrain)
	clouds.Cover = 0.55
	clouds.Density = 0.62
	clouds.Color = Color3.fromRGB(250, 250, 252)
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
	local capitalCenters = {}
	for _, c in ipairs(Config.Continents) do
		local center = continentCenter(c)
		local side = center.Unit:Cross(Vector3.yAxis).Unit
		for i, n in ipairs(c.Nations) do
			local pos = center + side * (i == 1 and -450 or 450) + Vector3.new(0, LAND_TOP + 3, 0) -- plaza top at LAND_TOP + 4
			buildCapital(capitals, c, n, CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)), Teams[n].TeamColor)
			table.insert(capitalCenters, pos)
		end
		buildRanges(world, c, center)
	end
	scatterNature(world, capitalCenters)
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
