-- Builds a stylised Roblox-style model for a blueprint out of simple parts.
-- Each BasePart gets attribute "Slot" and "Order" so the assembly animation
-- can fly them in one slot at a time.

local CollectionService = game:GetService("CollectionService")
local Config = require(script.Parent:WaitForChild("Config"))

local UnitBuilder = {}

local PALETTE = {
	Drones = Color3.fromRGB(60, 65, 75),
	Missiles = Color3.fromRGB(230, 230, 235),
	Robots = Color3.fromRGB(240, 170, 40),
	Armor = Color3.fromRGB(95, 110, 80),
	Naval = Color3.fromRGB(45, 60, 80),
}
local ACCENT = Color3.fromRGB(0, 220, 255)

local function mk(model, slot, order, size, cframe, color, material, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p:SetAttribute("Slot", slot)
	p:SetAttribute("Order", order)
	p.Parent = model
	return p
end

-- Tag helpers for the client IdleFX animator (spinning rotors, blinking lights)
local function spin(part, speed)
	part:SetAttribute("SpinSpeed", speed or 30)
	CollectionService:AddTag(part, "AutonomaSpin")
	return part
end
local function blink(part, period)
	part:SetAttribute("BlinkPeriod", period or 1.2)
	CollectionService:AddTag(part, "AutonomaBlink")
	return part
end

-- Shared details every unit gets: nav lights, antenna, panel lines
local function details(m, base, size, shape)
	local half = size / 2
	blink(mk(m, "Sensor", 4, Vector3.new(0.25, 0.25, 0.25), base * CFrame.new(-half.X, 0, 0), Color3.fromRGB(255, 50, 50), Enum.Material.Neon, Enum.PartType.Ball), 1.1)
	blink(mk(m, "Sensor", 4, Vector3.new(0.25, 0.25, 0.25), base * CFrame.new(half.X, 0, 0), Color3.fromRGB(60, 255, 90), Enum.Material.Neon, Enum.PartType.Ball), 1.1)
	mk(m, "Brain", 5, Vector3.new(0.08, 1.4, 0.08), base * CFrame.new(half.X * 0.5, half.Y + 0.7, half.Z * 0.4), Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
	blink(mk(m, "Brain", 5, Vector3.new(0.18, 0.18, 0.18), base * CFrame.new(half.X * 0.5, half.Y + 1.45, half.Z * 0.4), Color3.fromRGB(255, 200, 60), Enum.Material.Neon, Enum.PartType.Ball), 2.2)
	if shape ~= "Tube" and shape ~= "Sub" then
		mk(m, "Chassis", 1, Vector3.new(size.X * 0.9, 0.06, 0.06), base * CFrame.new(0, half.Y + 0.02, -half.Z * 0.3), Color3.fromRGB(20, 22, 26), Enum.Material.Metal)
		mk(m, "Chassis", 1, Vector3.new(size.X * 0.9, 0.06, 0.06), base * CFrame.new(0, half.Y + 0.02, half.Z * 0.3), Color3.fromRGB(20, 22, 26), Enum.Material.Metal)
	end
end

local SHAPE_SIZE = {
	Frame = Vector3.new(2, 0.4, 2), Wing = Vector3.new(1.2, 0.8, 5), Tube = Vector3.new(1, 1, 7), Rover = Vector3.new(3, 1, 5),
	Legged = Vector3.new(2.6, 1.2, 4.4), Hull = Vector3.new(4.4, 1.4, 7), Sub = Vector3.new(2, 2, 9), Boat = Vector3.new(3, 1, 8),
}

local builders = {}

builders.Frame = function(m, base, c)
	mk(m, "Chassis", 1, Vector3.new(2, 0.4, 2), base, c)
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		mk(m, "Chassis", 1, Vector3.new(3, 0.25, 0.3), base * CFrame.Angles(0, a, 0) * CFrame.new(1.5, 0, 0), c)
	end
end
builders.Wing = function(m, base, c)
	mk(m, "Chassis", 1, Vector3.new(1.2, 0.8, 5), base, c)
	mk(m, "Chassis", 1, Vector3.new(8, 0.2, 1.6), base * CFrame.new(0, 0.2, 0.3), c)
	mk(m, "Chassis", 1, Vector3.new(2.4, 0.2, 0.8), base * CFrame.new(0, 0.3, 2.3), c)
end
builders.Tube = function(m, base, c)
	mk(m, "Chassis", 1, Vector3.new(7, 1, 1), base * CFrame.Angles(0, math.rad(90), 0), c, nil, Enum.PartType.Cylinder)
	mk(m, "Chassis", 1, Vector3.new(0.1, 1.6, 1.6), base * CFrame.new(0, 0, 3) , c)
	mk(m, "Chassis", 1, Vector3.new(1, 0.9, 0.9), base * CFrame.new(0, 0, -3.8), ACCENT, Enum.Material.Neon, Enum.PartType.Ball)
end
builders.Rover = function(m, base, c)
	mk(m, "Chassis", 1, Vector3.new(3, 1, 5), base, c)
	mk(m, "Chassis", 1, Vector3.new(2, 0.8, 1.6), base * CFrame.new(0, 0.9, -1), c)
end
builders.Legged = function(m, base, c)
	mk(m, "Chassis", 1, Vector3.new(2.6, 1.2, 4.4), base * CFrame.new(0, 1.6, 0), c)
	for _, x in ipairs({ -1.4, 1.4 }) do
		for _, z in ipairs({ -1.7, 1.7 }) do
			mk(m, "Chassis", 1, Vector3.new(0.4, 2.2, 0.4), base * CFrame.new(x, 0.3, z), c)
		end
	end
	mk(m, "Chassis", 1, Vector3.new(1.2, 0.9, 1.2), base * CFrame.new(0, 2.2, -2.6), c)
end
builders.Hull = function(m, base, c)
	mk(m, "Chassis", 1, Vector3.new(4.4, 1.4, 7), base, c, Enum.Material.Metal)
	mk(m, "Chassis", 1, Vector3.new(3, 1.1, 3.4), base * CFrame.new(0, 1.2, 0.4), c, Enum.Material.Metal)
	mk(m, "Chassis", 1, Vector3.new(0.5, 0.5, 4.5), base * CFrame.new(0, 1.3, -3.4), c, Enum.Material.Metal)
end
builders.Sub = function(m, base, c)
	mk(m, "Chassis", 1, Vector3.new(9, 2, 2), base * CFrame.Angles(0, math.rad(90), 0), c, Enum.Material.Metal, Enum.PartType.Cylinder)
	mk(m, "Chassis", 1, Vector3.new(0.8, 1.4, 2), base * CFrame.new(0, 1.4, -0.8), c, Enum.Material.Metal)
	mk(m, "Chassis", 1, Vector3.new(2, 2, 2), base * CFrame.new(0, 0, -4.4), c, Enum.Material.Metal, Enum.PartType.Ball)
end
builders.Boat = function(m, base, c)
	mk(m, "Chassis", 1, Vector3.new(3, 1, 8), base, c)
	mk(m, "Chassis", 1, Vector3.new(1.8, 1, 2), base * CFrame.new(0, 1, 0.5), c)
end

local extras = {}
extras.Rotor = function(m, base, shape)
	if shape == "Frame" then
		for i = 0, 3 do
			local a = math.rad(45 + i * 90)
			local hub = base * CFrame.Angles(0, a, 0) * CFrame.new(3, 0.35, 0)
			mk(m, "Propulsion", 2, Vector3.new(0.35, 0.3, 0.35), hub, Color3.fromRGB(30, 30, 34), Enum.Material.Metal, Enum.PartType.Cylinder)
			spin(mk(m, "Propulsion", 2, Vector3.new(2.6, 0.05, 0.22), hub * CFrame.new(0, 0.18, 0), Color3.fromRGB(210, 215, 225), Enum.Material.SmoothPlastic), 45)
			mk(m, "Propulsion", 2, Vector3.new(0.12, 0.12, 2.2), hub * CFrame.new(0, 0.18, 0), Color3.fromRGB(0, 220, 255), Enum.Material.Neon, Enum.PartType.Cylinder).Transparency = 0.85
		end
	else
		local hub = base * CFrame.new(0, 0, 2.6)
		spin(mk(m, "Propulsion", 2, Vector3.new(0.08, 1.9, 0.25), hub, Color3.fromRGB(210, 215, 225), Enum.Material.SmoothPlastic), -50):SetAttribute("SpinAxis", "Z")
		mk(m, "Propulsion", 2, Vector3.new(0.4, 0.4, 0.4), hub * CFrame.new(0, 0, 0.1), Color3.fromRGB(30, 30, 34), Enum.Material.Metal, Enum.PartType.Ball)
	end
end
extras.Nozzle = function(m, base)
	mk(m, "Propulsion", 2, Vector3.new(1.2, 1, 1), base * CFrame.new(0, 0, 3.9) * CFrame.Angles(0, math.rad(90), 0),
		Color3.fromRGB(60, 60, 60), Enum.Material.Metal, Enum.PartType.Cylinder)
	mk(m, "Propulsion", 2, Vector3.new(0.2, 0.7, 0.7), base * CFrame.new(0, 0, 4.6) * CFrame.Angles(0, math.rad(90), 0),
		Color3.fromRGB(255, 140, 40), Enum.Material.Neon, Enum.PartType.Cylinder)
end
extras.Wheels = function(m, base)
	for _, x in ipairs({ -1.8, 1.8 }) do
		for _, z in ipairs({ -1.8, 0, 1.8 }) do
			spin(mk(m, "Propulsion", 2, Vector3.new(0.6, 1.4, 1.4), base * CFrame.new(x, -0.4, z), Color3.fromRGB(25, 25, 25), nil, Enum.PartType.Cylinder), 6):SetAttribute("SpinAxis", "X")
		end
	end
end
extras.Tracks = function(m, base)
	for _, x in ipairs({ -2.6, 2.6 }) do
		mk(m, "Propulsion", 2, Vector3.new(1, 1.4, 7.6), base * CFrame.new(x, -0.4, 0), Color3.fromRGB(35, 35, 35), Enum.Material.Metal)
	end
end
extras.Battery = function(m, base)
	mk(m, "Power", 3, Vector3.new(1.2, 0.5, 1.6), base * CFrame.new(0, -0.5, 0.4), Color3.fromRGB(40, 40, 40))
	mk(m, "Power", 3, Vector3.new(1.25, 0.12, 1.65), base * CFrame.new(0, -0.3, 0.4), ACCENT, Enum.Material.Neon)
end
extras.Sensor = function(m, base)
	mk(m, "Sensor", 4, Vector3.new(0.8, 0.8, 0.8), base * CFrame.new(0, -0.3, -1.6), Color3.fromRGB(20, 20, 20), nil, Enum.PartType.Ball)
	mk(m, "Sensor", 4, Vector3.new(0.35, 0.35, 0.35), base * CFrame.new(0, -0.3, -2.0), Color3.fromRGB(255, 60, 60), Enum.Material.Neon, Enum.PartType.Ball)
end
extras.Chip = function(m, base)
	mk(m, "Brain", 5, Vector3.new(0.9, 0.15, 0.9), base * CFrame.new(0, 0.45, 0), ACCENT, Enum.Material.Neon)
end
extras.Pod = function(m, base)
	mk(m, "Payload", 6, Vector3.new(1, 0.8, 2), base * CFrame.new(0, -0.9, 0), Color3.fromRGB(70, 70, 75), Enum.Material.Metal)
end

-- Returns a Model (not parented), pivoted at `cframe`.
function UnitBuilder.Build(partIds, focus, cframe)
	cframe = cframe or CFrame.new()
	local model = Instance.new("Model")
	model.Name = "Unit"
	local color = PALETTE[focus] or Color3.new(0.5, 0.5, 0.5)
	local chassis = Config.PartsById[partIds.Chassis or ""]
	local shape = chassis and chassis.Shape or "Rover"
	;(builders[shape] or builders.Rover)(model, cframe, color)
	details(model, cframe, SHAPE_SIZE[shape] or Vector3.new(3, 1, 5), shape)
	for _, slot in ipairs(Config.Slots) do
		if slot ~= "Chassis" then
			local part = Config.PartsById[partIds[slot] or ""]
			if part and extras[part.Shape] then
				extras[part.Shape](model, cframe, shape)
			end
		end
	end
	local primary = model:FindFirstChildWhichIsA("BasePart")
	model.PrimaryPart = primary
	return model
end

return UnitBuilder
