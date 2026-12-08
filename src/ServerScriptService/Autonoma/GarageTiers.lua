-- Garage tiers: the same plot grows from Garage (1) to Workshop (2) to Factory (3).
-- Apply() is idempotent: it removes the previous tier kit and builds the requested one.
-- Workshop.lua decides when a player reaches a tier; UpgradeFX.lua (client) animates the change.

local GarageTiers = {}

GarageTiers.Names = { "Garage", "Workshop", "Factory" }
GarageTiers.Unlocks = {
	"Your first workshop",
	"Wind tunnel aero lab, titanium cladding, more light",
	"White factory hall, conveyor line, flagship display wall",
}

-- Rank index (Config.Ranks) -> tier. Workshop at Expo Exhibitor, Factory at Prime Contractor.
function GarageTiers.ForRank(rankIndex)
	if rankIndex >= 5 then
		return 3
	elseif rankIndex >= 3 then
		return 2
	end
	return 1
end

local rgb = Color3.fromRGB
local COL = {
	Orange = rgb(232, 102, 42), Graphite = rgb(30, 33, 37), Steel = rgb(51, 54, 58), Yellow = rgb(229, 179, 0),
	Lamp = rgb(255, 215, 161), Plaster = rgb(207, 202, 193), Cladding = rgb(125, 131, 138), CladDark = rgb(84, 89, 96),
	Floor1 = rgb(62, 66, 72), Floor2 = rgb(78, 83, 90), Floor3 = rgb(196, 198, 200), Rubber = rgb(36, 37, 39),
	Panel1 = rgb(70, 76, 84), Panel2 = rgb(128, 134, 142), Panel3 = rgb(226, 224, 219), Plinth1 = rgb(43, 47, 53),
	Plinth2 = rgb(58, 63, 70), Plinth3 = rgb(150, 154, 160), Amber = rgb(242, 162, 58), Line = rgb(170, 212, 232),
	Glass = rgb(150, 185, 205), Holo = rgb(94, 170, 214), White = rgb(226, 224, 219), Screen = rgb(12, 15, 20),
}

