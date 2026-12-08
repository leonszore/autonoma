-- City dressing for each capital: makes the plaza read as a real near-future city block.
-- Sidewalks with curbs, road markings and crosswalks, street lights, biome trees in planters, benches,
-- bollards, parked utility trucks, a perimeter wall and a ring of high-rise buildings.
-- Everything is anchored and decorative; gameplay objects (plots, expo booths, prompts) are untouched.

local CityBuilder = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local COL = {
	Curb = rgb(168, 165, 158), Walk = rgb(156, 152, 146), Paint = rgb(232, 230, 224), PaintY = rgb(229, 179, 0),
	Pole = rgb(52, 56, 62), Lamp = rgb(240, 236, 226), Wood = rgb(96, 74, 54), Planter = rgb(120, 118, 114),
	Soil = rgb(70, 54, 40), Steel = rgb(70, 75, 82), Glass = rgb(92, 112, 128), Concrete = rgb(176, 172, 165),
	Dark = rgb(38, 41, 46), Truck = rgb(226, 224, 219), Amber = rgb(242, 162, 58), Rubber = rgb(30, 30, 32),
}
local LEAF = {
	Plains = { rgb(76, 112, 58), rgb(92, 128, 64), rgb(64, 98, 50) },
	Jungle = { rgb(48, 104, 52), rgb(60, 120, 58), rgb(40, 88, 44) },
	Tundra = { rgb(52, 78, 62), rgb(60, 86, 70), rgb(46, 70, 56) },
	Desert = { rgb(98, 120, 62), rgb(110, 130, 70), rgb(88, 108, 56) },
	Volcanic = { rgb(70, 82, 58), rgb(80, 92, 64), rgb(62, 72, 52) },
	Islands = { rgb(72, 126, 64), rgb(86, 140, 70), rgb(64, 112, 56) },
}

local function part(parent, name, size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	p.Parent = parent
	return p
end
local deco = { CanCollide = false, CastShadow = false }

---------------------------------------------------------------- street furniture
local function streetLight(parent, cf, armDir)
	-- cf at ground level; armDir = +1/-1 along local X toward the road
	part(parent, "LightBase", Vector3.new(1.2, 0.6, 1.2), cf * CFrame.new(0, 0.3, 0), COL.Pole, M.Metal)
	part(parent, "LightPole", Vector3.new(0.5, 16, 0.5), cf * CFrame.new(0, 8.3, 0), COL.Pole, M.Metal)
	part(parent, "LightArm", Vector3.new(4.5, 0.35, 0.35), cf * CFrame.new(armDir * 2.1, 16.1, 0), COL.Pole, M.Metal)
	local head = part(parent, "LightHead", Vector3.new(2.6, 0.4, 1.1), cf * CFrame.new(armDir * 4.2, 15.9, 0), COL.Pole, M.Metal)
	local lens = part(parent, "LightLens", Vector3.new(2.2, 0.08, 0.8), cf * CFrame.new(armDir * 4.2, 15.66, 0), COL.Lamp, M.Neon, deco)
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Bottom
	l.Angle = 100
	l.Range = 30
	l.Brightness = 1.4
	l.Color = rgb(255, 232, 200)
	l.Shadows = false
	l.Parent = lens
	return head
end

local function bench(parent, cf)
	part(parent, "BenchSeat", Vector3.new(5, 0.25, 1.4), cf * CFrame.new(0, 1.5, 0), COL.Wood, M.Wood)
	part(parent, "BenchBack", Vector3.new(5, 1.2, 0.2), cf * CFrame.new(0, 2.3, 0.65) * CFrame.Angles(math.rad(-10), 0, 0), COL.Wood, M.Wood)
	for _, x in ipairs({ -2, 2 }) do
		part(parent, "BenchLeg", Vector3.new(0.25, 1.4, 1.3), cf * CFrame.new(x, 0.75, 0), COL.Pole, M.Metal)
	end
end

local function bin(parent, cf)
	part(parent, "Bin", Vector3.new(1.4, 2.2, 1.4), cf * CFrame.new(0, 1.1, 0), COL.Steel, M.Metal, { Shape = Enum.PartType.Cylinder,
		Orientation = Vector3.new(0, 0, 90) })
end

local function bollard(parent, cf)
	part(parent, "Bollard", Vector3.new(2, 0.6, 0.6), cf * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)), COL.Pole, M.Metal, { Shape = Enum.PartType.Cylinder })
	part(parent, "BollardBand", Vector3.new(0.15, 0.62, 0.62), cf * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, 0, math.rad(90)), COL.Amber, M.SmoothPlastic,
		{ Shape = Enum.PartType.Cylinder, CanCollide = false })
