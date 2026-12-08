-- Intro cinematic (~14 s, once per session, skippable, off with Settings > Skip cinematics).
-- Comic-style direction (StyleFX) with the game's own world: dusk city, ink frames, stepped camera,
-- kinetic type. Original content only.
--   0.0  signal boot: black, glitch bars, mono status line typing
--   1.6  ink shot: low angle on the boulevard, posterised B/W frames + lightning, colour snaps back
--   3.4  flythrough: fast stepped dolly down the boulevard (12 fps), speed lines, panel wipe
--   7.0  garage: push into the player's workshop, robot arms working, DESIGN / BUILD / DOMINATE
--  10.5  title: low hero angle, impact frames, FRONTIER / DOMINION slam, halftone, sub line
--  13.8  out

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local StyleFX = require(script.Parent:WaitForChild("StyleFX"))

local IntroFX = {}
local K = StyleFX.Colors
local player = Players.LocalPlayer

local function myPlot()
	for _, p in ipairs(CollectionService:GetTagged("GaragePlot")) do
		if p:GetAttribute("Owner") == player.UserId then
			return p
		end
	end
end

local function myCapital(plot)
	if plot and plot.Parent and plot.Parent.Parent then
		return plot.Parent.Parent
	end
	local world = workspace:FindFirstChild("AutonomaWorld")
	local caps = world and world:FindFirstChild("Capitals")
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local best, bd = nil, math.huge
	for _, c in ipairs(caps and caps:GetChildren() or {}) do
		local s = c:FindFirstChild("Spawn")
		if s then
			local d = root and (s.Position - root.Position).Magnitude or 0
			if d < bd then
				best, bd = c, d
			end
		end
	end
	return best
end

