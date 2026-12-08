-- StyleFX: comic / graphic-novel accents for cinematic moments (owner request, Dec 2026).
-- Techniques from stylised animation, built from Roblox primitives only (no image assets):
--   impact()     ink frames: posterised black/white and inverted frames (ColorCorrection, saturation -1,
--                contrast +/-25000), subject flashed to neon; 2-4 frames held "on twos"
--   speedLines() radial action lines, redrawn at 12 fps
--   halftone()   Ben-Day dot bursts at the screen edges
--   glitch()     signal-break bars and colour flicker
--   slam()       kinetic typography with RGB split (cyan / orange / bone), snaps in, jitters on twos
--   words()      a sequence of slams, alternating sides
--   wipe()       diagonal comic-panel transition
--   lightning()  jagged neon arcs around a point, redrawn on twos
--   stepper()    hold-frame helper for "animating on twos" camera moves
-- Nothing here touches game state. Original styling only: no characters, logos or text from other works.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local StyleFX = {}
local rgb = Color3.fromRGB
StyleFX.Colors = {
	Cyan = rgb(110, 214, 255), Orange = rgb(242, 120, 42), Amber = rgb(242, 162, 58), Bone = rgb(236, 232, 225),
	Ink = rgb(10, 11, 13), Magenta = rgb(226, 64, 140),
}
local K = StyleFX.Colors
local FONT = {
	Display = Font.fromName("RobotoCondensed", Enum.FontWeight.Heavy),
	Mono = Font.fromName("RobotoMono", Enum.FontWeight.Bold),
}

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
local function tween(o, t, goal, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

function StyleFX.gui()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local g = pg:FindFirstChild("StyleFX")
	if not g then
		g = new("ScreenGui", { Name = "StyleFX", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
	end
	return g
end

-- Returns f(dt) -> true when a new held frame is due (fps 12 = "on twos")
function StyleFX.stepper(fps)
	local acc, step = 0, 1 / (fps or 12)
	return function(dt)
		acc += dt
		if acc >= step then
			acc %= step
			return true
		end
		return false
	end
end

---------------------------------------------------------------- impact frames
-- subjects: list of Models/BaseParts flashed to neon. pattern: string of frames, "W" posterised, "I" inverted.
function StyleFX.impact(subjects, pattern, frameTime, color)
	pattern = pattern or "WIW"
	frameTime = frameTime or 1 / 15
	local cc = new("ColorCorrectionEffect", { Name = "StyleImpact", Saturation = -1, Contrast = 0 }, Lighting)
	local saved = {}
	for _, s in ipairs(subjects or {}) do
		local list = s:IsA("BasePart") and { s } or s:GetDescendants()
		for _, p in ipairs(list) do
			if p:IsA("BasePart") and p.Transparency < 1 then
				saved[p] = { p.Material, p.Color }
			end
		end
	end
	task.spawn(function()
		for i = 1, #pattern do
			local f = pattern:sub(i, i)
			cc.Contrast = f == "I" and -25000 or 25000
			cc.TintColor = Color3.new(1, 1, 1)
			for p, _ in pairs(saved) do
				if p.Parent then
					p.Material = Enum.Material.Neon
					p.Color = f == "I" and K.Ink or (color or K.Bone)
				end
			end
			task.wait(frameTime)
		end
		for p, v in pairs(saved) do
			if p.Parent then
				p.Material = v[1]
				p.Color = v[2]
			end
		end
		cc:Destroy()
	end)
	return #pattern * frameTime
end

-- Sustained comic "ink" look (posterised B/W) for a whole shot; returns a stop function.
function StyleFX.inkLook(strength)
	local cc = new("ColorCorrectionEffect", { Name = "StyleInk", Saturation = -1, Contrast = strength or 25000 }, Lighting)
	return function()
		cc:Destroy()
	end
end

---------------------------------------------------------------- 2D overlays
function StyleFX.speedLines(duration, color, count, inner)
	local g = StyleFX.gui()
	local holder = new("Frame", { Name = "SpeedLines", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 41 }, g)
	local lines = {}
	for i = 1, count or 46 do
		lines[i] = new("Frame", { BackgroundColor3 = color or K.Bone, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 41 }, holder)
	end
	local step = StyleFX.stepper(12)
	local start = os.clock()
	local conn
	local function draw()
		local vp = workspace.CurrentCamera.ViewportSize
		local cx, cy = vp.X / 2, vp.Y / 2
		local R = math.sqrt(cx * cx + cy * cy)
		for _, l in ipairs(lines) do
			local a = math.random() * math.pi * 2
			local r0 = R * ((inner or 0.42) + math.random() * 0.25)
			local len = R * 1.2 - r0
			local mid = r0 + len / 2
			l.Position = UDim2.fromOffset(cx + math.cos(a) * mid, cy + math.sin(a) * mid)
			l.Size = UDim2.fromOffset(len, math.random(2, 6))
			l.Rotation = math.deg(a)
			l.BackgroundTransparency = math.random() * 0.4
		end
	end
	draw()
	conn = RunService.RenderStepped:Connect(function(dt)
		if os.clock() - start > duration then
			conn:Disconnect()
			holder:Destroy()
		elseif step(dt) then
			draw()
		end
	end)
	return holder
end

function StyleFX.halftone(duration, color)
	local g = StyleFX.gui()
	local holder = new("Frame", { Name = "Halftone", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40 }, g)
	local cols, rows = 26, 15
	local dots = {}
	for x = 0, cols do
		for y = 0, rows do
			local dx, dy = (x / cols - 0.5) * 2, (y / rows - 0.5) * 2
			local d = math.max(math.abs(dx), math.abs(dy))
			if d > 0.7 then
				local s = (d - 0.7) / 0.3
				local dot = new("Frame", { BackgroundColor3 = color or K.Orange, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(x / cols, y / rows), Size = UDim2.fromOffset(0, 0), ZIndex = 40 }, holder)
				new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
				table.insert(dots, { dot, 4 + s * 15 })
			end
		end
	end
	for _, d in ipairs(dots) do
		tween(d[1], 0.18, { Size = UDim2.fromOffset(d[2], d[2]) }, Enum.EasingStyle.Back)
	end
	task.delay(duration, function()
		for _, d in ipairs(dots) do
			tween(d[1], 0.2, { Size = UDim2.fromOffset(0, 0) })
		end
		task.wait(0.25)
		holder:Destroy()
	end)
	return holder
end

function StyleFX.glitch(duration, intensity)
	intensity = intensity or 1
	local g = StyleFX.gui()
	local holder = new("Frame", { Name = "Glitch", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 42 }, g)
	local bars = {}
	for i = 1, math.floor(7 * intensity) do
		bars[i] = new("Frame", { BorderSizePixel = 0, Visible = false, ZIndex = 42 }, holder)
	end
	local cc = new("ColorCorrectionEffect", { Name = "StyleGlitch" }, Lighting)
	local palette = { K.Cyan, K.Orange, K.Bone, K.Magenta }
	local step = StyleFX.stepper(15)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if os.clock() - start > duration then
			conn:Disconnect()
			holder:Destroy()
			cc:Destroy()
			return
		end
		if step(dt) then
			for _, b in ipairs(bars) do
				b.Visible = math.random() < 0.6
				b.BackgroundColor3 = palette[math.random(1, #palette)]
				b.BackgroundTransparency = 0.25 + math.random() * 0.6
				b.Position = UDim2.new(math.random() * 0.3 - 0.15, 0, math.random(), 0)
				b.Size = UDim2.new(0.6 + math.random() * 0.8, 0, 0, math.random(2, 26))
			end
			local hit = math.random() < 0.35
			cc.TintColor = hit and palette[math.random(1, 2)] or Color3.new(1, 1, 1)
			cc.Saturation = hit and -0.4 or 0
			cc.Contrast = hit and 0.5 or 0
		end
	end)
end

-- Kinetic typography with an RGB split. opts: y (scale), size, sub, hold, color, align ("center"|"left"|"right")
function StyleFX.slam(text, opts)
	opts = opts or {}
	local g = StyleFX.gui()
	local size = opts.size or 96
	local align = opts.align or "center"
	local x = align == "left" and 0.08 or (align == "right" and 0.92 or 0.5)
	local holder = new("Frame", { Name = "Slam", BackgroundTransparency = 1, AnchorPoint = Vector2.new(align == "left" and 0 or (align == "right" and 1 or 0.5), 0.5),
		Position = UDim2.fromScale(x, opts.y or 0.45), Size = UDim2.new(0.9, 0, 0, size * 1.2), ZIndex = 45 }, g)
	local scale = new("UIScale", { Scale = 1.9 }, holder)
	local xa = align == "left" and Enum.TextXAlignment.Left or (align == "right" and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center)
	local function layer(color, z)
		return new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = string.upper(text), FontFace = FONT.Display,
			TextSize = size, TextColor3 = color, TextTransparency = 1, TextXAlignment = xa, ZIndex = z }, holder)
	end
	local cyan, orange, main = layer(K.Cyan, 45), layer(K.Orange, 46), layer(opts.color or K.Bone, 47)
	new("UIStroke", { Color = K.Ink, Thickness = math.max(2, size / 24) }, main)
	local sub
	if opts.sub then
		sub = new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(holder.AnchorPoint.X, 0), Position = UDim2.new(x, 0, opts.y or 0.45, size * 0.62),
			Size = UDim2.new(0.9, 0, 0, 24), Text = opts.sub, FontFace = FONT.Mono, TextSize = 18, TextColor3 = K.Bone, TextTransparency = 1, TextXAlignment = xa, ZIndex = 47 }, g)
	end
	-- snap in
	tween(scale, 0.09, { Scale = 1 }, Enum.EasingStyle.Quart)
	for _, l in ipairs({ cyan, orange, main }) do
		tween(l, 0.06, { TextTransparency = l == main and 0 or 0.15 })
	end
	if sub then
		task.delay(0.15, function()
			tween(sub, 0.2, { TextTransparency = 0 })
		end)
	end
	-- RGB split settles and jitters on twos
	local start = os.clock()
	local step = StyleFX.stepper(12)
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not holder.Parent then
			conn:Disconnect()
			return
		end
		if step(dt) then
			local t = os.clock() - start
			local spread = math.max(2, 16 * math.exp(-t * 6)) + math.random() * 2
			cyan.Position = UDim2.fromOffset(-spread, math.random(-1, 1))
			orange.Position = UDim2.fromOffset(spread, math.random(-1, 1))
			main.Position = UDim2.fromOffset(math.random(-1, 1), 0)
		end
	end)
	local hold = opts.hold or 1.2
	task.delay(hold, function()
		-- smear out
		tween(scale, 0.12, { Scale = 1.15 })
		for _, l in ipairs({ cyan, orange, main }) do
			tween(l, 0.12, { TextTransparency = 1 })
		end
		if sub then
			tween(sub, 0.12, { TextTransparency = 1 })
		end
		task.wait(0.15)
		conn:Disconnect()
		holder:Destroy()
		if sub then
			sub:Destroy()
		end
	end)
	return holder
