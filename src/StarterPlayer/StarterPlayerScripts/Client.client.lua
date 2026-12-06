-- AUTONOMA client: HUD, focus picker, ARC terminal, designs, tests, expo, contracts,
-- nation command dashboard, deals and shop. UI is built in code so Claude can edit it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ARC = require(Shared:WaitForChild("ARC"))
local AssemblyFX = require(script.Parent:WaitForChild("AssemblyFX"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local state = { Data = nil, Focus = nil, Draft = nil }
local renderDraft, renderDeals, renderARC -- forward declarations

---------------------------------------------------------------- Theme + helpers
local THEME = {
	Bg = Color3.fromRGB(10, 12, 16),
	Panel = Color3.fromRGB(18, 21, 28),
	Line = Color3.fromRGB(40, 46, 58),
	Text = Color3.fromRGB(235, 240, 245),
	Dim = Color3.fromRGB(140, 150, 165),
	Accent = Color3.fromRGB(0, 220, 255),
	Good = Color3.fromRGB(80, 230, 140),
	Bad = Color3.fromRGB(255, 90, 90),
	Gold = Color3.fromRGB(255, 200, 60),
}
local RARITY_COLOR = {}
for _, r in ipairs(Config.Rarities) do
	RARITY_COLOR[r.Name] = r.Color
end

local gui = Instance.new("ScreenGui")
gui.Name = "AutonomaUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function corner(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o)
	return o
end

local function stroke(o, color, t)
	new("UIStroke", { Color = color or THEME.Line, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	return o
end

local function text(parent, str, size, color, props)
	local t = new("TextLabel", {
		BackgroundTransparency = 1, Text = str, TextSize = size or 16, Font = Enum.Font.GothamMedium,
		TextColor3 = color or THEME.Text, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
		Size = UDim2.new(1, 0, 0, (size or 16) + 6),
	}, parent)
	for k, v in pairs(props or {}) do
		t[k] = v
	end
	return t
end

local function button(parent, str, color, onClick, props)
	local b = new("TextButton", {
		Text = str, TextSize = 16, Font = Enum.Font.GothamBold, TextColor3 = THEME.Bg,
		BackgroundColor3 = color or THEME.Accent, AutoButtonColor = true, Size = UDim2.new(0, 160, 0, 38),
	}, parent)
	corner(b, 8)
	for k, v in pairs(props or {}) do
		b[k] = v
	end
	b.MouseButton1Click:Connect(onClick)
	return b
end

local function list(parent, padding)
	new("UIListLayout", { Padding = UDim.new(0, padding or 8), SortOrder = Enum.SortOrder.LayoutOrder }, parent)
end

local function fmt(n)
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

---------------------------------------------------------------- Toasts
local toastHolder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 420, 0, 300), Position = UDim2.new(0.5, -210, 0, 90) }, gui)
list(toastHolder, 6)
local function toast(msg, color)
	local f = new("TextLabel", {
		Text = msg, TextSize = 16, Font = Enum.Font.GothamBold, TextColor3 = THEME.Text, TextWrapped = true,
		BackgroundColor3 = THEME.Panel, Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 0.05,
	}, toastHolder)
	corner(f, 8)
	stroke(f, color or THEME.Accent, 1.5)
	task.delay(4, function()
		TweenService:Create(f, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		task.wait(0.45)
		f:Destroy()
	end)
end
Remotes.Toast.OnClientEvent:Connect(function(msg)
	toast(msg)
end)

local function call(remoteName, ...)
	local okCall, res = pcall(function(...)
		return Remotes[remoteName]:InvokeServer(...)
	end, ...)
	if not okCall then
		toast("Connection hiccup, try again", THEME.Bad)
		return { Ok = false }
	end
	if type(res) == "table" and res.Ok == false and res.Error then
		toast(res.Error, THEME.Bad)
	end
	return res or { Ok = false }
end

---------------------------------------------------------------- Windows
local windows = {}
local function window(name, title, w, h)
	local f = new("Frame", {
		Name = name, BackgroundColor3 = THEME.Bg, BackgroundTransparency = 0.04, Size = UDim2.new(0, w, 0, h),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 40, 0.5, 0), Visible = false,
	}, gui)
	corner(f, 14)
	stroke(f, THEME.Accent, 1.2)
	-- scale the window down so it always fits (small screens, phones, Studio play window)
	local sc = new("UIScale", {}, f)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.min(1, (vp.Y - 30) / h, (vp.X - 190) / w)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	text(f, title, 22, THEME.Accent, { Font = Enum.Font.GothamBlack, Position = UDim2.new(0, 20, 0, 14), Size = UDim2.new(1, -80, 0, 28) })
	local close = new("TextButton", { Text = "X", TextSize = 18, Font = Enum.Font.GothamBlack, TextColor3 = THEME.Text,
		BackgroundColor3 = THEME.Panel, Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(1, -46, 0, 12) }, f)
	corner(close, 8)
	close.MouseButton1Click:Connect(function()
		f.Visible = false
	end)
	local body = new("ScrollingFrame", {
		BackgroundTransparency = 1, Position = UDim2.new(0, 20, 0, 56), Size = UDim2.new(1, -40, 1, -72),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, BorderSizePixel = 0,
	}, f)
	list(body, 10)
	windows[name] = f
	return f, body
end

local function openOnly(name)
	for n, w in pairs(windows) do
		w.Visible = (n == name)
	end
end

local function clear(container)
	for _, c in ipairs(container:GetChildren()) do
		if not c:IsA("UIListLayout") and not c:IsA("UIGridLayout") then
			c:Destroy()
		end
	end
end

local function statBars(parent, stats, highlight)
	for _, stat in ipairs(Config.Stats) do
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20) }, parent)
		text(row, stat, 14, THEME.Dim, { Size = UDim2.new(0, 90, 1, 0) })
		local bg = new("Frame", { BackgroundColor3 = THEME.Panel, Size = UDim2.new(1, -140, 0, 10), Position = UDim2.new(0, 95, 0, 5) }, row)
		corner(bg, 5)
		local fill = new("Frame", { BackgroundColor3 = (highlight == stat) and THEME.Gold or THEME.Accent, Size = UDim2.new(0, 0, 1, 0) }, bg)
		corner(fill, 5)
		TweenService:Create(fill, TweenInfo.new(0.6, Enum.EasingStyle.Quart), { Size = UDim2.new(math.clamp((stats[stat] or 0) / 100, 0, 1), 0, 1, 0) }):Play()
		text(row, tostring(stats[stat] or 0), 14, THEME.Text, { Size = UDim2.new(0, 40, 1, 0), Position = UDim2.new(1, -40, 0, 0), TextXAlignment = Enum.TextXAlignment.Right })
	end
