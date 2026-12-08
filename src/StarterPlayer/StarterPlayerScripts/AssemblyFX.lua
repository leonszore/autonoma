-- FRONTIER DOMINION build sequence v3 (client-side, about 9 s): realistic industrial assembly.
-- Replaces v2 (holograms, fabricator drones, nanobot swarm), which read as "magic" rather than manufacturing.
--
--  0 Cinematic in   letterbox, light depth of field, title card
--  1 Chassis        lowered on the gantry cable, settles with a thud and dust
--  2 Components     slot by slot: each part leaves the bay's robot arm tool, travels on an eased arc,
--                   seats with a click, then a weld: sparks with gravity, flicker light, smoke wisp
--  3 Systems check  nav lights and rotors come alive (IdleFX), a white inspection sweep, status line
--  4 Reveal card    theme-styled spec card
--  5 Cinematic out

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UnitBuilder = require(Shared:WaitForChild("UnitBuilder"))
local StyleFX = require(script.Parent:WaitForChild("StyleFX"))

local AssemblyFX = {}

local rgb = Color3.fromRGB
local C = {
	Graphite = rgb(21, 23, 26), Steel700 = rgb(43, 47, 53), Steel300 = rgb(154, 161, 170), Bone = rgb(236, 232, 225),
	Amber = rgb(242, 162, 58), Line = rgb(150, 205, 230), Cable = rgb(40, 42, 46),
}
local RARITY = {
	Common = rgb(154, 161, 170), Uncommon = rgb(111, 174, 107), Rare = rgb(94, 143, 184), Epic = rgb(176, 132, 214), Legendary = rgb(242, 162, 58),
}
local FONT = {
	Display = Font.fromName("RobotoCondensed", Enum.FontWeight.Bold),
	Mono = Font.fromName("RobotoMono", Enum.FontWeight.Bold),
	Body = Font.fromName("BuilderSans", Enum.FontWeight.Medium),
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

local function anchorPart(parent, cf)
	return new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = cf }, parent)
end

-- Welding: hot sparks that fall, a flickering arc light and a little smoke
local function weld(parent, pos, strength)
	strength = strength or 1
	local a = new("Attachment", { WorldPosition = pos }, parent)
	local sp = new("ParticleEmitter", {
		Color = ColorSequence.new(rgb(255, 236, 190), rgb(255, 140, 40)), LightEmission = 1, LightInfluence = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0) }),
		Speed = NumberRange.new(8, 18), SpreadAngle = Vector2.new(75, 75), Drag = 1.5, EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(0.3, 0.8), Rate = 0, Acceleration = Vector3.new(0, -55, 0),
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
	}, a)
	local smoke = new("ParticleEmitter", {
		Color = ColorSequence.new(rgb(120, 122, 126)), LightInfluence = 1, Transparency = NumberSequence.new(0.75, 1),
		Size = NumberSequence.new(0.3, 1.4), Speed = NumberRange.new(0.6, 1.4), SpreadAngle = Vector2.new(25, 25),
		Lifetime = NumberRange.new(0.8, 1.4), Rate = 0, Acceleration = Vector3.new(0, 1.5, 0), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40), Texture = "rbxasset://textures/particles/smoke_main.dds",
	}, a)
	local light = new("PointLight", { Color = rgb(190, 215, 255), Brightness = 0, Range = 9, Shadows = false }, a)
	task.spawn(function()
		for i = 1, 6 do
			sp:Emit(math.floor(5 * strength))
			light.Brightness = 3 + math.random() * 4
			task.wait(0.035 + math.random() * 0.03)
			light.Brightness = 0.5
			task.wait(0.02)
		end
		smoke:Emit(3)
		tween(light, 0.2, { Brightness = 0 })
	end)
	task.delay(2, function()
		a:Destroy()
	end)
end

local function dust(parent, pos, size)
	local a = new("Attachment", { WorldPosition = pos }, parent)
	local pe = new("ParticleEmitter", {
		Color = ColorSequence.new(rgb(150, 150, 150)), LightInfluence = 1, Transparency = NumberSequence.new(0.7, 1),
		Size = NumberSequence.new(0.4, 2.2), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 8), EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(0.6, 1.1), Rate = 0, Drag = 4, Rotation = NumberRange.new(0, 360),
		Texture = "rbxasset://textures/particles/smoke_main.dds",
	}, a)
	pe:Emit(math.clamp(math.floor(size * 6), 8, 30))
	task.delay(1.5, function()
		a:Destroy()
	end)
end

