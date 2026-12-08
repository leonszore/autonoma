-- Client-only garage life: robot arms, holo table, tunnel fan, picture walls and wind tunnel runs.
-- Nothing here changes game state; it only moves and paints things on this client.
--   Arms:      idle sway on open bays, folded on locked bays, welding (sparks) while a bay is Busy
--   Pictures:  own plot only: Screen1..3 show the latest designs, Factory OpsWall shows the flagship
--   Tunnel:    "RunWindTunnel" prompt on the owner's Workshop/Factory: smoke lines around the latest design,
--              fan spin-up, side camera and an aero readout (airspeed, Cd, L/D, drag force)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local RobotArm = require(Shared:WaitForChild("RobotArm"))
local UnitBuilder = require(Shared:WaitForChild("UnitBuilder"))

local player = Players.LocalPlayer
local GarageFX = {}

local RANGE = 150
local rgb = Color3.fromRGB
local C = {
	Graphite = rgb(21, 23, 26), Charcoal = rgb(30, 33, 37), Steel700 = rgb(43, 47, 53), Steel500 = rgb(91, 98, 108),
	Steel300 = rgb(154, 161, 170), Bone = rgb(236, 232, 225), Amber = rgb(242, 162, 58), Blue = rgb(94, 143, 184),
	Line = rgb(150, 205, 230), Green = rgb(111, 174, 107), Red = rgb(217, 83, 74),
}
local FONT = {
	Display = Font.fromName("RobotoCondensed", Enum.FontWeight.Bold),
	Mono = Font.fromName("RobotoMono", Enum.FontWeight.Medium),
	MonoBold = Font.fromName("RobotoMono", Enum.FontWeight.Bold),
	Body = Font.fromName("BuilderSans", Enum.FontWeight.Medium),
}

local state = { Data = nil, Toast = nil }

local function new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function text(parent, str, font, size, color, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, Text = str, FontFace = font, TextSize = size, TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center }, parent)
	for k, v in pairs(props or {}) do
		t[k] = v
	end
	return t
end

-- HUD-style corner brackets
local function brackets(parent, color, len, thick)
	len, thick = len or 14, thick or 2
	for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
		new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(c[1], c[2]),
			Position = UDim2.fromScale(c[1], c[2]), Size = UDim2.fromOffset(len, thick), ZIndex = 5 }, parent)
		new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(c[1], c[2]),
			Position = UDim2.fromScale(c[1], c[2]), Size = UDim2.fromOffset(thick, len), ZIndex = 5 }, parent)
	end
end

local function myPlot()
	for _, p in ipairs(CollectionService:GetTagged("GaragePlot")) do
		if p:GetAttribute("Owner") == player.UserId then
			return p
		end
	end
	return nil
end

local function plotOf(inst)
	local m = inst
	while m and not CollectionService:HasTag(m, "GaragePlot") do
		m = m.Parent
	end
	return m
end

local function designShape(design)
	local chassis = design and design.Parts and Config.PartsById[design.Parts.Chassis or ""]
	return chassis and chassis.Shape or "Rover"
end

local function designModel(design, cf)
	local ok, m = pcall(UnitBuilder.Build, design.Parts or {}, design.Focus, cf)
	if not ok or not m then
		return nil
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CastShadow = false
		end
	end
	return m
end

---------------------------------------------------------------- Robot arms
local POSE = {
	park = { 0, -0.15, 2.5, 1.5 },
	idle = { 0, 0.4, 1.2, 0.8 },
	weld = { 0, 1.0, 1.1, 0.9 },
}
local arms = {} -- model -> { pose = {4}, phase, sparks, light }

local function addArm(m)
	arms[m] = { pose = table.clone(POSE.park), phase = math.random() * 10 }
end
for _, m in ipairs(CollectionService:GetTagged(RobotArm.Tag)) do
	addArm(m)
end
CollectionService:GetInstanceAddedSignal(RobotArm.Tag):Connect(addArm)
CollectionService:GetInstanceRemovedSignal(RobotArm.Tag):Connect(function(m)
	arms[m] = nil
end)

