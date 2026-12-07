-- Company overview: figures, today's missions, best designs, rank path, recent tests.
local Screen = { Title = "Company overview", Crumb = "Company", LiveData = true }

local function kpiStrip(ctx, parent, items)
	local Kit, C = ctx.Kit, ctx.Theme.Color
	local strip = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 92) }, parent)
	Kit.stroke(strip, C.Steel700, 1)
	Kit.corner(strip, 2)
	Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, strip)
	for i, it in ipairs(items) do
		local outer = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1 / #items, 0, 1, 0), LayoutOrder = i }, strip)
		if i > 1 then
			Kit.new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Size = UDim2.new(0, 1, 1, 0) }, outer)
		end
		local cell = Kit.vstack(outer, 6, { Size = UDim2.new(1, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None })
		Kit.pad(cell, 14, 16, 14, 18)
		Kit.label(cell, it[1], "label")
		Kit.label(cell, it[2], "data", { TextSize = 22 })
		Kit.label(cell, it[3], "small", { TextColor3 = it[4] or C.Steel300, TextTruncate = Enum.TextTruncate.AtEnd })
	end
end

function Screen.Build(ctx, content)
	local Kit, C, Config, d = ctx.Kit, ctx.Theme.Color, ctx.Config, ctx.state.Data
	if not d then
		Kit.label(content, "Loading your company...", "dim")
		return
	end
	local best
	for _, des in ipairs(d.Designs) do
		if not best or des.Eval.Overall > best.Eval.Overall then
			best = des
		end
	end
	kpiStrip(ctx, content, {
		{ "Credits", Kit.fmt(d.Credits) .. " CR", "spend on builds and tests" },
		{ "Reputation", Kit.fmt(d.Rep), d.NextRep and (Kit.fmt(d.NextRep - d.Rep) .. " to next rank") or "top rank reached" },
		{ "Research points", Kit.fmt(d.RP), "earned from tests" },
		{ "Designs", tostring(#d.Designs), best and ("best: " .. best.Name .. " · " .. best.Eval.Overall) or "none yet" },
		{ "Login streak", (d.Streak or 0) .. ((d.Streak or 0) == 1 and " day" or " days"), "come back tomorrow for more", (d.Streak or 0) > 1 and C.Green or nil },
	})
	local cols = Kit.columns(content, { 2, 1 }, 32)
	local left, right = cols[1], cols[2]

	Kit.section(left, "Today's missions", "reset daily")
	local mrows = {}
	for i, m in ipairs(d.Missions or {}) do
		local done = m.Progress >= m.Goal
		table.insert(mrows, { m.Text, { text = math.min(m.Progress, m.Goal) .. " / " .. m.Goal, role = "data" }, { text = "+" .. Kit.fmt(m.Credits) .. " CR", role = "data" },
			function(cell)
				if m.Claimed then
					local c = Kit.chip(cell, "Claimed", "mute")
					c.AnchorPoint = Vector2.new(1, 0.5)
					c.Position = UDim2.new(1, 0, 0.5, 0)
				elseif done then
					local b = Kit.button(cell, "Claim", "secondary", function()
						ctx.call("ClaimMission", i)
					end, { Size = UDim2.new(0, 0, 0, 36), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), TextSize = 14 })
					b.UIStroke.Color = C.Amber
				end
			end })
	end
	if #mrows > 0 then
		Kit.table(left, { { "Mission", 0.5 }, { "Progress", 0.15, "right" }, { "Reward", 0.17, "right" }, { "", 0.18, "right" } }, mrows, { rowHeight = 46 })
	else
		Kit.label(left, "No missions today.", "dim")
	end

	Kit.section(left, "Best designs", "by overall score")
	local list = table.clone(d.Designs)
	table.sort(list, function(x, y)
		return x.Eval.Overall > y.Eval.Overall
	end)
	local drows = {}
	for i, des in ipairs(list) do
		if i > 5 then
			break
		end
		local passed = 0
		for _, v in pairs(des.Tests or {}) do
			if v == "PASS" then
				passed += 1
			end
		end
		table.insert(drows, { des.Name, Config.Focuses[des.Focus] and Config.Focuses[des.Focus].Display or des.Focus,
			{ text = des.Eval.Rarity, color = ctx.Theme.Rarity[des.Eval.Rarity] }, { text = tostring(des.Eval.Overall), role = "data" },
			{ text = tostring(passed), role = "data" } })
	end
	if #drows > 0 then
		Kit.table(left, { { "Design", 0.32 }, { "Field", 0.22 }, { "Rarity", 0.18 }, { "Overall", 0.14, "right" }, { "Passed", 0.14, "right" } }, drows)
	else
		Kit.label(left, "Nothing built yet. Open Engineering to write your first brief.", "dim")
	end

	Kit.section(right, "Rank path")
	local path = Kit.vstack(right, 0)
	for i, r in ipairs(Config.Ranks) do
		local reached = d.Rep >= r.RepNeeded
		local isCurrent = i == d.RankIndex
		local row = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44) }, path)
		Kit.new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Position = UDim2.new(0, 3, 0, 0), Size = UDim2.new(0, 1, 1, 0) }, row)
		Kit.new("Frame", { BackgroundColor3 = isCurrent and C.Amber or (reached and C.Bone or C.Steel500), BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0, 8), Size = UDim2.new(0, 7, 0, 7) }, row)
		Kit.label(row, r.Name, isCurrent and "bold" or "body", { Position = UDim2.new(0, 20, 0, 3), Size = UDim2.new(1, -20, 0, 18),
			AutomaticSize = Enum.AutomaticSize.None, TextColor3 = reached and C.Bone or C.Steel300 })
		Kit.label(row, Kit.fmt(r.RepNeeded) .. " rep · " .. r.Bays .. (r.Bays == 1 and " bay" or " bays") .. " · tier " .. r.MaxTier, "small", { Position = UDim2.new(0, 20, 0, 22),
			Size = UDim2.new(1, -20, 0, 16), AutomaticSize = Enum.AutomaticSize.None })
	end
end

return Screen