-- The bay's robot arm tip: parts are handed in from there. Falls back to a point beside the bay.
local function armTip(base)
	local best, bestD = nil, 16
	for _, m in ipairs(CollectionService:GetTagged("RobotArm")) do
		local b = m:FindFirstChild("Base")
		local tip = m:FindFirstChild("Tip")
		if b and tip then
			local d = (Vector3.new(b.Position.X, 0, b.Position.Z) - Vector3.new(base.Position.X, 0, base.Position.Z)).Magnitude
			if d < bestD then
				best, bestD = tip, d
			end
		end
	end
	return best
end

local function letterbox(gui)
	local top = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), ZIndex = 50 }, gui)
	local bottom = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 0), ZIndex = 50 }, gui)
	tween(top, 0.6, { Size = UDim2.new(1, 0, 0.08, 0) }, Enum.EasingStyle.Quart)
	tween(bottom, 0.6, { Size = UDim2.new(1, 0, 0.08, 0) }, Enum.EasingStyle.Quart)
	return top, bottom
end

local function titleCard(gui, name)
	local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.1, 0),
		Size = UDim2.new(0, 520, 0, 70), ZIndex = 60 }, gui)
	local t1 = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), FontFace = FONT.Mono, TextSize = 14,
		TextColor3 = C.Amber, Text = "// FABRICATING", TextTransparency = 1, ZIndex = 60 }, holder)
	local t2 = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 20), Size = UDim2.new(1, 0, 0, 40),
		FontFace = FONT.Display, TextSize = 34, TextColor3 = C.Bone, Text = string.upper(name), TextTransparency = 1, ZIndex = 60 }, holder)
	local status = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 62), Size = UDim2.new(1, 0, 0, 18), FontFace = FONT.Mono,
		TextSize = 13, TextColor3 = C.Steel300, Text = "", ZIndex = 60 }, holder)
	tween(t1, 0.5, { TextTransparency = 0 })
	tween(t2, 0.6, { TextTransparency = 0 })
	return holder, status
end

local function revealCard(gui, info, color)
	local card = new("Frame", { BackgroundColor3 = C.Graphite, BackgroundTransparency = 0.06, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1.25, 0), Size = UDim2.new(0, 460, 0, 150), ZIndex = 60 }, gui)
	for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
		new("Frame", { BackgroundColor3 = C.Line, BorderSizePixel = 0, AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.fromScale(c[1], c[2]),
			Size = UDim2.fromOffset(14, 2), ZIndex = 62 }, card)
		new("Frame", { BackgroundColor3 = C.Line, BorderSizePixel = 0, AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.fromScale(c[1], c[2]),
			Size = UDim2.fromOffset(2, 14), ZIndex = 62 }, card)
	end
	new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0), ZIndex = 61 }, card)
	new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 20, 0, 12), Size = UDim2.new(1, -40, 0, 18), FontFace = FONT.Mono,
		TextSize = 13, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.upper(info.Rarity or "Common") .. "  //  OVR " .. tostring(info.Overall or 0), ZIndex = 61 }, card)
	new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 20, 0, 30), Size = UDim2.new(1, -40, 0, 36), FontFace = FONT.Display,
		TextSize = 30, TextColor3 = C.Bone, TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(info.Name or ""), ZIndex = 61 }, card)
	local i = 0
	for _, stat in ipairs(Config.Stats) do
		local x = 20 + (i % 3) * 145
		local y = 80 + math.floor(i / 3) * 30
		new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, 90, 0, 14), FontFace = FONT.Mono,
			TextSize = 11, TextColor3 = C.Steel300, TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(stat), ZIndex = 61 }, card)
		local bg = new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Position = UDim2.new(0, x, 0, y + 16),
			Size = UDim2.new(0, 125, 0, 4), ZIndex = 61 }, card)
		local fill = new("Frame", { BackgroundColor3 = C.Line, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0), ZIndex = 62 }, bg)
		task.delay(0.3 + i * 0.06, function()
			tween(fill, 0.6, { Size = UDim2.new(math.clamp((info.Stats and info.Stats[stat] or 0) / 100, 0, 1), 0, 1, 0) }, Enum.EasingStyle.Quart)
		end)
		i += 1
	end
	tween(card, 0.55, { Position = UDim2.new(0.5, 0, 0.88, 0) }, Enum.EasingStyle.Quart)
	return card
end

-- Moves a part along an eased arc from `from` to its target, then seats it with a tiny overshoot-free settle.
local function deliver(p, fromCf, toCf, duration, lift)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - start) / duration, 0, 1)
		local e = u < 0.5 and 4 * u * u * u or 1 - (-2 * u + 2) ^ 3 / 2 -- ease in-out cubic
		local pos = fromCf.Position:Lerp(toCf.Position, e) + Vector3.new(0, math.sin(e * math.pi) * lift, 0)
		local rot = fromCf.Rotation:Lerp(toCf.Rotation, e)
		p.CFrame = CFrame.new(pos) * rot
		if u >= 1 then
			conn:Disconnect()
		end
	end)
