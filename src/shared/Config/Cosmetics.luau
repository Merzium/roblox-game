--!strict
-- Purely visual. kind: trail (player), aura (entities), arrival (how an entity
-- takes shape on its pedestal), theme (island colours, painted by Server/PlotTheme), decor (island prop).
-- Bought with gems, included in a gamepass (`pass`) or given by that many rebirths (`rebirth`). Never affects stats.
export type Cosmetic = { id: string, kind: string, gems: number?, pass: string?, rebirth: number?, color: Color3, palette: { [string]: Color3 }? }

local list: { Cosmetic } = {
	{ id = "trail_leaf", kind = "trail", gems = 20, color = Color3.fromRGB(120, 220, 90) },
	{ id = "trail_star", kind = "trail", gems = 60, color = Color3.fromRGB(255, 220, 90) },
	{ id = "trail_royal", kind = "trail", pass = "vip", color = Color3.fromRGB(190, 110, 255) },
	{ id = "trail_phoenix", kind = "trail", rebirth = 1, color = Color3.fromRGB(255, 120, 50) },
	{ id = "aura_petal", kind = "aura", gems = 50, color = Color3.fromRGB(255, 150, 200) },
	{ id = "aura_firefly", kind = "aura", pass = "effects", color = Color3.fromRGB(255, 226, 110) },
	{ id = "aura_comet", kind = "aura", pass = "effects", color = Color3.fromRGB(120, 200, 255) },
	{ id = "aura_nova", kind = "aura", rebirth = 2, color = Color3.fromRGB(92, 255, 232) },
	{ id = "arrival_bloom", kind = "arrival", gems = 40, color = Color3.fromRGB(120, 240, 170) },
	{ id = "arrival_comet", kind = "arrival", gems = 120, color = Color3.fromRGB(120, 200, 255) },
	{ id = "arrival_storm", kind = "arrival", pass = "effects", color = Color3.fromRGB(190, 220, 255) },
	{ id = "arrival_rift", kind = "arrival", pass = "effects", color = Color3.fromRGB(178, 112, 255) },
	{ id = "arrival_crown", kind = "arrival", rebirth = 3, color = Color3.fromRGB(255, 206, 90) },
	{ id = "theme_sakura", kind = "theme", pass = "themes", color = Color3.fromRGB(255, 176, 208), palette = { ground = Color3.fromRGB(122, 168, 112), leaf = Color3.fromRGB(255, 164, 204), stone = Color3.fromRGB(204, 176, 196), roof = Color3.fromRGB(168, 62, 104), glow = Color3.fromRGB(255, 196, 224) } },
	{ id = "theme_autumn", kind = "theme", pass = "themes", color = Color3.fromRGB(240, 142, 58), palette = { ground = Color3.fromRGB(164, 124, 62), leaf = Color3.fromRGB(244, 134, 46), stone = Color3.fromRGB(158, 130, 116), roof = Color3.fromRGB(132, 54, 38), glow = Color3.fromRGB(255, 190, 92) } },
	{ id = "theme_twilight", kind = "theme", gems = 150, color = Color3.fromRGB(120, 110, 220), palette = { ground = Color3.fromRGB(66, 82, 140), leaf = Color3.fromRGB(134, 116, 236), stone = Color3.fromRGB(104, 104, 164), roof = Color3.fromRGB(40, 38, 96), glow = Color3.fromRGB(150, 196, 255) } },
	{ id = "theme_infernal", kind = "theme", pass = "themes", color = Color3.fromRGB(255, 92, 40), palette = { ground = Color3.fromRGB(104, 58, 56), leaf = Color3.fromRGB(255, 98, 40), stone = Color3.fromRGB(88, 62, 70), roof = Color3.fromRGB(140, 30, 30), glow = Color3.fromRGB(255, 126, 48) } },
	{ id = "theme_celestial", kind = "theme", pass = "themes", color = Color3.fromRGB(255, 232, 170), palette = { ground = Color3.fromRGB(206, 204, 230), leaf = Color3.fromRGB(255, 214, 118), stone = Color3.fromRGB(232, 226, 240), roof = Color3.fromRGB(206, 152, 56), glow = Color3.fromRGB(255, 240, 190) } },
	{ id = "decor_lantern", kind = "decor", gems = 15, color = Color3.fromRGB(255, 200, 100) },
	{ id = "decor_fountain", kind = "decor", gems = 80, color = Color3.fromRGB(100, 200, 255) },
	{ id = "decor_mushring", kind = "decor", gems = 40, color = Color3.fromRGB(232, 72, 72) },
	{ id = "decor_crystal", kind = "decor", gems = 60, color = Color3.fromRGB(170, 110, 255) },
	{ id = "decor_brazier", kind = "decor", gems = 50, color = Color3.fromRGB(255, 120, 50) },
	{ id = "decor_obelisk", kind = "decor", gems = 90, color = Color3.fromRGB(92, 225, 230) },
	{ id = "decor_portal", kind = "decor", pass = "decor", color = Color3.fromRGB(155, 107, 255) },
	{ id = "decor_statue", kind = "decor", pass = "decor", color = Color3.fromRGB(255, 214, 82) },
	{ id = "decor_windmill", kind = "decor", pass = "decor", color = Color3.fromRGB(240, 240, 250) },
}

local byId: { [string]: Cosmetic } = {}
for _, c in list do
	byId[c.id] = c
end

return { list = list, byId = byId, DECOR_SPOTS = 6 }
