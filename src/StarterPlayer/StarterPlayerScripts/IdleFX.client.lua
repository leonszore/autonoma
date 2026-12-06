-- Client-side idle animation for every unit: spinning rotors and wheels, blinking lights.
-- Cheap by design: only parts within 260 studs are animated, and only on this client.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local RANGE = 260
local spinning = {} -- part -> { Rel = CFrame (relative to model pivot part), Model = Model, Speed = n, Axis = "Y" }
local blinking = {} -- part -> { Period = n, Phase = n }

local function pivotPart(part)
	local model = part:FindFirstAncestorOfClass("Model")
	return model and (model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")) or nil
end

local function addSpin(part)
	local pivot = pivotPart(part)
	if pivot and pivot ~= part then
		spinning[part] = { Pivot = pivot, Rel = pivot.CFrame:ToObjectSpace(part.CFrame), Speed = part:GetAttribute("SpinSpeed") or 30,
			Axis = part:GetAttribute("SpinAxis") or "Y" }
	end
end

local function addBlink(part)
	blinking[part] = { Period = part:GetAttribute("BlinkPeriod") or 1.2, Phase = math.random() }
end

for _, p in ipairs(CollectionService:GetTagged("AutonomaSpin")) do
	addSpin(p)
end
for _, p in ipairs(CollectionService:GetTagged("AutonomaBlink")) do
	addBlink(p)
end
CollectionService:GetInstanceAddedSignal("AutonomaSpin"):Connect(function(p)
	task.defer(addSpin, p)
end)
CollectionService:GetInstanceAddedSignal("AutonomaBlink"):Connect(addBlink)
CollectionService:GetInstanceRemovedSignal("AutonomaSpin"):Connect(function(p)
	spinning[p] = nil
end)
CollectionService:GetInstanceRemovedSignal("AutonomaBlink"):Connect(function(p)
	blinking[p] = nil
end)

RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local t = os.clock()
	for part, s in pairs(spinning) do
		if not part.Parent or not s.Pivot.Parent then
			spinning[part] = nil
		elseif (part.Position - camPos).Magnitude < RANGE then
			local a = t * s.Speed
			local rot = (s.Axis == "X" and CFrame.Angles(a, 0, 0)) or (s.Axis == "Z" and CFrame.Angles(0, 0, a)) or CFrame.Angles(0, a, 0)
			part.CFrame = s.Pivot.CFrame * s.Rel * rot
		end
	end
	for part, b in pairs(blinking) do
		if not part.Parent then
			blinking[part] = nil
		elseif (part.Position - camPos).Magnitude < RANGE then
			part.Transparency = ((t / b.Period + b.Phase) % 1 < 0.18) and 0 or 0.75
		end
	end
end)