end

---------------------------------------------------------------- trees by biome
local function tree(parent, cf, biome, rng, wild)
	local leaves = LEAF[biome] or LEAF.Plains
	local m = Instance.new("Model")
	m.Name = "Tree"
	if wild then
		cf = cf * CFrame.new(0, -1, 0) -- no planter: trunk starts at the ground
	else
		-- planter box with soil
		part(m, "Planter", Vector3.new(4.4, 1, 4.4), cf * CFrame.new(0, 0.5, 0), COL.Planter, M.Concrete)
		part(m, "Soil", Vector3.new(3.8, 0.1, 3.8), cf * CFrame.new(0, 1.02, 0), COL.Soil, M.Ground, deco)
	end
	local s = rng:NextNumber(0.85, 1.2)
	if biome == "Tundra" then
		-- conifer: trunk + stacked tapering tiers
		part(m, "Trunk", Vector3.new(0.7, 4 * s, 0.7), cf * CFrame.new(0, 1 + 2 * s, 0), COL.Wood, M.Wood)
		for i = 0, 3 do
			local r = (4.4 - i * 0.95) * s
			part(m, "Tier" .. i, Vector3.new(2.6 * s, r, r), cf * CFrame.new(0, 3.2 * s + i * 2.1 * s, 0) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(90)),
				leaves[(i % 3) + 1], M.LeafyGrass, { Shape = Enum.PartType.Cylinder, CastShadow = true })
		end
		part(m, "Snow", Vector3.new(0.6 * s, 1.6 * s, 1.6 * s), cf * CFrame.new(0, 3.2 * s + 3 * 2.1 * s + 1.2 * s, 0) * CFrame.Angles(0, 0, math.rad(90)),
			rgb(236, 240, 244), M.Snow, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	elseif biome == "Desert" or biome == "Islands" then
		-- palm: leaning segmented trunk + drooping fronds
		local lean = CFrame.Angles(math.rad(rng:NextNumber(-6, 6)), 0, math.rad(rng:NextNumber(-6, 6)))
		local top = cf * CFrame.new(0, 1, 0) * lean
		for i = 0, 4 do
			part(m, "Trunk" .. i, Vector3.new(0.9 - i * 0.06, 2.4 * s, 0.9 - i * 0.06), top * CFrame.new(0, 1.2 * s + i * 2.3 * s, 0), COL.Wood, M.Wood)
		end
		local crown = top * CFrame.new(0, 11.6 * s, 0)
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2
			part(m, "Frond" .. i, Vector3.new(0.9, 0.15, 5.2 * s), crown * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.4, 2.3 * s) * CFrame.Angles(math.rad(-22), 0, 0),
				leaves[(i % 3) + 1], M.LeafyGrass, { CanCollide = false })
		end
	else
		-- deciduous: trunk, two branches, three overlapping leaf masses
		part(m, "Trunk", Vector3.new(0.8, 5 * s, 0.8), cf * CFrame.new(0, 1 + 2.5 * s, 0), COL.Wood, M.Wood)
		part(m, "BranchA", Vector3.new(0.45, 2.6 * s, 0.45), cf * CFrame.new(0.7, 5.4 * s, 0) * CFrame.Angles(0, 0, math.rad(-35)), COL.Wood, M.Wood, deco)
		part(m, "BranchB", Vector3.new(0.45, 2.4 * s, 0.45), cf * CFrame.new(-0.6, 5.6 * s, 0.3) * CFrame.Angles(math.rad(20), 0, math.rad(30)), COL.Wood, M.Wood, deco)
		for i, off in ipairs({ Vector3.new(0, 7.4, 0), Vector3.new(1.6, 6.6, 0.8), Vector3.new(-1.4, 6.8, -0.9) }) do
			local r = (i == 1 and 5.2 or 3.8) * s * rng:NextNumber(0.9, 1.1)
			part(m, "Leaves" .. i, Vector3.new(r, r * 0.85, r), cf * CFrame.new(off * s), leaves[i], M.LeafyGrass,
				{ Shape = Enum.PartType.Ball, CanCollide = false })
		end
	end
	m.Parent = parent