end

---------------------------------------------------------------- HUD
local hud = new("Frame", { BackgroundColor3 = THEME.Bg, BackgroundTransparency = 0.15, Size = UDim2.new(0, 560, 0, 54), Position = UDim2.new(0.5, -280, 0, 12) }, gui)
corner(hud, 12)
stroke(hud, THEME.Line)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 18), VerticalAlignment = Enum.VerticalAlignment.Center,
	HorizontalAlignment = Enum.HorizontalAlignment.Center }, hud)
local hudCredits = text(hud, "CR 0", 18, THEME.Gold, { Size = UDim2.new(0, 110, 1, 0), Font = Enum.Font.GothamBold })
local hudRP = text(hud, "RP 0", 18, THEME.Accent, { Size = UDim2.new(0, 80, 1, 0), Font = Enum.Font.GothamBold })
local hudRank = text(hud, "Garage Tinkerer", 15, THEME.Text, { Size = UDim2.new(0, 200, 1, 0), Font = Enum.Font.GothamBold })
local hudNation = text(hud, "", 15, THEME.Good, { Size = UDim2.new(0, 110, 1, 0), Font = Enum.Font.GothamBold })

local dock = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 150, 0, 420), Position = UDim2.new(0, 14, 0, 72) }, gui)
list(dock, 8)

