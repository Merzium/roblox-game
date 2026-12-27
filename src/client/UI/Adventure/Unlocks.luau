--!strict
-- What growing looks like: a banner for a level, a big scene for a new power, the emblem gaining a shard for a new rank.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Emblem = require(script.Parent.Emblem)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Moments = require(script.Parent.Moments)
local Scene = require(script.Parent.Scene)
local Screen = require(UI.Screen)
local Theme = require(UI.Theme)
local T = Locale.t

local Unlocks = {}
local OUT = 0.2
local MID = Vector2.new(0.5, 0.5)
Unlocks.ICON = { dash = "boot", leap = "jump", sense = "sense", glide = "feather", veil = "veil" } :: { [string]: string }
Unlocks.KEY = { dash = "Q", sense = "F", veil = "V" } :: { [string]: string } -- the others are the jump key

-- "Press [Q] while you run" as a drawing of the key or of the button, and a line.
function Unlocks.how(parent: Instance, id: string, size: number, props: { [string]: any }): Frame
	local touch, key = Screen.touch(), Unlocks.KEY[id]
	local h = math.floor(size * 2.1)
	props.Name, props.Size = "How", props.Size or UDim2.new(1, 0, 0, h)
	local g = Kit.group(parent, props)
	local w = h
	if touch then
		local b = Kit.box(g, { Name = "Button", BackgroundColor3 = Theme.ramp[if key then "purple" else "navy"].face, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(h, h), radius = h, line = 3 })
		Icons.new(b, if key then Unlocks.ICON[id] else "jump", math.floor(h * 0.66), { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5) })
	else
		w = if key then h else math.floor(size * 5.4)
		local cap = Kit.box(g, { Name = "Key", BackgroundColor3 = Theme.ramp.cream.lip, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(w, h), radius = 8, line = 3 })
		local top = Kit.box(cap, { BackgroundColor3 = Theme.ramp.cream.face, Size = UDim2.new(1, 0, 1, -6), radius = 8 })
		Kit.text(top, key or T("ui_key_space"), size, { center = true, TextColor3 = Theme.ink, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, size) })
	end
	Kit.text(g, T("ui_how_" .. id .. (if touch then "_touch" else "_key")), size, { Name = "Line", wrap = true, TextColor3 = Theme.white, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(w + 14, -8), Size = UDim2.new(1, -w - 14, 1, 16) })
	return g
end

-- Dark curtain with two bars; returns the layer and how it leaves.
local function stage(root: Frame, name: string, color: Color3): (Frame, () -> ())
	local layer = Kit.group(root, { Name = name, ZIndex = 41, Size = UDim2.fromScale(1, 1) })
	local dark = Kit.box(layer, { BackgroundColor3 = Theme.ink:Lerp(color, 0.12), BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.4, 1.4) })
	Kit.tween(dark, 0.2, { BackgroundTransparency = 0.1 })
	return layer, function()
		layer.Name = "Leaving"
		Kit.tween(dark, OUT, { BackgroundTransparency = 1 })
		for _, child in layer:GetChildren() do
			if child ~= dark then
				child:Destroy()
			end
		end
		task.delay(OUT, layer.Destroy, layer)
	end
end

local function pop(inst: GuiObject, from: number, seconds: number)
	local scale = Kit.new("UIScale", { Scale = from }, inst)
	Kit.tween(scale, seconds, { Scale = 1 }, Enum.EasingStyle.Back)
	return scale
end

-- A few beams behind the emblem, fading at the ends.
local function rays(parent: Frame, color: Color3, size: number)
	local wheel = Kit.group(parent, { Name = "Rays", ZIndex = 0, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(2, 2) })
	for i = 0, 3 do
		local ray = Kit.box(wheel, { BackgroundColor3 = color, Rotation = i * 45, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size * 2.3, size * (if i % 2 == 0 then 0.3 else 0.16)) })
		Kit.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 1) }) }, ray)
	end
	Kit.tween(wheel, 4, { Rotation = 40 }, Enum.EasingStyle.Linear)
end

local function level(root: Frame, now: number): () -> ()
	local small = Screen.compact
	local size, title = if small then 104 else 148, if small then 40 else 60
	local g = Kit.group(root, { Name = "LevelUp", ZIndex = 41, AnchorPoint = MID, Position = UDim2.fromScale(0.5, if small then 0.42 else 0.36), Size = UDim2.fromOffset(460, size + title + 40) })
	local emblem = Emblem.new(g, size, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), ZIndex = 2 })
	rays(emblem.root, Theme.gold, size)
	emblem.set(math.max(1, now - 1))
	task.delay(0.35, function() -- the number changes in front of you
		emblem.set(now)
		Kit.scale(emblem.root, 1.25, 0.08)
		task.delay(0.08, Kit.scale, emblem.root, 1, 0.35, Enum.EasingStyle.Back)
	end)
	Kit.text(g, T("ui_keeper_level", { n = now }), title, { Name = "Title", title = true, outlined = true, center = true, TextColor3 = Theme.gold, Position = UDim2.fromOffset(0, size + 2), Size = UDim2.new(1, 0, 0, title) })
	local point = Kit.group(g, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, size + title + 10), Size = UDim2.fromOffset(222, 30) })
	Icons.new(point, "points", 30, { Position = UDim2.fromOffset(0, 0) })
	Kit.text(point, T("ui_talent_point"), 20, { outlined = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 34, 0.5, 0), Size = UDim2.new(1, -34, 0, 20) })
	local scale = pop(g, 0.4, 0.32)
	return function()
		Kit.tween(scale, 0.15, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.15, g.Destroy, g)
	end
