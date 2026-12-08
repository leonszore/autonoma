-- Garage tiers: the same plot grows from Garage (1) to Workshop (2) to Factory (3).
-- Apply() is idempotent: it removes the previous tier kit and builds the requested one.
-- Workshop.lua decides when a player reaches a tier; UpgradeFX.lua (client) animates the change.

local GarageTiers = {}

GarageTiers.Names = { "Garage", "Workshop", "Factory" }
GarageTiers.Unlocks = {
	"Your first workshop",
	"Robot arm, better lights, steel cladding",
	"Second robot arm, conveyor line, status beacon",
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
	Floor1 = rgb(110, 106, 100), Floor2 = rgb(140, 136, 127), Floor3 = rgb(150, 154, 156), Rubber = rgb(36, 37, 39),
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

-- A six-axis-style industrial arm: base, turret, upper arm, forearm, tool. Real joints, no glow.
local function robotArm(parent, name, cf)
	local m = Instance.new("Model")
	m.Name = name
	local M = Enum.Material
	part(m, "Base", Vector3.new(3, 1, 3), cf * CFrame.new(0, 0.5, 0), COL.Graphite, M.Metal)
	part(m, "Turret", Vector3.new(2.2, 1.8, 2.2), cf * CFrame.new(0, 1.9, 0), COL.Orange, M.SmoothPlastic)
	local shoulder = cf * CFrame.new(0, 2.8, 0) * CFrame.Angles(0, 0, math.rad(-25))
	part(m, "Shoulder", Vector3.new(1.6, 1.6, 1.6), shoulder, COL.Graphite, M.Metal, { Shape = Enum.PartType.Ball })
	part(m, "UpperArm", Vector3.new(1.2, 6, 1.2), shoulder * CFrame.new(0, 3, 0), COL.Orange, M.SmoothPlastic)
	local elbow = shoulder * CFrame.new(0, 6, 0) * CFrame.Angles(0, 0, math.rad(-80))
	part(m, "Elbow", Vector3.new(1.3, 1.3, 1.3), elbow, COL.Graphite, M.Metal, { Shape = Enum.PartType.Ball })
	part(m, "Forearm", Vector3.new(0.9, 4.4, 0.9), elbow * CFrame.new(0, 2.2, 0), COL.Orange, M.SmoothPlastic)
	part(m, "Tool", Vector3.new(0.7, 1.2, 0.7), elbow * CFrame.new(0, 4.9, 0), COL.Steel, M.Metal)
	part(m, "Cable", Vector3.new(0.25, 5.5, 0.25), shoulder * CFrame.new(0.75, 3, 0), COL.Rubber, M.Rubber, { CanCollide = false })
	m.Parent = parent
	return m
end

local function lamp(parent, name, cf)
	part(parent, name .. "Housing", Vector3.new(3, 0.6, 3), cf, COL.Steel, Enum.Material.Metal)
	local lens = part(parent, name .. "Lens", Vector3.new(2.4, 0.15, 2.4), cf * CFrame.new(0, -0.37, 0), COL.Lamp, Enum.Material.Neon, { CanCollide = false })
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 110
	light.Range = 32
	light.Brightness = 2
	light.Color = rgb(255, 214, 170)
	light.Shadows = false
	light.Parent = lens
end

-- Recolour the shared shell (walls, floor) for a tier. Same instances, so nothing pops in or out.
local function shell(plot, tier)
	for _, w in ipairs({ "BackWall", "LeftWall", "RightWall" }) do
		local p = plot:FindFirstChild(w)
		if p then
			p.Color = tier == 1 and COL.Plaster or (tier == 2 and COL.Cladding or COL.CladDark)
			p.Material = tier == 1 and Enum.Material.Plaster or Enum.Material.Metal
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
	-- Workshop (2): arm between the bay rows, extra lamps, orange stripe on the sign, walkway line
	robotArm(kit, "RobotArmA", at(-9, 0.7, 19) * CFrame.Angles(0, math.rad(200), 0))
	lamp(kit, "LampW", at(-16, 19.9, -4))
	lamp(kit, "LampE", at(16, 19.9, -4))
	part(kit, "SignStripe", Vector3.new(26, 0.5, 0.45), at(0, 21.35, -30.6), COL.Orange)
	part(kit, "Walkway", Vector3.new(0.4, 0.06, 50), at(-24.8, 0.74, 0), COL.Yellow, nil, { CanCollide = false })
	if tier >= 3 then
		-- Factory (3): second arm, conveyor in front of the racks, andon beacon on the right pillar
		robotArm(kit, "RobotArmB", at(9, 0.7, 19) * CFrame.Angles(0, math.rad(160), 0))
		part(kit, "ConveyorBelt", Vector3.new(44, 0.5, 3), at(0, 2.6, 23.2), COL.Rubber, Enum.Material.Rubber)
		part(kit, "ConveyorRailN", Vector3.new(44, 0.6, 0.3), at(0, 2.9, 21.6), COL.Yellow, Enum.Material.Metal)
		part(kit, "ConveyorRailS", Vector3.new(44, 0.6, 0.3), at(0, 2.9, 24.8), COL.Yellow, Enum.Material.Metal)
		for i, x in ipairs({ -20, -7, 7, 20 }) do
			part(kit, "ConveyorLeg" .. i, Vector3.new(0.5, 2.2, 3), at(x, 1.4, 23.2), COL.Steel, Enum.Material.Metal)
		end
		part(kit, "AndonPole", Vector3.new(0.3, 2.4, 0.3), at(28.2, 15.4, -28.2), COL.Steel, Enum.Material.Metal)
		for i, c in ipairs({ rgb(111, 174, 107), rgb(242, 162, 58), rgb(217, 83, 74) }) do
			part(kit, "Andon" .. i, Vector3.new(0.7, 0.6, 0.7), at(28.2, 16.6 + i * 0.62, -28.2), c, i == 1 and Enum.Material.Neon or Enum.Material.SmoothPlastic,
				{ Shape = Enum.PartType.Cylinder, Orientation = Vector3.new(0, 0, 90) })
		end
		part(kit, "Crate3a", Vector3.new(2.4, 1.6, 2.2), at(-4, 3.65, 23.2), rgb(150, 118, 80), Enum.Material.Cardboard)
		part(kit, "Crate3b", Vector3.new(2.4, 1.6, 2.2), at(12, 3.65, 23.2), rgb(150, 118, 80), Enum.Material.Cardboard)
	end
	kit.Parent = plot
end

return GarageTiers
