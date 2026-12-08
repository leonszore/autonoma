-- FRONTIER DOMINION UI kit: the only place that turns Theme tokens into instances.
-- Screens build with these helpers so every screen shares one look and one feedback model.

local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("Theme"))
local C, F, S = Theme.Color, Theme.Font, Theme.Size

local Kit = {}
Kit.Theme = Theme

function Kit.new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local new = Kit.new

function Kit.tween(o, t, goal, style)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

function Kit.corner(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or Theme.Radius.chip) }, o)
	return o
end

-- HUD corner brackets. Put them on a frame without a list layout (they would be laid out otherwise).
function Kit.brackets(o, color, len, thick)
	len, thick = len or 12, thick or 2
	local z = (o.ZIndex or 1) + 1
	for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
		local a = Vector2.new(c[1], c[2])
		new("Frame", { Name = "Bracket", BackgroundColor3 = color or C.Line, BorderSizePixel = 0, AnchorPoint = a, Position = UDim2.fromScale(c[1], c[2]),
			Size = UDim2.fromOffset(len, thick), ZIndex = z }, o)
		new("Frame", { Name = "Bracket", BackgroundColor3 = color or C.Line, BorderSizePixel = 0, AnchorPoint = a, Position = UDim2.fromScale(c[1], c[2]),
			Size = UDim2.fromOffset(thick, len), ZIndex = z }, o)
	end
	return o
end

-- Faint technical grid filling a frame (cols x rows lines, scale-positioned so it follows resizes)
function Kit.grid(o, cols, rows, transparency, z)
	local g = new("Frame", { Name = "Grid", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z or 1 }, o)
	for i = 1, (cols or 24) - 1 do
		new("Frame", { BackgroundColor3 = C.Line, BackgroundTransparency = transparency or 0.95, BorderSizePixel = 0,
			Position = UDim2.fromScale(i / (cols or 24), 0), Size = UDim2.new(0, 1, 1, 0), ZIndex = z or 1 }, g)
	end
	for i = 1, (rows or 14) - 1 do
		new("Frame", { BackgroundColor3 = C.Line, BackgroundTransparency = transparency or 0.95, BorderSizePixel = 0,
			Position = UDim2.fromScale(0, i / (rows or 14)), Size = UDim2.new(1, 0, 0, 1), ZIndex = z or 1 }, g)
	end
	return g
end