end

function StyleFX.words(list, gap, opts)
	gap = gap or 0.7
	for i, w in ipairs(list) do
		local o = table.clone(opts or {})
		o.align = o.align or (i % 3 == 1 and "left" or (i % 3 == 2 and "center" or "right"))
		o.hold = o.hold or gap * (#list - i + 1)
		StyleFX.slam(w, o)
		task.wait(gap)
	end
end

-- Diagonal comic-panel wipe; covers the screen at mid-point (cut there) and clears.
function StyleFX.wipe(duration, c1, c2)
	duration = duration or 0.5
	local g = StyleFX.gui()
	local a = new("Frame", { BackgroundColor3 = c1 or K.Bone, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 18,
		Position = UDim2.fromScale(-1.2, 0.5), Size = UDim2.fromScale(1.6, 3), ZIndex = 48 }, g)
	local b = new("Frame", { BackgroundColor3 = c2 or K.Orange, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 18,
		Position = UDim2.fromScale(-1.6, 0.5), Size = UDim2.fromScale(0.12, 3), ZIndex = 49 }, g)
	tween(a, duration, { Position = UDim2.fromScale(2.2, 0.5) }, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
	tween(b, duration, { Position = UDim2.fromScale(2.6, 0.5) }, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
	task.delay(duration + 0.05, function()
		a:Destroy()
		b:Destroy()
	end)
	return duration / 2
end

function StyleFX.letterbox(on, amount)
	local g = StyleFX.gui()
	local top = g:FindFirstChild("BarTop") or new("Frame", { Name = "BarTop", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), ZIndex = 44 }, g)
	local bot = g:FindFirstChild("BarBottom") or new("Frame", { Name = "BarBottom", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), ZIndex = 44 }, g)
	local h = on and (amount or 0.1) or 0
	tween(top, 0.4, { Size = UDim2.new(1, 0, h, 0) }, Enum.EasingStyle.Quart)
	tween(bot, 0.4, { Size = UDim2.new(1, 0, h, 0) }, Enum.EasingStyle.Quart)
end

-- Full-screen colour flash (one frame-ish)
function StyleFX.flash(color, t)
	local f = new("Frame", { BackgroundColor3 = color or K.Bone, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 50 }, StyleFX.gui())
	tween(f, t or 0.25, { BackgroundTransparency = 1 })
	task.delay((t or 0.25) + 0.05, function()
		f:Destroy()
	end)
end

---------------------------------------------------------------- 3D: lightning arcs
function StyleFX.lightning(center, radius, duration, color, bolts)
	local folder = new("Folder", { Name = "StyleLightning" }, workspace)
	local segs = {}
	local SEG = 7
	for b = 1, bolts or 4 do
		segs[b] = {}
		for i = 1, SEG do
			segs[b][i] = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
				Material = Enum.Material.Neon, Color = color or K.Cyan, Size = Vector3.new(0.12, 0.12, 1) }, folder)
		end
	end
	local light = new("PointLight", { Color = color or K.Cyan, Range = radius * 2.5, Brightness = 3, Shadows = false },
		new("Part", { Anchored = true, CanCollide = false, Transparency = 1, Size = Vector3.one * 0.2, CFrame = CFrame.new(center) }, folder))
	local step = StyleFX.stepper(12)
	local start = os.clock()
	local function draw()
		for _, bolt in ipairs(segs) do
			local dir = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5).Unit
			local p0 = center + dir * radius * 0.3
			local p1 = center + dir * radius + Vector3.new(0, math.random() * 2 - 1, 0)
			local prev = p0
			for i, s in ipairs(bolt) do
				local t = i / #bolt
				local nxt = p0:Lerp(p1, t) + (i < #bolt and Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * radius * 0.25 or Vector3.zero)
				local len = (nxt - prev).Magnitude
				s.Size = Vector3.new(0.12, 0.12, len)
				s.CFrame = CFrame.lookAt((prev + nxt) / 2, nxt)
				s.Transparency = math.random() < 0.15 and 1 or 0
				prev = nxt
			end
		end
		light.Brightness = 1.5 + math.random() * 3
	end
	draw()
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if os.clock() - start > duration then
			conn:Disconnect()
			folder:Destroy()
		elseif step(dt) then
			draw()
		end
	end)
end

---------------------------------------------------------------- composed beats
-- Big unlock beat: impact on the subject, speed lines, halftone, title slam with sub line.
function StyleFX.unlockBeat(title, sub, subjects)
	StyleFX.impact(subjects, "WIW")
	StyleFX.flash(K.Bone, 0.2)
	StyleFX.speedLines(0.9, K.Bone)
	StyleFX.halftone(1.4, K.Orange)
	StyleFX.slam(title, { y = 0.42, size = 84, sub = sub, hold = 2.4 })
end

return StyleFX
