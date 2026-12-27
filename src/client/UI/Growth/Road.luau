--!strict
-- What growing gives: how far the next level is, the five powers with the next one lit, and the ranks along a line.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Emblem = require(UI.Adventure.Emblem)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Keeper = require(Shared.Config.Keeper)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Scene = require(UI.Adventure.Scene)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local Unlocks = require(UI.Adventure.Unlocks)
local T = Locale.t
local MID = Vector2.new(0.5, 0.5)

return function(ctx: any)
	local small = ctx.compact
	local headH, rankH, infoH = if small then 56 else 92, if small then 82 else 128, if small then 42 else 62
	local xp = Store.get("xp") or 0
	local level, have, need = Keeper.progress(xp)

	-- where I am
	local head = Kit.card(ctx.body, { Name = "Now", Size = UDim2.new(1, 0, 0, headH) })
	Emblem.new(head, headH - 4, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0) }).set(level)
	local x, title = headH + 20, if small then 22 else 30
	Kit.text(head, T("rank_" .. Keeper.rank(level)), title, { Name = "RankName", outlined = true, TextColor3 = Theme.gold, Position = UDim2.fromOffset(x, if small then 5 else 12), Size = UDim2.new(0.5, -x, 0, title) })
	Kit.text(head, if need > 0 then T("ui_xp_left", { n = Format.number(need - have), level = level + 1 }) else T("ui_level_top"), if small then 16 else 19, { Name = "Left", align = "right", TextColor3 = Theme.soft, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, if small then 8 else 19), Size = UDim2.new(0.5, -20, 0, if small then 16 else 19) })
	local bar, setBar = Kit.bar(head, Theme.ramp.purple.face, { Position = UDim2.fromOffset(x, if small then 31 else 52), Size = UDim2.new(1, -x - 16, 0, if small then 20 else 26) })
	setBar(0, if need > 0 then `{Format.number(have)} / {Format.number(need)}` else T("ui_max"))
	local fill = (bar :: any).Fill
	fill.Visible = true
	Kit.tween(fill, 0.6, { Size = UDim2.fromScale(if need > 0 then have / need else 1, 1) }, Enum.EasingStyle.Quint)

	-- powers: the picture is the promise, tap one to see how it is used
	local nextPower: any = nil
	for _, p in Keeper.powers do
		nextPower = nextPower or (if p.level > level then p else nil)
	end
	local gap = if small then 6 else 10
	local mid = Kit.group(ctx.body, { Name = "Powers", Position = UDim2.fromOffset(0, headH + gap), Size = UDim2.new(1, 0, 1, -headH - rankH - infoH - 3 * gap) })
	local info = Kit.box(ctx.body, { Name = "Info", BackgroundColor3 = Theme.navy, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -rankH - gap), Size = UDim2.new(1, 0, 0, infoH), radius = 10 })
	local cards: { [string]: any } = {}
	local function pick(id: string)
		for other, card in cards do
			card.ring.Color = if other == id then Theme.gold else Theme.edge
			card.ring.Thickness = if other == id then 4 else 2
		end
		for _, child in info:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local size = if small then 16 else 19
		Kit.text(info, T("power_desc_" .. id), size, { Name = "What", wrap = true, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.5, -20, 1, 0) })
		Unlocks.how(info, id, size, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.5, -10, 0, math.floor(size * 2.1)) })
	end
	local n = #Keeper.powers
	for i, p in Keeper.powers do
		local own, goal = level >= p.level, p == nextPower
		local card = Kit.card(mid, { Name = "Power_" .. p.id, Position = UDim2.new((i - 1) / n, if i == 1 then 2 else 5, 0, 2), Size = UDim2.new(1 / n, -8, 1, -4) })
		local foot = if small then 46 else 62
		local art = Kit.group(card, { Name = "Art", ClipsDescendants = true, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -foot - 9) })
		Scene(art, p.id, if small then 96 else 126)
		if not own then
			Kit.box(art, { Name = "Shade", ZIndex = 8, BackgroundColor3 = Theme.ink, BackgroundTransparency = if goal then 0.62 else 0.28, Size = UDim2.fromScale(1, 1), radius = 8 })
			if not goal then
				Icons.new(art, "lock", if small then 34 else 46, { ZIndex = 9, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5) })
			end
		end
		Kit.text(card, T("power_" .. p.id), if small then 17 else 21, { Name = "Name", center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, if small then -26 else -34), Size = UDim2.new(1, -12, 0, if small then 17 else 21) })
		if own then
			Icons.new(card, "check", if small then 18 else 24, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), tint = Theme.good })
		else
			Kit.text(card, T("ui_level", { n = p.level }), if small then 16 else 19, { Name = "At", center = true, TextColor3 = if goal then Theme.coin else Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -6), Size = UDim2.new(1, -12, 0, if small then 16 else 19) })
		end
		if goal then
			local tag = Kit.box(card, { Name = "Next", ZIndex = 6, BackgroundColor3 = Theme.ramp.orange.face, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(if small then 88 else 104, if small then 24 else 28), radius = 8, line = 2.5 })
			Kit.text(tag, T("ui_next"), if small then 16 else 18, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.new(1, -10, 0, if small then 16 else 18) })
		end
		local hit = Kit.new("TextButton", { Name = "Pick_" .. p.id, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, card)
		hit.Activated:Connect(function()
			Kit.clicked:Fire()
			pick(p.id)
		end)
		cards[p.id] = { ring = card:FindFirstChildOfClass("UIStroke") }
	end
	pick((nextPower or Keeper.powers[1]).id)

	-- ranks along the line of a life
	local row = Kit.card(ctx.body, { Name = "Ranks", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, rankH) })
	local now, last = Keeper.rank(level), #Keeper.RANKS
	local size = if small then 48 else 72
	local y = if small then 31 else 50
	Kit.box(row, { Name = "Line", BackgroundColor3 = Theme.well, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5 / last, 0, 0, y), Size = UDim2.new((last - 1) / last, 0, 0, 8), radius = 4 })
	local from, to = Keeper.RANKS[now], Keeper.RANKS[now + 1]
	local share = now - 1 + (if to then (level - from) / (to - from) else 0)
	Kit.box(row, { Name = "Done", BackgroundColor3 = Theme.gold, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5 / last, 0, 0, y), Size = UDim2.new(share / last, 0, 0, 8), radius = 4 })
	for i, at in Keeper.RANKS do
		local cell = Kit.group(row, { Name = "Rank" .. i, Position = UDim2.fromScale((i - 1) / last, 0), Size = UDim2.fromScale(1 / last, 1) })
		local e = Emblem.new(cell, size, { AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0, y - 2), ZIndex = 2 })
		e.set(at)
		if i > now then -- still to come: only its outline
			Kit.box(e.disc, { Name = "Shade", ZIndex = 2, BackgroundColor3 = Theme.ink, BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), radius = size })
		end
		local text = if small then 15 else 17
		Kit.text(cell, T("rank_" .. i), text, { Name = "Name", center = true, TextColor3 = if i == now then Theme.gold elseif i < now then Theme.text else Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, if small then -7 else -12), Size = UDim2.new(1, -6, 0, text) })
	end
end
