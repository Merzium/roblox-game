--!strict
-- Plot upgrades in five trees: land, capacity, production, defence and style. Only what coins buy (style: gems).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local Upgrades = require(Shared.Config.Upgrades)
local T = Locale.t

local TAB_ICON = { land = "land", capacity = "den", production = "coin", defence = "shield", style = "brush" }
local ICON = { hands = "glove", den = "den", tree = "tree", purse = "bag", collector = "collector", prism = "crystal", shield = "shield", alarm = "bell", fence = "fence" }
local LAND_ICON = { "home", "tree", "fountain", "crystal", "crown" } -- first land, then the four that are added

local function effect(id: string, level: number): string
	local v = Economy.upgradeValue(id, level)
	if id == "tree" or id == "purse" or id == "prism" then
		return string.format("x%.2f", v)
	elseif id == "shield" then
		return `{v} s`
	elseif id == "alarm" then
		return `+{v} s`
	elseif id == "fence" then
		return `-{math.floor(v * 100 + 0.5)}%`
	elseif id == "collector" then
		return T(if v > 0 then "ui_yes" else "ui_no")
	end
	return tostring(v)
end

local function rebirths(): number
	return (Store.get("stats") or {}).rebirths or 0
end

-- Every update(levels, coins) runs again when one of the two changes.
local function live(ctx: any, updates: { (any, number) -> () })
	local function refresh()
		for _, update in updates do
			update(Store.get("upgrades") or {}, Store.get("coins") or 0)
		end
	end
	for _, key in { "upgrades", "coins", "stats" } do
		ctx.maid.add(Store.changed(key, refresh))
	end
end

-- The plot as a row of pieces: mine in colour, the next one with its price, the rest still asleep.
local function land(ctx: any)
	local updates = {}
	local rows = 2
	local holder = Kit.group(ctx.body, { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4) })
	local function cell(i: number, icon: string, title: string, slots: number): (Frame, Frame)
		local col, row = (i - 1) % 3, (i - 1) // 3
		local card = Kit.card(holder, { Name = "Land_" .. i, Position = UDim2.new(col / 3, if col == 0 then 0 else 4, row / rows, if row == 0 then 0 else 4), Size = UDim2.new(1 / 3, -8, 1 / rows, -8) })
		local well = Kit.box(card, { Name = "Well", Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -102), radius = 10 })
		Icons.new(well, icon, if ctx.compact then 44 else 84, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Kit.text(card, title, 20, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -72), Size = UDim2.new(1, -12, 0, 20) })
		local count = Kit.box(well, { BackgroundColor3 = Theme.navy, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromOffset(62, 26), radius = 13 })
		Icons.new(count, "pedestal", 22, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0) })
		Kit.text(count, "+" .. slots, 18, { Name = "Slots", outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 28, 0.5, 0), Size = UDim2.new(1, -32, 0, 18) })
		return card, well
	end
	local row = Upgrades.byId.land
	for i, icon in LAND_ICON do
		local level = i - 1 -- land level that owns it
		local card, well = cell(i, icon, T("ui_land_" .. i), if level == 0 then row.value else row.step)
		local buy: Kit.Button
		buy = Kit.button(card, { Name = if level == 0 then "Mine" else "BuyLand" .. level, icon = "coin", iconSize = 28, text = "0", textSize = 22, color = "green", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 56), onClick = function()
			Request(buy, "BuyUpgrade", "land")
		end })
		table.insert(updates, function(levels, coins)
			local have = levels.land or 0
			local mine, next = have >= level, have == level - 1
			local cost = Economy.upgradeCost("land", math.max(level - 1, 0)) :: number
			well.BackgroundColor3 = if mine then Theme.mine elseif next then Theme.next else Theme.well;
			(buy.face:FindFirstChild("Icon") :: Frame).Visible = not mine
			buy.setText(if mine then T("ui_yours") else Format.number(cost))
			buy.setEnabled(next and coins >= cost)
		end)
	end
	local card, well = cell(#LAND_ICON + 1, "evolve", T("ui_land_honour"), Economy.HONOUR_SLOTS)
	well.BackgroundColor3 = Theme.honour
	Kit.button(card, { Name = "ToRebirth", text = T("ui_title_rebirth"), textSize = 22, color = "purple", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 56), onClick = function()
		Nav.open("rebirth")
	end })
	live(ctx, updates)
end