end

---------------------------------------------------------------- vehicles
local function truck(parent, cf, rng)
	local m = Instance.new("Model")
	m.Name = "UtilityTruck"
	local body = rng:NextNumber() < 0.5 and COL.Truck or rgb(58, 62, 68)
	part(m, "Chassis", Vector3.new(4.6, 0.6, 13), cf * CFrame.new(0, 1.5, 0), COL.Dark, M.Metal)
	part(m, "Cab", Vector3.new(4.6, 3.6, 3.4), cf * CFrame.new(0, 3.6, -4.6), body, M.SmoothPlastic)
	part(m, "Windshield", Vector3.new(4.2, 1.6, 0.1), cf * CFrame.new(0, 4.4, -6.32) * CFrame.Angles(math.rad(-8), 0, 0), rgb(40, 52, 62), M.Glass,
		{ Transparency = 0.2, CanCollide = false })
	part(m, "Box", Vector3.new(4.8, 4.6, 8.6), cf * CFrame.new(0, 4.1, 1.9), COL.Truck, M.SmoothPlastic)
	part(m, "BoxStripe", Vector3.new(4.85, 0.35, 8.65), cf * CFrame.new(0, 2.6, 1.9), COL.Amber, M.SmoothPlastic, deco)
	part(m, "Bumper", Vector3.new(4.8, 0.6, 0.4), cf * CFrame.new(0, 1.7, -6.5), COL.Dark, M.Metal)
	for _, l in ipairs({ -1.7, 1.7 }) do
		part(m, "Headlight", Vector3.new(0.9, 0.4, 0.1), cf * CFrame.new(l, 2.6, -6.31), rgb(236, 240, 244), M.Neon, deco)
		part(m, "Taillight", Vector3.new(0.6, 0.4, 0.1), cf * CFrame.new(l * 1.1, 2.1, 6.26), rgb(180, 30, 30), M.Neon, deco)
	end
	for _, w in ipairs({ { -2.35, -4.4 }, { 2.35, -4.4 }, { -2.35, 3.2 }, { 2.35, 3.2 }, { -2.35, 5 }, { 2.35, 5 } }) do
		part(m, "Wheel", Vector3.new(0.9, 2.4, 2.4), cf * CFrame.new(w[1], 1.2, w[2]), COL.Rubber, M.Rubber, { Shape = Enum.PartType.Cylinder })
	end
	m.Parent = parent
end

---------------------------------------------------------------- buildings
local function tower(parent, cf, w, d, h, rng, idx)
	local m = Instance.new("Model")
	m.Name = "Tower" .. idx
	local glassCol = rng:NextNumber() < 0.5 and COL.Glass or rgb(70, 86, 98)
	local frame = rng:NextNumber() < 0.5 and COL.Concrete or rgb(64, 68, 74)
	-- podium, curtain-wall shaft, floor bands, crown, rooftop plant, warning light
	part(m, "Footing", Vector3.new(w + 4, 10, d + 4), cf * CFrame.new(0, -4, 0), frame, M.Concrete)
	part(m, "Podium", Vector3.new(w + 2, 8, d + 2), cf * CFrame.new(0, 5, 0), frame, M.Concrete)
	part(m, "Lobby", Vector3.new(w + 2.1, 5, d - 4), cf * CFrame.new(0, 3.5, 0), rgb(40, 50, 58), M.Glass, { Transparency = 0.15 })
	part(m, "Shaft", Vector3.new(w, h, d), cf * CFrame.new(0, 9 + h / 2, 0), glassCol, M.Glass, { Reflectance = 0.25 })
	local floors = math.floor(h / 12)
	for f = 1, floors do
		part(m, "Band" .. f, Vector3.new(w + 0.3, 0.8, d + 0.3), cf * CFrame.new(0, 9 + f * 12 - 0.4, 0), frame, M.Concrete, deco)
	end
	for _, x in ipairs({ -w / 2, w / 2 }) do
		for _, z in ipairs({ -d / 2, d / 2 }) do
			part(m, "Corner", Vector3.new(1.2, h, 1.2), cf * CFrame.new(x, 9 + h / 2, z), frame, M.Concrete, deco)
		end
	end
	part(m, "Crown", Vector3.new(w + 1, 2.4, d + 1), cf * CFrame.new(0, 9 + h + 1.2, 0), frame, M.Concrete)
	part(m, "PlantA", Vector3.new(w * 0.35, 4, d * 0.3), cf * CFrame.new(-w * 0.18, 9 + h + 4.4, d * 0.1), rgb(96, 100, 106), M.Metal)
	part(m, "PlantB", Vector3.new(w * 0.25, 3, d * 0.25), cf * CFrame.new(w * 0.22, 9 + h + 3.9, -d * 0.15), rgb(96, 100, 106), M.Metal)
	part(m, "Mast", Vector3.new(0.4, 10, 0.4), cf * CFrame.new(w * 0.3, 9 + h + 7.4, d * 0.3), COL.Pole, M.Metal, deco)
	part(m, "Beacon", Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(w * 0.3, 9 + h + 12.6, d * 0.3), rgb(220, 40, 40), M.Neon, { Shape = Enum.PartType.Ball, CanCollide = false })
	m.Parent = parent