---------------------------------------------------------------- Focus picker
local focusWin, focusBody = window("Focus", "CHOOSE YOUR FIELD", 760, 520)
local function renderFocus()
	clear(focusBody)
	text(focusBody, "Every legend starts in a garage. Pick your first field. A second unlocks at Defense Startup, a third at National Program Lead.", 16, THEME.Dim, { Size = UDim2.new(1, 0, 0, 44) })
	local grid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 380) }, focusBody)
	new("UIGridLayout", { CellSize = UDim2.new(0, 226, 0, 180), CellPadding = UDim2.new(0, 10, 0, 10) }, grid)
	for _, key in ipairs(Config.FocusOrder) do
		local f = Config.Focuses[key]
		local owned = state.Data and table.find(state.Data.Focuses, key)
		local card = new("Frame", { BackgroundColor3 = THEME.Panel }, grid)
		corner(card, 12)
		stroke(card, owned and THEME.Good or THEME.Line, 1.5)
		local inner = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -24, 1, -20), Position = UDim2.new(0, 12, 0, 10) }, card)
		list(inner, 6)
		text(inner, f.Display, 20, THEME.Text, { Font = Enum.Font.GothamBlack })
		text(inner, f.Blurb, 14, THEME.Dim, { Size = UDim2.new(1, 0, 0, 56) })
		button(inner, owned and "UNLOCKED" or "CHOOSE", owned and THEME.Good or THEME.Accent, function()
			if owned then
				return
			end
			local r = call("ChooseFocus", key)
			if r.Ok then
				state.Focus = key
				toast("Field unlocked: " .. f.Display .. ". Open ARC and describe your first design!", THEME.Good)
				openOnly("ARC")
				renderARC()
			end
		end, { Size = UDim2.new(1, 0, 0, 34) })
	end
end

---------------------------------------------------------------- ARC terminal
local arcWin, arcBody = window("ARC", "ARC · CO-ENGINEER", 720, 620)
local promptBox, scoreBar, scoreText, tipsText, focusRow, resultFrame
function renderARC()
	clear(arcBody)
	focusRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36) }, arcBody)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, focusRow)
	for _, key in ipairs((state.Data and state.Data.Focuses) or {}) do
		state.Focus = state.Focus or key
		button(focusRow, Config.Focuses[key].Display, state.Focus == key and THEME.Accent or THEME.Line, function()
			state.Focus = key
			renderARC()
		end, { Size = UDim2.new(0, 170, 0, 32), TextSize = 14 })
	end
	text(arcBody, "Describe what you want. Be specific: role, environment, priority, a number, and two or more traits.", 14, THEME.Dim, { Size = UDim2.new(1, 0, 0, 36) })
	promptBox = new("TextBox", {
		Text = "", PlaceholderText = "e.g. Build a quiet long-range recon drone for mountain canyons, battery over speed, under 1500 credits",
		ClearTextOnFocus = false, MultiLine = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, TextSize = 16, Font = Enum.Font.Code, TextColor3 = THEME.Text,
		PlaceholderColor3 = THEME.Dim, BackgroundColor3 = THEME.Panel, Size = UDim2.new(1, 0, 0, 90),
	}, arcBody)
	corner(promptBox, 8)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingRight = UDim.new(0, 10) }, promptBox)

	local scoreRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24) }, arcBody)
	scoreText = text(scoreRow, "Prompt Score 0", 15, THEME.Text, { Size = UDim2.new(0, 160, 1, 0), Font = Enum.Font.GothamBold })
	local bg = new("Frame", { BackgroundColor3 = THEME.Panel, Size = UDim2.new(1, -170, 0, 12), Position = UDim2.new(0, 170, 0, 6) }, scoreRow)
	corner(bg, 6)
	scoreBar = new("Frame", { BackgroundColor3 = THEME.Accent, Size = UDim2.new(0, 0, 1, 0) }, bg)
	corner(scoreBar, 6)
	tipsText = text(arcBody, "", 14, THEME.Dim, { Size = UDim2.new(1, 0, 0, 40) })

	promptBox:GetPropertyChangedSignal("Text"):Connect(function()
		local a = ARC.Analyze(promptBox.Text)
		scoreText.Text = "Prompt Score " .. a.Score
		TweenService:Create(scoreBar, TweenInfo.new(0.2), { Size = UDim2.new(a.Score / 100, 0, 1, 0),
			BackgroundColor3 = a.Score >= 80 and THEME.Gold or (a.Score >= 50 and THEME.Accent or THEME.Dim) }):Play()
		tipsText.Text = a.Notes[1] or "Strong prompt. ARC is ready."
	end)

	local actions = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40) }, arcBody)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, actions)
	button(actions, "ASK ARC", THEME.Accent, function()
		if not state.Focus then
			toast("Choose a field first", THEME.Bad)
			return
		end
		local r = call("ArcDraft", promptBox.Text, state.Focus)
		if r.Ok then
			state.Draft = r
			renderDraft(r)
		end
	end)
	button(actions, "REFINE", THEME.Line, function()
		if not state.Draft then
			toast("Ask ARC first, then refine (e.g. 'trade speed for stealth')", THEME.Bad)
			return
		end
		local r = call("ArcDraft", "", state.Focus, promptBox.Text)
		if r.Ok then
			state.Draft = r
			renderDraft(r)
		end
	end, { TextColor3 = THEME.Text })

	resultFrame = new("Frame", { BackgroundColor3 = THEME.Panel, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, arcBody)
	corner(resultFrame, 10)
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }, resultFrame)
	list(resultFrame, 6)
	if state.Draft then
		renderDraft(state.Draft)
	end