local function part(parent, name, size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function lightBar(parent, name, cf, length)
	local bar = part(parent, name, Vector3.new(length, 0.25, 1), cf, rgb(236, 240, 244), Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	part(parent, name .. "Housing", Vector3.new(length + 0.6, 0.35, 1.6), cf * CFrame.new(0, 0.3, 0), COL.Graphite, Enum.Material.Metal, { CanCollide = false })
	local l = Instance.new("SurfaceLight")
	l.Face = Enum.NormalId.Bottom
	l.Angle = 120
	l.Range = 24
	l.Brightness = 1.4
	l.Color = rgb(225, 236, 248)
	l.Shadows = false
	l.Parent = bar
end

-- A ring of 8 flat panels around the X axis: an octagonal tube section from x0 to x1.
local function tube(parent, name, at, x0, x1, radius, color, material, props, glassSides)
	local len = x1 - x0
	local w = 2 * radius * math.tan(math.rad(22.5)) + 0.05
	for i = 0, 7 do
		local a = math.rad(i * 45)
		local glass = glassSides and i ~= 4 -- keep the floor panel solid
		part(parent, name .. i, Vector3.new(len, 0.35, w), at((x0 + x1) / 2, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, radius, 0),
			-- see-through panels are SmoothPlastic, not Glass: Glass hides beams and particles behind it
			glass and COL.Glass or color, glass and Enum.Material.SmoothPlastic or material, glass and { Transparency = 0.82, CastShadow = false, Reflectance = 0.15 } or props)
	end
end

local function lightRing(parent, name, at, x, radius)
	local w = 2 * radius * math.tan(math.rad(22.5)) + 0.05
	for i = 0, 7 do
		part(parent, name .. i, Vector3.new(0.25, 0.4, w), at(x, 0, 0) * CFrame.Angles(math.rad(i * 45), 0, 0) * CFrame.new(0, radius + 0.05, 0),
			COL.Amber, Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	end
end

-- Wind tunnel aero lab behind the garage (local z 32..70). Air flows from the inlet (-X) to the fan (+X).
-- Names GarageFX relies on: WindTunnel (folder), TunnelSting (model mount), FanHub + FanBlade1..6,
-- AeroDisplay (data screen), TunnelConsole (+ ProximityPrompt "RunWindTunnel").
local function windTunnel(kit, at0)
	local lab = Instance.new("Folder")
	lab.Name = "WindTunnel"
	local M = Enum.Material
	local noCol = { CanCollide = false }
	part(lab, "AeroPad", Vector3.new(66, 1.4, 40), at0(0, -0.2, 51), rgb(58, 62, 68), M.Concrete)
	part(lab, "AeroPadEdge", Vector3.new(66, 0.08, 0.3), at0(0, 0.54, 70.9), COL.Line, M.Neon, noCol)
	local Y, Z = 8.5, 50
	local at = function(x, y, z)
		return at0(x, Y + y, Z + z)
	end
	-- sections: inlet (wide), contraction, glass test section, diffuser, fan housing
	tube(lab, "Inlet", at, -31, -24, 7.2, COL.Panel3, M.SmoothPlastic)
	tube(lab, "Contraction", at, -24, -15, 5.8, COL.Panel3, M.SmoothPlastic)
	tube(lab, "TestSection", at, -15, -1, 5.2, COL.Graphite, M.Metal, nil, true)
	tube(lab, "Diffuser", at, -1, 13, 5.8, COL.Panel3, M.SmoothPlastic)
	tube(lab, "FanHousing", at, 13, 20, 7.2, COL.Graphite, M.Metal)
	lightRing(lab, "RingA", at, -15, 5.2)
	lightRing(lab, "RingB", at, -1, 5.2)
	part(lab, "TopLine", Vector3.new(44, 0.15, 0.3), at(-9, 6.0, 0), COL.Line, M.Neon, noCol)
	-- inlet honeycomb screen (flow straightener)
	part(lab, "Honeycomb", Vector3.new(0.3, 12.4, 12.4), at(-30.6, 0, 0), rgb(90, 96, 104), M.DiamondPlate, { Transparency = 0.55, CanCollide = false })
	-- fan: hub + six blades, spun by GarageFX
	part(lab, "FanHub", Vector3.new(2.4, 3.2, 3.2), at(16.5, 0, 0), COL.Graphite, M.Metal, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	for i = 1, 6 do
		part(lab, "FanBlade" .. i, Vector3.new(0.3, 5.6, 1.8), at(16.5, 0, 0) * CFrame.Angles(math.rad(i * 60), 0, 0) * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, math.rad(25), 0),
			COL.Panel2, M.Metal, { CanCollide = false })
	end
	part(lab, "FanNose", Vector3.new(1, 1.2, 1.2), at(15, 0, 0), COL.Amber, M.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false })
	-- sting: the model mount in the middle of the test section
	part(lab, "StingPost", Vector3.new(0.4, 4.6, 0.4), at(-8, -2.7, 0), COL.Graphite, M.Metal, noCol)
	part(lab, "TunnelSting", Vector3.new(0.6, 0.6, 0.6), at(-8, -0.2, 0), COL.Amber, M.Metal, noCol)
	-- supports
	for i, x in ipairs({ -27, -12, 3, 17 }) do
		part(lab, "LegN" .. i, Vector3.new(1, Y - 5, 1), at(x, -(Y - 0.6) / 2 - 2.6, -4.2), COL.Graphite, M.Metal)
		part(lab, "LegS" .. i, Vector3.new(1, Y - 5, 1), at(x, -(Y - 0.6) / 2 - 2.6, 4.2), COL.Graphite, M.Metal)
		part(lab, "Cradle" .. i, Vector3.new(1.2, 0.8, 9.4), at(x, -5.6, 0), COL.Graphite, M.Metal)
	end
	-- label on the tunnel side facing the boulevard
	local plate = part(lab, "LabSign", Vector3.new(14, 2, 0.2), at(5, 0, 6.1), COL.Graphite, M.SmoothPlastic, noCol)
	plate.CFrame = plate.CFrame * CFrame.Angles(0, math.pi, 0)
	local g = Instance.new("SurfaceGui")
	g.CanvasSize = Vector2.new(700, 100)
	g.LightInfluence = 0
	g.Parent = plate
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "AERO LAB  //  WT-01"
	t.TextScaled = true
	t.FontFace = Font.fromName("RobotoMono", Enum.FontWeight.Bold)
	t.TextColor3 = COL.Line
	t.Parent = g
	-- console and data screen on the boulevard side
	local console = part(lab, "TunnelConsole", Vector3.new(5, 3.2, 1.6), at0(-8, 2.1, 64), COL.Graphite, M.Metal)
	part(lab, "ConsoleTop", Vector3.new(5, 0.15, 2.2), at0(-8, 3.8, 64.2) * CFrame.Angles(math.rad(18), 0, 0), COL.Holo, M.Neon, noCol)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RunWindTunnel"
	prompt.ActionText = "Run wind tunnel"
	prompt.ObjectText = "Aero Lab"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = console
	part(lab, "DisplayPost", Vector3.new(0.6, 4, 0.6), at0(22, 2.5, 65), COL.Graphite, M.Metal)
	local disp = part(lab, "AeroDisplay", Vector3.new(14, 7, 0.3), at0(22, 7.9, 65) * CFrame.Angles(0, math.pi, 0), COL.Screen, M.SmoothPlastic, noCol)
	part(lab, "AeroDisplayFrame", Vector3.new(14.4, 0.15, 0.32), at0(22, 11.45, 65), COL.Line, M.Neon, noCol)
	local dg = Instance.new("SurfaceGui")
	dg.Name = "Idle"
	dg.CanvasSize = Vector2.new(700, 350)
	dg.LightInfluence = 0
	dg.Parent = disp
	local dt = Instance.new("TextLabel")
	dt.Size = UDim2.fromScale(1, 1)
	dt.BackgroundTransparency = 1
	dt.Text = "WIND TUNNEL STANDBY"
	dt.TextSize = 40
	dt.FontFace = Font.fromName("RobotoMono", Enum.FontWeight.Bold)
	dt.TextColor3 = rgb(80, 92, 104)
	dt.Parent = dg
	lab.Parent = kit
end

-- Recolour the shared shell (walls, floor) for a tier. Same instances, so nothing pops in or out.
local function shell(plot, tier)
	for _, w in ipairs({ "Back", "Left", "Right" }) do
		local p = plot:FindFirstChild(w .. "Wall")
		if p then
			p.Color = ({ COL.Panel1, COL.Panel2, COL.Panel3 })[tier]
			p.Material = tier == 3 and Enum.Material.SmoothPlastic or Enum.Material.Metal
		end
		local pl = plot:FindFirstChild(w .. "Plinth")
		if pl then
			pl.Color = ({ COL.Plinth1, COL.Plinth2, COL.Plinth3 })[tier]
		end
	end
	local floor = plot:FindFirstChild("Floor")
	if floor then
		floor.Color = ({ COL.Floor1, COL.Floor2, COL.Floor3 })[tier]
	end
end

function GarageTiers.Apply(plot, tier)
	tier = math.clamp(tier or 1, 1, 3)
	local old = plot:FindFirstChild("TierKit")
	if old then
		old:Destroy()
	end
	shell(plot, tier)
	plot:SetAttribute("Tier", tier)
	if tier == 1 then
		return
	end
	local floor = plot:FindFirstChild("Floor")
	if not floor then
		return
	end
	local cf = floor.CFrame * CFrame.new(0, -0.6, 0) -- plot origin (floor sits 0.6 above it)
	local at = function(x, y, z)
		return cf * CFrame.new(x, y, z)
	end
	local kit = Instance.new("Folder")
	kit.Name = "TierKit"
	-- Workshop (2): wind tunnel aero lab, extra light bars, amber sign stripe, walkway light
	windTunnel(kit, at)
	lightBar(kit, "LightBarW", at(-18, 19.0, 1), 14)
	lightBar(kit, "LightBarE", at(18, 19.0, 1), 14)
	part(kit, "SignStripe", Vector3.new(26, 0.4, 0.45), at(0, 25.8, -31.2), COL.Amber, Enum.Material.Neon, { CanCollide = false })
	part(kit, "Walkway", Vector3.new(0.3, 0.06, 50), at(-24.8, 0.76, 0), COL.Line, Enum.Material.Neon, { CanCollide = false })
	if tier >= 3 then
		-- Factory (3): conveyor in front of the storage towers, andon beacon, flagship display wall
		part(kit, "ConveyorBelt", Vector3.new(44, 0.5, 3), at(0, 2.6, 22.6), COL.Rubber, Enum.Material.Rubber)
		part(kit, "ConveyorRailN", Vector3.new(44, 0.6, 0.3), at(0, 2.9, 21.0), COL.Graphite, Enum.Material.Metal)
		part(kit, "ConveyorRailS", Vector3.new(44, 0.6, 0.3), at(0, 2.9, 24.2), COL.Graphite, Enum.Material.Metal)
		part(kit, "ConveyorLight", Vector3.new(44, 0.1, 0.12), at(0, 3.25, 20.86), COL.Amber, Enum.Material.Neon, { CanCollide = false })
		for i, x in ipairs({ -20, -7, 7, 20 }) do
			part(kit, "ConveyorLeg" .. i, Vector3.new(0.5, 2.2, 3), at(x, 1.4, 22.6), COL.Steel, Enum.Material.Metal)
		end
		part(kit, "AndonPole", Vector3.new(0.3, 2.4, 0.3), at(28.2, 15.4, -28.2), COL.Steel, Enum.Material.Metal)
		for i, c in ipairs({ rgb(111, 174, 107), rgb(242, 162, 58), rgb(217, 83, 74) }) do
			part(kit, "Andon" .. i, Vector3.new(0.7, 0.6, 0.7), at(28.2, 16.6 + i * 0.62, -28.2), c, i == 1 and Enum.Material.Neon or Enum.Material.SmoothPlastic,
				{ Shape = Enum.PartType.Cylinder, Orientation = Vector3.new(0, 0, 90) })
		end
		part(kit, "Case3a", Vector3.new(2.4, 1.6, 2.2), at(-4, 3.65, 22.6), COL.White, Enum.Material.SmoothPlastic)
		part(kit, "Case3b", Vector3.new(2.4, 1.6, 2.2), at(12, 3.65, 22.6), COL.Amber, Enum.Material.SmoothPlastic)
		part(kit, "OpsWallBezel", Vector3.new(30.6, 6.8, 0.3), at(0, 15.2, 29.35), COL.Graphite, Enum.Material.Metal, { CanCollide = false })
		local ops = part(kit, "OpsWall", Vector3.new(30, 6.2, 0.12), at(0, 15.2, 29.15) * CFrame.Angles(0, math.pi, 0), COL.Screen, Enum.Material.SmoothPlastic, { CanCollide = false })
		ops:SetAttribute("Screen", "Flagship")
		part(kit, "OpsWallLine", Vector3.new(30.6, 0.15, 0.35), at(0, 11.7, 29.2), COL.Line, Enum.Material.Neon, { CanCollide = false })
	end
	kit.Parent = plot
end

return GarageTiers