end

-- info = { Parts, Focus, Rarity, CFrame, Name, Owner, Overall, Stats, Score }
function AssemblyFX.Play(info, onDone)
	local player = Players.LocalPlayer
	local isMine = info.Owner == player.UserId
	local color = RARITY[info.Rarity] or C.Line
	local camera = workspace.CurrentCamera
	local base = info.CFrame
	local conns = {}

	local folder = new("Folder", { Name = "AssemblyFX" }, workspace)
	local root = anchorPart(folder, base)

	-- The finished unit, hidden; we move its own parts into place.
	local model = UnitBuilder.Build(info.Parts, info.Focus, base)
	model.Parent = folder
	local ext = model:GetExtentsSize()
	local floorY = base.Position.Y - ext.Y / 2 - 0.6
	local floorPos = Vector3.new(base.Position.X, floorY, base.Position.Z)
	local targets = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			targets[p] = { CFrame = p.CFrame, Transparency = p.Transparency }
			p.Transparency = 1
		end
	end
	local tip = armTip(base)

	-- 0) Cinematic in (owner only)
	local gui, dof, status, bars = nil, nil, nil, {}
	local startFov = camera.FieldOfView
	if isMine and not playing then
		playing = true
		gui = new("ScreenGui", { Name = "BuildCinematic", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 20 }, player:WaitForChild("PlayerGui"))
		bars = { letterbox(gui) }
		local _, st = titleCard(gui, info.Name or "Prototype")
		status = st
		dof = new("DepthOfFieldEffect", { FarIntensity = 0, FocusDistance = 12, InFocusRadius = 14, NearIntensity = 0 }, Lighting)
		tween(dof, 0.8, { FarIntensity = 0.35 })
		local main = player.PlayerGui:FindFirstChild("FrontierUI")
		if main then
			main.Enabled = false
		end
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
		end)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 50
	end
	local function setStatus(s)
		if status then
			status.Text = s
		end
	end

	-- Camera: slow low dolly around the bay with a gentle hand-held drift; focus eases toward the work
	local orbit = { Angle = -0.6, Radius = math.clamp(ext.Magnitude * 1.5, 9, 12), Height = 0.42, Focus = base.Position, Goal = base.Position, Kick = 0 }
	local camStart = os.clock()
	if gui then
		table.insert(conns, RunService.RenderStepped:Connect(function(dt)
			local t = os.clock()
			orbit.Angle += dt * 0.16
			orbit.Focus = orbit.Focus:Lerp(orbit.Goal, math.clamp(dt * 2.2, 0, 1))
			orbit.Kick = math.max(0, orbit.Kick - dt * 4)
			local f = orbit.Focus
			local eye = f + Vector3.new(math.cos(orbit.Angle) * orbit.Radius, orbit.Radius * orbit.Height, math.sin(orbit.Angle) * orbit.Radius)
			local drift = Vector3.new(math.noise(t * 0.6, 1), math.noise(t * 0.6, 2), math.noise(t * 0.6, 3)) * 0.25
			local kick = Vector3.new(0, math.sin(t * 60) * orbit.Kick * 0.06, 0)
			local goal = CFrame.lookAt(eye + drift + kick, f)
			local alpha = (t - camStart < 0.1) and 1 or math.clamp(dt * 3, 0, 1)
			camera.CFrame = camera.CFrame:Lerp(goal, alpha)
			if dof then
				dof.FocusDistance = (eye - f).Magnitude
			end
		end))
	end
	task.wait(0.3)

	-- 1) Chassis on the gantry cable
	setStatus("CHASSIS  //  LOWERING")
	local chassis, rest = {}, {}
	for p in pairs(targets) do
		if (p:GetAttribute("Order") or 1) == 1 then
			table.insert(chassis, p)
		else
			table.insert(rest, p)
		end
	end
	local drop = 9
	local cable = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Metal,
		Color = C.Cable, Size = Vector3.new(0.12, 6, 0.12) }, folder)
	local hook = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, Material = Enum.Material.Metal, Color = C.Amber,
		Size = Vector3.new(0.8, 0.4, 0.8) }, folder)
	for _, p in ipairs(chassis) do
		p.Transparency = targets[p].Transparency
	end
	local cStart = os.clock()
	local CHASSIS_T = 1.5
	local landed = false
	local chassisConn
	chassisConn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - cStart) / CHASSIS_T, 0, 1)
		local e = 1 - (1 - u) ^ 3 -- decelerating descent
		local sway = math.sin(os.clock() * 3.1) * 0.12 * (1 - u)
		local off = Vector3.new(sway, drop * (1 - e), 0)
		for _, p in ipairs(chassis) do
			p.CFrame = targets[p].CFrame + off
		end
		local top = base.Position + off + Vector3.new(0, ext.Y / 2 + 0.3, 0)
		hook.CFrame = CFrame.new(top)
		local cableTop = base.Position + Vector3.new(0, drop + ext.Y + 6, 0)
		local len = (cableTop - top).Magnitude
		cable.Size = Vector3.new(0.12, len, 0.12)
		cable.CFrame = CFrame.new((cableTop + top) / 2)
		if u >= 1 and not landed then
			landed = true
			chassisConn:Disconnect()
			dust(root, floorPos + Vector3.new(0, 0.3, 0), math.max(ext.X, ext.Z))
			orbit.Kick = 1
		end
	end)
	table.insert(conns, chassisConn)
	task.wait(CHASSIS_T + 0.15)
	-- hook releases and goes back up
	tween(hook, 0.6, { CFrame = hook.CFrame + Vector3.new(0, 8, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(cable, 0.6, { Size = Vector3.new(0.12, 0.1, 0.12), CFrame = cable.CFrame + Vector3.new(0, 6, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.2)

	-- 2) Components, slot by slot, handed in by the arm and welded
	local slotNames = Config.Slots
	for slotIndex = 2, #slotNames do
		local group = {}
		for _, p in ipairs(rest) do
			if p:GetAttribute("Order") == slotIndex then
				table.insert(group, p)
			end
		end
		if #group > 0 then
			setStatus(string.upper(slotNames[slotIndex] or "Component") .. "  //  INSTALLING")
			local centre = Vector3.zero
			for _, p in ipairs(group) do
				centre += targets[p].CFrame.Position
			end
			centre /= #group
			orbit.Goal = base.Position:Lerp(centre, 0.6)
			local per = math.clamp(0.75 / #group, 0.12, 0.3)
			for _, p in ipairs(group) do
				local tgt = targets[p].CFrame
				local fromPos = tip and tip.Position or (tgt.Position + (tgt.Position - base.Position).Unit * 4 + Vector3.new(0, 3, 0))
				local fromCf = CFrame.new(fromPos) * tgt.Rotation * CFrame.Angles(0.6, 0.9, 0)
				p.CFrame = fromCf
				p.Transparency = targets[p].Transparency
				deliver(p, fromCf, tgt, 0.55, 1.0)
				task.delay(0.55, function()
					weld(root, tgt.Position, #group > 3 and 0.6 or 1)
				end)
				task.wait(per)
			end
			task.wait(0.3)
		end
	end
	for p in pairs(targets) do
		p.CFrame = targets[p].CFrame
		p.Transparency = targets[p].Transparency
	end

	-- 3) Systems check: white inspection sweep, nav lights and rotors (IdleFX picks up the tagged parts)
	setStatus("SYSTEMS CHECK")
	orbit.Goal = base.Position
	local sweep = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon,
		Color = rgb(235, 242, 248), Transparency = 0.7, Size = Vector3.new(ext.X + 1.5, 0.04, ext.Z + 1.5), CFrame = CFrame.new(floorPos) }, folder)
	tween(sweep, 0.9, { CFrame = CFrame.new(floorPos + Vector3.new(0, ext.Y + 0.8, 0)) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	task.delay(0.9, function()
		tween(sweep, 0.2, { Transparency = 1 })
	end)
	task.wait(1.0)
	setStatus("SYSTEMS CHECK  //  OK")
	if gui then
		-- stylised accent on a realistic build: ink frames on the unit, action lines, name slam, then the card
		StyleFX.impact({ model }, "WIW")
		StyleFX.speedLines(0.7, C.Bone)
		StyleFX.lightning(base.Position, math.max(ext.X, ext.Z) * 0.8 + 2, 0.6, StyleFX.Colors.Cyan, 3)
		StyleFX.slam(info.Name or "Prototype", { y = 0.46, size = 86, hold = 1.0, sub = "PROTOTYPE COMPLETE" })
		task.wait(0.9)
		revealCard(gui, info, color)
	end

	-- 4/5) Hold, then cinematic out
	task.wait(1.3)
	if gui then
		for _, b in ipairs(bars) do
			tween(b, 0.5, { Size = UDim2.new(1, 0, 0, 0) })
		end
		tween(dof, 0.5, { FarIntensity = 0 })
	end
	task.wait(0.6)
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
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
		end)
		task.delay(1.2, function()
			gui:Destroy()
			dof:Destroy()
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
