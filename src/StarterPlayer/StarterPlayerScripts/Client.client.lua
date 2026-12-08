-- FRONTIER DOMINION client shell: navigation rail, garage HUD, screen overlay, toasts, dialogs.
-- Screens live in UI/Screens/*.lua; look and components in UI/Theme.lua + UI/Kit.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ARC = require(Shared:WaitForChild("ARC"))
local UnitBuilder = require(Shared:WaitForChild("UnitBuilder"))
local AssemblyFX = require(script.Parent:WaitForChild("AssemblyFX"))
local UpgradeFX = require(script.Parent:WaitForChild("UpgradeFX"))
local GarageFX = require(script.Parent:WaitForChild("GarageFX"))
local StyleFX = require(script.Parent:WaitForChild("StyleFX"))
local IntroFX = require(script.Parent:WaitForChild("IntroFX"))
local UIFolder = script.Parent:WaitForChild("UI")
local Kit = require(UIFolder:WaitForChild("Kit"))
local Theme = Kit.Theme
local C = Theme.Color
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local new = Kit.new

local rankUpBeat -- defined before the Data handler
local state = { Data = nil, Focus = nil, Draft = nil, LastExpo = nil, Settings = { Scale = 1, SkipCinematic = false } }

---------------------------------------------------------------- Root
local gui = new("ScreenGui", { Name = "FrontierUI", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets }, player:WaitForChild("PlayerGui"))
local root = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0) }, gui)
local rootScale = new("UIScale", {}, root)

local RAIL_W, BAR_H = 184, 60
local compact = false

---------------------------------------------------------------- Toasts (top right, max 3, edge colour = meaning)
local toastHost = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 76),
	Size = UDim2.new(0, 340, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 50 }, root)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, toastHost)
local EDGE = { good = C.Green, bad = C.Red, warn = C.Amber, info = C.Blue }
local toastCount = 0
local function toast(msg, kind)
	toastCount += 1
	local items = {}
	for _, ch in ipairs(toastHost:GetChildren()) do
		if ch:IsA("Frame") then
			table.insert(items, ch)
		end
	end
	if #items >= 3 then
		items[1]:Destroy()
	end
	local title, body = msg, nil
	local dot = string.find(msg, "%. ")
	if dot and dot < 60 then
		title, body = string.sub(msg, 1, dot - 1), string.sub(msg, dot + 2)
	end
	local card = Kit.notice(toastHost, title, body, EDGE[kind or "info"] or C.Blue)
	card.LayoutOrder = toastCount
	card.ZIndex = 50
	card.BackgroundTransparency = 0.04
	task.delay(4, function()
		if card.Parent then
			Kit.tween(card, 0.25, { BackgroundTransparency = 1 })
			for _, d in ipairs(card:GetDescendants()) do
				if d:IsA("TextLabel") then
					Kit.tween(d, 0.25, { TextTransparency = 1 })
				elseif d:IsA("Frame") then
					Kit.tween(d, 0.25, { BackgroundTransparency = 1 })
				end
			end
			task.wait(0.3)
			card:Destroy()
		end
	end)
end
GarageFX.Init({ toast = toast })
Remotes.Toast.OnClientEvent:Connect(function(msg)
	toast(msg, "info")
end)

local function call(remoteName, ...)
	local okCall, res = pcall(function(...)
		return Remotes[remoteName]:InvokeServer(...)
	end, ...)
	if not okCall then
		toast("Connection problem. Try again.", "bad")
		return { Ok = false }
	end
	if type(res) == "table" and res.Ok == false and res.Error then
		toast(res.Error, "bad")
	end
	return res or { Ok = false }
end

---------------------------------------------------------------- Dialogs (centred, one at a time)
local dimmer = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
	Size = UDim2.new(1, 0, 1, 0), Visible = false, ZIndex = 30 }, root)
local dialogHost = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Visible = false, ZIndex = 31 }, root)
local function closeDialog()
	Kit.clear(dialogHost)
	dialogHost.Visible = false
	dimmer.Visible = false
end
local function dialog(title, width, opts)
	opts = opts or {}
	Kit.clear(dialogHost)
	dimmer.Visible = true
	dialogHost.Visible = true
	local f = new("Frame", { BackgroundColor3 = C.Graphite, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, width or 520, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 32 }, dialogHost)
	Kit.corner(f, 3)
	Kit.stroke(f, C.Steel700, 1)
	Kit.brackets(f, C.Line, 16, 2)
	new("UISizeConstraint", { MaxSize = Vector2.new(math.huge, 2000) }, f)
	local s = Kit.vstack(f, 16)
	Kit.pad(s, 24)
	local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30) }, s)
	if opts.kicker then
		Kit.label(head, opts.kicker, "label", { Position = UDim2.new(0, 0, 0, -14), Size = UDim2.new(1, -60, 0, 12), AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = opts.kickerColor or C.Steel300 })
	end
	Kit.label(head, title, "display", { Size = UDim2.new(1, -60, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextSize = 24 })
	if not opts.noClose then
		local x = Kit.button(head, "Close", "ghost", closeDialog, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -8), TextSize = 14 })
		x.Size = UDim2.new(0, 0, 0, 40)
	end
	return f, s
end

---------------------------------------------------------------- Screens
local SCREEN_ORDER = { "Garage", "Engineering", "Research", "Company", "Contracts", "Exhibitions", "Country", "Marketplace", "Settings" }
local SOON = { Research = true }
local screens = {}
for _, name in ipairs(SCREEN_ORDER) do
	local mod = UIFolder.Screens:FindFirstChild(name)
	if mod then
		screens[name] = require(mod)
	end
end

local overlay = new("Frame", { BackgroundColor3 = C.Graphite, BackgroundTransparency = 0.02, Visible = false, ZIndex = 5 }, root)
Kit.grid(overlay, 24, 14, 0.96, 1)
local topbar = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), ZIndex = 5 }, overlay)
new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), ZIndex = 5 }, topbar)
new("Frame", { BackgroundColor3 = C.Amber, BorderSizePixel = 0, Size = UDim2.new(0, 56, 0, 2), Position = UDim2.new(0, 28, 1, -2), ZIndex = 6 }, topbar)
new("Frame", { BackgroundColor3 = C.Line, BackgroundTransparency = 0.55, BorderSizePixel = 0, Size = UDim2.new(0, 160, 0, 1), Position = UDim2.new(0, 88, 1, -1), ZIndex = 6 }, topbar)
local crumbLabel = Kit.label(topbar, "", "label", { Position = UDim2.new(0, 28, 0, 12), Size = UDim2.new(0.5, 0, 0, 12), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 5 })
local titleLabel = Kit.label(topbar, "", "display", { Position = UDim2.new(0, 28, 0, 28), Size = UDim2.new(0.5, 0, 0, 28), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 5 })
local topStats = Kit.hstack(topbar, 24, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -28, 0.5, 0), Size = UDim2.new(0, 0, 0, 40),
	AutomaticSize = Enum.AutomaticSize.X, ZIndex = 5 })
topStats.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
topStats.UIListLayout.Wraps = false
local content = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 64), Size = UDim2.new(1, 0, 1, -64),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.Steel500, ZIndex = 5 }, overlay)
Kit.pad(content, 24, 28, 32, 28)
new("UIListLayout", { Padding = UDim.new(0, 24), SortOrder = Enum.SortOrder.LayoutOrder }, content)

local current = nil
local ctx -- filled below
local railItems = {}

local function statBlock(parent, label, value, extra)
	local b = Kit.vstack(parent, 3, { Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY })
	b.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	Kit.label(b, label, "label", { Size = UDim2.new(0, 0, 0, 12), AutomaticSize = Enum.AutomaticSize.X })
	local v = Kit.label(b, value, "data", { Size = UDim2.new(0, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.X, TextSize = 16 })
	if extra then
		extra(b)
	end
	return v
end

local function renderTopStats()
	Kit.clear(topStats)
	local d = state.Data
	if not d then
		return
	end
	statBlock(topStats, "Credits", Kit.fmt(d.Credits) .. " CR")
	statBlock(topStats, "Rank · " .. d.RankName, d.NextRep and (Kit.fmt(d.Rep) .. " / " .. Kit.fmt(d.NextRep) .. " REP") or (Kit.fmt(d.Rep) .. " REP"))
	statBlock(topStats, "Nation", d.Nation or "-")
end

local function setRail(active)
	for name, item in pairs(railItems) do
		local on = name == active
		item.BackgroundTransparency = on and 0 or 1
		item.TextColor3 = SOON[name] and C.Steel500 or (on and C.Bone or C.Steel300)
		item.Marker.Visible = on
	end
end

local garageHud -- forward
-- Roblox's chat window sits top-left over the rail and title, and ignores ChatWindowConfiguration alignment
-- at runtime. Hide core chat while a full-screen menu is open; it comes back in the garage view.
local StarterGui = game:GetService("StarterGui")
local function setChat(on)
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Chat, on)
end
local function open(name)
	if SOON[name] then
		toast("Research labs arrive in a later update. Your designs keep improving through ARC and tests.", "info")
		return
	end
	if name == "Garage" or not screens[name] then
		current = nil
		overlay.Visible = false
		garageHud.Visible = true
		setChat(true)
		setRail("Garage")
		return
	end
	current = name
	local scr = screens[name]
	crumbLabel.Text = "// " .. string.upper(scr.Crumb or name)
	titleLabel.Text = string.upper(scr.Title or name)
	Kit.clear(content)
	content.CanvasPosition = Vector2.zero -- new screen starts at the top; refresh() restores the old position
	renderTopStats()
	overlay.Visible = true
	garageHud.Visible = false
	setChat(false)
	setRail(name)
	-- Each render gets its own page, so a render still waiting on the server can't write into a newer one.
	local page = Kit.vstack(content, 24)
	local ok, err = pcall(scr.Build, ctx, page)
	if not ok and page.Parent then
		warn("[FRONTIER] screen " .. name .. ": " .. tostring(err))
		Kit.label(page, "This screen failed to load. Close it and try again.", "dim")
	end
end
local refreshQueued = false
local function refresh()
	if not current or refreshQueued then
		return
	end
	refreshQueued = true
	task.defer(function()
		refreshQueued = false
		if current then
			local y = content.CanvasPosition
			open(current)
			content.CanvasPosition = y
		end
	end)
end

---------------------------------------------------------------- Navigation rail (wide) and bottom bar (compact)
local rail = new("Frame", { BackgroundColor3 = C.Rail, BackgroundTransparency = 0.06, Size = UDim2.new(0, RAIL_W, 1, 0), ZIndex = 10 }, root)
new("Frame", { BackgroundColor3 = C.Line, BackgroundTransparency = 0.6, BorderSizePixel = 0, Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), ZIndex = 10 }, rail)
Kit.grid(rail, 6, 30, 0.97, 10)
local brand = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 72), ZIndex = 10 }, rail)
new("Frame", { BackgroundColor3 = C.Orange, BorderSizePixel = 0, Position = UDim2.new(0, 20, 0, 24), Size = UDim2.new(0, 4, 0, 30), ZIndex = 10 }, brand)
Kit.label(brand, "Frontier", "display", { Position = UDim2.new(0, 32, 0, 22), Size = UDim2.new(1, -40, 0, 16), AutomaticSize = Enum.AutomaticSize.None, TextSize = 16, ZIndex = 10 })
Kit.label(brand, "Dominion", "display", { Position = UDim2.new(0, 32, 0, 39), Size = UDim2.new(1, -40, 0, 16), AutomaticSize = Enum.AutomaticSize.None, TextSize = 16,
	TextColor3 = C.Steel300, ZIndex = 10 })
local railList = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 80), Size = UDim2.new(1, 0, 1, -88),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0, ZIndex = 10 }, rail)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, railList)
for i, name in ipairs(SCREEN_ORDER) do
	local b = new("TextButton", { AutoButtonColor = false, Text = (SOON[name] and (name .. "  · soon") or name), FontFace = Theme.Font.BodyBold, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Steel300, BackgroundColor3 = C.Steel700, BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 44), LayoutOrder = i, ZIndex = 10 }, railList)
	Kit.pad(b, 0, 12, 0, 22)
	local m = new("Frame", { Name = "Marker", BackgroundColor3 = C.Amber, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0), Position = UDim2.new(0, -22, 0, 0),
		Visible = false, ZIndex = 10 }, b)
	b.MouseEnter:Connect(function()
		if current ~= name and not (name == "Garage" and not current) then
			b.TextColor3 = C.Bone
		end
	end)
	b.MouseLeave:Connect(function()
		setRail(current or "Garage")
	end)
	b.Activated:Connect(function()
		open(name)
	end)
	railItems[name] = b
	b:SetAttribute("Order", i)
	m.Name = "Marker"
end

local bottom = new("Frame", { BackgroundColor3 = C.Graphite, BackgroundTransparency = 0.04, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 56), Visible = false, ZIndex = 10 }, root)
new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), ZIndex = 10 }, bottom)
local bottomRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 10 }, bottom)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, bottomRow)
local function moreSheet()
	local _, s = dialog("More", 360)
	for _, name in ipairs({ "Company", "Country", "Marketplace", "Settings" }) do
		Kit.button(s, name, "secondary", function()
			closeDialog()
			open(name)
		end, { Size = UDim2.new(1, 0, 0, 48), AutomaticSize = Enum.AutomaticSize.None })
	end
end
for i, name in ipairs({ "Garage", "Engineering", "Contracts", "Exhibitions", "More" }) do
	local b = new("TextButton", { AutoButtonColor = false, Text = name, FontFace = Theme.Font.BodyBold, TextSize = 13, TextColor3 = C.Steel300,
		BackgroundTransparency = 1, Size = UDim2.new(0.2, 0, 1, 0), LayoutOrder = i, ZIndex = 10 }, bottomRow)
	b.Activated:Connect(function()
		if name == "More" then
			moreSheet()
		else
			open(name)
		end
	end)
end

---------------------------------------------------------------- Garage HUD (no screen open)
garageHud = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2 }, root)
local hudPanel = new("Frame", { BackgroundColor3 = C.Graphite, BackgroundTransparency = 0.12, Position = UDim2.new(0, RAIL_W + 16, 0, 16),
	Size = UDim2.new(0, 0, 0, 52), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 2 }, garageHud)
Kit.brackets(hudPanel, C.Line, 10, 2)
local hudStats = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 2 }, hudPanel)
Kit.pad(hudStats, 0, 16, 0, 16)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 20), VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder }, hudStats)
local hudCredits = Kit.label(hudStats, "0 CR", "data", { Size = UDim2.new(0, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.X, TextSize = 17, LayoutOrder = 1 })
local rankBox = Kit.vstack(hudStats, 5, { Size = UDim2.new(0, 150, 0, 0), LayoutOrder = 2 })
local hudRank = Kit.label(rankBox, "Garage Tinkerer", "label", { Size = UDim2.new(1, 0, 0, 12), AutomaticSize = Enum.AutomaticSize.None })
local _, hudRankFill = Kit.bar(rankBox, 0, C.Bone, 3)
local hudNation = Kit.label(hudStats, "", "bold", { Size = UDim2.new(0, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 3 })

local hudStatus = new("Frame", { BackgroundColor3 = C.Graphite, BackgroundTransparency = 0.12, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, RAIL_W / 2, 0, 16),
	Size = UDim2.new(0, 0, 0, 40), AutomaticSize = Enum.AutomaticSize.X, Visible = false, ZIndex = 2 }, garageHud)
Kit.corner(hudStatus, 3)
local hudStatusEdge = new("Frame", { BackgroundColor3 = C.Amber, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0), ZIndex = 2 }, hudStatus)
local hudStatusText = Kit.label(hudStatus, "", "bold", { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
	TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 2 })
Kit.pad(hudStatus, 0, 16, 0, 18)

-- Right edge, vertically centred: keeps the top-right corner free for notifications
local hudActions = Kit.vstack(garageHud, 10, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.new(0, 168, 0, 0), ZIndex = 2 })
local function hudButton(textStr, kind, fn)
	local b = Kit.button(hudActions, textStr, kind, fn, { Size = UDim2.new(1, 0, 0, kind == "primary" and 52 or 46), AutomaticSize = Enum.AutomaticSize.None })
	if kind ~= "primary" then
		b.BackgroundTransparency = 0.12
	end
	return b
end
local travelDialog -- forward
hudButton("New design", "primary", function()
	open("Engineering")
end)
hudButton("Test range", "secondary", function()
	travelDialog()
end)
hudButton("Contracts", "secondary", function()
	open("Contracts")
end)

local function updateHud()
	local d = state.Data
	if not d then
		return
	end
	hudCredits.Text = Kit.fmt(d.Credits) .. " CR"
	hudRank.Text = string.upper(d.RankName)
	local prevRep = 0
	for _, r in ipairs(Config.Ranks) do
		if r.RepNeeded <= d.Rep then
			prevRep = r.RepNeeded
		end
	end
	local frac = d.NextRep and ((d.Rep - prevRep) / math.max(1, d.NextRep - prevRep)) or 1
	Kit.tween(hudRankFill, 0.4, { Size = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0) })
	hudNation.Text = d.Nation or ""
	if current then
		renderTopStats()
	end
end

-- Status line: the most urgent thing about the garage right now
task.spawn(function()
	while true do
		local d = state.Data
		local latest
		for _, des in ipairs((d and d.Designs) or {}) do
			if (des.ReadyAt or 0) > os.time() and (not latest or des.ReadyAt > latest.ReadyAt) then
				latest = des
			end
		end
		if latest then
			hudStatus.Visible = true
			hudStatusEdge.BackgroundColor3 = C.Amber
			hudStatusText.Text = latest.Name .. " calibrating   " .. Kit.time(latest.ReadyAt - os.time())
		else
			hudStatus.Visible = false
		end
		task.wait(1)
	end
end)

---------------------------------------------------------------- Layout: wide vs compact
local function layout()
	local vp = workspace.CurrentCamera.ViewportSize
	local s = state.Settings.Scale
	rootScale.Scale = s
	root.Size = UDim2.new(1 / s, 0, 1 / s, 0) -- UIScale shrinks the frame; enlarge it so it still fills the screen
	local w, h = vp.X / s, vp.Y / s
	compact = w < 980 or h < 540
	rail.Visible = not compact
	bottom.Visible = compact
	local left = compact and 0 or RAIL_W
	local foot = compact and 56 or 0
	overlay.Position = UDim2.new(0, left, 0, 0)
	overlay.Size = UDim2.new(1, -left, 1, -foot)
	hudPanel.Position = UDim2.new(0, left + 12, 0, 12)
	hudStatus.Position = UDim2.new(0.5, left / 2, 0, compact and 72 or 16)
	hudActions.Position = UDim2.new(1, -12, 0.5, compact and -28 or 0)
	hudActions.Size = UDim2.new(0, compact and 150 or 168, 0, 0)
	topStats.Visible = w > 1100
	toastHost.Position = UDim2.new(1, -16, 0, compact and 72 or 76)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

---------------------------------------------------------------- Dialogs used across screens
local function fieldPicker(firstTime)
	local _, s = dialog(firstTime and "Choose your first field" or "Fields", 760, { noClose = firstTime, kicker = firstTime and "Welcome to Frontier Dominion" or nil,
		kickerColor = C.Orange })
	Kit.label(s, "Every company starts with one field. A second unlocks at Defense Startup, a third at National Program Lead.", "dim")
	local cols = Kit.columns(s, { 1, 1.3 }, 24, 560)
	local listCol, detail = cols[1], cols[2]
	listCol.UIListLayout.Padding = UDim.new(0, 4)
	local selected = Config.FocusOrder[1]
	for _, key in ipairs(Config.FocusOrder) do
		if not (state.Data and table.find(state.Data.Focuses, key)) then
			selected = key
			break
		end
	end
	local rows = {}
	local function renderDetail()
		Kit.clear(detail)
		local f = Config.Focuses[selected]
		local owned = state.Data and table.find(state.Data.Focuses, selected)
		Kit.label(detail, f.Display, "heading", { TextSize = 22 })
		Kit.label(detail, f.Blurb, "body")
		Kit.label(detail, "Test ranges, contracts and investors all respond to what you build here.", "small")
		local b = Kit.button(detail, owned and "Already unlocked" or ("Choose " .. f.Display), owned and "secondary" or "primary", function()
			if owned then
				return
			end
			local r = call("ChooseFocus", selected)
			if r.Ok then
				state.Focus = selected
				closeDialog()
				toast(f.Display .. " unlocked. Describe your first design to ARC.", "good")
				open("Engineering")
			end
		end, { Size = UDim2.new(1, 0, 0, 48), AutomaticSize = Enum.AutomaticSize.None })
		if owned then
			Kit.setEnabled(b, false)
		end
		for k, row in pairs(rows) do
			row.BackgroundTransparency = k == selected and 0 or 1
			row.Marker.Visible = k == selected
		end
	end
	for _, key in ipairs(Config.FocusOrder) do
		local f = Config.Focuses[key]
		local owned = state.Data and table.find(state.Data.Focuses, key)
		local row = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = C.Steel700, BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 48) }, listCol)
		Kit.corner(row, 2)
		new("Frame", { Name = "Marker", BackgroundColor3 = C.Amber, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0), Visible = false }, row)
		Kit.label(row, f.Display, "bold", { Position = UDim2.new(0, 16, 0, 0), Size = UDim2.new(1, -110, 1, 0), AutomaticSize = Enum.AutomaticSize.None,
			TextYAlignment = Enum.TextYAlignment.Center })
		if owned then
			local c = Kit.chip(row, "Unlocked", "pass")
			c.AnchorPoint = Vector2.new(1, 0.5)
			c.Position = UDim2.new(1, -10, 0.5, 0)
		end
		row.Activated:Connect(function()
			selected = key
			renderDetail()
		end)
		rows[key] = row
	end
	renderDetail()
end

function travelDialog()
	local _, s = dialog("Travel", 420)
	for _, where in ipairs({ "Garage", "Expo" }) do
		Kit.button(s, where == "Expo" and "Expo hall" or "My garage", "secondary", function()
			call("Travel", where)
			closeDialog()
		end, { Size = UDim2.new(1, 0, 0, 46), AutomaticSize = Enum.AutomaticSize.None })
	end
	Kit.label(s, "Test ranges", "label")
	for _, key in ipairs(Config.FocusOrder) do
		Kit.button(s, Config.Focuses[key].Display .. " range", "secondary", function()
			call("Travel", key)
			closeDialog()
		end, { Size = UDim2.new(1, 0, 0, 46), AutomaticSize = Enum.AutomaticSize.None })
	end
end

local function licenceDialog(design)
	local _, s = dialog("License " .. design.Name, 520)
	Kit.label(s, "Offer this blueprint to a player in your nation (your continent from Prime Contractor). They build it; you earn a royalty on every contract they deliver.", "dim")
	local pct = 10
	local pctLabel = Kit.label(s, "Royalty 10%", "data")
	local row = Kit.hstack(s, 8)
	for _, v in ipairs({ 5, 10, 15, 20, 30 }) do
		Kit.button(row, v .. "%", "secondary", function()
			pct = v
			pctLabel.Text = "Royalty " .. v .. "%"
		end, { Size = UDim2.new(0, 64, 0, 44), AutomaticSize = Enum.AutomaticSize.None })
	end
	local any = false
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Team == player.Team then
			any = true
			Kit.button(s, "Offer to " .. p.DisplayName, "secondary", function()
				local r = call("OfferLicense", p.UserId, design.Id, pct)
				if r.Ok then
					toast("Offer sent to " .. p.DisplayName .. ".", "good")
					closeDialog()
				end
			end, { Size = UDim2.new(1, 0, 0, 46), AutomaticSize = Enum.AutomaticSize.None })
		end
	end
	if not any then
		Kit.label(s, "Nobody from your nation is on this server right now.", "small")
	end
end

---------------------------------------------------------------- Context shared with screens
ctx = {
	Kit = Kit, Theme = Theme, Config = Config, ARC = ARC, UnitBuilder = UnitBuilder, Remotes = Remotes, player = player,
	state = state, call = call, toast = toast, open = open, refresh = refresh, dialog = dialog, closeDialog = closeDialog,
	fieldPicker = fieldPicker, travelDialog = travelDialog, licenceDialog = licenceDialog, layout = layout,
	isCompact = function()
		return compact
	end,
}

Remotes.OpenUI.OnClientEvent:Connect(function(which)
	if which == "OpenContracts" then
		open("Contracts")
	elseif which == "OpenCommand" then
		open("Country")
	elseif which == "Travel" then
		travelDialog()
	end
end)

---------------------------------------------------------------- Data
-- Rank up: comic beat (after any garage upgrade animation), then the field picker if a field slot opened
rankUpBeat = function(fromRank, toRank)
	local newField = (Config.Ranks[toRank].Focuses or 1) > (Config.Ranks[fromRank].Focuses or 1)
	task.spawn(function()
		task.wait(1)
		while UpgradeFX.Playing do
			task.wait(0.25)
		end
		local name = Config.Ranks[toRank].Name
		StyleFX.glitch(0.35, 1)
		task.wait(0.3)
		StyleFX.unlockBeat(newField and "New field unlocked" or ("Rank up"), string.upper(name) .. (newField and "  //  CHOOSE YOUR NEXT FIELD" or ""), {})
		if newField then
			task.wait(2.6)
			fieldPicker(false)
		end
	end)
end

-- Studio test hook: workspace:SetAttribute("DevRankUp", os.clock()) plays the rank 3 -> 4 beat (field unlock)
if game:GetService("RunService"):IsStudio() then
	workspace:GetAttributeChangedSignal("DevRankUp"):Connect(function()
		rankUpBeat(3, 4)
	end)
end

Remotes.Data.OnClientEvent:Connect(function(data)
	GarageFX.SetData(data)
	local first = state.Data == nil
	local prevRank = state.Data and state.Data.RankIndex
	state.Data = data
	if not state.Focus and data.Focuses[1] then
		state.Focus = data.Focuses[1]
	end
	updateHud()
	if first then
		task.spawn(function()
			if not state.Settings.SkipCinematic then
				IntroFX.Play()
			end
			toast("Welcome to " .. Config.GameName .. ". You build for " .. tostring(data.Nation) .. ".", "good")
			if #data.Focuses == 0 then
				fieldPicker(true)
			end
		end)
	else
		if prevRank and data.RankIndex and data.RankIndex > prevRank then
			rankUpBeat(prevRank, data.RankIndex)
		end
		if current and screens[current].LiveData then
			refresh()
		end
	end
end)

---------------------------------------------------------------- Build FX, tests, expo
Remotes.BuildFX.OnClientEvent:Connect(function(info)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if info.Owner ~= player.UserId and (not hrp or (hrp.Position - info.CFrame.Position).Magnitude > 350) then
		return
	end
	if info.Owner == player.UserId then
		open("Garage")
		if state.Settings.SkipCinematic then
			toast(info.Name .. " assembled. " .. info.Rarity .. ", overall " .. info.Overall .. ".", "good")
			return
		end
	end
	task.spawn(AssemblyFX.Play, info, function(isMine)
		if isMine then
			toast(info.Name .. " assembled. " .. info.Rarity .. ", overall " .. info.Overall .. ".", "good")
		end
	end)
end)

-- Garage upgrade: play for the owner, and for anyone close enough to see the garage
Remotes.UpgradeFX.OnClientEvent:Connect(function(info)
	local mine = info.Owner == player.UserId
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local plot = info.Plot
	if not mine and (not hrp or not plot or not plot:FindFirstChild("Floor") or (hrp.Position - plot.Floor.Position).Magnitude > 300) then
		return
	end
	if mine then
		closeDialog()
		open("Garage")
	end
	task.spawn(UpgradeFX.Play, info, mine)
end)

local camConn
Remotes.TestFX.OnClientEvent:Connect(function(info)
	open("Garage")
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	toast(info.Name .. ": " .. info.Level .. " test starting.", "info")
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

Remotes.TestResult.OnClientEvent:Connect(function(r)
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	local _, s = dialog(r.Name .. " · " .. r.Level, 520, { kicker = r.Passed and "Test passed" or "Test failed", kickerColor = r.Passed and C.Green or C.Red })
	local rows = {}
	for _, line in ipairs(r.Report) do
		local ok = line.Value >= line.Needed
		table.insert(rows, { line.Stat, { text = tostring(line.Value), role = "data" }, { text = tostring(line.Needed), role = "data", color = C.Steel300 },
			function(cell)
				local c = Kit.chip(cell, ok and "Pass" or "Fail", ok and "pass" or "fail")
				c.AnchorPoint = Vector2.new(1, 0.5)
				c.Position = UDim2.new(1, 0, 0.5, 0)
			end })
	end
	Kit.table(s, { { "Measure", 0.4 }, { "Result", 0.2, "right" }, { "Needed", 0.2, "right" }, { "", 0.2, "right" } }, rows)
	if not r.Passed then
		Kit.notice(s, "ARC", "It gave out on " .. string.lower(r.FailedStat) .. ". Ask for a design that puts " .. string.lower(r.FailedStat) .. " first.", C.Blue)
	end
	local rewards = {}
	for k, v in pairs(r.Reward) do
		table.insert(rewards, "+" .. Kit.fmt(v) .. " " .. k)
	end
	if #rewards > 0 then
		Kit.label(s, (r.FirstPass and "First pass bonus   " or "") .. table.concat(rewards, "   "), "data", { TextColor3 = C.Amber })
	end
	Kit.button(s, "Back to the garage", "secondary", closeDialog, { Size = UDim2.new(1, 0, 0, 46), AutomaticSize = Enum.AutomaticSize.None })
end)

Remotes.ExpoResult.OnClientEvent:Connect(function(r)
	state.LastExpo = r
	local _, s = dialog(r.Nation .. " expo results", 600, { kicker = "Expo closed" })
	local rows = {}
	for _, row in ipairs(r.Results) do
		table.insert(rows, { { text = tostring(row.Place), role = "data" }, row.Design, row.Player, row.Investor, { text = Kit.fmt(row.Credits) .. " CR", role = "data" },
			highlight = row.Player == player.DisplayName or row.Player == player.Name })
	end
	Kit.table(s, { { "#", 0.08 }, { "Design", 0.27 }, { "Company", 0.25 }, { "Investor", 0.22 }, { "Prize", 0.18, "right" } }, rows)
	if current == "Exhibitions" then
		refresh()
	end
end)

Remotes.LicenseOffer.OnClientEvent:Connect(function(o)
	local card = new("Frame", { BackgroundColor3 = C.Charcoal, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, compact and -72 or -16),
		Size = UDim2.new(0, 380, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 40 }, root)
	Kit.corner(card, 3)
	new("Frame", { BackgroundColor3 = C.Amber, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0), ZIndex = 40 }, card)
	local s = Kit.vstack(card, 10)
	Kit.pad(s, 14, 16, 14, 18)
	Kit.label(s, "Licence offer", "label")
	Kit.label(s, o.From .. " offers you " .. o.Name .. " (" .. o.Rarity .. ", overall " .. o.Overall .. ") for a " .. o.Pct .. "% royalty.", "body")
	local row = Kit.hstack(s, 8)
	Kit.button(row, "Accept", "primary", function()
		call("RespondLicense", o.OfferId, true)
		card:Destroy()
	end)
	Kit.button(row, "Decline", "ghost", function()
		call("RespondLicense", o.OfferId, false)
		card:Destroy()
	end)
	task.delay(55, function()
		if card.Parent then
			card:Destroy()
		end
	end)
end)

layout()
open("Garage")
