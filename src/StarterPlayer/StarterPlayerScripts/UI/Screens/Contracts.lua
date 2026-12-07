-- Contracts: open orders and which of your designs can fill them.
local Screen = { Title = "Contracts", Crumb = "Contracts" } -- not LiveData: fetching contracts itself pushes new data

function Screen.Build(ctx, content)
	local Kit, C, Config, d = ctx.Kit, ctx.Theme.Color, ctx.Config, ctx.state.Data
	local r = ctx.call("GetContracts")
	local list = r.Contracts or {}
	Kit.label(content, "Clients pay for a design whose stat meets their minimum. Delivering earns credits, reputation and influence for " .. tostring(d and d.Nation) .. ".", "dim")
	if #list == 0 then
		Kit.label(content, "No open contracts right now. New ones arrive over time.", "dim")
		return
	end
	local rows = {}
	for _, c in ipairs(list) do
		local qualifying
		for _, des in ipairs((d and d.Designs) or {}) do
			if des.Focus == c.Focus and (des.Eval.Stats[c.Stat] or 0) >= c.Min then
				if not qualifying or des.Eval.Stats[c.Stat] > qualifying.Eval.Stats[c.Stat] then
					qualifying = des
				end
			end
		end
		table.insert(rows, {
			function(cell)
				Kit.label(cell, c.Client, "bold", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 0, 9), AutomaticSize = Enum.AutomaticSize.None })
				Kit.label(cell, c.Units .. " × " .. Config.Focuses[c.Focus].Display .. " · " .. c.Stat .. " ≥ " .. c.Min, "small",
					{ Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.None })
			end,
			{ text = Kit.fmt(c.Reward) .. " CR", role = "data" },
			{ text = "+" .. c.Rep .. " rep · +" .. c.Influence .. " inf", color = C.Steel300 },
			function(cell)
				if qualifying then
					Kit.label(cell, qualifying.Name .. " (" .. qualifying.Eval.Stats[c.Stat] .. ")", "body", { Size = UDim2.new(1, 0, 1, 0),
						AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
				else
					local ch = Kit.chip(cell, "No design qualifies", "warn")
					ch.AnchorPoint = Vector2.new(0, 0.5)
					ch.Position = UDim2.new(0, 0, 0.5, 0)
				end
			end,
			function(cell)
				if qualifying then
					Kit.button(cell, "Deliver", "secondary", function()
						local res = ctx.call("Deliver", c.Id, qualifying.Id)
						if res.Ok then
							ctx.toast("Delivered. +" .. Kit.fmt(res.Payout) .. " CR.", "good")
							ctx.refresh()
						end
					end, { Size = UDim2.new(0, 0, 0, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), TextSize = 14 })
				end
			end,
		})
	end
	Kit.table(content, { { "Client · requirement", 0.34 }, { "Pays", 0.13, "right" }, { "Also earns", 0.17 }, { "Your best fit", 0.22 }, { "", 0.14, "right" } },
		rows, { rowHeight = 56 })
end

return Screen
