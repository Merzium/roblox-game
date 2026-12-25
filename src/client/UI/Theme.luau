--!strict
-- One palette for the whole interface. Navy = chrome, cream = content, orange = go, green = claim/confirm,
-- rarity and element colours only for rarities and elements (they come from Shared/Config).
local rgb = Color3.fromRGB

local Theme = {
	ink = rgb(17, 24, 44), -- outlines
	navy = rgb(31, 43, 74), -- plates
	navyUp = rgb(48, 64, 105), -- raised plates
	navyEdge = rgb(74, 96, 150), -- thin highlights and empty bars on navy
	mist = rgb(190, 203, 235), -- secondary text on navy
	white = rgb(255, 255, 255),

	cream = rgb(255, 244, 220), -- content background
	card = rgb(255, 252, 243), -- cards on cream
	well = rgb(246, 228, 192), -- sunk areas on cream
	edge = rgb(226, 201, 153), -- card outlines
	text = rgb(37, 48, 77), -- text on cream
	soft = rgb(116, 97, 72), -- secondary text on cream

	coin = rgb(255, 200, 52),
	gem = rgb(74, 214, 255),
	good = rgb(46, 148, 60), -- positive text on cream
	bad = rgb(208, 52, 52), -- negative text on cream

	display = Font.new("rbxasset://fonts/families/FredokaOne.json"),
	body = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold),
}

export type Ramp = { face: Color3, lip: Color3 }
Theme.ramp = {
	orange = { face = rgb(255, 148, 38), lip = rgb(199, 92, 14) },
	green = { face = rgb(84, 190, 66), lip = rgb(43, 126, 42) },
	red = { face = rgb(240, 78, 72), lip = rgb(168, 38, 46) },
	blue = { face = rgb(58, 146, 238), lip = rgb(30, 92, 176) },
	navy = { face = rgb(62, 82, 132), lip = rgb(36, 49, 84) },
	cream = { face = rgb(255, 252, 243), lip = rgb(222, 196, 146) },
	grey = { face = rgb(150, 152, 162), lip = rgb(104, 106, 118) },
} :: { [string]: Ramp }

Theme.element = {
	leaf = rgb(98, 204, 78),
	sun = rgb(255, 158, 42),
	frost = rgb(104, 196, 255),
	arcane = rgb(180, 104, 250),
} :: { [string]: Color3 }

-- Notify kinds
Theme.toast = {
	info = { icon = "bell", color = rgb(58, 146, 238) },
	good = { icon = "check", color = rgb(84, 190, 66) },
	bad = { icon = "close", color = rgb(240, 78, 72) },
	alarm = { icon = "alarm", color = rgb(240, 78, 72) },
	rare = { icon = "star", color = rgb(178, 96, 255) },
} :: { [string]: { icon: string, color: Color3 } }

return Theme