end

function renderDraft(r)
	clear(resultFrame)
	text(resultFrame, r.Name .. "  ·  " .. r.Eval.Rarity .. "  ·  Overall " .. r.Eval.Overall, 20, RARITY_COLOR[r.Eval.Rarity], { Font = Enum.Font.GothamBlack })
	text(resultFrame, "Prompt Score " .. r.Score .. "  →  +" .. math.floor(r.Score / 5) .. "% stats   |   Refines left: " .. r.PassesLeft, 14, THEME.Gold)
	statBars(resultFrame, r.Eval.Stats)
	local parts = {}
	for _, p in ipairs(r.Parts) do
		table.insert(parts, p.Slot .. ": " .. p.Name .. " (T" .. p.Tier .. ")")
	end
	text(resultFrame, table.concat(parts, "\n"), 13, THEME.Dim, { Size = UDim2.new(1, 0, 0, 6 * 17) })
	for _, line in ipairs(r.Lines) do
		text(resultFrame, line, 14, THEME.Text, { Size = UDim2.new(1, 0, 0, 20) })
	end
	button(resultFrame, "BUILD · " .. fmt(r.Eval.Cost) .. " CR", THEME.Good, function()
		local b = call("BuildDesign")
		if b.Ok then
			state.Draft = nil
			arcWin.Visible = false
			toast("Fabrication started: " .. b.Design.Name, THEME.Good)
		end
	end, { Size = UDim2.new(1, 0, 0, 40) })
end

---------------------------------------------------------------- Designs
local designsWin, designsBody = window("Designs", "DESIGN LIBRARY", 760, 600)
local function renderDesigns()
	clear(designsBody)
	local data = state.Data
	if not data or #data.Designs == 0 then
		text(designsBody, "No designs yet. Open ARC and describe your first machine.", 16, THEME.Dim)
		return
	end
	for i = #data.Designs, 1, -1 do
		local d = data.Designs[i]
		local card = new("Frame", { BackgroundColor3 = THEME.Panel, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, designsBody)
		corner(card, 10)
		stroke(card, RARITY_COLOR[d.Eval.Rarity] or THEME.Line, 1.2)
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, card)
		list(card, 6)
		local wait = (d.ReadyAt or 0) - os.time()
		text(card, d.Name .. "  ·  " .. Config.Focuses[d.Focus].Display .. "  ·  " .. d.Eval.Rarity .. " " .. d.Eval.Overall
			.. (wait > 0 and ("   (calibrating " .. wait .. "s)") or ""), 17, THEME.Text, { Font = Enum.Font.GothamBold })
		local tests = {}
		for k, v in pairs(d.Tests or {}) do
			table.insert(tests, k:gsub("_", " ") .. " " .. v)
		end
		if #tests > 0 then
			text(card, table.concat(tests, "  ·  "), 13, THEME.Dim)
		end
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34) }, card)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, row)
		for li, lvl in ipairs({ "Bronze", "Silver", "Gold" }) do
			button(row, "TEST " .. lvl, ({ Color3.fromRGB(205, 127, 50), Color3.fromRGB(190, 195, 205), THEME.Gold })[li], function()
				designsWin.Visible = false
				toast("Heading to the range...", THEME.Accent)
				call("RunTest", d.Id, li)
			end, { Size = UDim2.new(0, 110, 0, 30), TextSize = 13 })
		end
		button(row, "EXHIBIT", THEME.Accent, function()
			local r = call("Exhibit", d.Id)
			if r.Ok then
				toast(d.Name .. " is on your booth. Expo in " .. math.max(0, r.NextExpo) .. "s", THEME.Good)
			end
		end, { Size = UDim2.new(0, 100, 0, 30), TextSize = 13 })
		button(row, "LICENSE", THEME.Line, function()
			state.LicenseDesign = d
			openOnly("Deals")
			renderDeals()
		end, { Size = UDim2.new(0, 90, 0, 30), TextSize = 13, TextColor3 = THEME.Text })
		button(row, "SCRAP", THEME.Bad, function()
			local r = call("Scrap", d.Id)
			if r.Ok then
				toast("Scrapped for " .. r.Refund .. " credits")
			end
		end, { Size = UDim2.new(0, 70, 0, 30), TextSize = 13 })
	end
