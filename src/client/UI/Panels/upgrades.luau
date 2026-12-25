--!strict
-- Island upgrades: level, what it does now and after the next level, and its price.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local Upgrades = require(Shared.Config.Upgrades)
local T = Locale.t

local ICON = { slots = "nest", tree = "tree", backpack = "bag", gloves = "glove", den = "den", shield = "shield", alarm = "bell", collector = "collector", feeder = "feeder" }

local function effect(id: string, level: number): string
	local v = Economy.upgradeValue(id, level)
	if id == "tree" or id == "gloves" then
		return string.format("x%.2f", v)
	elseif id == "shield" then
		return `{v} s`
	elseif id == "alarm" then
		return `+{v} s`
	elseif id == "collector" then
		return T(if v > 0 then "ui_yes" else "ui_no")
	end
	return tostring(v)
end

return {
	icon = "tree",
	title = function()
		return T("ui_title_upgrades")
	end,
	build = function(ctx)
		local scroll = Kit.scroll(ctx.body, {})
		Kit.grid(scroll, 2, 112, 10)
		local rows = {}
		for i, u in Upgrades.list do
			local card = Kit.card(scroll, { Name = "Upgrade_" .. u.id, LayoutOrder = i })
			local well = Kit.box(card, { BackgroundColor3 = Theme.well, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 76, 1, -16), radius = 12 })
			Icons.new(well, ICON[u.id], 58, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -9) })
			local level = Kit.text(well, "", 17, { Name = "Level", center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -4), Size = UDim2.new(1, -8, 0, 17) })
			Kit.text(card, T("upgrade_" .. u.id), 21, { Position = UDim2.fromOffset(94, 12), Size = UDim2.new(1, -94 - 150, 0, 21) })
			Kit.text(card, T("upgrade_desc_" .. u.id), 16, { wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(94, 36), Size = UDim2.new(1, -94 - 148, 0, 48) })
			local now = Kit.text(card, "", 19, { Name = "Effect", TextColor3 = Theme.good, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 94, 1, -9), Size = UDim2.new(1, -94 - 150, 0, 19) })
			local buy: Kit.Button
			buy = Kit.button(card, { Name = "Buy_" .. u.id, icon = "coin", iconSize = 28, text = "0", textSize = 22, color = "green", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(132, 62), onClick = function()
				Request(buy, "BuyUpgrade", u.id)
			end })
			rows[u.id] = function(levels: any, coins: number)
				local l = levels[u.id] or 0
				local cost = Economy.upgradeCost(u.id, l)
				level.Text = `{l}/{u.max}`
				now.Text = if cost then `{effect(u.id, l)} → {effect(u.id, l + 1)}` else effect(u.id, l)
				buy.setText(if cost then Format.number(cost) else T("ui_max"));
				(buy.face:FindFirstChild("Icon") :: Frame).Visible = cost ~= nil
				buy.setEnabled(cost ~= nil and coins >= cost)
			end
		end
		local function refresh()
			for _, update in rows do
				update(Store.get("upgrades") or {}, Store.get("coins") or 0)
			end
		end
		ctx.maid.add(Store.changed("upgrades", refresh))
		ctx.maid.add(Store.changed("coins", refresh))
	end,
}