local function sparksFor(a, tip)
	if not a.sparks or a.sparks.Parent ~= tip then
		a.sparks = new("ParticleEmitter", {
			Rate = 60, Lifetime = NumberRange.new(0.15, 0.45), Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(70, 70),
			Acceleration = Vector3.new(0, -40, 0), Color = ColorSequence.new(rgb(255, 214, 140), rgb(242, 140, 40)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) }),
			LightEmission = 1, Texture = "rbxasset://textures/particles/sparkles_main.dds", Enabled = false, EmissionDirection = Enum.NormalId.Top,
		}, tip)
		a.light = new("PointLight", { Range = 10, Brightness = 0, Color = rgb(255, 200, 130), Shadows = false }, tip)
	end
end

local armParts, armCfs = {}, {}
local function stepArms(dt, camPos, t)
	table.clear(armParts)
	table.clear(armCfs)
	local k = 1 - math.exp(-dt * 3)
	for m, a in pairs(arms) do
		local base = m.Parent and m:FindFirstChild("Base")
		if base and (base.Position - camPos).Magnitude < RANGE then
			local plot = m.Parent
			local bay = plot:FindFirstChild("Bay" .. tostring(m:GetAttribute("Bay") or 0))
			local mode = "idle"
			if not bay or bay:GetAttribute("Locked") or plot:GetAttribute("Owner") == 0 then
				mode = "park"
			elseif bay:GetAttribute("Busy") then
				mode = "weld"
			end
			local target = table.clone(POSE[mode])
			local ph = a.phase + t
			if mode == "idle" then
				target[1] += math.sin(ph * 0.35) * 0.55
				target[2] += math.sin(ph * 0.5) * 0.18
				target[3] += math.sin(ph * 0.43 + 1) * 0.25
				target[4] += math.sin(ph * 0.7) * 0.3
			elseif mode == "weld" then
				target[1] += math.sin(ph * 2.3) * 0.18 + math.sin(ph * 5.1) * 0.04
				target[2] += math.sin(ph * 1.7) * 0.08
				target[4] += math.sin(ph * 3.3) * 0.12
			end
			for i = 1, 4 do
				a.pose[i] += (target[i] - a.pose[i]) * k
			end
			RobotArm.Pose(m, a.pose[1], a.pose[2], a.pose[3], a.pose[4], false, armParts, armCfs)
			-- fade arms that come right up to the camera (build cinematic, tight interior shots)
			local near = false
			for _, jn in ipairs({ "Base", "ElbowJoint", "Wrist" }) do
				local j = m:FindFirstChild(jn)
				if j and (j.Position - camPos).Magnitude < 7.5 then
					near = true
				end
			end
			if near ~= (a.faded or false) then
				a.faded = near
				for _, p in ipairs(m:GetChildren()) do
					if p:IsA("BasePart") then
						p.LocalTransparencyModifier = near and 0.85 or 0
					end
				end
			end
			local tip = m:FindFirstChild("Tip")
			if tip then
				if mode == "weld" then
					sparksFor(a, tip)
				end
				if a.sparks then
					local on = mode == "weld" and (math.sin(ph * 9) > -0.3)
					a.sparks.Enabled = on
					a.light.Brightness = on and (1.5 + math.random() * 2) or 0
				end
			end
		end
	end
	if #armParts > 0 then
		workspace:BulkMoveTo(armParts, armCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------- Plot extras: holo ring, tunnel fan
local fans = {} -- hub part -> { blades = { {part, rel} }, speed, angle }
local function fanFor(plot)
	local lab = plot:FindFirstChild("TierKit") and plot.TierKit:FindFirstChild("WindTunnel")
	local hub = lab and lab:FindFirstChild("FanHub")
	if not hub then
		return nil
	end
	local f = fans[hub]
	if not f then
		f = { blades = {}, speed = 0.6, target = 0.6, angle = 0, hubCf = hub.CFrame }
		for i = 1, 6 do
			local b = lab:FindFirstChild("FanBlade" .. i)
			if b then
				table.insert(f.blades, { b, hub.CFrame:ToObjectSpace(b.CFrame) })
			end
		end
		fans[hub] = f
	end
	return f, hub
end

local spinParts, spinCfs = {}, {}
local function stepPlots(dt, camPos, t)
	table.clear(spinParts)
	table.clear(spinCfs)
	for _, plot in ipairs(CollectionService:GetTagged("GaragePlot")) do
		local floor = plot:FindFirstChild("Floor")
		if floor and (floor.Position - camPos).Magnitude < RANGE + 40 then
			local ring = plot:FindFirstChild("HoloRing")
			if ring then
				local base = ring:GetAttribute("Base0")
				if typeof(base) ~= "CFrame" then
					base = ring.CFrame
					ring:SetAttribute("Base0", base)
				end
				table.insert(spinParts, ring)
				-- tilted ring precessing around the vertical: reads as a slow holographic scan
				table.insert(spinCfs, CFrame.new(base.Position + Vector3.new(0, math.sin(t * 1.4) * 0.15, 0)) * CFrame.Angles(0, t * 0.9, 0)
					* CFrame.Angles(math.rad(18), 0, 0) * (CFrame.new(base.Position):Inverse() * base))
			end
			local f, hub = fanFor(plot)
			if f then
				f.speed += (f.target - f.speed) * (1 - math.exp(-dt * 1.2))
				f.angle += f.speed * dt
				local rot = f.hubCf * CFrame.Angles(f.angle, 0, 0)
				table.insert(spinParts, hub)
				table.insert(spinCfs, rot)
				for _, b in ipairs(f.blades) do
					table.insert(spinParts, b[1])
					table.insert(spinCfs, rot * b[2])
				end
			end
		end
	end
	for hub in pairs(fans) do
		if not hub.Parent then
			fans[hub] = nil
		end
	end
	if #spinParts > 0 then
		workspace:BulkMoveTo(spinParts, spinCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------- Picture walls (own plot)
local pictureGuis = {}
local spinners = {} -- { model, camera, center, dist }

local function statLine(parent, name, value, y)
	text(parent, string.upper(name), FONT.Mono, 16, C.Steel300, { Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(0.5, 0, 0, 20) })
	local bg = new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Position = UDim2.new(0.42, 0, 0, y + 8), Size = UDim2.new(0.44, 0, 0, 4) }, parent)
	new("Frame", { BackgroundColor3 = C.Line, BorderSizePixel = 0, Size = UDim2.new(math.clamp((value or 0) / 100, 0, 1), 0, 1, 0) }, bg)
	text(parent, tostring(math.floor(value or 0)), FONT.MonoBold, 16, C.Bone, { Position = UDim2.new(0.88, 0, 0, y), Size = UDim2.new(0.12, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Right })
end

local function paintScreen(part, face, design, title, canvas)
	local g = new("SurfaceGui", { Name = "FrontierPicture", Adornee = part, Face = face, CanvasSize = canvas or Vector2.new(640, 360),
		LightInfluence = 0, Brightness = 1.4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	table.insert(pictureGuis, g)
	local bg = new("Frame", { BackgroundColor3 = rgb(10, 13, 18), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, g)
	-- faint grid
	for i = 1, 9 do
		new("Frame", { BackgroundColor3 = C.Line, BackgroundTransparency = 0.93, BorderSizePixel = 0, Position = UDim2.fromScale(i / 10, 0), Size = UDim2.new(0, 1, 1, 0) }, bg)
	end
	for i = 1, 5 do
		new("Frame", { BackgroundColor3 = C.Line, BackgroundTransparency = 0.93, BorderSizePixel = 0, Position = UDim2.fromScale(0, i / 6), Size = UDim2.new(1, 0, 0, 1) }, bg)
	end
	local inner = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 18), Size = UDim2.new(1, -40, 1, -36) }, bg)
	brackets(inner, C.Line, 18, 2)
	text(inner, title, FONT.Mono, 15, C.Line, { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 18) })
	if not design then
		text(inner, "NO DESIGN YET", FONT.Display, 34, C.Steel500, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
		text(inner, "Ask ARC for a design to fill this screen", FONT.Body, 18, C.Steel500, { Position = UDim2.new(0, 0, 0.5, 26), Size = UDim2.new(1, 0, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Center })
		return
	end
	local vp = new("ViewportFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 30), Size = UDim2.new(0.55, 0, 1, -34),
		Ambient = rgb(150, 160, 175), LightColor = rgb(255, 245, 230), LightDirection = Vector3.new(-1, -1.5, -1) }, inner)
	local cam = new("Camera", { FieldOfView = 40 }, vp)
	vp.CurrentCamera = cam
	local m = designModel(design, CFrame.new())
	if m then
		m.Parent = vp
		local cf, size = m:GetBoundingBox()
		local dist = math.max(size.X, size.Y, size.Z) * 1.7 + 2
		table.insert(spinners, { cam = cam, center = cf.Position, dist = dist })
	end
	local info = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.57, 0, 0, 34), Size = UDim2.new(0.43, -12, 1, -44) }, inner)
	local rarity = design.Eval and design.Eval.Rarity or "Common"
	text(info, string.upper(rarity), FONT.MonoBold, 14, C.Amber, { Size = UDim2.new(1, 0, 0, 16) })
	local nameLabel = text(info, string.upper(design.Name or "Design"), FONT.Display, 30, C.Bone, { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 64),
		TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextScaled = true })
	new("UITextSizeConstraint", { MaxTextSize = 30 }, nameLabel)
	local overall = design.Eval and design.Eval.Overall or 0
	text(info, string.format("OVR %d", overall), FONT.MonoBold, 24, C.Line, { Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 26) })
	local stats = (design.Eval and design.Eval.Stats) or {}
	local list = {}
	for _, n in ipairs(Config.Stats) do
		table.insert(list, { n, stats[n] or 0 })
	end
	table.sort(list, function(a, b)
		return a[2] > b[2]
	end)
	for i = 1, 4 do
		if list[i] then
			statLine(info, list[i][1], list[i][2], 124 + (i - 1) * 28)
		end
	end