end

CityBuilder.Tree = tree

-- A natural rock group: two or three overlapping, randomly rotated blocks
function CityBuilder.Rock(parent, pos, material, color, rng)
	local m = Instance.new("Model")
	m.Name = "Rock"
	local s = rng:NextNumber(3, 9)
	for i = 1, rng:NextInteger(2, 3) do
		local size = Vector3.new(s * rng:NextNumber(0.6, 1.2), s * rng:NextNumber(0.4, 0.8), s * rng:NextNumber(0.6, 1.2))
		part(m, "Stone", size, CFrame.new(pos + Vector3.new(rng:NextNumber(-s, s) * 0.5, size.Y * 0.25, rng:NextNumber(-s, s) * 0.5))
			* CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6.28), rng:NextNumber(-0.4, 0.4)), color, material)
	end
	m.Parent = parent
end

---------------------------------------------------------------- main
-- cap: capital model; cf: plaza centre at street level (plaza top = cf.Y + 1); biome: continent biome name
function CityBuilder.Dress(cap, cf, biome, seed)
	local rng = Random.new(seed or 1)
	local city = Instance.new("Folder")
	city.Name = "City"
	local at = function(x, y, z)
		return cf * CFrame.new(x, y, z)
	end
	local G = 1.0 -- plaza surface (local y)
	-- sidewalks with curbs along the boulevard (road x = -18..18)
	for s = -1, 1, 2 do
		part(city, "Sidewalk", Vector3.new(8, 0.5, 400), at(s * 22, G + 0.25, 0), COL.Walk, M.Concrete)
		part(city, "Curb", Vector3.new(0.6, 0.6, 400), at(s * 18.3, G + 0.3, 0), COL.Curb, M.Concrete)
		part(city, "EdgeLine", Vector3.new(0.4, 0.04, 396), at(s * 16.6, G + 0.32, 0), COL.Paint, M.SmoothPlastic, deco)
	end
	-- dashed centre line, crosswalks at the spawn and at the expo
	for z = -194, 194, 12 do
		if math.abs(z) > 12 then
			part(city, "Dash", Vector3.new(0.4, 0.04, 6), at(0, G + 0.32, z), COL.PaintY, M.SmoothPlastic, deco)
		end
	end
	for _, zc in ipairs({ -26, 112 }) do
		for x = -15, 15, 3 do
			part(city, "Zebra", Vector3.new(1.6, 0.04, 6), at(x, G + 0.32, zc), COL.Paint, M.SmoothPlastic, deco)
		end
	end
	-- service roads: edge lines and dashes
	for _, rx in ipairs({ -190, 190 }) do
		for s = -1, 1, 2 do
			part(city, "SvcEdge", Vector3.new(0.35, 0.04, 396), at(rx + s * 13.6, G + 0.32, 0), COL.Paint, M.SmoothPlastic, deco)
		end
		for z = -190, 190, 14 do
			part(city, "SvcDash", Vector3.new(0.35, 0.04, 6), at(rx, G + 0.32, z), COL.Paint, M.SmoothPlastic, deco)
		end
	end
	-- paving joints across the plaza (one every 24 studs)
	for i = -8, 8 do
		local o = i * 24
		if math.abs(o) > 26 then
			part(city, "JointX", Vector3.new(0.15, 0.03, 420), at(o, G + 0.02, 0), rgb(124, 120, 114), M.SmoothPlastic, deco)
		end
		part(city, "JointZ", Vector3.new(420, 0.03, 0.15), at(0, G + 0.02, o), rgb(124, 120, 114), M.SmoothPlastic, deco)
	end
	-- street lights, trees, benches, bins and bollards along both sidewalks
	for i, z in ipairs({ -180, -150, -120, -90, -60, -30, 30, 60, 90 }) do -- the expo hall covers z > 115
		for s = -1, 1, 2 do
			local base = at(s * 22, G + 0.5, z)
			if i % 2 == 1 then
				streetLight(city, at(s * 19.6, G + 0.5, z), -s)
			else
				tree(city, at(s * 23.5, G + 0.5, z), biome, rng)
			end
			if i % 3 == 0 then
				bench(city, base * CFrame.new(s * 1.6, 0, 9) * CFrame.Angles(0, math.rad(s * -90), 0))
				bin(city, base * CFrame.new(s * 2.4, 0, 13))
			end
		end
	end
	for _, z in ipairs({ -8, 8 }) do
		for x = -14, 14, 4 do
			bollard(city, at(x, G, z == -8 and -12 or 12) * CFrame.new(0, 0, 0))
		end
	end
	-- parked utility trucks on the outer lane of the service roads, between the garages
	for _, rx in ipairs({ -199, 199 }) do
		for _, z in ipairs({ -112, -37, 37 }) do
			if rng:NextNumber() < 0.75 then
				truck(city, at(rx, G, z + rng:NextNumber(-6, 6)) * CFrame.Angles(0, rng:NextNumber() < 0.5 and 0 or math.pi, 0), rng)
			end
		end
	end
	-- trees in the green strips between the garages and the boulevard
	for _, x in ipairs({ -50, 50 }) do -- clear of the garage aero labs (x beyond 69)
		for _, z in ipairs({ -186, -110, -36, 20 }) do -- keeps the kiosk screens (z 60) in view
			tree(city, at(x, G, z), biome, rng)
		end
	end
	-- perimeter wall with openings for the roads
	for s = -1, 1, 2 do
		for _, seg in ipairs({ { -103, 134 }, { 103, 134 } }) do -- gaps for the boulevard and both service roads
			part(city, "WallZ", Vector3.new(seg[2], 2.4, 1), at(seg[1], G + 1.2, s * 209.5), COL.Concrete, M.Concrete)
			part(city, "WallZCap", Vector3.new(seg[2], 0.3, 1.3), at(seg[1], G + 2.55, s * 209.5), COL.Dark, M.Metal)
		end
		for _, seg in ipairs({ { -100, 176 }, { 100, 176 } }) do
			part(city, "WallX", Vector3.new(1, 2.4, seg[2]), at(s * 209.5, G + 1.2, seg[1]), COL.Concrete, M.Concrete)
			part(city, "WallXCap", Vector3.new(1.3, 0.3, seg[2]), at(s * 209.5, G + 2.55, seg[1]), COL.Dark, M.Metal)
		end
	end
	-- skyline: high-rise ring just outside the plaza (on the cleared ground, radius < 300)
	local idx = 0
	local spots = {}
	for _, z in ipairs({ -150, -60, 40, 140 }) do
		table.insert(spots, { -248, z })
		table.insert(spots, { 248, z })
	end
	for _, x in ipairs({ -150, -70, 70, 150 }) do
		table.insert(spots, { x, -248 })
		table.insert(spots, { x, 248 })
	end
	for _, sp in ipairs(spots) do
		idx += 1
		local w, d = rng:NextInteger(22, 30), rng:NextInteger(22, 30)
		local h = rng:NextInteger(4, 13) * 12
		tower(city, at(sp[1], -2, sp[2]) * CFrame.Angles(0, math.rad(rng:NextInteger(0, 3) * 90), 0), w, d, h, rng, idx)
	end
	city.Parent = cap
	return city
end

return CityBuilder
