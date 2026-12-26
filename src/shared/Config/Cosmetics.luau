--!strict
-- Purely visual. kind: trail (player), aura (objects), theme (island colours), decor (island prop).
-- Bought with gems, included in a gamepass (`pass`) or given by that many rebirths (`rebirth`). Never affects stats.
export type Cosmetic = { id: string, kind: string, gems: number?, pass: string?, rebirth: number?, color: Color3 }

local list: { Cosmetic } = {
	{ id = "trail_leaf", kind = "trail", gems = 20, color = Color3.fromRGB(120, 220, 90) },
	{ id = "trail_star", kind = "trail", gems = 60, color = Color3.fromRGB(255, 220, 90) },
	{ id = "trail_royal", kind = "trail", pass = "vip", color = Color3.fromRGB(190, 110, 255) },
	{ id = "trail_phoenix", kind = "trail", rebirth = 1, color = Color3.fromRGB(255, 120, 50) },
	{ id = "aura_petal", kind = "aura", gems = 50, color = Color3.fromRGB(255, 150, 200) },
	{ id = "aura_firefly", kind = "aura", pass = "effects", color = Color3.fromRGB(255, 226, 110) },
	{ id = "aura_comet", kind = "aura", pass = "effects", color = Color3.fromRGB(120, 200, 255) },
	{ id = "aura_nova", kind = "aura", rebirth = 2, color = Color3.fromRGB(92, 255, 232) },
	{ id = "theme_sakura", kind = "theme", pass = "themes", color = Color3.fromRGB(255, 176, 208) },
	{ id = "theme_autumn", kind = "theme", pass = "themes", color = Color3.fromRGB(240, 142, 58) },
	{ id = "theme_twilight", kind = "theme", gems = 150, color = Color3.fromRGB(120, 110, 220) },
	{ id = "decor_lantern", kind = "decor", gems = 15, color = Color3.fromRGB(255, 200, 100) },
	{ id = "decor_fountain", kind = "decor", gems = 80, color = Color3.fromRGB(100, 200, 255) },
	{ id = "decor_mushring", kind = "decor", gems = 40, color = Color3.fromRGB(232, 72, 72) },
	{ id = "decor_crystal", kind = "decor", gems = 60, color = Color3.fromRGB(170, 110, 255) },
	{ id = "decor_statue", kind = "decor", pass = "decor", color = Color3.fromRGB(255, 214, 82) },
	{ id = "decor_windmill", kind = "decor", pass = "decor", color = Color3.fromRGB(240, 240, 250) },
}

local byId: { [string]: Cosmetic } = {}
for _, c in list do
	byId[c.id] = c
end

return { list = list, byId = byId, DECOR_SPOTS = 6 }