end

local function clearPictures()
	for _, g in ipairs(pictureGuis) do
		g:Destroy()
	end
	table.clear(pictureGuis)
	table.clear(spinners)
end

local function refreshPictures()
	clearPictures()
	local plot = myPlot()
	if not plot then
		return
	end
	local designs = (state.Data and state.Data.Designs) or {}
	for s = 1, 3 do
		local scr = plot:FindFirstChild("Screen" .. s)
		if scr then
			local idle = scr:FindFirstChildOfClass("SurfaceGui")
			if idle then
				idle.Enabled = false
			end
			local d = designs[#designs - (s - 1)]
			paintScreen(scr, Enum.NormalId.Left, d, string.format("// HANGAR FEED %02d", s))
		end
	end
	local ops = plot:FindFirstChild("TierKit") and plot.TierKit:FindFirstChild("OpsWall")
	if ops then
		local best
		for _, d in ipairs(designs) do
			if not best or (d.Eval and d.Eval.Overall or 0) > (best.Eval and best.Eval.Overall or 0) then
				best = d
			end
		end
		paintScreen(ops, Enum.NormalId.Front, best, "// FLAGSHIP", Vector2.new(1300, 270))
	end
end

local pictureQueued = false
local function queuePictures()
	if pictureQueued then
		return
	end
	pictureQueued = true
	task.delay(0.5, function()
		pictureQueued = false
		refreshPictures()
	end)
end

local watched = {}
local function watchPlot(plot)
	if watched[plot] then
		return
	end
	watched[plot] = true
	plot:GetAttributeChangedSignal("Owner"):Connect(queuePictures)
	plot.ChildAdded:Connect(function(c)
		if c.Name == "TierKit" then
			queuePictures()
		end
	end)
end
for _, p in ipairs(CollectionService:GetTagged("GaragePlot")) do
	watchPlot(p)
end
CollectionService:GetInstanceAddedSignal("GaragePlot"):Connect(function(p)
	watchPlot(p)
	queuePictures()
end)

---------------------------------------------------------------- Wind tunnel
local AERO = { -- drag coefficient and lift/drag by chassis shape
	Wing = { 0.16, 13 }, Tube = { 0.24, 5 }, Frame = { 0.52, 4 }, Rover = { 0.88, 0.4 }, Legged = { 1.02, 0.3 }, Hull = { 0.62, 0.6 },
}
local running = false

local function aeroNumbers(design)
	local a = AERO[designShape(design)] or AERO.Rover
	local speed = (design.Eval and design.Eval.Stats and design.Eval.Stats.Speed) or 30
	local stealth = (design.Eval and design.Eval.Stats and design.Eval.Stats.Stealth) or 0
	local cd = a[1] * (1 - math.clamp(speed, 0, 100) / 260) * (1 - math.clamp(stealth, 0, 100) / 600)
	local v = math.floor(38 + math.clamp(speed, 0, 100) * 1.4)
	local area = 0.55
	local drag = 0.5 * 1.225 * v * v * cd * area
	local grade = cd < 0.22 and "A" or (cd < 0.4 and "B" or (cd < 0.7 and "C" or "D"))
	return { Cd = cd, LD = a[2] * (1 + speed / 200), V = v, Drag = drag, Grade = grade }
end

local function readoutGui(design, n)
	local g = new("ScreenGui", { Name = "AeroReadout", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 21 }, player.PlayerGui)
	local f = new("Frame", { BackgroundColor3 = C.Graphite, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 24, 1, -24), Size = UDim2.fromOffset(340, 230) }, g)
	brackets(f, C.Line, 16, 2)
	text(f, "WIND TUNNEL // WT-01", FONT.Mono, 13, C.Line, { Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -36, 0, 16) })
	text(f, string.upper(design.Name or "Design"), FONT.Display, 24, C.Bone, { Position = UDim2.fromOffset(18, 30), Size = UDim2.new(1, -36, 0, 28),
		TextTruncate = Enum.TextTruncate.AtEnd })
	local rows = {}
	for i, r in ipairs({ { "AIRSPEED", "m/s" }, { "DRAG COEFF", "Cd" }, { "LIFT / DRAG", "" }, { "DRAG FORCE", "N" } }) do
		local y = 64 + (i - 1) * 26
		text(f, r[1], FONT.Mono, 14, C.Steel300, { Position = UDim2.fromOffset(18, y), Size = UDim2.fromOffset(150, 20) })
		rows[i] = text(f, "--", FONT.MonoBold, 17, C.Bone, { Position = UDim2.new(0, 160, 0, y), Size = UDim2.new(1, -178, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Right })
	end
	local graph = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 172), Size = UDim2.new(1, -110, 0, 40) }, f)
	local bars = {}
	for i = 1, 28 do
		bars[i] = new("Frame", { BackgroundColor3 = C.Line, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new((i - 1) / 28, 0, 1, 0), Size = UDim2.new(1 / 28, -2, 0, 1) }, graph)
	end
	local chip = text(f, "GRADE " .. n.Grade, FONT.MonoBold, 15, C.Graphite, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -16),
		Size = UDim2.fromOffset(84, 28), BackgroundTransparency = 1, BackgroundColor3 = n.Grade == "A" and C.Green or (n.Grade == "D" and C.Red or C.Amber),
		TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1 })
	text(f, "Tap to skip", FONT.Body, 12, C.Steel500, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -2), Size = UDim2.fromOffset(120, 14) })
	return g, rows, bars, chip