end

---------------------------------------------------------------- Contracts + missions
local contractsWin, contractsBody = window("Contracts", "CONTRACT BOARD", 720, 600)
local function renderContracts()
	clear(contractsBody)
	text(contractsBody, "DAILY MISSIONS", 16, THEME.Gold, { Font = Enum.Font.GothamBlack })
	for i, m in ipairs((state.Data and state.Data.Missions) or {}) do
		local row = new("Frame", { BackgroundColor3 = THEME.Panel, Size = UDim2.new(1, 0, 0, 44) }, contractsBody)
		corner(row, 8)
		text(row, m.Text .. "  (" .. m.Progress .. "/" .. m.Goal .. ")  +" .. m.Credits .. " CR", 15, m.Claimed and THEME.Dim or THEME.Text,
			{ Position = UDim2.new(0, 12, 0, 10), Size = UDim2.new(1, -150, 0, 24) })
		if not m.Claimed and m.Progress >= m.Goal then
			button(row, "CLAIM", THEME.Good, function()
				call("ClaimMission", i)
			end, { Size = UDim2.new(0, 110, 0, 30), Position = UDim2.new(1, -122, 0, 7) })
		end
	end
	text(contractsBody, "OPEN CONTRACTS", 16, THEME.Gold, { Font = Enum.Font.GothamBlack })
	local r = call("GetContracts")
	for _, c in ipairs(r.Contracts or {}) do
		local card = new("Frame", { BackgroundColor3 = THEME.Panel, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, contractsBody)
		corner(card, 10)
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 12) }, card)
		list(card, 6)
		text(card, c.Client .. " wants " .. c.Units .. " × " .. Config.Focuses[c.Focus].Display, 17, THEME.Text, { Font = Enum.Font.GothamBold })
		text(card, c.Stat .. " ≥ " .. c.Min .. "   ·   Pays " .. fmt(c.Reward) .. " CR, " .. c.Rep .. " rep, " .. c.Influence .. " nation influence", 14, THEME.Dim)
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32) }, card)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, row)
		for _, d in ipairs((state.Data and state.Data.Designs) or {}) do
			if d.Focus == c.Focus and (d.Eval.Stats[c.Stat] or 0) >= c.Min then
				button(row, "DELIVER " .. d.Name, THEME.Good, function()
					local res = call("Deliver", c.Id, d.Id)
					if res.Ok then
						toast("Delivered! +" .. fmt(res.Payout) .. " CR (production " .. fmt(res.Production) .. ")", THEME.Good)
						renderContracts()
					end
				end, { Size = UDim2.new(0, 220, 0, 30), TextSize = 13 })
			end
		end
	end
end

