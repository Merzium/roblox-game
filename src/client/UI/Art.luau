--!strict
-- Small pictures drawn from primitives: floating islands for the map, and cosmetic previews.
local Drawings = require(script.Parent.Drawings)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Pen = require(script.Parent.Drawings.Pen)
local Shapes = require(script.Parent.Icons.Shapes)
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

local function picture(parent: Instance, top: Color3, bottom: Color3, parts: { any }, px: number)
	local sky = Kit.box(parent, { Name = "Sky", BackgroundColor3 = Theme.white, Size = UDim2.fromScale(1, 1), radius = 8 })
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom) }, sky)
	Icons.cartoon(parent, parts, px)
end

-- A floating island carrying the icon of a zone. px = side of the drawing; the sky fills the rest of `parent`.
function Art.island(parent: Instance, scene: Scene, px: number)
	local bottom = scene.sky:Lerp(Theme.white, 0.4)
	local cloud = bottom:Lerp(Theme.white, 0.5)
	picture(parent, scene.sky, bottom, Pen.join({ Pen.cloud(-9, 7, 11, cloud), Pen.cloud(21, 4, 12, cloud) }, Pen.island(scene.top, scene.side), Pen.move(Shapes[scene.icon], 4.8, 1.6, 0.6)), px)
end

-- Cartoon of a cosmetic (Config/Cosmetics).
function Art.cosmetic(parent: Instance, c: any, px: number)
	local drawing = Drawings[c.id]
	picture(parent, drawing.sky[1], drawing.sky[2], drawing.parts, px)
end

return Art
