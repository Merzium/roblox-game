--!strict
-- Market: food and materials back into coins. Selling every material asks first, evolutions need them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Dialogs = require(UI.Dialogs)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Items = require(Shared.Config.Items)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local SOME = 5
local MAX_CALL = 999 -- Net: count is 1..999

local function sellable(id: string): number
	return ((Store.get("items") or {})[id] or 0) - ((Store.get("gifted") or {})[id] or 0) -- bought with Robux: not for sale
end

return function(ctx: any)
	local scroll = Kit.scroll(ctx.body, {})
	Kit.grid(scroll, 2, 82, 10)
	local empty = Kit.empty(ctx.body, "tag", T("ui_nothing_to_sell"))
	local iconW = if ctx.compact then 52 else 66
	local render = Kit.keyed(function(row)
		local item = Items.byId[row.key]
		local card = Kit.card(scroll, { Name = "Sell_" .. item.id })
		local well = Kit.box(card, { BackgroundColor3 = item.color:Lerp(Theme.white, 0.72), Position = UDim2.fromOffset(7, 7), Size = UDim2.new(0, iconW, 1, -14), radius = 10 })
		Icons.new(well, item.id, if ctx.compact then 42 else 48, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Kit.text(card, T("item_" .. item.id), 20, { Position = UDim2.fromOffset(iconW + 14, 14), Size = UDim2.new(1, -iconW - 14 - 163, 0, 20) })
		local line = Kit.text(card, "", 17, { Name = "Line", TextColor3 = Theme.soft, Position = UDim2.fromOffset(iconW + 14, 44), Size = UDim2.new(1, -iconW - 14 - 163, 0, 17) })
		local some: Kit.Button, all: Kit.Button
		some = Kit.button(card, { Name = "SellSome_" .. item.id, text = "x" .. SOME, textSize = 20, color = "navy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -97, 0.5, 0), Size = UDim2.fromOffset(58, 58), onClick = function()
			Request(some, "SellItem", item.id, math.min(SOME, sellable(item.id)))
		end })
		local function sellAll()
			Request(all, "SellItem", item.id, math.min(sellable(item.id), MAX_CALL))
		end
		all = Kit.button(card, { Name = "SellAll_" .. item.id, text = T("ui_all"), textSize = 20, color = "orange", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(80, 58), onClick = function()
			if item.kind == "food" then
				sellAll()
				return
			end
			local n = sellable(item.id)
			Dialogs.confirm({ title = T("ui_sell_title", { item = T("item_" .. item.id) }), text = T("ui_sell_text", { n = n, coins = Format.number(n * item.sell) }), yes = T("ui_sell"), color = "orange", onYes = sellAll })
		end })
		return { root = card, line = line }
	end, function(row, data)
		row.line.Text = T("ui_sell_line", { n = Format.number(data.count), price = Items.byId[data.key].sell })
	end)
	local function refresh()
		local rows = {}
		for _, item in Items.list do
			local n = sellable(item.id)
			if n > 0 then
				table.insert(rows, { key = item.id, count = n })
			end
		end
		render(rows)
		empty.Visible = #rows == 0
	end
	for _, key in { "items", "gifted" } do
		ctx.maid.add(Store.changed(key, refresh))
	end
end