function Kit.stroke(o, color, t)
	new("UIStroke", { Color = color or C.Steel700, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	return o
end

function Kit.pad(o, t, r, b, l)
	new("UIPadding", { PaddingTop = UDim.new(0, t or 0), PaddingRight = UDim.new(0, r or t or 0),
		PaddingBottom = UDim.new(0, b or t or 0), PaddingLeft = UDim.new(0, l or r or t or 0) }, o)
	return o
end

function Kit.clear(container)
	for _, c in ipairs(container:GetChildren()) do
		if not (c:IsA("UIListLayout") or c:IsA("UIGridLayout") or c:IsA("UIPadding") or c:IsA("UICorner") or c:IsA("UIStroke") or c:IsA("UIScale")) then
			c:Destroy()
		end
	end
end

function Kit.fmt(n)
	local s = tostring(math.floor(n or 0))
	local neg = s:sub(1, 1) == "-"
	if neg then
		s = s:sub(2)
	end
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return (neg and "-" or "") .. out
end

function Kit.time(sec)
	sec = math.max(0, math.floor(sec or 0))
	if sec >= 3600 then
		return string.format("%dh %02dm", sec // 3600, (sec % 3600) // 60)
	end
	return string.format("%02d:%02d", sec // 60, sec % 60)
end

-- Stacks: auto-sized frames with a list layout
function Kit.vstack(parent, gap, props)
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, parent)
	new("UIListLayout", { Padding = UDim.new(0, gap or Theme.Space.s), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	for k, v in pairs(props or {}) do
		f[k] = v
	end
	return f
end

function Kit.hstack(parent, gap, props)
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, parent)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, gap or Theme.Space.s),
		SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Wraps = true }, f)
	for k, v in pairs(props or {}) do
		f[k] = v
	end
	return f
end

-- Text. Roles: display, heading, body, bold, small, dim, label, data
local ROLE = {
	display = { F.Display, S.Display, C.Bone },
	heading = { F.Heading, S.Heading, C.Bone },
	body = { F.Body, S.Body, C.Bone },
	bold = { F.BodyBold, S.Body, C.Bone },
	small = { F.Body, S.Small, C.Steel300 },
	dim = { F.Body, S.Body, C.Steel300 },
	label = { F.MonoBold or F.Label, S.Label, C.Steel300 },
	data = { F.Mono, S.Data, C.Bone },
}
function Kit.label(parent, str, role, props)
	local r = ROLE[role or "body"] or ROLE.body
	local t = new("TextLabel", {
		BackgroundTransparency = 1, FontFace = r[1], TextSize = r[2], TextColor3 = r[3],
		Text = (role == "label" or role == "display") and string.upper(str) or str,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, RichText = false,
	}, parent)
	for k, v in pairs(props or {}) do
		t[k] = v
	end
	return t
end

-- Buttons. Kinds: primary (amber, one per screen), secondary (outline), ghost (text), danger (red outline)
local KIND = {
	primary = { bg = C.Amber, text = C.Graphite, hover = Color3.fromRGB(250, 178, 82), press = C.AmberPressed, stroke = nil, font = F.Heading },
	secondary = { bg = C.Graphite, text = C.Bone, hover = C.Steel700, press = C.Charcoal, stroke = C.Steel500, font = F.BodyBold },
	ghost = { bg = C.Graphite, text = C.Steel300, hover = C.Charcoal, press = C.Steel700, stroke = nil, font = F.BodyBold, transparent = true },
	danger = { bg = C.Graphite, text = Color3.fromRGB(234, 122, 114), hover = Color3.fromRGB(58, 28, 26), press = Color3.fromRGB(70, 32, 30), stroke = Color3.fromRGB(107, 46, 42), font = F.BodyBold },
}
function Kit.button(parent, str, kind, onClick, props)
	local k = KIND[kind or "secondary"] or KIND.secondary
	local b = new("TextButton", {
		AutoButtonColor = false, Text = str, FontFace = k.font, TextSize = 15, TextColor3 = k.text,
		BackgroundColor3 = k.bg, BackgroundTransparency = k.transparent and 1 or 0,
		Size = UDim2.new(0, 0, 0, Theme.Touch), AutomaticSize = Enum.AutomaticSize.X,
	}, parent)
	Kit.corner(b, Theme.Radius.button)
	Kit.pad(b, 0, 20, 0, 20)
	if k.stroke then
		Kit.stroke(b, k.stroke, 1)
	end
	local sc = new("UIScale", {}, b)
	b:SetAttribute("Enabled", true)
	b.MouseEnter:Connect(function()
		if b:GetAttribute("Enabled") then
			Kit.tween(b, 0.08, { BackgroundColor3 = k.hover, BackgroundTransparency = 0 })
		end
	end)
	b.MouseLeave:Connect(function()
		if b:GetAttribute("Enabled") then
			Kit.tween(b, 0.12, { BackgroundColor3 = k.bg, BackgroundTransparency = k.transparent and 1 or 0 })
		end
		sc.Scale = 1
	end)
	b.MouseButton1Down:Connect(function()
		if b:GetAttribute("Enabled") then
			Kit.tween(b, 0.06, { BackgroundColor3 = k.press })
			Kit.tween(sc, 0.06, { Scale = 0.97 })
		end
	end)
	b.MouseButton1Up:Connect(function()
		Kit.tween(sc, 0.1, { Scale = 1 })
	end)
	b.Activated:Connect(function()
		if b:GetAttribute("Enabled") and onClick then
			onClick()
		end
	end)
	for key, v in pairs(props or {}) do
		b[key] = v
	end
	return b
end

function Kit.setEnabled(b, on)
	b:SetAttribute("Enabled", on)
	b.AutoButtonColor = false
	if not on then
		b.BackgroundColor3 = C.Steel700
		b.BackgroundTransparency = 0
		b.TextColor3 = C.Steel500
	end
end

function Kit.chip(parent, str, kind)
	local p = Theme.Chip[kind or "mute"] or Theme.Chip.mute
	local c = new("TextLabel", {
		Text = string.upper(str), FontFace = F.Label, TextSize = 11, TextColor3 = p[2], BackgroundColor3 = p[1],
		Size = UDim2.new(0, 0, 0, 22), AutomaticSize = Enum.AutomaticSize.X,
	}, parent)
	Kit.corner(c, Theme.Radius.chip)
	Kit.pad(c, 0, 8, 0, 8)
	return c
end

function Kit.divider(parent)
	return new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1) }, parent)
end

-- A thin progress bar. fraction 0..1
function Kit.bar(parent, fraction, color, height)
	local bg = new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, height or 4) }, parent)
	local fill = new("Frame", { BackgroundColor3 = color or C.Blue, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0) }, bg)
	Kit.tween(fill, 0.5, { Size = UDim2.new(math.clamp(fraction or 0, 0, 1), 0, 1, 0) }, Enum.EasingStyle.Quart)
	return bg, fill
