--!strict
-- FRONTIER DOMINION interface tokens (see the UI Design System canvas and ARCHITECTURE.md).
-- One amber action per screen; blue only for data; cool Line colour only for structure; sharp corners; 8 px grid.

local Theme = {}

local rgb = Color3.fromRGB
Theme.Color = {
	Graphite = rgb(21, 23, 26), -- background
	Charcoal = rgb(30, 33, 37), -- panels
	Steel700 = rgb(43, 47, 53), -- raised surfaces, dividers
	Steel500 = rgb(91, 98, 108), -- inactive, outlines
	Steel300 = rgb(154, 161, 170), -- secondary text
	Bone = rgb(236, 232, 225), -- primary text
	Amber = rgb(242, 162, 58), -- the one interactive accent
	AmberPressed = rgb(217, 140, 40),
	Orange = rgb(232, 102, 42), -- brand only
	Blue = rgb(94, 143, 184), -- data only
	Green = rgb(111, 174, 107),
	Red = rgb(217, 83, 74),
	Rail = rgb(26, 28, 32),
	Line = rgb(150, 205, 230), -- structural tech lines: brackets, grid, light seams (never for actions)
}

-- Status chip palettes: background, text
Theme.Chip = {
	pass = { rgb(31, 47, 30), rgb(143, 204, 138) },
	warn = { rgb(58, 42, 18), rgb(242, 162, 58) },
	fail = { rgb(58, 28, 26), rgb(234, 122, 114) },
	info = { rgb(29, 42, 54), rgb(143, 179, 211) },
	mute = { rgb(43, 47, 53), rgb(154, 161, 170) },
}

-- Rarity tints used only as small markers, never as big fills
Theme.Rarity = {
	Common = rgb(154, 161, 170),
	Uncommon = rgb(111, 174, 107),
	Rare = rgb(94, 143, 184),
	Epic = rgb(176, 132, 214),
	Legendary = rgb(242, 162, 58),
}

local W = Enum.FontWeight
Theme.Font = {
	Display = Font.fromName("RobotoCondensed", W.Bold),
	Heading = Font.fromName("BuilderSans", W.Bold),
	Body = Font.fromName("BuilderSans", W.Medium),
	BodyBold = Font.fromName("BuilderSans", W.SemiBold),
	Label = Font.fromName("BuilderSans", W.Bold),
	Mono = Font.fromName("RobotoMono", W.Medium),
	MonoBold = Font.fromName("RobotoMono", W.Bold),
}

-- Text sizes (points). Never below 14 for body copy on phones.
Theme.Size = { Display = 26, Heading = 18, Body = 15, Small = 13, Label = 11, Data = 15 }

Theme.Space = { xs = 4, s = 8, m = 12, l = 16, xl = 24, xxl = 32 }
Theme.Radius = { chip = 0, button = 0 } -- sharp corners (near-future look, art direction v2)
Theme.Touch = 44 -- minimum touch target

return Theme
