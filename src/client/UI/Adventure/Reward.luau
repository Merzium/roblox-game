--!strict
-- A chest opened, a memory found: a small card pops with its drawing, counts what it gives, and sends it to the counters.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Count = require(UI.Count)
local Flights = require(UI.Flights)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Moments = require(script.Parent.Moments)
local Screen = require(UI.Screen)
local Secrets = require(Shared.Config.Secrets)
local Theme = require(UI.Theme)
local Types = require(script.Parent.types)
local T = Locale.t

local MID = Vector2.new(0.5, 0.5)

local function show(root: Frame, r: Types.Reward): () -> ()
	local small = Screen.compact
	local px = if small then 92 else 124
	local memory = r.kind == "memory"
	local whole = memory and r.found ~= nil and r.found == r.total
	local parts: { { any } } = {}
	for _, p in { { "coin", r.coins, Theme.coin }, { "gem", r.gems, Theme.gem }, { "points", r.xp, Theme.money } } :: { any } do
		if (p[2] or 0) > 0 then
			table.insert(parts, p)
		end
	end
	local g = Kit.group(root, { Name = "Reward", ZIndex = 41, AnchorPoint = MID, Position = UDim2.fromScale(0.5, if small then 0.43 else 0.37), Size = UDim2.fromOffset(if small then 440 else 560, px + (if small then 92 else 118)) })
	local pop = Kit.new("UIScale", { Scale = 0.3 }, g)
	Kit.tween(pop, 0.34, { Scale = 1 }, Enum.EasingStyle.Back)
	local icon = Icons.new(g, if memory then "memory" elseif r.kind == "chest" then "chest_" .. (r.id or "old") elseif r.kind == "gift" then "gift" else "check", px, { AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0, px / 2) })
	if not Kit.still() then -- it shakes once, as if something wanted out
		icon.Rotation = -10
		Kit.tween(icon, 0.6, { Rotation = 0 }, Enum.EasingStyle.Elastic)
	end
	local title = if small then 28 else 38
	Kit.text(g, if memory then T(if whole then "ui_memory_all" else "ui_memory", { zone = "biome_" .. (r.id or "lobby") }) elseif r.kind == "chest" then T("chest_" .. (r.id or "old")) else T("ui_done"), title, { Name = "Title", title = true, outlined = true, center = true, TextColor3 = Theme.gold, Position = UDim2.fromOffset(0, px + 2), Size = UDim2.new(1, 0, 0, title) })
	local y, size = px + title + 12, if small then 26 else 34
	if memory and r.total then
		local total, dot = r.total :: number, if small then 18 else 22
		for i = 1, total do
			local spot = Kit.box(g, { Name = "Dot", AnchorPoint = MID, BackgroundColor3 = if i <= (r.found or 0) then Theme.gold else Theme.well, Position = UDim2.new(0.5, (i - (total + 1) / 2) * (dot + 8), 0, y + 6), Size = UDim2.fromOffset(dot, dot), Rotation = 45, radius = 4, line = 3 })
			if i == r.found then
				Kit.scale(spot, 0.1, 0)
				task.delay(0.35, Kit.scale, spot, 1, 0.4, Enum.EasingStyle.Back)
			end
		end
		y += dot + 8
		if whole then
			Kit.text(g, T("ui_memory_bonus", { n = Secrets.FRAGMENT_BONUS * 100 }), if small then 18 else 22, { Name = "Bonus", outlined = true, center = true, TextColor3 = Theme.money, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, if small then 18 else 22) })
			parts = {}
		end
	end
	local wide = if small then 122 else 156
	for i, p in parts do
		local cell = Kit.group(g, { Name = p[1], Position = UDim2.new(0.5, (i - 1 - #parts / 2) * wide, 0, y), Size = UDim2.fromOffset(wide - 8, size + 8) })
		local pic = Icons.new(cell, p[1], size + 6, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
		local label = Kit.text(cell, "0", size, { Name = "Amount", outlined = true, TextColor3 = p[3], AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, size + 20, 0.5, 0), Size = UDim2.new(1, -size - 20, 0, size) })
		task.spawn(Count, label, 0, p[2], function(n: number)
			return "+" .. Format.number(n)
		end, 0.6)
		task.delay(0.75, Flights.go, pic, p[1], p[2])
	end
	return function()
		Kit.tween(pop, 0.14, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.14, g.Destroy, g)
	end
end

return function(root: Frame, r: Types.Reward)
	Moments.push({ stay = if r.kind == "memory" then 2.6 else 1.9, least = 0.5, show = function()
		return show(root, r)
	end })
end