end

-- Name ...... value, with a bar under it
function Kit.statRow(parent, name, valueText, fraction, color, valueColor)
	local s = Kit.vstack(parent, 5)
	local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20) }, s)
	Kit.label(top, name, "body", { Size = UDim2.new(0.6, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None })
	Kit.label(top, valueText, "data", { Size = UDim2.new(0.4, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None,
		Position = UDim2.new(0.6, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = valueColor or C.Bone })
	Kit.bar(s, fraction, color)
	return s
end

-- Section header: title on the left, optional quiet text on the right
function Kit.section(parent, title, right)
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24) }, parent)
	new("Frame", { BackgroundColor3 = C.Amber, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(0, 3, 0, 16) }, row)
	Kit.label(row, title, "heading", { Position = UDim2.new(0, 11, 0, 0), Size = UDim2.new(0.65, -11, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextSize = 16 })
	if right then
		Kit.label(row, right, "small", { Size = UDim2.new(0.35, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None,
			Position = UDim2.new(0.65, 0, 0, 2), TextXAlignment = Enum.TextXAlignment.Right })
	end
	return row
end

-- A data table. columns = { {title, scale, align}, ... }; rows = { {cell, cell, ...}, ... }
-- A cell is a string, or { text = , role = , color = }, or a function(cellFrame).
function Kit.table(parent, columns, rows, opts)
	opts = opts or {}
	local t = Kit.vstack(parent, 0)
	local function line(cells, header, highlight)
		local r = new("Frame", { BackgroundTransparency = highlight and 0 or 1, BackgroundColor3 = C.Charcoal,
			Size = UDim2.new(1, 0, 0, header and 30 or (opts.rowHeight or 40)) }, t)
		if highlight then
			new("Frame", { BackgroundColor3 = C.Amber, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0) }, r)
		end
		new("Frame", { BackgroundColor3 = C.Steel700, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1) }, r)
		local x = 0
		for i, col in ipairs(columns) do
			local cell = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(x, i == 1 and 10 or 6, 0, 0),
				Size = UDim2.new(col[2], i == 1 and -16 or -12, 1, 0) }, r)
			x += col[2]
			local v = cells[i]
			local align = col[3] == "right" and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
			if type(v) == "function" then
				v(cell)
			elseif v ~= nil then
				local spec = type(v) == "table" and v or { text = tostring(v) }
				Kit.label(cell, spec.text, header and "label" or (spec.role or "body"), { Size = UDim2.new(1, 0, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center, TextXAlignment = align,
					TextColor3 = spec.color or (header and C.Steel300 or nil), TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
			end
		end
		return r
	end
	local titles = {}
	for i, col in ipairs(columns) do
		titles[i] = col[1]
	end
	line(titles, true)
	for _, row in ipairs(rows) do
		line(row, false, row.highlight)
	end
	return t
end

-- Responsive columns: side by side when wide, stacked when narrow.
-- weights = {2, 1}; returns column frames. Call Kit.reflow(holder, wide) on resize.
function Kit.columns(parent, weights, gap, minWide)
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, parent)
	local layout = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, gap or Theme.Space.xxl),
		SortOrder = Enum.SortOrder.LayoutOrder }, holder)
	local total = 0
	for _, w in ipairs(weights) do
		total += w
	end
	local cols = {}
	for i, w in ipairs(weights) do
		local c = Kit.vstack(holder, Theme.Space.xl, { LayoutOrder = i })
		c:SetAttribute("Weight", w / total)
		cols[i] = c
	end
	local function reflow()
		local wide = holder.AbsoluteSize.X >= (minWide or 760)
		layout.FillDirection = wide and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
		local g = (gap or Theme.Space.xxl) * (#cols - 1)
		for _, c in ipairs(cols) do
			c.Size = wide and UDim2.new(c:GetAttribute("Weight"), -g * c:GetAttribute("Weight"), 0, 0) or UDim2.new(1, 0, 0, 0)
		end
	end
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(reflow)
	task.defer(reflow)
	return cols, holder
end

-- Notification card with a coloured left edge (meaning), title and body
function Kit.notice(parent, title, body, edge)
	local f = new("Frame", { BackgroundColor3 = C.Charcoal, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, parent)
	Kit.corner(f, 2)
	new("Frame", { BackgroundColor3 = edge or C.Blue, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0) }, f)
	local s = Kit.vstack(f, 2)
	Kit.pad(s, 10, 14, 10, 16)
	if title then
		Kit.label(s, title, "bold", { TextSize = 14 })
	end
	if body then
		Kit.label(s, body, "small")
	end
	return f
end

return Kit
