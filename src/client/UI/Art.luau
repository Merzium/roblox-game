--!strict
-- Small pictures drawn from primitives: floating islands for the map and themes, and cosmetic previews.
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local rgb = Color3.fromRGB

local Art = {}

export type Scene = { sky: Color3, top: Color3, side: Color3, icon: string }
Art.scenes = {
	home = { sky = rgb(98, 74, 140), top = rgb(66, 148, 118), side = rgb(100, 84, 122), icon = "home" },
	lobby = { sky = rgb(126, 100, 166), top = rgb(160, 148, 186), side = rgb(88, 76, 114), icon = "eclipse" },
	forest = { sky = rgb(46, 104, 100), top = rgb(64, 156, 114), side = rgb(62, 78, 90), icon = "tree" },
	desert = { sky = rgb(150, 58, 44), top = rgb(134, 88, 90), side = rgb(70, 42, 54), icon = "flame" },
	frost = { sky = rgb(122, 138, 200), top = rgb(234, 228, 246), side = rgb(138, 132, 182), icon = "halo" },
	arena = { sky = rgb(116, 32, 62), top = rgb(110, 68, 100), side = rgb(56, 40, 68), icon = "crown" },
	secret = { sky = rgb(30, 20, 60), top = rgb(90, 74, 150), side = rgb(44, 36, 76), icon = "eye" },
} :: { [string]: Scene }

-- Fills `parent` with a sky and a floating island carrying the icon. px = height of the picture.
function Art.island(parent: Instance, scene: Scene, px: number)
	Kit.box(parent, { Name = "Sky", BackgroundColor3 = scene.sky, Size = UDim2.fromScale(1, 1), radius = 8 })
	for _, cloud in { { 0.12, 0.2, 0.22 }, { 0.72, 0.12, 0.26 }, { 0.84, 0.52, 0.16 }, { 0.02, 0.62, 0.14 } } do
		Kit.box(parent, { BackgroundColor3 = Theme.white, BackgroundTransparency = 0.82, Position = UDim2.fromScale(cloud[1], cloud[2]), Size = UDim2.new(cloud[3], 0, 0, px * 0.1), radius = 40, ZIndex = 2 })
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

local DECOR_ICON = { decor_lantern = "lantern", decor_fountain = "fountain", decor_mushring = "mushring", decor_crystal = "crystal", decor_statue = "statue", decor_windmill = "windmill", decor_brazier = "flame", decor_obelisk = "crystal", decor_portal = "eclipse" }

-- Preview of a cosmetic (Config/Cosmetics) in its own colour.
function Art.cosmetic(parent: Instance, c: any, px: number)
	if c.kind == "theme" then
		Art.island(parent, { sky = c.palette.roof:Lerp(Theme.ink, 0.35), top = c.palette.leaf, side = c.palette.stone, icon = "home" }, px)
		return
	end
	Kit.box(parent, { Name = "Sky", BackgroundColor3 = c.color:Lerp(Theme.ink, 0.72), Size = UDim2.fromScale(1, 1), radius = 8 })
	local g = Kit.group(parent, { ZIndex = 2, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px, px) })
	if c.kind == "decor" then
		Icons.new(g, DECOR_ICON[c.id] or "gem", px * 0.72, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	elseif c.kind == "trail" then
		for i = 1, 6 do -- fading behind the runner
			local d = 0.1 + i * 0.035
			Kit.box(g, { BackgroundColor3 = c.color, BackgroundTransparency = 0.75 - i * 0.12, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.12 + i * 0.13, 0.66 - math.sin(i * 0.9) * 0.1), Size = UDim2.fromScale(d, d), radius = 40 })
		end
		Icons.new(g, "user", px * 0.46, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.78, 0.5), tint = Theme.bone })
	elseif c.kind == "arrival" then -- a pillar of light over the pedestal
		for i, w in { 0.62, 0.36, 0.14 } do
			Kit.box(g, { BackgroundColor3 = c.color:Lerp(Theme.white, (i - 1) * 0.4), BackgroundTransparency = 0.7 - i * 0.18, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromScale(w, 0.92), radius = 10 })
		end
		Icons.new(g, "pedestal", px * 0.5, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1) })
	else
		for i = 1, 9 do
			local a = i / 9 * math.pi * 2
			local d = if i % 2 == 0 then 0.09 else 0.14
			Kit.box(g, { BackgroundColor3 = if i % 3 == 0 then Theme.white else c.color, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * 0.4, 0.5 + math.sin(a) * 0.38), Size = UDim2.fromScale(d, d), radius = 40 })
		end
		Icons.new(g, "pedestal", px * 0.5, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	end
end

return Art