end

local function power(root: Frame, id: string): () -> ()
	local small = Screen.compact
	local layer, close = stage(root, "NewPower", Theme.ramp.purple.face)
	local pic, w = if small then 250 else 340, if small then 690 else 940
	local g = Kit.group(layer, { Name = "Card", AnchorPoint = MID, Position = UDim2.fromScale(0.5, if small then 0.5 else 0.48), Size = UDim2.fromOffset(w, pic) })
	local art = Kit.box(g, { Name = "Art", BackgroundColor3 = Theme.ink, ClipsDescendants = true, Size = UDim2.fromOffset(pic, pic), radius = 18 })
	Scene(art, id, math.floor(pic * 0.72), true)
	Kit.stroke(Kit.box(g, { Name = "Rim", BackgroundTransparency = 1, ZIndex = 6, Size = UDim2.fromOffset(pic, pic), radius = 18 }), 8)
	Kit.stroke(Kit.box(g, { Name = "Gold", BackgroundTransparency = 1, ZIndex = 7, Position = UDim2.fromOffset(-3, -3), Size = UDim2.fromOffset(pic + 6, pic + 6), radius = 20 }), 3, Theme.gold)
	local x = pic + (if small then 26 else 44)
	local text = Kit.group(g, { Name = "Text", Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 1, 0) })
	local name, line = if small then 50 else 76, if small then 19 else 25
	Kit.text(text, T("ui_new_power"), line, { outlined = true, TextColor3 = Theme.gold, Position = UDim2.fromOffset(0, if small then 6 else 14), Size = UDim2.new(1, 0, 0, line) })
	Kit.text(text, T("power_" .. id), name, { Name = "Title", title = true, outlined = true, Position = UDim2.fromOffset(0, if small then 32 else 48), Size = UDim2.new(1, 0, 0, name) })
	Kit.text(text, T("power_desc_" .. id), line, { Name = "What", wrap = true, TextColor3 = Theme.mist, Position = UDim2.fromOffset(0, if small then 94 else 142), Size = UDim2.new(1, 0, 0, if small then 68 else 90) })
	local how = Unlocks.how(text, id, if small then 21 else 27, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, if small then -28 else -34) })
	Kit.text(layer, T("ui_reveal_skip"), if small then 16 else 19, { Name = "Hint", outlined = true, center = true, TextColor3 = Theme.mist, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, if small then 0.5 else 0.48, pic / 2 + (if small then 12 else 40)), Size = UDim2.new(0.6, 0, 0, if small then 16 else 19) })
	pop(art, 0.5, 0.4)
	pop(how, 0.01, 0.55)
	return close
end

local function rank(root: Frame, now: number, lvl: number): () -> ()
	local small = Screen.compact
	local color = Emblem.COLOR[now]
	local layer, close = stage(root, "NewRank", color)
	local size, title = if small then 176 else 280, if small then 52 else 84
	local g = Kit.group(layer, { Name = "Card", AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(700, size + title + (if small then 78 else 120)) })
	local emblem = Emblem.new(g, size, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), ZIndex = 2 })
	rays(emblem.root, color:Lerp(Theme.white, 0.3), size)
	emblem.set(lvl)
	for i, shard in emblem.shards do -- the shards arrive one after another, the new one last and larger
		pop(shard, 0.01, 0.15 + i * 0.12)
	end
	pop(emblem.disc, 0.4, 0.4)
	Kit.text(g, T("ui_new_rank"), if small then 20 else 26, { outlined = true, center = true, TextColor3 = Theme.gold, Position = UDim2.fromOffset(0, size + 8), Size = UDim2.new(1, 0, 0, if small then 20 else 26) })
	Kit.text(g, T("rank_" .. now), title, { Name = "Title", title = true, outlined = true, center = true, TextColor3 = color:Lerp(Theme.white, 0.5), Position = UDim2.fromOffset(0, size + (if small then 32 else 48)), Size = UDim2.new(1, 0, 0, title) })
	Kit.text(g, T("ui_rank_look"), if small then 18 else 23, { outlined = true, center = true, TextColor3 = Theme.mist, Position = UDim2.new(0, 0, 1, if small then -16 else -14), Size = UDim2.new(1, 0, 0, if small then 18 else 23) })
	return close
end

-- Payload of the KeeperLevel cue. A level alone is a short banner; powers and ranks take the stage, one after another.
function Unlocks.level(root: Frame, p: { [string]: any })
	local big = #(p.powers or {}) > 0 or p.rankUp == true
	Moments.push({ key = "level", stay = if big then 1.5 else 1.9, least = 0.4, show = function()
		return level(root, p.level)
	end })
	for _, id in p.powers or {} do
		Moments.push({ key = "power_" .. id, stay = 6, least = 0.8, show = function()
			return power(root, id)
		end })
	end
	if p.rankUp then
		Moments.push({ key = "rank", stay = 3.6, least = 0.7, show = function()
			return rank(root, p.rank, p.level)
		end })
	end
end

Unlocks.pop = pop
return Unlocks
