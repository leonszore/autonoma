-- Exhibitions: next expo, your booth, last results, what investors look for.
local Screen = { Title = "Expo floor", Crumb = "Exhibitions" }

function Screen.Build(ctx, content)
	local Kit, C, Config, state = ctx.Kit, ctx.Theme.Color, ctx.Config, ctx.state
	local d = state.Data
	local nation = ctx.call("GetNation")
	local nextAt = os.time() + ((nation and nation.NextExpo) or 0)

	local band = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64) }, content)
	Kit.label(band, tostring(d and d.Nation) .. " expo", "label", { Size = UDim2.new(0.5, 0, 0, 12), AutomaticSize = Enum.AutomaticSize.None })
	local countdown = Kit.label(band, "", "display", { Position = UDim2.new(0, 0, 0, 20), Size = UDim2.new(0.5, 0, 0, 32), AutomaticSize = Enum.AutomaticSize.None, TextSize = 30 })
	Kit.label(band, "Put a ready design on your booth before the expo opens. Investors judge novelty, stats and test results.", "dim",
		{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 4), Size = UDim2.new(0.45, 0, 0, 56), AutomaticSize = Enum.AutomaticSize.None })
	task.spawn(function()
		while countdown.Parent do
			countdown.Text = "OPENS IN " .. Kit.time(nextAt - os.time())
			task.wait(1)
		end
	end)

	local cols = Kit.columns(content, { 1.4, 1 }, 32)
	local left, right = cols[1], cols[2]
	Kit.section(left, "Your booth", "ready designs")
	local rows = {}
	for i = #((d and d.Designs) or {}), 1, -1 do
		local des = d.Designs[i]
		if (des.ReadyAt or 0) <= os.time() then
			table.insert(rows, { des.Name, Config.Focuses[des.Focus] and Config.Focuses[des.Focus].Display or des.Focus,
				{ text = tostring(des.Eval.Overall), role = "data" },
				function(cell)
					Kit.button(cell, "Exhibit", "secondary", function()
						local r = ctx.call("Exhibit", des.Id)
						if r.Ok then
							ctx.toast(des.Name .. " is on your booth.", "good")
						end
					end, { Size = UDim2.new(0, 0, 0, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), TextSize = 14 })
				end })
		end
	end
	if #rows > 0 then
		Kit.table(left, { { "Design", 0.38 }, { "Field", 0.27 }, { "Overall", 0.15, "right" }, { "", 0.2, "right" } }, rows, { rowHeight = 50 })
	else
		Kit.label(left, "No ready designs yet. Build one in Engineering; it needs to finish calibrating first.", "dim")
	end

	Kit.section(left, "Last results")
	local last = state.LastExpo
	if last then
		local rr = {}
		for _, row in ipairs(last.Results) do
			table.insert(rr, { { text = tostring(row.Place), role = "data" }, row.Design, row.Player, row.Investor, { text = Kit.fmt(row.Credits) .. " CR", role = "data" },
				highlight = row.Player == ctx.player.DisplayName or row.Player == ctx.player.Name })
		end
		Kit.table(left, { { "#", 0.08 }, { "Design", 0.28 }, { "Company", 0.24 }, { "Investor", 0.22 }, { "Prize", 0.18, "right" } }, rr)
	else
		Kit.label(left, "No expo has closed since you joined this server.", "dim")
	end

	Kit.section(right, "What investors look for")
	for _, inv in ipairs(Config.Investors) do
		local block = Kit.vstack(right, 6)
		Kit.label(block, inv.Name, "bold")
		local likes = Kit.hstack(block, 6)
		for _, stat in ipairs(inv.Likes or {}) do
			Kit.chip(likes, stat, "info")
		end
		if inv.Focus then
			Kit.chip(likes, (Config.Focuses[inv.Focus] and Config.Focuses[inv.Focus].Display or inv.Focus) .. " only", "mute")
		end
	end
end

return Screen
