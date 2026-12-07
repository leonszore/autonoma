-- AUTONOMA build sequence v2 (client-side, about 9 s).
-- Uses spr (github.com/Fraktality/spr) for physically based spring motion.
--
--  0 Cinematic in   letterbox bars, depth of field, cool grade, title card
--  1 Blueprint      holographic outline (Highlight) + rotating holo ring + scan sweep
--  2 Fabricators    four hover drones rise from the bay corners, rotors spinning
--  3 Assembly       per slot: part materialises at a drone, laser beam, spring flight,
--                   weld flash + sparks + camera nudge; nanobot swarm with trails
--  4 Power-on       seam glow cascade, rarity outline pulse, shockwave, FOV punch, reveal card
--  5 Cinematic out  drones fly off, grade and bars ease back

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UnitBuilder = require(Shared:WaitForChild("UnitBuilder"))
local spr = require(Shared:WaitForChild("spr"))

local AssemblyFX = {}

local CYAN = Color3.fromRGB(0, 220, 255)
local RARITY = {
	Common = Color3.fromRGB(200, 210, 220),
	Uncommon = Color3.fromRGB(90, 255, 140),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(200, 100, 255),
	Legendary = Color3.fromRGB(255, 200, 50),
}
local playing = false

local function new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function anchorPart(parent, cf, size)
	return new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = size or Vector3.new(0.2, 0.2, 0.2), CFrame = cf }, parent)
end

local function sparks(parent, pos, color, count)
	local a = new("Attachment", { WorldPosition = pos }, parent)
	local pe = new("ParticleEmitter", {
		Color = ColorSequence.new(color, Color3.new(1, 1, 1)), LightEmission = 1, LightInfluence = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) }),
		Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(180, 180), Drag = 4,
		Lifetime = NumberRange.new(0.15, 0.4), Rate = 0, Acceleration = Vector3.new(0, -30, 0),
	}, a)
	pe:Emit(count or 22)
	local light = new("PointLight", { Color = color, Brightness = 6, Range = 10 }, a)
	tween(light, 0.35, { Brightness = 0 })
	task.delay(0.8, function()
		a:Destroy()
	end)
end

-- Small fabricator drone (built from parts, no assets needed)
local function makeFabricator(parent, cf, color)
	local m = new("Model", { Name = "Fabricator" }, parent)
	local body = new("Part", { Anchored = true, CanCollide = false, CastShadow = false, Size = Vector3.new(1.2, 0.4, 1.2),
		Color = Color3.fromRGB(30, 32, 38), Material = Enum.Material.Metal, CFrame = cf }, m)
	new("Part", { Anchored = true, CanCollide = false, CastShadow = false, Size = Vector3.new(0.5, 0.15, 0.5),
		Color = color, Material = Enum.Material.Neon, CFrame = cf * CFrame.new(0, -0.25, 0) }, m)
	local rotors = {}
	for _, off in ipairs({ Vector3.new(0.9, 0.2, 0.9), Vector3.new(-0.9, 0.2, 0.9), Vector3.new(0.9, 0.2, -0.9), Vector3.new(-0.9, 0.2, -0.9) }) do
		table.insert(rotors, new("Part", { Anchored = true, CanCollide = false, CastShadow = false, Size = Vector3.new(0.9, 0.05, 0.12),
			Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.SmoothPlastic, Transparency = 0.3, CFrame = cf + off }, m))
	end
	local att = new("Attachment", { Name = "Emitter", Position = Vector3.new(0, -0.35, 0) }, body)
	new("PointLight", { Color = color, Brightness = 2, Range = 6 }, att)
	m.PrimaryPart = body
	return { Model = m, Body = body, Rotors = rotors, Emitter = att }
end

local function letterbox(gui)
	local top = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), ZIndex = 50 }, gui)
	local bottom = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 0), ZIndex = 50 }, gui)
	spr.target(top, 1, 2.5, { Size = UDim2.new(1, 0, 0.09, 0) })
	spr.target(bottom, 1, 2.5, { Size = UDim2.new(1, 0, 0.09, 0) })
	return top, bottom
end

