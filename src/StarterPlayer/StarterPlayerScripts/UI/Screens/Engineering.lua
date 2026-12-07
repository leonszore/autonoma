-- Engineering: ARC prompt -> draft -> preview -> build, and the design library.
local RunService = game:GetService("RunService")
local Screen = { Title = "Engineering", Crumb = "Engineering" }

local function preview(ctx, parent, draft)
	local Kit, C = ctx.Kit, ctx.Theme.Color
	local vp = Kit.new("ViewportFrame", { BackgroundColor3 = Color3.fromRGB(24, 27, 31), Size = UDim2.new(1, 0, 0, 300),
		Ambient = Color3.fromRGB(120, 112, 104), LightColor = Color3.fromRGB(255, 226, 190), LightDirection = Vector3.new(-1, -1.4, -0.6) }, parent)
	Kit.corner(vp, 2)
	Kit.stroke(vp, C.Steel700, 1)
	if not (draft and draft.PartIds) then
		Kit.label(vp, "Ask ARC for a design to see it here", "small", { Size = UDim2.new(1, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None,
			TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
		return vp
	end
	local ok, model = pcall(ctx.UnitBuilder.Build, draft.PartIds, draft.Focus, CFrame.new())
	if not ok or not model then
		return vp
	end
	model.Parent = vp
	local cam = Kit.new("Camera", { FieldOfView = 30 }, vp)
	vp.CurrentCamera = cam
	local cf, size = model:GetBoundingBox()
	local dist = size.Magnitude * 1.7 + 2
	local angle = 0.6
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not vp.Parent then
			conn:Disconnect()
			return
		end
		angle += dt * 0.35
		local eye = cf.Position + Vector3.new(math.cos(angle) * dist, dist * 0.45, math.sin(angle) * dist)
		cam.CFrame = CFrame.lookAt(eye, cf.Position)
	end)
	Kit.label(vp, draft.Name, "data", { Position = UDim2.new(0, 14, 1, -28), Size = UDim2.new(1, -28, 0, 16), AutomaticSize = Enum.AutomaticSize.None,
		TextSize = 13, TextColor3 = C.Steel300 })
	return vp
end

local function newDesign(ctx, content)
	local Kit, C, Config, state = ctx.Kit, ctx.Theme.Color, ctx.Config, ctx.state
	local cols = Kit.columns(content, { 1.15, 1, 1 }, 28, 900)
	local a, b, c = cols[1], cols[2], cols[3]

	-- Column 1: brief
	Kit.section(a, "Brief for ARC")
	local fields = Kit.hstack(a, 8)
	for _, key in ipairs((state.Data and state.Data.Focuses) or {}) do
		local on = state.Focus == key
		local btn = Kit.button(fields, Config.Focuses[key].Display, on and "secondary" or "ghost", function()
			state.Focus = key
			ctx.refresh()
		end, { Size = UDim2.new(0, 0, 0, 40) })
		if on then
			btn.BackgroundColor3 = C.Steel700
		end
	end
	Kit.button(fields, "Fields", "ghost", function()
		ctx.fieldPicker(false)
	end, { Size = UDim2.new(0, 0, 0, 40) })
	Kit.label(a, "Say what it is for, where it works, what matters most, one number, and two traits.", "small")
	local box = Kit.new("TextBox", {
		Text = state.PromptText or "", ClearTextOnFocus = false, MultiLine = true, TextWrapped = true,
		PlaceholderText = "Quiet long-range survey drone for mountain canyons. Battery over speed. Under 1,500 credits.",
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, FontFace = ctx.Theme.Font.Body, TextSize = 15,
		TextColor3 = C.Bone, PlaceholderColor3 = C.Steel500, BackgroundColor3 = C.Charcoal, Size = UDim2.new(1, 0, 0, 120),
	}, a)
	Kit.corner(box, 2)
	Kit.stroke(box, C.Steel700, 1)
	Kit.pad(box, 10, 12, 10, 12)
	local scoreRow = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20) }, a)
	Kit.label(scoreRow, "Prompt score", "body", { Size = UDim2.new(0.6, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None })
	local scoreVal = Kit.label(scoreRow, "0 / 100", "data", { Size = UDim2.new(0.4, 0, 1, 0), Position = UDim2.new(0.6, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Right })
	local _, scoreFill = Kit.bar(a, 0, C.Blue, 6)
	local tip = Kit.label(a, "", "small")
	local function analyse()
		state.PromptText = box.Text
		local res = ctx.ARC.Analyze(box.Text)
		scoreVal.Text = res.Score .. " / 100"
		Kit.tween(scoreFill, 0.2, { Size = UDim2.new(res.Score / 100, 0, 1, 0), BackgroundColor3 = res.Score >= 80 and C.Green or C.Blue })
		tip.Text = box.Text == "" and "A strong brief adds up to +25% to every stat." or (res.Notes[1] or "Strong brief. ARC has what it needs.")
	end
	box:GetPropertyChangedSignal("Text"):Connect(analyse)
	analyse()
	local actions = Kit.hstack(a, 8)
	Kit.button(actions, "Ask ARC", state.Draft and "secondary" or "primary", function()
		if not state.Focus then
			ctx.toast("Choose a field first.", "bad")
			ctx.fieldPicker(false)
			return
		end
		local r = ctx.call("ArcDraft", box.Text, state.Focus)
		if r.Ok then
			state.Draft = r
			ctx.refresh()
		end
	end)
	local refine = Kit.button(actions, "Refine", "ghost", function()
		local r = ctx.call("ArcDraft", "", state.Focus, box.Text)
		if r.Ok then
			state.Draft = r
			ctx.refresh()
		end
	end)
	if not state.Draft then
		Kit.setEnabled(refine, false)
	end
	if state.Draft then
		Kit.label(a, "Refine with a change, e.g. \"trade speed for stealth\". " .. state.Draft.PassesLeft .. " refines left.", "small")
	end

	-- Column 2: preview + ARC notes
	local d = state.Draft
	local head = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24) }, b)
	Kit.label(head, d and d.Name or "Preview", "heading", { Size = UDim2.new(1, -110, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextSize = 16 })
	if d then
		local chip = Kit.chip(head, d.Eval.Rarity, "mute")
		chip.TextColor3 = ctx.Theme.Rarity[d.Eval.Rarity] or C.Steel300
		chip.AnchorPoint = Vector2.new(1, 0)
		chip.Position = UDim2.new(1, 0, 0, 1)
	end
	preview(ctx, b, d)
	if d then
		for i, line in ipairs(d.Lines) do
			if i > 3 then
				break
			end
			Kit.notice(b, nil, line, C.Blue)
		end
	end

	-- Column 3: specification + components + build
	Kit.section(c, "Specification", d and ("Overall " .. d.Eval.Overall) or nil)
	for _, stat in ipairs(Config.Stats) do
		local v = d and (d.Eval.Stats[stat] or 0) or 0
		Kit.statRow(c, stat, d and tostring(v) or "-", v / 100, C.Blue)
	end
	if d then
		local rows = {}
		for _, p in ipairs(d.Parts) do
			table.insert(rows, { { text = p.Slot, color = C.Steel300 }, p.Name, { text = p.Tier > 0 and ("T" .. p.Tier) or "-", role = "data" } })
		end
		Kit.section(c, "Components")
		Kit.table(c, { { "Slot", 0.3 }, { "Part", 0.55 }, { "Tier", 0.15, "right" } }, rows, { rowHeight = 32 })
		Kit.label(c, "Prompt score " .. d.Score .. " adds " .. math.floor(d.Score / 4) .. "% to every stat.", "small")
		local build = Kit.button(c, "Build prototype · " .. Kit.fmt(d.Eval.Cost) .. " CR", "primary", function()
			local res = ctx.call("BuildDesign")
			if res.Ok then
				state.Draft = nil
				state.PromptText = ""
				ctx.toast("Fabrication started. " .. res.Design.Name .. " is heading to your bay.", "good")
			end
		end, { Size = UDim2.new(1, 0, 0, 48), AutomaticSize = Enum.AutomaticSize.None })
		if state.Data and state.Data.Credits < d.Eval.Cost then
			Kit.setEnabled(build, false)
			Kit.label(c, "You need " .. Kit.fmt(d.Eval.Cost - state.Data.Credits) .. " more credits.", "small", { TextColor3 = C.Red })
		end
	end
end

local function library(ctx, content)
	local Kit, C, Config, state = ctx.Kit, ctx.Theme.Color, ctx.Config, ctx.state
	local designs = (state.Data and state.Data.Designs) or {}
	if #designs == 0 then
		Kit.label(content, "No designs yet. Write a brief for ARC in New design.", "dim")
		return
	end
	local rows = {}
	for i = #designs, 1, -1 do
		local d = designs[i]
		local passed, total = 0, 0
		for _, v in pairs(d.Tests or {}) do
			total += 1
			if v == "PASS" then
				passed += 1
			end
		end
		local wait = (d.ReadyAt or 0) - os.time()
		table.insert(rows, {
			function(cell)
				Kit.label(cell, d.Name, "bold", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 0, 8), AutomaticSize = Enum.AutomaticSize.None })
				Kit.label(cell, d.Eval.Rarity, "small", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 28), AutomaticSize = Enum.AutomaticSize.None,
					TextColor3 = ctx.Theme.Rarity[d.Eval.Rarity] or C.Steel300 })
			end,
			Config.Focuses[d.Focus] and Config.Focuses[d.Focus].Display or d.Focus,
			{ text = tostring(d.Eval.Overall), role = "data" },
			{ text = total > 0 and (passed .. " / " .. total) or "-", role = "data" },
			function(cell)
				local chip = Kit.chip(cell, wait > 0 and ("Calibrating " .. ctx.Kit.time(wait)) or "Ready", wait > 0 and "warn" or "pass")
				chip.AnchorPoint = Vector2.new(0, 0.5)
				chip.Position = UDim2.new(0, 0, 0.5, 0)
			end,
			function(cell)
				local row = Kit.hstack(cell, 6, { Size = UDim2.new(1, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None })
				row.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
				row.UIListLayout.Wraps = false
				local function small(t, kind, fn)
					local btn = Kit.button(row, t, kind, fn, { Size = UDim2.new(0, 0, 0, 40), TextSize = 14 })
					btn.UIPadding.PaddingLeft = UDim.new(0, 12)
					btn.UIPadding.PaddingRight = UDim.new(0, 12)
					return btn
				end
				small("Test", "secondary", function()
					local _, s = ctx.dialog("Test " .. d.Name, 420)
					Kit.label(s, "Pick a level. Higher levels pay more and need stronger stats.", "dim")
					for li, lvl in ipairs({ "Bronze", "Silver", "Gold" }) do
						Kit.button(s, lvl, "secondary", function()
							ctx.closeDialog()
							ctx.open("Garage")
							ctx.call("RunTest", d.Id, li)
						end, { Size = UDim2.new(1, 0, 0, 46), AutomaticSize = Enum.AutomaticSize.None })
					end
				end)
				small("Exhibit", "secondary", function()
					local r = ctx.call("Exhibit", d.Id)
					if r.Ok then
						ctx.toast(d.Name .. " is on your booth. The expo opens in " .. ctx.Kit.time(r.NextExpo) .. ".", "good")
					end
				end)
				small("License", "ghost", function()
					ctx.licenceDialog(d)
				end)
				small("Scrap", "danger", function()
					local _, s = ctx.dialog("Scrap " .. d.Name .. "?", 420)
					Kit.label(s, "The design is removed from your library. You get part of its cost back. This can't be undone.", "dim")
					local r2 = Kit.hstack(s, 8)
					Kit.button(r2, "Scrap design", "danger", function()
						local r = ctx.call("Scrap", d.Id)
						ctx.closeDialog()
						if r.Ok then
							ctx.toast("Scrapped. " .. Kit.fmt(r.Refund) .. " credits returned.", "info")
						end
					end)
					Kit.button(r2, "Keep it", "ghost", ctx.closeDialog)
				end)
			end,
		})
	end
	Kit.table(content, { { "Design", 0.2 }, { "Field", 0.13 }, { "Overall", 0.08, "right" }, { "Tests passed", 0.1, "right" }, { "Status", 0.16 }, { "", 0.33, "right" } },
		rows, { rowHeight = 52 })
end

function Screen.Build(ctx, content)
	local Kit, C, state = ctx.Kit, ctx.Theme.Color, ctx.state
	state.EngTab = state.EngTab or "New"
	local tabs = Kit.hstack(content, 0)
	local n = state.Data and #state.Data.Designs or 0
	for _, t in ipairs({ { "New", "New design" }, { "Library", "Library · " .. n } }) do
		local on = state.EngTab == t[1]
		local btn = Kit.button(tabs, t[2], "ghost", function()
			state.EngTab = t[1]
			ctx.refresh()
		end, { Size = UDim2.new(0, 0, 0, 40) })
		btn.TextColor3 = on and C.Bone or C.Steel300
		if on then
			Kit.new("Frame", { BackgroundColor3 = C.Amber, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, -20, 1, 0),
				Size = UDim2.new(1, 40, 0, 2) }, btn)
		end
	end
	if state.EngTab == "Library" then
		library(ctx, content)
	else
		newDesign(ctx, content)
	end
end

return Screen