---------------------------------------------------------------- Nation Command (trading-desk style dashboard)
local nationWin, nationBody = window("Nation", "NATION COMMAND", 800, 620)
local function renderNation()
	clear(nationBody)
	local r = call("GetNation")
	if not r.Ok then
		return
	end
	local days = math.floor(r.SecondsLeft / 86400)
	local hours = math.floor((r.SecondsLeft % 86400) / 3600)
	text(nationBody, "SEASON " .. r.Season .. "  ·  " .. days .. "d " .. hours .. "h left  ·  next expo in " .. r.NextExpo .. "s", 15, THEME.Dim)
	local top = r.Nations[1] and r.Nations[1].Influence or 1
	for i, n in ipairs(r.Nations) do
		local row = new("Frame", { BackgroundColor3 = n.Nation == r.MyNation and Color3.fromRGB(16, 40, 30) or THEME.Panel, Size = UDim2.new(1, 0, 0, 30) }, nationBody)
		corner(row, 6)
		text(row, i .. ". " .. n.Nation .. "  (" .. n.Continent .. ")", 14, n.Nation == r.MyNation and THEME.Good or THEME.Text,
			{ Position = UDim2.new(0, 10, 0, 5), Size = UDim2.new(0, 260, 0, 20), Font = Enum.Font.GothamBold })
		local bg = new("Frame", { BackgroundColor3 = THEME.Bg, Size = UDim2.new(1, -400, 0, 10), Position = UDim2.new(0, 280, 0, 10) }, row)
		local fill = new("Frame", { BackgroundColor3 = n.Nation == r.MyNation and THEME.Good or THEME.Accent, Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0 }, bg)
		TweenService:Create(fill, TweenInfo.new(0.8, Enum.EasingStyle.Quart), { Size = UDim2.new(top > 0 and n.Influence / top or 0, 0, 1, 0) }):Play()
		text(row, fmt(n.Influence), 14, THEME.Text, { Position = UDim2.new(1, -110, 0, 5), Size = UDim2.new(0, 100, 0, 20), TextXAlignment = Enum.TextXAlignment.Right })
	end
	text(nationBody, "TOP CONTRIBUTORS IN THIS SERVER", 15, THEME.Gold, { Font = Enum.Font.GothamBlack })
	for i, c in ipairs(r.Contributors) do
		if i > 8 then
			break
		end
		text(nationBody, i .. ". " .. c.Name .. "  ·  " .. fmt(c.Value) .. " influence", 14, THEME.Text)
	end
end

---------------------------------------------------------------- Deals (licensing)
local dealsWin, dealsBody = window("Deals", "DEALS · LICENSE A BLUEPRINT", 640, 520)
function renderDeals()
	clear(dealsBody)
	local d = state.LicenseDesign
	if not d then
		text(dealsBody, "Pick LICENSE on a design in your library first.", 15, THEME.Dim)
		return
	end
	text(dealsBody, "Offer " .. d.Name .. " to a player in your nation (continent from Prime Contractor). They build it, you earn a royalty on every contract they deliver.", 15, THEME.Dim, { Size = UDim2.new(1, 0, 0, 60) })
	local pct = 10
	local pctLabel = text(dealsBody, "Royalty: 10%", 16, THEME.Gold, { Font = Enum.Font.GothamBold })
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34) }, dealsBody)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, row)
	for _, v in ipairs({ 5, 10, 15, 20, 30 }) do
		button(row, v .. "%", THEME.Line, function()
			pct = v
			pctLabel.Text = "Royalty: " .. v .. "%"
		end, { Size = UDim2.new(0, 70, 0, 30), TextColor3 = THEME.Text })
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Team == player.Team then
			button(dealsBody, "OFFER TO " .. p.DisplayName, THEME.Accent, function()
				local r = call("OfferLicense", p.UserId, d.Id, pct)
				if r.Ok then
					toast("Offer sent to " .. p.DisplayName, THEME.Good)
				end
			end, { Size = UDim2.new(1, 0, 0, 36) })
		end
	end
