-- FRONTIER DOMINION garage upgrade transformation (client-side, about 5 s, tap to skip).
--   0.0-1.3 s  the old building lifts apart, piece by piece, from the top down
--   1.0-3.0 s  pieces circle the bay on the gantry's path; amber weld sparks
--   2.6-4.6 s  the new building lands piece by piece, floor first, with a small overshoot
--   4.6-5.4 s  dust settles, camera holds on the front, unlock card
-- The real plot is hidden locally (LocalTransparencyModifier) and animated as client-only copies,
-- so the server never moves anything and other players are unaffected.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local UpgradeFX = {}
local StyleFX = require(script.Parent:WaitForChild("StyleFX"))

local AMBER = Color3.fromRGB(255, 176, 92)
local T_LIFT, T_SWIRL, T_LAND, T_END = 1.3, 3.0, 2.6, 5.4

local function easeOut(t)
	return 1 - (1 - t) ^ 3
end
local function easeInOut(t)
	return t < 0.5 and 4 * t ^ 3 or 1 - (-2 * t + 2) ^ 3 / 2
end
local function easeOutBack(t)
	local c1, c3 = 1.4, 2.4
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end
local function clamp01(x)
	return math.clamp(x, 0, 1)
end

local function partsOf(plot)
	local list = {}
	for _, d in ipairs(plot:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

-- Client-only copy of a part: no physics, no lights (cheap), SurfaceGuis kept.
local function copy(p, folder)
	local c = p:Clone()
	for _, ch in ipairs(c:GetChildren()) do
		if ch:IsA("Light") or ch:IsA("Attachment") or ch:IsA("Constraint") or ch:IsA("BasePart") or ch:IsA("Model") then
			ch:Destroy()
		end
	end
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.CastShadow = false
	c.LocalTransparencyModifier = 0
	c.Parent = folder
	return c
end

local function sparks(parent)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(AMBER, Color3.fromRGB(255, 120, 40))
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.4, 0.9)
	e.Speed = NumberRange.new(14, 26)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -40, 0)
	e.Drag = 2
	e.Rate = 0
	e.Parent = parent
	return e
end

local function dust(parent)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(Color3.fromRGB(190, 182, 170))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) })
	e.Lifetime = NumberRange.new(1.2, 1.8)
	e.Speed = NumberRange.new(10, 18)
	e.SpreadAngle = Vector2.new(5, 180)
	e.EmissionDirection = Enum.NormalId.Top
	e.Drag = 3
	e.Rate = 0
	e.Parent = parent
	return e
end

