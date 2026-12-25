--!strict
-- Fills an empty nest: every seed and every Wildling of the den, one tap away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Kit = require(script.Parent.Kit)
local Locale = require(Shared.Locale)
local Nav = require(script.Parent.Nav)
local Roster = require(script.Parent.Roster)
local Store = require(script.Parent.Parent.Store)
local T = Locale.t

return function(body: Frame, slot: number, maid: Kit.Maid, compact: boolean)
	local scroll = Kit.scroll(body, {})
	Kit.grid(scroll, if compact then 4 else 5, 216, 10)
	local empty = Kit.empty(body, "seed", T("ui_nothing_to_place"))
	local shop = Kit.button(body, { Name = "ToShop", text = T("ui_see_seeds"), icon = "cart", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(280, 58), onClick = function()
		Nav.open("seeds")
	end })
	local render = Kit.keyed(function(item)
		return Roster.card(scroll, item, {
			text = T(if item.seed then "ui_plant" else "ui_place"), color = "green", action = if item.seed then "Plant" else "Place",
			args = function()
				return item.key, slot
			end,
		})
	end, Roster.update)
	local function refresh()
		if Store.get("seeds") and Store.get("creatures") and Store.get("slots") then
			local items = Roster.seeds()
			for _, c in Roster.den() do
				table.insert(items, c)
			end
			render(items)
			empty.Visible, shop.root.Visible = #items == 0, #items == 0
		end
	end
	for _, key in { "seeds", "creatures", "slots" } do
		maid.add(Store.changed(key, refresh))
	end
end