end
Remotes.LicenseOffer.OnClientEvent:Connect(function(o)
	local f = new("Frame", { BackgroundColor3 = THEME.Bg, Size = UDim2.new(0, 420, 0, 150), Position = UDim2.new(1, -440, 1, -170) }, gui)
	corner(f, 12)
	stroke(f, THEME.Gold, 1.5)
	text(f, o.From .. " offers you a license for " .. o.Name .. " (" .. o.Rarity .. " " .. o.Overall .. ") at " .. o.Pct .. "% royalty.", 15, THEME.Text,
		{ Position = UDim2.new(0, 14, 0, 12), Size = UDim2.new(1, -28, 0, 70) })
	button(f, "ACCEPT", THEME.Good, function()
		call("RespondLicense", o.OfferId, true)
		f:Destroy()
	end, { Position = UDim2.new(0, 14, 1, -50) })
	button(f, "DECLINE", THEME.Bad, function()
		call("RespondLicense", o.OfferId, false)
		f:Destroy()
	end, { Position = UDim2.new(1, -174, 1, -50) })
	task.delay(55, function()
		if f.Parent then
			f:Destroy()
		end
	end)
end)

---------------------------------------------------------------- Shop
local shopWin, shopBody = window("Shop", "SUPPLY DEPOT", 640, 600)
local PASS_TEXT = {
	StarterLab = "Starter Lab · 5,000 credits + Tier II kit",
	PrivateRange = "Private Test Range · no queue",
	SecondBay = "Second Build Bay · +1 bay at every rank",
	FastFab = "Fast Fabrication · builds 2x faster",
	ArcPro = "ARC Pro · +2 refinement passes",
}
local function renderShop()
	clear(shopBody)
	text(shopBody, "Robux saves time. It never unlocks parts above your rank.", 14, THEME.Dim)
	for _, key in ipairs({ "StarterLab", "PrivateRange", "SecondBay", "FastFab", "ArcPro" }) do
		button(shopBody, PASS_TEXT[key] .. "  ·  R$ " .. Config.GamePasses[key].Price, THEME.Accent, function()
			call("BuyPass", key)
		end, { Size = UDim2.new(1, 0, 0, 40), TextSize = 14 })
	end
	for _, key in ipairs({ "CreditsS", "CreditsM", "CreditsL", "CreditsXL", "ExpoSpotlight", "FinishBuild" }) do
		local p = Config.Products[key]
		local label = p.Credits and (fmt(p.Credits) .. " credits") or (key == "ExpoSpotlight" and "Expo Spotlight" or "Finish build now")
		button(shopBody, label .. "  ·  R$ " .. p.Price, THEME.Gold, function()
			call("BuyProduct", key)
		end, { Size = UDim2.new(1, 0, 0, 40), TextSize = 14 })
	end
end

---------------------------------------------------------------- Travel
local travelWin, travelBody = window("Travel", "FAST TRAVEL", 420, 460)
local function renderTravel()
	clear(travelBody)
	for _, where in ipairs({ "Garage", "Expo" }) do
		button(travelBody, where:upper(), THEME.Accent, function()
			call("Travel", where)
			travelWin.Visible = false
		end, { Size = UDim2.new(1, 0, 0, 40) })
	end
	for _, key in ipairs(Config.FocusOrder) do
		button(travelBody, Config.Focuses[key].Display:upper() .. " RANGE", THEME.Line, function()
			call("Travel", key)
			travelWin.Visible = false
		end, { Size = UDim2.new(1, 0, 0, 40), TextColor3 = THEME.Text })
	end
end

---------------------------------------------------------------- Dock buttons
local renderers = {
	ARC = renderARC, Designs = renderDesigns, Contracts = renderContracts, Nation = renderNation,
	Shop = renderShop, Travel = renderTravel, Focus = renderFocus, Deals = renderDeals,
}
local function open(name)
	if windows[name].Visible then
		windows[name].Visible = false
		return
	end
	openOnly(name)
	renderers[name]()
end
for _, entry in ipairs({ { "ARC", "ARC" }, { "Designs", "DESIGNS" }, { "Contracts", "CONTRACTS" }, { "Nation", "NATION" },
	{ "Travel", "TRAVEL" }, { "Focus", "FIELDS" }, { "Shop", "SHOP" } }) do
	button(dock, entry[2], entry[1] == "Shop" and THEME.Gold or THEME.Panel, function()
		open(entry[1])
	end, { Size = UDim2.new(1, 0, 0, 44), TextColor3 = entry[1] == "Shop" and THEME.Bg or THEME.Text })