end

local function paintAeroDisplay(lab, design, n)
	local disp = lab:FindFirstChild("AeroDisplay")
	if not disp then
		return
	end
	local idle = disp:FindFirstChild("Idle")
	if idle then
		idle.Enabled = false
	end
	local old = player.PlayerGui:FindFirstChild("AeroDisplayLocal")
	if old then
		old:Destroy()
	end
	local g = new("SurfaceGui", { Name = "AeroDisplayLocal", Adornee = disp, Face = Enum.NormalId.Front, CanvasSize = Vector2.new(700, 350),
		LightInfluence = 0, Brightness = 1.4 }, player.PlayerGui)
	local bg = new("Frame", { BackgroundColor3 = rgb(10, 13, 18), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, g)
	local inner = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 1, -32) }, bg)
	brackets(inner, C.Line, 20, 3)
	text(inner, "LAST RUN // WT-01", FONT.Mono, 20, C.Line, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 24) })
	text(inner, string.upper(design.Name or "Design"), FONT.Display, 40, C.Bone, { Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -32, 0, 44),
		TextTruncate = Enum.TextTruncate.AtEnd })
	local vals = { { "AIRSPEED", n.V .. " m/s" }, { "DRAG COEFF", string.format("%.2f", n.Cd) }, { "LIFT / DRAG", string.format("%.1f", n.LD) },
		{ "DRAG FORCE", string.format("%d N", n.Drag) } }
	for i, v in ipairs(vals) do
		local x = ((i - 1) % 2) * 0.5
		local y = 104 + math.floor((i - 1) / 2) * 84
		text(inner, v[1], FONT.Mono, 20, C.Steel300, { Position = UDim2.new(x, 16, 0, y), Size = UDim2.new(0.5, -32, 0, 24) })
		text(inner, v[2], FONT.MonoBold, 38, C.Bone, { Position = UDim2.new(x, 16, 0, y + 26), Size = UDim2.new(0.5, -32, 0, 42) })
	end
	text(inner, "GRADE " .. n.Grade, FONT.MonoBold, 26, n.Grade == "A" and C.Green or (n.Grade == "D" and C.Red or C.Amber),
		{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 10), Size = UDim2.fromOffset(200, 30), TextXAlignment = Enum.TextXAlignment.Right })
