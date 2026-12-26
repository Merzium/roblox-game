--!strict
-- Rebirth: what starts over, what stays, and what the next one gives for good. Never needed to keep playing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Balance = require(Shared.Config.Balance)
local Cosmetics = require(Shared.Config.Cosmetics)
local Dialogs = require(UI.Dialogs)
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
local World = require(Shared.Config.World)
local T = Locale.t

type Row = { icon: string, text: string }

-- Everything rebirth number n gives.
local function gains(n: number): { Row }
	local out: { Row } = {
		{ icon = "coin", text = T("ui_rebirth_income", { from = 1 + (n - 1) * Balance.REBIRTH_INCOME, to = 1 + n * Balance.REBIRTH_INCOME }) },
		{ icon = "gem", text = T("ui_rebirth_gems", { n = Balance.REBIRTH_GEMS }) },
	}
	if n <= Economy.HONOUR_SLOTS then
		table.insert(out, { icon = "pedestal", text = T("ui_rebirth_pedestal") })
	end
	for id, biome in World.Biomes do
		if biome.rebirths == n then
			table.insert(out, { icon = "globe", text = T("ui_rebirth_world", { zone = "biome_" .. id }) })
		end
	end
	for _, u in Upgrades.list do
		if u.rebirth == n then
			table.insert(out, { icon = "crystal", text = T("ui_rebirth_upgrade", { upgrade = "upgrade_" .. u.id }) })
		end
	end
	for _, c in Cosmetics.list do
		if c.rebirth == n then
			table.insert(out, { icon = "crown", text = T("cosmetic_" .. c.id) })
		end
	end
	return out
end

local function column(parent: Frame, i: number, title: string, color: Color3, rows: { Row }, height: number, compact: boolean)
	local card = Kit.card(parent, { Name = "Column" .. i, Position = UDim2.new((i - 1) / 3, if i == 1 then 0 else 4, 0, 0), Size = UDim2.new(1 / 3, -8, 0, height) })
	local head = Kit.box(card, { BackgroundColor3 = color, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, if compact then 30 else 38), radius = 10 })
	Kit.text(head, title, if compact then 19 else 22, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(1, -16, 0, if compact then 19 else 22) })
	local list = Kit.group(card, { Position = UDim2.fromOffset(10, if compact then 42 else 56), Size = UDim2.new(1, -18, 1, -50) })
	local step = if compact then 28 else 48
	for k, row in rows do
		Icons.new(list, row.icon, if compact then 24 else 36, { Position = UDim2.fromOffset(0, (k - 1) * step) })
		Kit.text(list, row.text, if compact then 16 else 19, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(if compact then 30 else 46, (k - 1) * step + (if compact then 12 else 18)), Size = UDim2.new(1, if compact then -30 else -46, 0, if compact then 16 else 19) })
	end
end

return {
	icon = "evolve",
	title = function()
		return T("ui_title_rebirth")
	end,
	build = function(ctx: any)
		local done = -1
		local parts = Kit.maid()
		ctx.maid.add(parts.clean)
		local function draw(rebirths: number)
			parts.clean()
			ctx.body:ClearAllChildren()
			local cost = Economy.rebirthCost(rebirths)
			if not cost then
				Kit.empty(ctx.body, "evolve", T("ui_rebirth_last", { n = rebirths }))
				return
			end
			local height = ctx.height - 132
			column(ctx.body, 1, T("ui_rebirth_resets"), Theme.ramp.red.face, {
				{ icon = "coin", text = T("ui_rebirth_r1") }, { icon = "crystal", text = T("ui_rebirth_r2") }, { icon = "land", text = T("ui_rebirth_r3") }, { icon = "tree", text = T("ui_rebirth_r4") },
			}, height, ctx.compact)
			column(ctx.body, 2, T("ui_rebirth_keeps"), Theme.ramp.blue.face, {
				{ icon = "pedestal", text = T("ui_rebirth_k1") }, { icon = "book", text = T("ui_rebirth_k2") }, { icon = "map", text = T("ui_rebirth_k3") }, { icon = "gem", text = T("ui_rebirth_k4") },
			}, height, ctx.compact)
			column(ctx.body, 3, T("ui_rebirth_gives"), Theme.ramp.green.face, gains(rebirths + 1), height, ctx.compact)
			local _, setBar = Kit.bar(ctx.body, Theme.ramp.purple.face, { Name = "Progress", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -72), Size = UDim2.new(1, 0, 0, 30) })
			local go: Kit.Button
			go = Kit.button(ctx.body, { Name = "DoRebirth", icon = "evolve", iconSize = 38, text = T("ui_rebirth_go"), textSize = 28, color = "purple", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(380, 62), onClick = function()
				Dialogs.confirm({ title = T("ui_rebirth_ask"), text = T("ui_rebirth_text", { n = 1 + (rebirths + 1) * Balance.REBIRTH_INCOME }), yes = T("ui_rebirth_go"), color = "purple", onYes = function()
					if Request(go, "Rebirth") then
						Nav.close()
					end
				end })
			end })
			parts.add(Store.changed("coins", function(coins)
				setBar(coins / cost, `{Format.number(math.min(coins, cost))} / {Format.number(cost)}`)
				go.setEnabled(coins >= cost)
			end))
		end
		ctx.maid.add(Store.changed("stats", function(stats)
			if stats.rebirths ~= done then
				done = stats.rebirths
				draw(done)
			end
		end))
	end,
}