end

Remotes.OpenUI.OnClientEvent:Connect(function(which)
	if which == "OpenContracts" then
		open("Contracts")
	elseif which == "OpenCommand" then
		open("Nation")
	elseif which == "Travel" then
		open("Travel")
	end
end)

---------------------------------------------------------------- Data
Remotes.Data.OnClientEvent:Connect(function(data)
	local first = state.Data == nil
	state.Data = data
	hudCredits.Text = "CR " .. fmt(data.Credits)
	hudRP.Text = "RP " .. fmt(data.RP)
	hudRank.Text = data.RankName .. (data.NextRep and ("  " .. fmt(data.Rep) .. "/" .. fmt(data.NextRep)) or "")
	hudNation.Text = data.Nation or ""
	if first and #data.Focuses == 0 then
		openOnly("Focus")
		renderFocus()
		toast("Welcome to AUTONOMA. Your nation: " .. tostring(data.Nation), THEME.Good)
	end
	if windows.Designs.Visible then
		renderDesigns()
	end
end)

---------------------------------------------------------------- Build FX + tests
Remotes.BuildFX.OnClientEvent:Connect(function(info)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if info.Owner ~= player.UserId and (not root or (root.Position - info.CFrame.Position).Magnitude > 350) then
		return
	end
	task.spawn(AssemblyFX.Play, info, function(isMine)
		if isMine then
			toast(info.Name .. " assembled · " .. info.Rarity .. " · Overall " .. info.Overall, RARITY_COLOR[info.Rarity])
		end
	end)
end)

local camConn
Remotes.TestFX.OnClientEvent:Connect(function(info)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	toast(info.Name .. " · " .. info.Level .. " test starting", THEME.Accent)
	if camConn then
		camConn:Disconnect()
	end
	camConn = RunService.RenderStepped:Connect(function()
		local model = info.Model
		if model and model.Parent then
			local pos = model:GetPivot().Position
			local eye = pos + (info.View.Position - pos).Unit * 40 + Vector3.new(0, 12, 0)
			cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(eye, pos), 0.12)
		end
	end)
end)

local resultWin, resultBody = window("Result", "TEST TELEMETRY", 520, 420)
Remotes.TestResult.OnClientEvent:Connect(function(r)
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	openOnly("Result")
	clear(resultBody)
	text(resultBody, r.Name .. " · " .. r.Level .. ": " .. (r.Passed and "PASS" or "FAIL"), 24, r.Passed and THEME.Good or THEME.Bad, { Font = Enum.Font.GothamBlack })
	for _, line in ipairs(r.Report) do
		text(resultBody, line.Stat .. ": " .. line.Value .. " / needed " .. line.Needed, 16, line.Value >= line.Needed and THEME.Good or THEME.Bad)
	end
	if not r.Passed then
		text(resultBody, "ARC: it gave out on " .. string.lower(r.FailedStat) .. ". Try a prompt that prioritises it.", 15, THEME.Dim, { Size = UDim2.new(1, 0, 0, 40) })
	end
	local rewards = {}
	for k, v in pairs(r.Reward) do
		table.insert(rewards, "+" .. v .. " " .. k)
	end
	text(resultBody, (r.FirstPass and "FIRST PASS BONUS  " or "") .. table.concat(rewards, "  "), 16, THEME.Gold, { Font = Enum.Font.GothamBold })
end)

Remotes.ExpoResult.OnClientEvent:Connect(function(r)
	openOnly("Result")
	clear(resultBody)
	text(resultBody, r.Nation:upper() .. " EXPO RESULTS", 22, THEME.Gold, { Font = Enum.Font.GothamBlack })
	for _, row in ipairs(r.Results) do
		text(resultBody, "#" .. row.Place .. "  " .. row.Design .. " by " .. row.Player .. "  ·  " .. row.Investor .. "  ·  +" .. fmt(row.Credits) .. " CR", 15,
			row.Place == 1 and THEME.Gold or THEME.Text, { Size = UDim2.new(1, 0, 0, 22) })
	end
end)
