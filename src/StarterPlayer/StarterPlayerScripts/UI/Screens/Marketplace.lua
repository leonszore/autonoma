-- Marketplace: Robux passes and products. Robux saves time; it never unlocks parts above your rank.
local Screen = { Title = "Marketplace", Crumb = "Marketplace" }

local PASSES = {
	{ "StarterLab", "Starter Lab", "5,000 credits and a Tier II parts kit" },
	{ "PrivateRange", "Private test range", "Skip the range queue" },
	{ "SecondBay", "Second build bay", "One extra bay at every rank" },
	{ "FastFab", "Fast fabrication", "Builds calibrate twice as fast" },
	{ "ArcPro", "ARC Pro", "Two extra refine passes per design" },
}

function Screen.Build(ctx, content)
	local Kit, C, Config = ctx.Kit, ctx.Theme.Color, ctx.Config
	Kit.label(content, "Robux saves time. It never unlocks parts above your rank, and everything here can also be earned by playing.", "dim")
	local cols = Kit.columns(content, { 1, 1 }, 32)
	Kit.section(cols[1], "Passes", "one-time")
	local rows = {}
	for _, p in ipairs(PASSES) do
		local cfg = Config.GamePasses[p[1]]
		table.insert(rows, {
			function(cell)
				Kit.label(cell, p[2], "bold", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 0, 9), AutomaticSize = Enum.AutomaticSize.None })
				Kit.label(cell, p[3], "small", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.None })
			end,
			{ text = "R$ " .. cfg.Price, role = "data" },
			function(cell)
				Kit.button(cell, "Buy", "secondary", function()
					ctx.call("BuyPass", p[1])
				end, { Size = UDim2.new(0, 0, 0, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), TextSize = 14 })
			end,
		})
	end
	Kit.table(cols[1], { { "Pass", 0.6 }, { "Price", 0.18, "right" }, { "", 0.22, "right" } }, rows, { rowHeight = 56 })

	Kit.section(cols[2], "Supplies", "each purchase")
	local prow = {}
	for _, key in ipairs({ "CreditsS", "CreditsM", "CreditsL", "CreditsXL", "ExpoSpotlight", "FinishBuild" }) do
		local p = Config.Products[key]
		local name = p.Credits and (Kit.fmt(p.Credits) .. " credits") or (key == "ExpoSpotlight" and "Expo spotlight" or "Finish calibration now")
		table.insert(prow, { name, { text = "R$ " .. p.Price, role = "data" }, function(cell)
			Kit.button(cell, "Buy", "secondary", function()
				ctx.call("BuyProduct", key)
			end, { Size = UDim2.new(0, 0, 0, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), TextSize = 14 })
		end })
	end
	Kit.table(cols[2], { { "Item", 0.6 }, { "Price", 0.18, "right" }, { "", 0.22, "right" } }, prow, { rowHeight = 50 })
end

return Screen
