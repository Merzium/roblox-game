--!strict
-- One palette for the whole interface: obsidian plates, bone text, ichor gold for "go" and money, coral for danger,
-- verdigris for claim/confirm. Rarity, variant and origin colours come from Shared/Config and are used for nothing else.
-- Names are roles, not paint: `cream` = page behind the cards, `navy` = plates, ramp `orange` = the gold button.
local rgb = Color3.fromRGB

local Theme = {
	ink = rgb(13, 9, 20), -- outlines and holes
	navy = rgb(42, 32, 62), -- plates
	navyUp = rgb(60, 47, 86), -- raised plates
	navyEdge = rgb(92, 76, 118), -- thin highlights and empty bars on plates
	mist = rgb(202, 190, 216), -- secondary text on plates
	white = rgb(255, 255, 255),
	bone = rgb(255, 247, 232), -- outlined display text

	cream = rgb(29, 22, 43), -- page background
	card = rgb(52, 40, 76), -- cards on the page
	well = rgb(80, 63, 112), -- picture and icon beds in cards
	edge = rgb(96, 78, 130), -- card outlines
	text = rgb(247, 237, 218), -- text on cards
	soft = rgb(203, 190, 217), -- secondary text on cards

	gold = rgb(255, 199, 84), -- hairlines, corner gems, selection
	coin = rgb(255, 206, 84),
	money = rgb(110, 240, 176), -- income
	gem = rgb(104, 226, 240),
	good = rgb(98, 226, 164), -- positive text on cards
	bad = rgb(255, 118, 124), -- negative text on cards

	mine = rgb(30, 96, 78), -- wells: owned, next, only by rebirth
	next = rgb(126, 82, 26),
	honour = rgb(82, 50, 140),

	-- Three voices: carved letters for titles and entity names (24 px or more), heavy sans for buttons and numbers, bold sans for the rest.
	title = Font.new("rbxasset://fonts/families/GrenzeGotisch.json", Enum.FontWeight.Bold),
	display = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Heavy),
	body = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold),
}

export type Ramp = { face: Color3, lip: Color3 }
Theme.ramp = {
	orange = { face = rgb(245, 164, 38), lip = rgb(150, 74, 16) },
	green = { face = rgb(34, 178, 118), lip = rgb(12, 96, 76) },
	red = { face = rgb(236, 62, 84), lip = rgb(134, 20, 54) },
	blue = { face = rgb(40, 146, 206), lip = rgb(18, 74, 130) },
	purple = { face = rgb(132, 80, 224), lip = rgb(70, 34, 142) },
	navy = { face = rgb(78, 62, 106), lip = rgb(44, 34, 64) },
	cream = { face = rgb(247, 237, 218), lip = rgb(170, 146, 120) },
	grey = { face = rgb(82, 74, 96), lip = rgb(50, 44, 62) },
} :: { [string]: Ramp }

-- Notify kinds
Theme.toast = {
	info = { icon = "bell", color = rgb(40, 124, 186) },
	good = { icon = "check", color = rgb(30, 150, 104) },
	bad = { icon = "close", color = rgb(214, 54, 76) },
	alarm = { icon = "alarm", color = rgb(214, 54, 76) },
	rare = { icon = "eclipse", color = rgb(112, 66, 196) },
} :: { [string]: { icon: string, color: Color3 } }

return Theme