local function titleCard(gui, name, color)
	local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.1, -40),
		Size = UDim2.new(0, 520, 0, 70), ZIndex = 60 }, gui)
	local t1 = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Font = Enum.Font.GothamMedium, TextSize = 16,
		TextColor3 = color, Text = "FABRICATING", TextTransparency = 1, ZIndex = 60 }, holder)
	local t2 = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 22), Size = UDim2.new(1, 0, 0, 40),
		Font = Enum.Font.GothamBlack, TextSize = 34, TextColor3 = Color3.new(1, 1, 1), Text = string.upper(name), TextTransparency = 1, ZIndex = 60 }, holder)
	spr.target(holder, 0.7, 3, { Position = UDim2.new(0.5, 0, 0.1, 0) })
	spr.target(t1, 1, 3, { TextTransparency = 0 })
	spr.target(t2, 1, 2.5, { TextTransparency = 0 })
	return holder, t1, t2
end

local function revealCard(gui, info, color)
	local card = new("Frame", { BackgroundColor3 = Color3.fromRGB(10, 12, 16), BackgroundTransparency = 0.1, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1.25, 0), Size = UDim2.new(0, 460, 0, 150), ZIndex = 60 }, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 14) }, card)
	new("UIStroke", { Color = color, Thickness = 2 }, card)
	new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 18, 0, 12), Size = UDim2.new(1, -36, 0, 22), Font = Enum.Font.GothamBold,
		TextSize = 18, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(info.Rarity) .. "  ·  OVERALL " .. info.Overall, ZIndex = 61 }, card)
	new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 18, 0, 34), Size = UDim2.new(1, -36, 0, 36), Font = Enum.Font.GothamBlack,
		TextSize = 30, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Text = info.Name, ZIndex = 61 }, card)
	local i = 0
	for _, stat in ipairs(Config.Stats) do
		local x = 18 + (i % 3) * 145
		local y = 80 + math.floor(i / 3) * 30
		new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, 70, 0, 14), Font = Enum.Font.GothamMedium,
			TextSize = 12, TextColor3 = Color3.fromRGB(150, 160, 175), TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(stat), ZIndex = 61 }, card)
		local bg = new("Frame", { BackgroundColor3 = Color3.fromRGB(30, 34, 44), BorderSizePixel = 0, Position = UDim2.new(0, x, 0, y + 16),
			Size = UDim2.new(0, 125, 0, 6), ZIndex = 61 }, card)
		local fill = new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0), ZIndex = 62 }, bg)
		task.delay(0.35 + i * 0.07, function()
			spr.target(fill, 0.8, 2.2, { Size = UDim2.new(math.clamp((info.Stats and info.Stats[stat] or 0) / 100, 0, 1), 0, 1, 0) })
		end)
		i = i + 1
	end
	spr.target(card, 0.62, 2.6, { Position = UDim2.new(0.5, 0, 0.88, 0) })
	return card
end

