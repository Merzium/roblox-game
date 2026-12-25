--!strict
-- Small pictures drawn from primitives: floating islands for the map and themes, and cosmetic previews.
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local rgb = Color3.fromRGB

local Art = {}

export type Scene = { sky: Color3, top: Color3, side: Color3, icon: string }
Art.scenes = {
	home = { sky = rgb(150, 214, 255), top = rgb(120, 204, 84), side = rgb(140, 96, 62), icon = "home" },
	lobby = { sky = rgb(176, 216, 255), top = rgb(196, 200, 216), side = rgb(120, 118, 146), icon = "gem" },
	forest = { sky = rgb(164, 226, 186), top = rgb(78, 170, 84), side = rgb(108, 82, 62), icon = "tree" },
	desert = { sky = rgb(255, 220, 160), top = rgb(244, 196, 112), side = rgb(196, 138, 78), icon = "sun" },
	frost = { sky = rgb(190, 226, 255), top = rgb(240, 250, 255), side = rgb(112, 156, 214), icon = "frost" },
	arena = { sky = rgb(236, 180, 240), top = rgb(150, 110, 214), side = rgb(84, 62, 140), icon = "star" },
	secret = { sky = rgb(142, 206, 222), top = rgb(70, 116, 142), side = rgb(46, 62, 96), icon = "altar" },
} :: { [string]: Scene }

-- Fills `parent` with a sky and a floating island carrying the icon. px = height of the picture.
function Art.island(parent: Instance, scene: Scene, px: number)
	Kit.box(parent, { Name = "Sky", BackgroundColor3 = scene.sky, Size = UDim2.fromScale(1, 1), radius = 12 })
	for _, cloud in { { 0.12, 0.2, 0.22 }, { 0.72, 0.12, 0.26 }, { 0.84, 0.52, 0.16 }, { 0.02, 0.62, 0.14 } } do
		Kit.box(parent, { BackgroundColor3 = Theme.white, BackgroundTransparency = 0.45, Position = UDim2.fromScale(cloud[1], cloud[2]), Size = UDim2.new(cloud[3], 0, 0, px * 0.1), radius = 40, ZIndex = 2 })
	end
	local land = Kit.group(parent, { Name = "Land", ZIndex = 3, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(px, px * 0.8) })
	-- rock steps, getting narrower
	for i, w in { 0.86, 0.62, 0.34 } do
		Kit.box(land, { BackgroundColor3 = scene.side:Lerp(Theme.ink, (i - 1) * 0.12), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.54 + i * 0.1), Size = UDim2.fromScale(w, 0.2), radius = 12, ZIndex = 5 - i })
	end
	Kit.box(land, { BackgroundColor3 = scene.top, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.22), radius = 40, ZIndex = 6 })
	Kit.box(land, { BackgroundColor3 = scene.top:Lerp(Theme.white, 0.3), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.8, 0.07), radius = 40, ZIndex = 7 })
	Icons.new(land, scene.icon, px * 0.5, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.62), ZIndex = 8 })
end

local DECOR_ICON = { decor_lantern = "lantern", decor_fountain = "fountain", decor_mushring = "mushring", decor_crystal = "starShard", decor_statue = "statue", decor_windmill = "windmill" }

-- Preview of a cosmetic (Config/Cosmetics) in its own colour.
function Art.cosmetic(parent: Instance, c: any, px: number)
	if c.kind == "theme" then
		Art.island(parent, { sky = c.color:Lerp(Theme.white, 0.6), top = c.color, side = c.color:Lerp(rgb(96, 66, 56), 0.65), icon = "home" }, px)
		return
	end
	Kit.box(parent, { Name = "Sky", BackgroundColor3 = c.color:Lerp(Theme.white, 0.7), Size = UDim2.fromScale(1, 1), radius = 12 })
	local g = Kit.group(parent, { ZIndex = 2, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px, px) })
	if c.kind == "decor" then
		Icons.new(g, DECOR_ICON[c.id] or "gem", px * 0.72, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	elseif c.kind == "trail" then
		for i = 1, 6 do -- fading behind the runner
			local d = 0.1 + i * 0.035
			Kit.box(g, { BackgroundColor3 = c.color, BackgroundTransparency = 0.75 - i * 0.12, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.12 + i * 0.13, 0.66 - math.sin(i * 0.9) * 0.1), Size = UDim2.fromScale(d, d), radius = 40 })
		end
		Icons.new(g, "user", px * 0.46, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.78, 0.5), tint = Theme.navy })
	else
		for i = 1, 9 do
			local a = i / 9 * math.pi * 2
			local d = if i % 2 == 0 then 0.09 else 0.14
			Kit.box(g, { BackgroundColor3 = if i % 3 == 0 then Theme.white else c.color, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * 0.4, 0.5 + math.sin(a) * 0.38), Size = UDim2.fromScale(d, d), radius = 40 })
		end
		Icons.new(g, "paw", px * 0.44, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), tint = c.color:Lerp(Theme.ink, 0.35) })
	end
end

return Art
