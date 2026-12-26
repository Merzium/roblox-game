--!strict
-- Storage: objects without a pedestal. They earn nothing here: place, lock or sell them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Dialogs = require(UI.Dialogs)
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Parts = require(UI.Parts)
local Portrait = require(UI.Portrait)
local Request = require(UI.Request)
local Roster = require(UI.Roster)
local Species = require(Shared.Config.Species)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local ASK_FROM = 3 -- rarity order from which selling asks first (variants always do)

-- Right-hand card of the selected object. Rebuilt only when the selection changes.
local function detail(host: Frame, item: any, compact: boolean): (any) -> ()
	local o: Economy.Object = item.object
	local below = if compact then 194 else 212
	local pic, view = Parts.picture(host, o.species, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -below - 8) })
	Parts.rarity(pic, Species.byId[o.species].rarity, { Position = UDim2.fromOffset(6, 6), ZIndex = 3 })
	Parts.variant(pic, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -6), ZIndex = 3 })(o.mutation)
	Kit.text(host, T("species_" .. o.species), 30, { Name = "Name", title = true, center = true, Position = UDim2.new(0, 12, 1, -below + 1), Size = UDim2.new(1, -24, 0, 30) })
	local line = Kit.text(host, "", 19, { Name = "Line", center = true, TextColor3 = Theme.good, Position = UDim2.new(0, 12, 1, -below + 40), Size = UDim2.new(1, -24, 0, 19) })
	local place: Kit.Button, lock: Kit.Button, sell: Kit.Button
	place = Kit.button(host, { Name = "PlaceNow", color = "green", textSize = 23, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -70), Size = UDim2.new(1, -20, 0, if compact then 56 else 62), onClick = function()
		local slot = Roster.freeSlot()
		if slot then
			Request(place, "Place", item.key, slot)
		else
			Nav.open("upgrades")
		end
	end })
	lock = Kit.button(host, { Name = "Lock", color = "navy", textSize = 19, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -8), Size = UDim2.new(0.5, -16, 0, 54), onClick = function()
		Request(lock, "SetLocked", item.key, not o.locked)
	end })
	sell = Kit.button(host, { Name = "Sell", icon = "coin", iconSize = 24, text = "0", color = "orange", textSize = 20, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), Size = UDim2.new(0.5, -16, 0, 54), onClick = function()
		local function go()
			Request(sell, "Sell", item.key)
		end
		if Economy.rarityOf(o.species).order < ASK_FROM and o.mutation == "none" then
			go()
			return
		end
		Dialogs.confirm({ title = T("ui_sell_title", { species = Parts.name(o) }), text = T("ui_sell_text", { coins = Format.number(Economy.sellPrice(o)) }), yes = T("ui_sell"), color = "red", onYes = go })
	end })
	return function(now)
		o = now.object
		Portrait.set(view, o.species, o.level, o.mutation)
		line.Text = `{T("ui_level", { n = o.level })} · {Parts.rate(now.income)}`
		local free = Roster.freeSlot() ~= nil
		place.setText(T(if free then "ui_place" else "ui_more_land"))
		place.setColor(if free then "green" else "orange")
		lock.setText(T(if o.locked then "ui_unlock" else "ui_lock"))
		sell.setText(Format.number(Economy.sellPrice(o)))
		sell.setEnabled(not o.locked)
	end
end

return {
	icon = "den",
	title = function()
		return T("ui_title_bag")
	end,
	build = function(ctx)
		local set = Parts.meter(ctx.body, T("ui_space"))
		local left = Kit.group(ctx.body, { Name = "List", Position = UDim2.fromOffset(0, 36), Size = UDim2.new(0.64, 0, 1, -36) })
		local scroll = Kit.scroll(left, {})
		Kit.grid(scroll, if ctx.width > 800 then 4 else 3, if ctx.compact then 144 else 164, 10)
		local host = Kit.card(ctx.body, { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 36), Size = UDim2.new(0.36, -10, 1, -36) })
		local empty = Kit.empty(ctx.body, "den", T("ui_storage_empty"))
		local toMap = Kit.button(ctx.body, { Name = "ToMap", text = T("ui_see_map"), icon = "map", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(280, 58), onClick = function()
			Nav.open("map")
		end })
		local selected: string?, shown: string?, update = nil, nil, nil :: ((any) -> ())?
		local refresh: () -> ()
		local render = Kit.keyed(function(item)
			return Roster.card(scroll, item, { select = function(key)
				selected = key
				refresh()
			end })
		end, Roster.update)
		function refresh()
			if not (Store.get("creatures") and Store.get("slots")) then
				return
			end
			local items = Roster.stored()
			local current = items[1]
			for _, item in items do
				current = if item.key == selected then item else current
			end
			if current then
				current.selected = true
				selected = current.key
			end
			render(items)
			set(#items, Roster.capacity())
			empty.Visible, toMap.root.Visible, host.Visible = current == nil, current == nil, current ~= nil
			if current and shown ~= current.key then
				shown = current.key
				for _, child in host:GetChildren() do
					if child:IsA("GuiObject") then
						child:Destroy()
					end
				end
				update = detail(host, current, ctx.compact)
			end
			if current and update then
				update(current)
			end
		end
		for _, key in { "creatures", "slots", "upgrades", "passes" } do
			ctx.maid.add(Store.changed(key, refresh))
		end
	end,
}