-- info = { Parts, Focus, Rarity, CFrame, Name, Owner, Overall, Stats, Score }
function AssemblyFX.Play(info, onDone)
	local player = Players.LocalPlayer
	local isMine = info.Owner == player.UserId
	local color = RARITY[info.Rarity] or CYAN
	local epic = info.Rarity == "Epic" or info.Rarity == "Legendary"
	local camera = workspace.CurrentCamera
	local base = info.CFrame
	local conns = {}

	local folder = new("Folder", { Name = "AssemblyFX" }, workspace)
	local root = anchorPart(folder, base)

	-- The finished unit, hidden; we animate its own parts into place.
	local model = UnitBuilder.Build(info.Parts, info.Focus, base)
	model.Parent = folder
	local ext = model:GetExtentsSize()
	local floorY = base.Position.Y - ext.Y / 2 - 0.6
	local floorPos = Vector3.new(base.Position.X, floorY, base.Position.Z)
	local targets = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			targets[p] = { CFrame = p.CFrame, Size = p.Size, Color = p.Color, Material = p.Material, Transparency = p.Transparency }
			p.Transparency = 1
		end
	end

	-- 0) Cinematic in (owner only)
	local gui, dof, grade, bars = nil, nil, nil, {}
	local startFov = camera.FieldOfView
	if isMine and not playing then
		playing = true
		gui = new("ScreenGui", { Name = "BuildCinematic", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 20 }, player:WaitForChild("PlayerGui"))
		bars = { letterbox(gui) }
		titleCard(gui, info.Name, color)
		dof = new("DepthOfFieldEffect", { FarIntensity = 0, FocusDistance = 12, InFocusRadius = 30, NearIntensity = 0 }, Lighting)
		tween(dof, 0.8, { FarIntensity = 0.22 })
		-- clean frame: hide HUD and player list during the cinematic
		local main = player.PlayerGui:FindFirstChild("FrontierUI")
		if main then
			main.Enabled = false
		end
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
		grade = new("ColorCorrectionEffect", { TintColor = Color3.new(1, 1, 1) }, Lighting)
		tween(grade, 0.8, { TintColor = Color3.fromRGB(210, 235, 255), Contrast = 0.1 })
		camera.CameraType = Enum.CameraType.Scriptable
	end

	-- Camera rig: a spring-driven focus point + orbit angle
	local orbit = { Angle = -0.8, Radius = math.clamp(ext.Magnitude * 1.6, 9, 13), Height = 0.55, Focus = base.Position } -- stays inside the 60-stud garage
	local camStart = os.clock()
	if gui then
		table.insert(conns, RunService.RenderStepped:Connect(function(dt)
			orbit.Angle = orbit.Angle + dt * (epic and 0.32 or 0.22)
			local f = orbit.Focus
			local eye = f + Vector3.new(math.cos(orbit.Angle) * orbit.Radius, orbit.Radius * orbit.Height, math.sin(orbit.Angle) * orbit.Radius)
			local shake = Vector3.zero
			if orbit.Shake and orbit.Shake > 0 then
				orbit.Shake = math.max(0, orbit.Shake - dt * 3)
				shake = Vector3.new(math.noise(os.clock() * 25, 1), math.noise(os.clock() * 25, 2), 0) * orbit.Shake * 0.4
			end
			local goal = CFrame.lookAt(eye, f) * CFrame.new(shake)
			local alpha = (os.clock() - camStart < 0.1) and 1 or math.clamp(dt * 4, 0, 1)
			camera.CFrame = camera.CFrame:Lerp(goal, alpha)
			if dof then
				dof.FocusDistance = (eye - f).Magnitude
			end
		end))
	end

	-- 1) Blueprint hologram
	local holo = model:Clone()
	for _, p in ipairs(holo:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Transparency = 0.82
			p.Material = Enum.Material.ForceField
			p.Color = CYAN
		end
	end
	holo.Parent = folder
	local hl = new("Highlight", { Adornee = holo, FillColor = CYAN, FillTransparency = 1, OutlineColor = CYAN, OutlineTransparency = 1,
		DepthMode = Enum.HighlightDepthMode.Occluded }, holo)
	spr.target(hl, 1, 2, { OutlineTransparency = 0.1, FillTransparency = 0.9 })

	local ring = new("Part", { Anchored = true, CanCollide = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon,
		Color = CYAN, Transparency = 0.82, Size = Vector3.new(0.08, 0.1, 0.1), CFrame = CFrame.new(floorPos) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
	spr.target(ring, 0.8, 2, { Size = Vector3.new(0.08, ext.Magnitude * 1.4, ext.Magnitude * 1.4) })
	local inner = ring:Clone()
	inner.Transparency = 0.9
	inner.Size = Vector3.new(0.09, 0.1, 0.1)
	inner.Parent = folder
	spr.target(inner, 0.8, 1.6, { Size = Vector3.new(0.09, ext.Magnitude * 1.1, ext.Magnitude * 1.1) })

	local scan = new("Part", { Anchored = true, CanCollide = false, CastShadow = false, Material = Enum.Material.Neon, Color = CYAN, Transparency = 0.85,
		Size = Vector3.new(ext.X + 2, 0.05, ext.Z + 2), CFrame = CFrame.new(floorPos) }, folder)
	tween(scan, 1.1, { CFrame = CFrame.new(floorPos + Vector3.new(0, ext.Y + 1.2, 0)) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	task.delay(1.1, function()
		tween(scan, 0.25, { Transparency = 1 })
	end)
	task.wait(1.0)

	-- 2) Fabricator drones
	local fabs = {}
	local corners = { Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1) }
	local spread = math.max(ext.X, ext.Z) / 2 + 3
	for i, c in ipairs(corners) do
		local start = CFrame.new(floorPos + c * spread)
		local fab = makeFabricator(folder, start, color)
		fab.Home = floorPos + c * spread + Vector3.new(0, ext.Y + 2.5, 0)
		fab.Phase = i * 1.7
		table.insert(fabs, fab)
		spr.target(fab.Body, 0.75, 1.6, { CFrame = CFrame.new(fab.Home) })
	end
	table.insert(conns, RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, fab in ipairs(fabs) do
			local bodyCF = fab.Body.CFrame
			local i = 0
			for _, r in ipairs(fab.Rotors) do
				i = i + 1
				local off = corners[i] * 0.9
				r.CFrame = bodyCF * CFrame.new(off.X, 0.25, off.Z) * CFrame.Angles(0, t * 40 + i, 0)
			end
			for _, child in ipairs(fab.Model:GetChildren()) do
				if child ~= fab.Body and child:IsA("BasePart") and not table.find(fab.Rotors, child) then
					child.CFrame = bodyCF * CFrame.new(0, -0.25, 0)
				end
			end
		end
	end))

	-- Nanobot swarm with light trails
	local bots = {}
	for i = 1, (epic and 48 or 32) do
		local b = new("Part", { Anchored = true, CanCollide = false, CastShadow = false, Shape = Enum.PartType.Ball, Material = Enum.Material.Neon,
			Color = color, Size = Vector3.new(0.22, 0.22, 0.22), CFrame = CFrame.new(floorPos) }, folder)
		local a0 = new("Attachment", { Position = Vector3.new(0, 0.08, 0) }, b)
		local a1 = new("Attachment", { Position = Vector3.new(0, -0.08, 0) }, b)
		new("Trail", { Attachment0 = a0, Attachment1 = a1, Color = ColorSequence.new(color), LightEmission = 1, Lifetime = 0.25,
			Transparency = NumberSequence.new(0.2, 1), WidthScale = NumberSequence.new(1, 0) }, b)
		table.insert(bots, { Part = b, Phase = math.random() * 6.28, R = 2 + math.random() * (spread - 1), H = math.random() * (ext.Y + 1),
			S = 1.2 + math.random() * 1.8 })
	end
	local swarmT = 0
	table.insert(conns, RunService.RenderStepped:Connect(function(dt)
		swarmT = swarmT + dt
		local rise = math.min(1, swarmT / 0.9)
		for _, bot in ipairs(bots) do
			local a = bot.Phase + swarmT * bot.S
			bot.Part.CFrame = CFrame.new(floorPos + Vector3.new(math.cos(a) * bot.R, bot.H * rise + math.sin(a * 2) * 0.4, math.sin(a) * bot.R))
		end
	end))
	task.wait(0.8)

	-- 3) Assembly, slot by slot
	local beam0 = nil
	for slotIndex = 1, #Config.Slots do
		local group = {}
		for p, _ in pairs(targets) do
			if p:GetAttribute("Order") == slotIndex then
				table.insert(group, p)
			end
		end
		if #group > 0 then
			-- camera leans toward this group
			local centre = Vector3.zero
			for _, p in ipairs(group) do
				centre = centre + targets[p].CFrame.Position
			end
			centre = centre / #group
			orbit.Focus = orbit.Focus:Lerp(centre, 0.45)
			for gi, p in ipairs(group) do
				local tgt = targets[p]
				local fab = fabs[(gi - 1) % #fabs + 1]
				local from = fab.Body.Position + Vector3.new(0, -0.6, 0)
				-- laser beam from the fabricator to the part
				local pa = new("Attachment", {}, p)
				local beam = new("Beam", { Attachment0 = fab.Emitter, Attachment1 = pa, Color = ColorSequence.new(color), LightEmission = 1,
					LightInfluence = 0, Width0 = 0.18, Width1 = 0.06, FaceCamera = true, Segments = 1,
					Transparency = NumberSequence.new(0.1) }, fab.Body)
				beam0 = beam
				p.Size = tgt.Size * 0.05
				p.CFrame = CFrame.new(from) * tgt.CFrame.Rotation
				p.Material = Enum.Material.Neon
				p.Color = color
				p.Transparency = 0
				spr.target(p, 0.55, 3.2, { CFrame = tgt.CFrame, Size = tgt.Size })
				task.delay(0.42, function()
					sparks(root, tgt.CFrame.Position, color, 18)
					orbit.Shake = (orbit.Shake or 0) + 0.35
					p.Material = tgt.Material
					spr.target(p, 1, 2, { Color = tgt.Color })
					task.delay(0.15, function()
						beam:Destroy()
						pa:Destroy()
					end)
				end)
				task.wait(0.07)
			end
			task.wait(0.5)
		end
	end
	if beam0 and beam0.Parent then
		beam0:Destroy()
	end

	-- 4) Power-on
	task.wait(0.35)
	spr.target(hl, 1, 3, { OutlineTransparency = 1, FillTransparency = 1 })
	for p, _ in pairs(targets) do
		p.Transparency = targets[p].Transparency
	end
	local unitHl = new("Highlight", { Adornee = model, FillColor = color, FillTransparency = 0.55, OutlineColor = color, OutlineTransparency = 0,
		DepthMode = Enum.HighlightDepthMode.Occluded }, model)
	spr.target(unitHl, 1, 1.3, { FillTransparency = 1, OutlineTransparency = 0.6 })
	-- seam cascade: every part flashes neon bottom to top
	local list = {}
	for p, _ in pairs(targets) do
		table.insert(list, p)
	end
	table.sort(list, function(a, b)
		return a.Position.Y < b.Position.Y
	end)
	for i, p in ipairs(list) do
		task.delay(i * 0.02, function()
			local orig = targets[p]
			p.Material = Enum.Material.Neon
			p.Color = color
			task.delay(0.12, function()
				p.Material = orig.Material
				spr.target(p, 1, 3, { Color = orig.Color })
			end)
		end)
	end
	local wave = new("Part", { Anchored = true, CanCollide = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon,
		Color = color, Transparency = 0.2, Size = Vector3.new(0.1, 1, 1), CFrame = CFrame.new(floorPos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
	tween(wave, 0.9, { Size = Vector3.new(0.1, ext.Magnitude * 4, ext.Magnitude * 4), Transparency = 1 }, Enum.EasingStyle.Quart)
	sparks(root, base.Position, color, epic and 60 or 36)
	if gui then
		camera.FieldOfView = startFov - 12
		spr.target(camera, 0.5, 2.2, { FieldOfView = startFov })
		orbit.Shake = 1
		orbit.Focus = base.Position
		revealCard(gui, info, color)
	end
	for _, bot in ipairs(bots) do
		tween(bot.Part, 0.5, { Size = Vector3.new(0.02, 0.02, 0.02), CFrame = CFrame.new(floorPos) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end
	spr.target(ring, 1, 2, { Transparency = 1 })
	spr.target(inner, 1, 2, { Transparency = 1 })

	-- 5) Cinematic out
	task.wait(1.6)
	for i, fab in ipairs(fabs) do
		spr.target(fab.Body, 1, 1.2, { CFrame = CFrame.new(fab.Home + corners[i] * 8 + Vector3.new(0, 18, 0)) })
	end
	if gui then
		for _, b in ipairs(bars) do
			spr.target(b, 1, 2.5, { Size = UDim2.new(1, 0, 0, 0) })
		end
		tween(grade, 0.6, { TintColor = Color3.new(1, 1, 1), Contrast = 0 })
		tween(dof, 0.6, { FarIntensity = 0 })
	end
	task.wait(0.9)
	for _, c in ipairs(conns) do
		c:Disconnect()
	end
	if gui then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = startFov
		local main = player.PlayerGui:FindFirstChild("FrontierUI")
		if main then
			main.Enabled = true
		end
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
		end)
		task.delay(1.2, function()
			gui:Destroy()
			dof:Destroy()
			grade:Destroy()
		end)
		playing = false
	end
	task.delay(0.4, function()
		folder:Destroy() -- the server-built unit is already standing in the bay
	end)
	if onDone then
		onDone(isMine)
	end
end

return AssemblyFX