local function typeLine(gui, text, y)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, y or 0.5)
	t.Size = UDim2.new(0.9, 0, 0, 24)
	t.FontFace = Font.fromName("RobotoMono", Enum.FontWeight.Bold)
	t.TextSize = 18
	t.TextColor3 = K.Cyan
	t.Text = ""
	t.ZIndex = 46
	t.Parent = gui
	task.spawn(function()
		for i = 1, #text do
			if not t.Parent then
				return
			end
			t.Text = text:sub(1, i) .. (i < #text and "_" or "")
			task.wait(0.028)
		end
	end)
	return t
end

function IntroFX.Play(offset)
	offset = offset or 0
	local plot
	for _ = 1, 30 do -- wait up to ~6 s for the server to hand us a garage
		plot = myPlot()
		if plot and plot:FindFirstChild("Floor") then
			break
		end
		task.wait(0.2)
	end
	local cap = myCapital(plot)
	local spawnPart = cap and cap:FindFirstChild("Spawn")
	if not spawnPart then
		return
	end
	local S = spawnPart.CFrame
	local F = plot and plot:FindFirstChild("Floor") and plot.Floor.CFrame or (S * CFrame.new(0, 0, 150))

	local cam = workspace.CurrentCamera
	local prevType, prevFov = cam.CameraType, cam.FieldOfView
	local prevClock, prevExposure = Lighting.ClockTime, Lighting.ExposureCompensation
	local mainGui = player.PlayerGui:FindFirstChild("FrontierUI")
	if mainGui then
		mainGui.Enabled = false
	end
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
	cam.CameraType = Enum.CameraType.Scriptable
	local hiddenBillboards = {}
	for _, d in ipairs(cap:GetDescendants()) do
		if d:IsA("BillboardGui") and d.Enabled then
			d.Enabled = false
			table.insert(hiddenBillboards, d)
		end
	end
	Lighting.ClockTime = 18.9 -- dusk: street lights and accent strips carry the frame
	Lighting.ExposureCompensation = 0.25

	local gui = StyleFX.gui()
	local black = Instance.new("Frame")
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BorderSizePixel = 0
	black.Size = UDim2.fromScale(1, 1)
	black.ZIndex = 43
	black.Parent = gui
	local skipHint = Instance.new("TextLabel")
	skipHint.BackgroundTransparency = 1
	skipHint.AnchorPoint = Vector2.new(1, 1)
	skipHint.Position = UDim2.new(1, -20, 1, -16)
	skipHint.Size = UDim2.fromOffset(200, 18)
	skipHint.FontFace = Font.fromName("RobotoMono", Enum.FontWeight.Medium)
	skipHint.TextSize = 13
	skipHint.TextColor3 = Color3.fromRGB(154, 161, 170)
	skipHint.TextXAlignment = Enum.TextXAlignment.Right
	skipHint.Text = "TAP TO SKIP"
	skipHint.ZIndex = 50
	skipHint.Parent = gui
	StyleFX.letterbox(true, 0.09)

	local done = false
	local start = os.clock() - offset
	local cues = {}
	local function at(t, fn)
		table.insert(cues, { t, fn })
	end
	local step = StyleFX.stepper(12)
	local shot = "boot"
	local stopInk

	-- cue sheet
	at(0.05, function()
		StyleFX.glitch(1.4, 0.8)
		typeLine(gui, "// FRONTIER NET   LINK ESTABLISHED   NATION GRID ONLINE", 0.5)
	end)
	at(1.6, function()
		black:Destroy()
		for _, c in ipairs(gui:GetChildren()) do
			if c:IsA("TextLabel") and c ~= skipHint then
				c:Destroy()
			end
		end
		shot = "ink"
		stopInk = StyleFX.inkLook()
		StyleFX.lightning((S * CFrame.new(0, 7, 14)).Position, 9, 1.6, K.Cyan, 5)
	end)
	at(2.15, function()
		if stopInk then
			stopInk()
		end
		stopInk = StyleFX.inkLook(-25000)
	end)
	at(2.3, function()
		if stopInk then
			stopInk()
			stopInk = nil
		end
		StyleFX.flash(K.Bone, 0.3)
	end)
	at(3.4, function()
		shot = "fly"
		StyleFX.speedLines(3.4, K.Bone, 40, 0.5)
	end)
	at(6.75, function()
		StyleFX.wipe(0.5, K.Bone, K.Orange)
	end)
	at(7.0, function()
		shot = "garage"
	end)
	at(7.5, function()
		task.spawn(StyleFX.words, { "Design.", "Build.", "Dominate." }, 0.75, { size = 88, y = 0.5 })
	end)
	at(9.05, function()
		StyleFX.impact(plot and { plot } or {}, "WI")
		StyleFX.speedLines(0.6, K.Bone)
	end)
	at(10.5, function()
		shot = "title"
		StyleFX.flash(Color3.new(0, 0, 0), 0.35)
	end)
	at(10.75, function()
		StyleFX.impact({}, "WIW", 1 / 14)
		StyleFX.slam("Frontier", { y = 0.4, size = 128, hold = 2.9 })
	end)
	at(11.15, function()
		StyleFX.slam("Dominion", { y = 0.58, size = 128, hold = 2.5, color = K.Amber })
		StyleFX.halftone(2.2, K.Orange)
		StyleFX.speedLines(0.7, K.Bone)
	end)
	at(11.7, function()
		typeLine(gui, "AUTONOMOUS WARFARE   //   ENGINEERING TYCOON", 0.72)
	end)
	at(12.9, function()
		StyleFX.glitch(0.5, 1.2)
	end)

	local function finish()
		if done then
			return
		end
		done = true
		if stopInk then
			stopInk()
		end
		for _, c in ipairs(gui:GetChildren()) do
			if c.Name ~= "BarTop" and c.Name ~= "BarBottom" then
				c:Destroy()
			end
		end
		for _, e in ipairs(Lighting:GetChildren()) do
			if e.Name == "StyleInk" or e.Name == "StyleImpact" or e.Name == "StyleGlitch" then
				e:Destroy()
			end
		end
		StyleFX.letterbox(false)
		for _, b in ipairs(hiddenBillboards) do
			if b.Parent then
				b.Enabled = true
			end
		end
		TweenService:Create(Lighting, TweenInfo.new(1.2), { ClockTime = prevClock, ExposureCompensation = prevExposure }):Play()
		cam.CameraType = prevType == Enum.CameraType.Scriptable and Enum.CameraType.Custom or prevType
		cam.FieldOfView = prevFov
		if mainGui then
			mainGui.Enabled = true
		end
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, true)
	end

	local skip = UserInputService.InputBegan:Connect(function(input)
		if os.clock() - start > 1 and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space) then
			finish()
		end
	end)

	local nextCue = 1
	table.sort(cues, function(a, b)
		return a[1] < b[1]
	end)
	if offset > 0 then -- test hook: jump into the sequence (only the black boot card is cleared)
		while cues[nextCue] and cues[nextCue][1] < offset - 0.3 do
			nextCue += 1
		end
		if offset > 1.6 and black.Parent then
			black:Destroy()
		end
	end
	while not done do
		local dt = RunService.RenderStepped:Wait()
		local t = os.clock() - start
		while cues[nextCue] and cues[nextCue][1] <= t do
			task.spawn(cues[nextCue][2])
			nextCue += 1
		end
		if t >= 13.8 then
			finish()
			break
		end
		shot = t < 1.6 and "boot" or (t < 3.4 and "ink" or (t < 7 and "fly" or (t < 10.5 and "garage" or "title")))
		if step(dt) then -- camera on twos
			if shot == "boot" or shot == "ink" then
				local u = math.clamp((t - 1.6) / 1.8, 0, 1)
				cam.FieldOfView = 62
				cam.CFrame = CFrame.lookAt((S * CFrame.new(9 - u * 3, 3.5 + u, -26 + u * 4)).Position, (S * CFrame.new(0, 22, 150)).Position)
			elseif shot == "fly" then
				local u = math.clamp((t - 3.4) / 3.6, 0, 1)
				local e = u * u * (3 - 2 * u)
				cam.FieldOfView = 78
				local pos = (S * CFrame.new(math.sin(u * 5) * 4, 5 + u * 5, -170 + e * 270)).Position
				cam.CFrame = CFrame.lookAt(pos, (S * CFrame.new(0, 9, 220)).Position) * CFrame.Angles(0, 0, math.sin(u * 4) * 0.08)
			elseif shot == "garage" then
				local u = math.clamp((t - 7) / 3.5, 0, 1)
				cam.FieldOfView = 64
				cam.CFrame = CFrame.lookAt((F * CFrame.new(-4 + u * 6, 10 - u * 3, -54 + u * 22)).Position, (F * CFrame.new(0, 4, 8)).Position)
			elseif shot == "title" then
				local u = math.clamp((t - 10.5) / 3.3, 0, 1)
				cam.FieldOfView = 70 - u * 6
				cam.CFrame = CFrame.lookAt((S * CFrame.new(0, 2.5 + u * 1.5, 30 + u * 12)).Position, (S * CFrame.new(0, 48, 170)).Position)
			end
		end
	end
	skip:Disconnect()
end

-- Studio test hook: workspace:SetAttribute("DevIntro", os.clock())
if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("DevIntro"):Connect(function()
		task.spawn(IntroFX.Play, workspace:GetAttribute("DevIntroAt") or 0)
	end)
end

return IntroFX