-- Unlock card in the lower third, game display font, no glow
local function card(name, unlocks)
	local gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeCard"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	local holder = Instance.new("Frame")
	holder.BackgroundColor3 = Color3.fromRGB(21, 23, 26)
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -64)
	holder.Size = UDim2.fromOffset(460, 92)
	holder.Parent = gui
	local edge = Instance.new("Frame")
	edge.BackgroundColor3 = Color3.fromRGB(242, 162, 58)
	edge.BorderSizePixel = 0
	edge.Size = UDim2.new(0, 3, 1, 0)
	edge.BackgroundTransparency = 1
	edge.Parent = holder
	local function label(text, font, size, y, color)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Text = text
		t.FontFace = font
		t.TextSize = size
		t.TextColor3 = color
		t.TextTransparency = 1
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position = UDim2.new(0, 22, 0, y)
		t.Size = UDim2.new(1, -40, 0, size + 4)
		t.Parent = holder
		return t
	end
	local kicker = label("GARAGE UPGRADED", Font.fromName("BuilderSans", Enum.FontWeight.Bold), 12, 14, Color3.fromRGB(232, 102, 42))
	local title = label(string.upper(name) .. " UNLOCKED", Font.fromName("RobotoCondensed", Enum.FontWeight.Bold), 28, 30, Color3.fromRGB(236, 232, 225))
	local sub = label(unlocks or "", Font.fromName("BuilderSans", Enum.FontWeight.Medium), 15, 62, Color3.fromRGB(154, 161, 170))
	gui.Parent = Players.LocalPlayer.PlayerGui
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(holder, info, { BackgroundTransparency = 0.06 }):Play()
	TweenService:Create(edge, info, { BackgroundTransparency = 0 }):Play()
	for _, t in ipairs({ kicker, title, sub }) do
		TweenService:Create(t, info, { TextTransparency = 0 }):Play()
	end
	task.delay(3.2, function()
		local out = TweenInfo.new(0.4)
		TweenService:Create(holder, out, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(edge, out, { BackgroundTransparency = 1 }):Play()
		for _, t in ipairs({ kicker, title, sub }) do
			TweenService:Create(t, out, { TextTransparency = 1 }):Play()
		end
		task.wait(0.45)
		gui:Destroy()
	end)
end

function UpgradeFX.Play(info, isMine, onDone)
	local plot = info.Plot
	if not (plot and plot.Parent and plot:FindFirstChild("Floor")) then
		if onDone then
			onDone(false)
		end
		return
	end
	UpgradeFX.Playing = true
	local origin = plot.Floor.CFrame * CFrame.new(0, -0.6, 0)
	local center = origin.Position
	local folder = Instance.new("Folder")
	folder.Name = "UpgradeFX"
	folder.Parent = workspace
	local rng = Random.new(plot:GetAttribute("Owner") or 1)

	-- hide the real plot locally, including anything the server adds while we animate
	local hidden, guis = {}, {}
	local function hide(p)
		if p:IsA("BasePart") and not hidden[p] then
			hidden[p] = true
			p.LocalTransparencyModifier = 1
		elseif p:IsA("SurfaceGui") and p.Enabled then
			guis[p] = true
			p.Enabled = false
		end
	end
	for _, d in ipairs(plot:GetDescendants()) do
		hide(d)
	end
	local addConn = plot.DescendantAdded:Connect(hide)

	-- old building: one copy per part, with its flight plan
	local old = {}
	local maxY = 0
	for _, p in ipairs(partsOf(plot)) do
		maxY = math.max(maxY, p.Position.Y - center.Y)
	end
	for _, p in ipairs(partsOf(plot)) do
		local c = copy(p, folder)
		local rel = origin:ToObjectSpace(p.CFrame)
		local h = rel.Position.Y
		table.insert(old, {
			part = c, rel = rel, baseT = c.Transparency,
			delay = (1 - h / math.max(maxY, 1)) * 0.5, -- roof leaves first
			angle = math.atan2(rel.Position.Z, rel.Position.X), radius = Vector3.new(rel.Position.X, 0, rel.Position.Z).Magnitude,
			ringR = 26 + rng:NextNumber(0, 12), ringY = 12 + rng:NextNumber(0, 12), spin = rng:NextNumber(1.5, 3.5) * (rng:NextNumber() < 0.5 and -1 or 1),
			tumble = CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)),
		})
	end

	-- effects
	local core = Instance.new("Part")
	core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch, core.Transparency = true, false, false, false, 1
	core.Size = Vector3.new(1, 1, 1)
	core.CFrame = CFrame.new(center + Vector3.new(0, 10, 0))
	core.Parent = folder
	local spark = sparks(core)
	local orbiters = {}
	for i = 1, 3 do
		local a = Instance.new("Attachment")
		a.Parent = core
		orbiters[i] = { att = a, em = sparks(a) }
	end
	local floorAtt = Instance.new("Attachment")
	floorAtt.Parent = core
	floorAtt.Position = Vector3.new(0, -9, 0)
	local puff = dust(floorAtt)
	local glow = Instance.new("PointLight")
	glow.Color = AMBER
	glow.Range = 40
	glow.Brightness = 0
	glow.Parent = core

	-- camera and HUD (owner only)
	local cam = workspace.CurrentCamera
	local prevType, mainGui
	if isMine then
		prevType = cam.CameraType
		cam.CameraType = Enum.CameraType.Scriptable
		mainGui = Players.LocalPlayer.PlayerGui:FindFirstChild("FrontierUI")
		if mainGui then
			mainGui.Enabled = false
		end
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
	end

	local new, landed = nil, false
	local start = os.clock()
	local finished = false
	local skipConn, conn

	local function finish()
		if finished then
			return
		end
		finished = true
		UpgradeFX.Playing = false
		conn:Disconnect()
		addConn:Disconnect()
		if skipConn then
			skipConn:Disconnect()
		end
		for p in pairs(hidden) do
			if p.Parent then
				p.LocalTransparencyModifier = 0
			end
		end
		for g in pairs(guis) do
			if g.Parent then
				g.Enabled = true
			end
		end
		puff:Emit(30)
		task.delay(2, function()
			folder:Destroy()
		end)
		for _, o in ipairs(old) do
			o.part:Destroy()
		end
		for _, n in ipairs(new or {}) do
			n.part:Destroy()
		end
		core.Transparency = 1
		if isMine then
			cam.CameraType = prevType or Enum.CameraType.Custom
			if mainGui then
				mainGui.Enabled = true
			end
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, true)
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Chat, true)
			StyleFX.unlockBeat(string.upper(info.Name or "Workshop") .. " unlocked", string.upper(info.Unlocks or ""), { plot })
		end
		if onDone then
			onDone(true)
		end
	end

	if isMine then
		skipConn = UserInputService.InputBegan:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.Space then
				finish()
			end
		end)
	end

	local parts, cfs = {}, {}
	-- workspace attribute FXTimeScale (e.g. 0.2) slows the sequence down for review; unset in normal play
	local timeScale = workspace:GetAttribute("FXTimeScale") or 1
	conn = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - start) * timeScale
		if t >= T_END then
			finish()
			return
		end
		table.clear(parts)
		table.clear(cfs)

		-- old building: lift, then swirl on the ring, fading out once the new one starts landing
		for _, o in ipairs(old) do
			local tl = clamp01((t - o.delay) / T_LIFT)
			local ts = clamp01((t - 1.0 - o.delay * 0.5) / (T_SWIRL - 1.0))
			local lift = easeOut(tl)
			local swirl = easeInOut(ts)
			local a = o.angle + o.spin * swirl * swirl * 2.2
			local r = o.radius + (o.ringR - o.radius) * swirl
			local y = o.rel.Position.Y + (4 + o.ringY * 0.4) * lift + (o.ringY - o.rel.Position.Y) * swirl * 0.6
			local pos = Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
			local rot = o.rel.Rotation:Lerp(o.rel.Rotation * o.tumble, lift)
			table.insert(parts, o.part)
			table.insert(cfs, origin * CFrame.new(pos) * rot * CFrame.Angles(0, swirl * o.spin, 0))
			if t > T_LAND then
				o.part.Transparency = o.baseT + (1 - o.baseT) * clamp01((t - T_LAND) / 0.8)
			end
		end

		-- new building: copied from the live plot once the server has swapped it, lands floor first
		if t >= T_LAND - 0.1 and not new then
			new = {}
			local list = partsOf(plot)
			for _, p in ipairs(list) do
				local c = copy(p, folder)
				local rel = origin:ToObjectSpace(p.CFrame)
				local a = rng:NextNumber(0, math.pi * 2)
				table.insert(new, {
					part = c, rel = rel, baseT = c.Transparency, at = T_LAND + clamp01(rel.Position.Y / math.max(maxY, 1)) * 1.1 + rng:NextNumber(0, 0.15),
					from = CFrame.new(math.cos(a) * 30, 14 + rng:NextNumber(0, 10), math.sin(a) * 30)
						* CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)),
				})
			end
		end
		if new then
			local allDown = true
			for _, n in ipairs(new) do
				local k = clamp01((t - n.at) / 0.75)
				if k < 1 then
					allDown = false
				end
				local e = easeOutBack(k)
				local pos = n.from.Position:Lerp(n.rel.Position, e)
				local rot = n.from.Rotation:Lerp(n.rel.Rotation, clamp01(k * 1.3))
				table.insert(parts, n.part)
				table.insert(cfs, origin * CFrame.new(pos) * rot)
				n.part.Transparency = k <= 0 and 1 or n.baseT -- waits invisible until its turn to land
			end
			if allDown and not landed then
				landed = true
				puff:Emit(40)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end

		-- sparks follow the swirl; light pulses while pieces are in the air
		local active = t > 0.8 and t < 4.4
		spark.Rate = active and 60 or 0
		for i, ob in ipairs(orbiters) do
			local a = t * 2.4 + i * 2.09
			ob.att.Position = Vector3.new(math.cos(a) * 26, 4 + math.sin(t * 3 + i) * 3, math.sin(a) * 26)
			ob.em.Rate = active and 35 or 0
		end
		glow.Brightness = active and (1.5 + math.sin(t * 9) * 0.5) or 0

		-- camera: slow orbit outside the front, dolly in for the landing, hold on the finished garage
		if isMine then
			local orbit = -0.5 + t * 0.12
			local dist = 78 - 18 * easeInOut(clamp01((t - 2.4) / 2.6))
			local eye = origin * CFrame.Angles(0, orbit, 0) * CFrame.new(0, 26 - 6 * easeInOut(clamp01(t / T_END)), -dist)
			cam.CFrame = CFrame.lookAt(eye.Position, center + Vector3.new(0, 8, 0))
		end
	end)
end

return UpgradeFX