end

local function runTunnel(plot, lab)
	if running then
		return
	end
	local designs = (state.Data and state.Data.Designs) or {}
	local design = designs[#designs]
	if not design then
		if state.Toast then
			state.Toast("No design to test. Ask ARC for a design first, then run the tunnel.", "warn")
		end
		return
	end
	local sting = lab:FindFirstChild("TunnelSting")
	local floor = plot:FindFirstChild("Floor")
	if not (sting and floor) then
		return
	end
	running = true
	local n = aeroNumbers(design)
	local right, up, back = floor.CFrame.RightVector, floor.CFrame.UpVector, floor.CFrame.LookVector * -1 -- plot +X, +Y, +Z
	local axisCf = CFrame.fromMatrix(sting.Position, right, up) -- tunnel frame: X along the airflow
	local function T(x, y, z)
		return (axisCf * CFrame.new(x, y, z)).Position
	end
	local holder = new("Folder", { Name = "WindTunnelRun" }, workspace)
	-- the design on the sting, nose into the wind (-X)
	local model = designModel(design, CFrame.new())
	if model then
		local _, size = model:GetBoundingBox()
		local s = math.max(size.X, size.Y, size.Z)
		if s > 7 then
			model:ScaleTo(7 / s)
		end
		local _, size2 = model:GetBoundingBox()
		model:PivotTo(CFrame.lookAt(T(0, size2.Y / 2 + 0.4, 0), T(-10, size2.Y / 2 + 0.4, 0)))
		model.Parent = holder
	end
	-- smoke streamlines: polyline beams that bend around the model and wobble in the wake
	local X0, W = 0, 3.2
	local A = 0.6 + 2.4 * n.Cd
	local xs = {}
	for x = -22, 20, 3 do
		table.insert(xs, x)
	end
	local lines = {}
	local anchor = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = axisCf }, holder)
	for _, y0 in ipairs({ -3, -1.2, 0.6, 2.4 }) do
		for _, z0 in ipairs({ -2.6, 0, 2.6 }) do
			local line = { y0 = y0, z0 = z0, atts = {}, phase = math.random() * 6 }
			for i, x in ipairs(xs) do
				line.atts[i] = new("Attachment", { Position = Vector3.new(x, y0, z0) }, anchor)
				if i > 1 then
					new("Beam", { Attachment0 = line.atts[i - 1], Attachment1 = line.atts[i], Width0 = 0.16, Width1 = 0.16, FaceCamera = true,
						Color = ColorSequence.new(rgb(220, 236, 246)), LightEmission = 0.5, Transparency = NumberSequence.new(1), Segments = 1 }, anchor)
				end
			end
			table.insert(lines, line)
		end
	end
	local dots = {}
	for i = 1, #lines * 3 do
		dots[i] = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon,
			Color = rgb(235, 245, 252), Shape = Enum.PartType.Ball, Size = Vector3.new(0.28, 0.28, 0.28), Transparency = 1 }, holder)
	end
	local function pathPoint(line, x, t, intensity)
		local yz = Vector2.new(line.y0, line.z0)
		local r = yz.Magnitude
		local bump = math.exp(-((x - X0) / W) ^ 2)
		local push = A * bump / (r + 0.8)
		local p = yz + (r > 0.01 and yz.Unit or Vector2.new(1, 0)) * push * 1.4
		if x > X0 then
			local wob = math.clamp((x - X0) / 6, 0, 1) * n.Cd * 0.9 * intensity
			p += Vector2.new(math.sin(t * 7 + x * 1.1 + line.phase), math.cos(t * 6 + x * 0.9 + line.phase)) * wob
		end
		return Vector3.new(x, p.X, p.Y)
	end
	-- fan, camera, UI
	local f = fanFor(plot)
	local cam = workspace.CurrentCamera
	local prevType, prevCf = cam.CameraType, cam.CFrame
	local mainGui = player.PlayerGui:FindFirstChild("FrontierUI")
	if mainGui then
		mainGui.Enabled = false
	end
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
	cam.CameraType = Enum.CameraType.Scriptable
	local gui, rows, bars, chip = readoutGui(design, n)
	local whoosh = new("Sound", { SoundId = "rbxasset://sounds/action_falling.mp3", Looped = true, Volume = 0, PlaybackSpeed = 0.35 }, anchor)
	pcall(function()
		whoosh:Play()
	end)
	local start = os.clock()
	local DUR = 10
	local done = false
	local skip
	local function finish()
		if done then
			return
		end
		done = true
		running = false
		if skip then
			skip:Disconnect()
		end
		if f then
			f.target = 0.6
		end
		cam.CameraType = prevType
		if prevType ~= Enum.CameraType.Scriptable then
			cam.CFrame = prevCf
		end
		if mainGui then
			mainGui.Enabled = true
		end
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, true)
		gui:Destroy()
		holder:Destroy()
		paintAeroDisplay(lab, design, n)
		if state.Toast then
			state.Toast(string.format("Wind tunnel: %s. Cd %.2f, grade %s.", design.Name or "Design", n.Cd, n.Grade), n.Grade == "D" and "warn" or "good")
		end
	end
	skip = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.Space then
			if os.clock() - start > 0.6 then
				finish()
			end
		end
	end)
	local hist = {}
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if done then
			conn:Disconnect()
			return
		end
		local t = os.clock() - start
		if t >= DUR then
			conn:Disconnect()
			finish()
			return
		end
		local intensity = math.clamp(t / 1.8, 0, 1) * math.clamp((DUR - t) / 1.5, 0, 1)
		local ease = intensity * intensity * (3 - 2 * intensity)
		if f then
			f.target = 0.6 + 14 * ease
		end
		whoosh.Volume = 0.5 * ease
		whoosh.PlaybackSpeed = 0.3 + 0.5 * ease
		-- camera: side view through the glass, slow dolly along the tunnel
		local side = back * 15 + up * 2.2 + right * (math.sin(t * 0.25) * 3 - 2)
		cam.CFrame = CFrame.lookAt(sting.Position + side, sting.Position + up * 0.6 + right * -0.5)
		-- streamlines
		local beamT = 1 - 0.8 * ease
		for li, line in ipairs(lines) do
			for i, x in ipairs(xs) do
				line.atts[i].Position = pathPoint(line, x, t, ease)
			end
			for d = 0, 2 do
				local dot = dots[(li - 1) * 3 + d + 1]
				local u = ((t * (0.25 + 0.35 * ease) + d / 3 + line.phase) % 1)
				local x = xs[1] + (xs[#xs] - xs[1]) * u
				dot.CFrame = axisCf * CFrame.new(pathPoint(line, x, t, ease))
				dot.Transparency = 1 - 0.85 * ease
			end
		end
		for _, b in ipairs(anchor:GetChildren()) do
			if b:IsA("Beam") then
				b.Transparency = NumberSequence.new(beamT)
			end
		end
		-- model vibrates a little at speed
		if model and model.Parent then
			local _, size2 = model:GetBoundingBox()
			local jitter = ease * 0.03
			model:PivotTo(CFrame.lookAt(T(0, size2.Y / 2 + 0.4, 0), T(-10, size2.Y / 2 + 0.4, 0))
				* CFrame.Angles(math.sin(t * 31) * jitter, math.sin(t * 23) * jitter * 0.5, math.sin(t * 27) * jitter))
		end
		-- readout
		local v = n.V * ease
		local cdNow = n.Cd * (1 + math.sin(t * 9) * 0.02 * ease)
		local drag = 0.5 * 1.225 * v * v * cdNow * 0.55
		rows[1].Text = string.format("%d m/s", v)
		rows[2].Text = ease > 0.3 and string.format("%.3f", cdNow) or "--"
		rows[3].Text = ease > 0.3 and string.format("%.1f", n.LD) or "--"
		rows[4].Text = string.format("%d N", drag)
		table.insert(hist, drag)
		if #hist > 28 then
			table.remove(hist, 1)
		end
		local peak = math.max(1, n.Drag * 1.1)
		for i = 1, 28 do
			local h = hist[i] or 0
			bars[i].Size = UDim2.new(1 / 28, -2, math.clamp(h / peak, 0.02, 1), 0)
		end
		if t > DUR - 3 and chip.BackgroundTransparency == 1 then
			TweenService:Create(chip, TweenInfo.new(0.3), { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
		end
	end)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player or prompt.Name ~= "RunWindTunnel" then
		return
	end
	local plot = plotOf(prompt)
	local lab = prompt.Parent and prompt.Parent.Parent
	if not (plot and lab) then
		return
	end
	if plot:GetAttribute("Owner") ~= player.UserId then
		if state.Toast then
			state.Toast("Private aero lab. Only the owner of this workshop can run it.", "info")
		end
		return
	end
	runTunnel(plot, lab)
end)

---------------------------------------------------------------- Main loop + API
RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local t = os.clock()
	stepArms(dt, camPos, t)
	stepPlots(dt, camPos, t)
	for _, s in ipairs(spinners) do
		local a = t * 0.5
		s.cam.CFrame = CFrame.lookAt(s.center + Vector3.new(math.sin(a) * s.dist, s.dist * 0.35, math.cos(a) * s.dist), s.center)
	end
end)

function GarageFX.Init(opts)
	state.Toast = opts and opts.toast
end

function GarageFX.SetData(data)
	local before = state.Data and state.Data.Designs and #state.Data.Designs or -1
	state.Data = data
	local after = data and data.Designs and #data.Designs or -1
	if before ~= after or #pictureGuis == 0 then
		queuePictures()
	end
end

-- Studio test hook: workspace:SetAttribute("DevRunTunnel", os.clock()) runs the tunnel on your own plot
if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("DevRunTunnel"):Connect(function()
		local plot = myPlot()
		local lab = plot and plot:FindFirstChild("TierKit") and plot.TierKit:FindFirstChild("WindTunnel")
		if lab then
			runTunnel(plot, lab)
		else
			warn("[GarageFX] no wind tunnel on your plot (needs Workshop tier)")
		end
	end)
end
return GarageFX
