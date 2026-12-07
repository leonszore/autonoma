-- Settings: interface size, build cinematic, fields. Applies to this session.
local Screen = { Title = "Settings", Crumb = "Settings" }

local function choice(ctx, parent, title, help, options, currentValue, onPick)
	local Kit, C = ctx.Kit, ctx.Theme.Color
	local block = Kit.vstack(parent, 8)
	Kit.label(block, title, "heading", { TextSize = 16 })
	Kit.label(block, help, "small")
	local row = Kit.hstack(block, 8)
	for _, o in ipairs(options) do
		local on = o[2] == currentValue
		local b = Kit.button(row, o[1], on and "secondary" or "ghost", function()
			onPick(o[2])
		end)
		if on then
			b.BackgroundColor3 = C.Steel700
			b.UIStroke.Color = C.Amber
		end
	end
end

function Screen.Build(ctx, content)
	local Kit, s = ctx.Kit, ctx.state.Settings
	local col = Kit.vstack(content, 28, { Size = UDim2.new(0, 560, 0, 0) })
	choice(ctx, col, "Interface size", "Makes every menu larger or smaller.", { { "Small", 0.9 }, { "Default", 1 }, { "Large", 1.15 } }, s.Scale, function(v)
		s.Scale = v
		ctx.layout()
		ctx.refresh()
	end)
	choice(ctx, col, "Build cinematic", "The assembly sequence after you build. Skip it to go straight back to your garage.",
		{ { "Play it", false }, { "Skip it", true } }, s.SkipCinematic, function(v)
			s.SkipCinematic = v
			ctx.refresh()
		end)
	local fields = Kit.vstack(col, 8)
	Kit.label(fields, "Fields", "heading", { TextSize = 16 })
	Kit.label(fields, "See your unlocked fields and choose a new one when your rank allows it.", "small")
	Kit.button(fields, "Open fields", "secondary", function()
		ctx.fieldPicker(false)
	end)
	Kit.label(col, "These settings last until you leave the server. " .. ctx.Config.GameName .. " v" .. tostring(ctx.Config.Version), "small")
end

return Screen