local function tree(ctx: any)
	local scroll = Kit.scroll(ctx.body, {})
	local lines = if ctx.compact then 58 else 38 -- narrow cards need a third line
	Kit.grid(scroll, 2, 84 + lines, 10)
	local bed, side = if ctx.compact then 58 else 76, if ctx.compact then 128 else 148
	local updates = {}
	for i, u in Upgrades.list do
		if u.kind ~= ctx.tab then
			continue
		end
		local card = Kit.card(scroll, { Name = "Upgrade_" .. u.id, LayoutOrder = i })
		local well = Kit.box(card, { BackgroundColor3 = Theme.well, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, bed, 1, -36), radius = 12 })
		Icons.new(well, ICON[u.id], bed - 18, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Kit.text(card, T("upgrade_" .. u.id), 21, { Position = UDim2.fromOffset(bed + 18, 10), Size = UDim2.new(1, -bed - 18 - side, 0, 21) })
		Kit.text(card, T("upgrade_desc_" .. u.id), 16, { wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(bed + 18, 33), Size = UDim2.new(1, -bed - 18 - side, 0, lines) })
		local now = Kit.text(card, "", 19, { Name = "Effect", TextColor3 = Theme.good, Position = UDim2.fromOffset(bed + 18, 35 + lines), Size = UDim2.new(1, -bed - 18 - side, 0, 19) })
		local _, setBar = Kit.bar(card, Theme.ramp.orange.face, { Name = "Level", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -6), Size = UDim2.new(1, -16, 0, 18) })
		local buy: Kit.Button
		buy = Kit.button(card, { Name = "Buy_" .. u.id, icon = "coin", iconSize = 28, text = "0", textSize = 22, color = "green", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 16), Size = UDim2.fromOffset(side - 18, 64), onClick = function()
			Request(buy, "BuyUpgrade", u.id)
		end })
		table.insert(updates, function(levels, coins)
			local l = levels[u.id] or 0
			local cost = Economy.upgradeCost(u.id, l)
			local asleep = rebirths() < (u.rebirth or 0)
			setBar(l / u.max, `{l} / {u.max}`)
			now.Text = if cost then `{effect(u.id, l)} → {effect(u.id, l + 1)}` else effect(u.id, l)
			buy.setText(if asleep then T("ui_with_rebirth", { n = u.rebirth }) elseif cost then Format.number(cost) else T("ui_max"));
			(buy.face:FindFirstChild("Icon") :: Frame).Visible = cost ~= nil and not asleep
			buy.setEnabled(cost ~= nil and coins >= cost and not asleep)
		end)
	end
	if ctx.tab == "production" then -- the biggest multiplier of all has its own panel
		local card = Kit.card(scroll, { Name = "Rebirth", LayoutOrder = 100 })
		local well = Kit.box(card, { BackgroundColor3 = Theme.honour, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, bed, 1, -36), radius = 12 })
		Icons.new(well, "evolve", bed - 18, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Kit.text(card, T("ui_title_rebirth"), 21, { Position = UDim2.fromOffset(bed + 18, 10), Size = UDim2.new(1, -bed - 18 - side, 0, 21) })
		Kit.text(card, T("ui_rebirth_short"), 16, { wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(bed + 18, 33), Size = UDim2.new(1, -bed - 18 - side, 0, 54) })
		local _, setBar = Kit.bar(card, Theme.ramp.purple.face, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -6), Size = UDim2.new(1, -16, 0, 18) })
		Kit.button(card, { Name = "ToRebirth", text = T("ui_see"), textSize = 22, color = "purple", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 16), Size = UDim2.fromOffset(side - 18, 64), onClick = function()
			Nav.open("rebirth")
		end })
		table.insert(updates, function(_, coins)
			local cost = Economy.rebirthCost(rebirths())
			setBar(if cost then coins / cost else 1, if cost then `{Format.number(math.min(coins, cost))} / {Format.number(cost)}` else T("ui_max"))
		end)
	end
	live(ctx, updates)
end

return {
	icon = "land",
	title = function()
		return T("ui_title_upgrades")
	end,
	tabs = function()
		local tabs = {}
		for _, kind in { "land", "capacity", "production", "defence", "style" } do
			table.insert(tabs, { id = kind, icon = TAB_ICON[kind], label = T("ui_tree_" .. kind) })
		end
		return tabs
	end,
	build = function(ctx)
		if ctx.tab == "style" then
			(require(UI.Shop.cosmetics) :: any)(ctx)
		elseif ctx.tab == "land" then
			land(ctx)
		else
			tree(ctx)
		end
	end,
}
