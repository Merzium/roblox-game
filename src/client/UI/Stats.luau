--!strict
-- Rankings tab about me: where every coin per second comes from, and what I have done so far.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Parts = require(UI.Parts)
local Roster = require(UI.Roster)
local Secrets = require(Shared.Config.Secrets)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local LIFE = {
	{ "lifetimeCoins", "coin" }, { "picked", "basket" }, { "discovered", "book" }, { "rares", "crystal" }, { "stolen", "glove" }, { "defended", "shield" },
	{ "leveled", "evolve" }, { "eventPoints", "eclipse" }, { "kudosReceived", "heart" }, { "trades", "swap" }, { "rebirths", "crown" }, { "playtime", "clock" },
}

local function hours(seconds: number): string
	return if seconds < 3600 then `{seconds // 60} min` else `{seconds // 3600} h {seconds % 3600 // 60} min`
end

return function(ctx: any)
	local compact = ctx.compact
	local left = Kit.card(ctx.body, { Name = "Income", Size = UDim2.new(0.42, -6, 1, 0) })
	Kit.text(left, T("ui_stats_income"), 18, { center = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 18) })
	local total = Kit.text(left, "", if compact then 34 else 48, { Name = "Total", center = true, TextColor3 = Theme.money, Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -20, 0, if compact then 34 else 48) })
	local top = if compact then 78 else 104
	local rows: { [string]: any } = {}
	for i, r in { { "base", "eye" }, { "resonance", "eclipse" }, { "tree", "tree" }, { "sets", "book" }, { "rebirth", "evolve" }, { "other", "star" } } do
		local row = Kit.box(left, { Name = "Row_" .. r[1], BackgroundColor3 = Theme.navy, Position = UDim2.new(0, 10, (i - 1) / 6, top - (i - 1) * (top + 8) / 6), Size = UDim2.new(1, -20, 1 / 6, -(top + 8) / 6 - 5), radius = 6 })
		Icons.new(row, r[2], if compact then 26 else 34, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), tint = Theme.gold })
		Kit.text(row, T("ui_stats_" .. r[1]), if compact then 16 else 18, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, if compact then 40 else 52, 0.5, 0), Size = UDim2.new(1, if compact then -130 else -160, 0, if compact then 16 else 18) })
		rows[r[1]] = Kit.text(row, "", 20, { Name = "Value", align = "right", TextColor3 = Theme.good, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(if compact then 80 else 96, 20) })
	end
	local function income()
		local level, working, now = Store.get("upgrades") or {}, Roster.working(), Store.get("income") or 0
		local boosts = { tree = 0, prism = level.prism or 0, rebirths = 0, sets = 0, friend = false, event = 1, yield = 0, memories = 0 }
		local with = Economy.plotIncome(working, boosts)
		local base = 0
		for _, o in working do
			base += Economy.objectIncome(o, boosts.prism)
		end
		local tree = Economy.upgradeValue("tree", level.tree or 0)
		local sets = 1 + Economy.sets(Store.get("codex") or {}) * Balance.SET_BONUS + Economy.memories(Store.get("fragments") or {}) * Secrets.FRAGMENT_BONUS
		local rebirth = 1 + ((Store.get("stats") or {}).rebirths or 0) * Balance.REBIRTH_INCOME
		total.Text = Parts.rate(now)
		rows.base.Text = Parts.rate(base)
		local known = with * tree * sets * rebirth
		local factors: { [string]: number } = { resonance = if base > 0 then with / base else 1, tree = tree, sets = sets, rebirth = rebirth, other = if known > 0 then math.max(1, now / known) else 1 } -- other: friends, events and talents
		for key, factor in factors do
			rows[key].Text = string.format("x%.2f", factor)
			rows[key].TextColor3 = if factor > 1.004 then Theme.good else Theme.soft
		end
	end
	for _, key in { "income", "creatures", "slots", "upgrades", "codex", "stats", "fragments" } do
		ctx.maid.add(Store.changed(key, income))
	end

	local right = Kit.group(ctx.body, { Name = "Life", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.58, -4, 1, 0) })
	local values = {}
	for i, l in LIFE do
		local col, line = (i - 1) % 3, (i - 1) // 3
		local tile = Kit.card(right, { Name = "Life_" .. l[1], Position = UDim2.new(col / 3, 4, line / 4, if line == 0 then 0 else 4), Size = UDim2.new(1 / 3, -8, 1 / 4, -8) })
		Icons.new(tile, l[2], if compact then 30 else 44, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, if compact then -8 else -12) })
		values[l[1]] = Kit.text(tile, "", if compact then 20 else 26, { Name = "Value", align = "right", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, if compact then -8 else -12), Size = UDim2.new(1, if compact then -56 else -74, 0, if compact then 20 else 26) })
		Kit.text(tile, T("ui_life_" .. l[1]), 15, { center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, if compact then -5 else -12), Size = UDim2.new(1, -12, 0, 15) })
	end
	ctx.maid.add(Store.changed("stats", function(stats)
		for id, label in values do
			label.Text = if id == "playtime" then hours(stats[id] or 0) else Format.number(stats[id] or 0)
		end
	end))
end
