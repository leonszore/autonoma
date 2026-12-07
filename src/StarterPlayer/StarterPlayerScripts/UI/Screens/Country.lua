-- Country: your nation's standing this season and who is carrying it.
local Screen = { Title = "National command", Crumb = "Country" }

function Screen.Build(ctx, content)
	local Kit, C, d = ctx.Kit, ctx.Theme.Color, ctx.state.Data
	local r = ctx.call("GetNation")
	if not r.Ok then
		Kit.label(content, "National data is not available right now.", "dim")
		return
	end
	local myRank, me = 0, nil
	for i, n in ipairs(r.Nations) do
		if n.Nation == r.MyNation then
			myRank, me = i, n
		end
	end
	local band = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64) }, content)
	Kit.new("Frame", { BackgroundColor3 = ctx.player.TeamColor and ctx.player.TeamColor.Color or C.Steel500, BorderSizePixel = 0,
		Size = UDim2.new(0, 6, 0, 56), Position = UDim2.new(0, 0, 0, 4) }, band)
	Kit.label(band, (me and me.Continent or "") .. " · season " .. r.Season, "label", { Position = UDim2.new(0, 20, 0, 6), Size = UDim2.new(0.5, 0, 0, 12),
		AutomaticSize = Enum.AutomaticSize.None })
	Kit.label(band, tostring(r.MyNation), "display", { Position = UDim2.new(0, 20, 0, 24), Size = UDim2.new(0.5, 0, 0, 32), AutomaticSize = Enum.AutomaticSize.None, TextSize = 30 })
	local facts = Kit.hstack(band, 0, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 4), Size = UDim2.new(0, 0, 0, 56), AutomaticSize = Enum.AutomaticSize.X })
	facts.UIListLayout.Wraps = false
	for _, f in ipairs({ { "Rank", "#" .. myRank .. " of " .. #r.Nations }, { "Influence", Kit.fmt(me and me.Influence or 0) },
		{ "Your share", Kit.fmt(d and d.Influence or 0) }, { "Season ends", math.floor(r.SecondsLeft / 86400) .. "d " .. math.floor((r.SecondsLeft % 86400) / 3600) .. "h" } }) do
		local outer = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, 56), AutomaticSize = Enum.AutomaticSize.X }, facts)
		Kit.new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Size = UDim2.new(0, 1, 0, 48) }, outer)
		local cell = Kit.vstack(outer, 6, { Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY })
		Kit.pad(cell, 0, 20, 0, 20)
		Kit.label(cell, f[1], "label", { Size = UDim2.new(0, 0, 0, 12), AutomaticSize = Enum.AutomaticSize.X })
		Kit.label(cell, f[2], "data", { Size = UDim2.new(0, 0, 0, 22), AutomaticSize = Enum.AutomaticSize.X, TextSize = 20 })
	end

	local cols = Kit.columns(content, { 1.3, 1 }, 32)
	local left, right = cols[1], cols[2]
	Kit.section(left, "Influence this season", "points")
	local top = (r.Nations[1] and r.Nations[1].Influence) or 1
	for i, n in ipairs(r.Nations) do
		local mine = n.Nation == r.MyNation
		local row = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26) }, left)
		Kit.label(row, tostring(i), "data", { Size = UDim2.new(0, 28, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = C.Steel500, TextSize = 13,
			TextYAlignment = Enum.TextYAlignment.Center })
		Kit.label(row, n.Nation, mine and "bold" or "body", { Position = UDim2.new(0, 30, 0, 0), Size = UDim2.new(0, 120, 1, 0), AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = mine and C.Bone or C.Steel300, TextYAlignment = Enum.TextYAlignment.Center, TextSize = 14 })
		local barBg = Kit.new("Frame", { BackgroundColor3 = C.Charcoal, BorderSizePixel = 0, Position = UDim2.new(0, 156, 0.5, -5), Size = UDim2.new(1, -236, 0, 10) }, row)
		local fill = Kit.new("Frame", { BackgroundColor3 = mine and C.Amber or C.Blue, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0) }, barBg)
		Kit.tween(fill, 0.6, { Size = UDim2.new(top > 0 and n.Influence / top or 0, 0, 1, 0) }, Enum.EasingStyle.Quart)
		Kit.label(row, Kit.fmt(n.Influence), "data", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 72, 1, 0),
			AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center, TextSize = 13 })
	end

	Kit.section(right, "Top contributors", "this server")
	local rows = {}
	for i, c in ipairs(r.Contributors or {}) do
		if i > 10 then
			break
		end
		table.insert(rows, { { text = tostring(i), role = "data" }, c.Name, { text = Kit.fmt(c.Value), role = "data" }, highlight = c.Name == ctx.player.DisplayName })
	end
	if #rows > 0 then
		Kit.table(right, { { "#", 0.12 }, { "Player", 0.58 }, { "Influence", 0.3, "right" } }, rows)
	else
		Kit.label(right, "Nobody on this server has earned influence yet. Deliver a contract to be first.", "dim")
	end
end

return Screen
