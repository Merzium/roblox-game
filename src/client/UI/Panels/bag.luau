--!strict
-- Everything you carry: food and materials, eggs, and the Wildlings resting in the den.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Dialogs = require(UI.Dialogs)
local Economy = require(Shared.Logic.Economy)
local Eggs = require(Shared.Config.Eggs)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Items = require(Shared.Config.Items)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Parts = require(UI.Parts)
local Portrait = require(UI.Portrait)
local Products = require(Shared.Config.Products)
local Request = require(UI.Request)
local Roster = require(UI.Roster)
local Species = require(Shared.Config.Species)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local RELEASE_SECONDS = 30 -- same as the server pays; the dialog only shows it

local function itemsTab(ctx: any)
	local set = Parts.meter(ctx.body, T("ui_backpack"))
	local holder = Kit.group(ctx.body, { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36) })
	local scroll = Kit.scroll(holder, {})
	Kit.grid(scroll, if ctx.width > 800 then 6 else 4, if ctx.compact then 148 else math.clamp((ctx.height - 36 - 24) / 2, 172, 250), 10)
	local rows = {}
	for i, item in Items.list do
		local card = Kit.card(scroll, { Name = "Item_" .. item.id, LayoutOrder = i })
		local well = Kit.box(card, { BackgroundColor3 = item.color:Lerp(Theme.white, 0.72), Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -62), radius = 10 })
		Icons.new(well, item.id, if ctx.compact then 54 else 68, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		local count = Kit.text(well, "", 24, { Name = "Count", outlined = true, align = "right", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -4), Size = UDim2.new(1, -14, 0, 24), ZIndex = 3 })
		if item.element then
			Icons.new(well, item.element, 24, { Position = UDim2.fromOffset(4, 4) })
		end
		Kit.text(card, T("item_" .. item.id), 18, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -28), Size = UDim2.new(1, -12, 0, 18) })
		Kit.text(card, if item.growth then T("ui_growth", { n = item.growth }) else T("ui_material"), 16, { center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -8), Size = UDim2.new(1, -12, 0, 16) })
		rows[item.id] = { count = count, well = well }
	end
	local function refresh()
		local items, cap = Store.get("items"), Store.get("capacity")
		if items and cap then
			set(Economy.itemCount(items), cap)
			for id, row in rows do
				local n = items[id] or 0
				row.count.Text = Format.number(n)
				row.well.BackgroundTransparency = if n > 0 then 0 else 0.6
			end
		end
	end
	ctx.maid.add(Store.changed("items", refresh))
	ctx.maid.add(Store.changed("capacity", refresh))
end

-- Right-hand card of the selected egg or Wildling. Rebuilt only when the selection changes.
local function detail(host: Frame, item: any, compact: boolean): (any) -> ()
	local below = if compact then 214 else 254
	local pic, view = Parts.picture(host, item.species, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -below - 8) })
	Parts.rarity(pic, Species.byId[item.species].rarity, { Position = UDim2.fromOffset(6, 6), ZIndex = 3 })
	Kit.text(host, T("species_" .. item.species), 25, { Name = "Name", Position = UDim2.new(0, 12, 1, -below + 6), Size = UDim2.new(1, -24 - 96, 0, 25) })
	Parts.stars(host, item.stars, 18, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 1, -below + 9) })
	Parts.stats(host, item.stats, { Position = UDim2.new(0, 10, 1, -below + 36), Size = UDim2.new(1, -20, 0, 44) })
	if not compact then
		Kit.text(host, Parts.ability(item.species), 16, { wrap = true, center = true, TextColor3 = Theme.soft, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.new(0, 10, 1, -170), Size = UDim2.new(1, -20, 0, 40) })
	end
	local place: Kit.Button
	place = Kit.button(host, { Name = "PlaceNow", color = "green", textSize = 22, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, if item.seed then -10 else -72), Size = UDim2.new(1, -20, 0, 56), onClick = function()
		local slot = Roster.freeNest()
		if slot then
			Request(place, if item.seed then "Plant" else "Place", item.key, slot)
		end
	end })
	local price = Eggs.price(item.species)
	if item.seed and price then
		place.root.Size = UDim2.new(0.56, -14, 0, 56)
		local sell: Kit.Button
		sell = Kit.button(host, { Name = "SellEgg", icon = "coin", iconSize = 26, text = Format.number(price), color = "navy", textSize = 20, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.new(0.44, -14, 0, 56), onClick = function()
			Request(sell, "SellEgg", item.key)
		end })
	end
	local lock: Kit.Button?, free: Kit.Button? = nil, nil
	local locked = false
	if not item.seed then
		lock = Kit.button(host, { Name = "Lock", color = "navy", textSize = 19, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -8), Size = UDim2.new(0.5, -16, 0, 54), onClick = function()
			Request(lock, "SetLocked", item.key, not locked)
		end })
		free = Kit.button(host, { Name = "Release", text = T("ui_release"), color = "red", textSize = 19, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), Size = UDim2.new(0.5, -16, 0, 54), onClick = function()
			local c = item.creature
			local coins = math.max(1, math.floor(Economy.creatureIncome(c) * RELEASE_SECONDS))
			Dialogs.confirm({
				title = T("ui_release_title", { species = T("species_" .. c.species) }), text = T("ui_release_text", { coins = Format.number(coins) }),
				yes = T("ui_release"), color = "red",
				onYes = function()
					Request(free, "Release", item.key)
				end,
			})
		end })
	end
	return function(now)
		local c = now.creature
		item = now
		if c then
			Portrait.set(view, c.species, c.stage, c.form, c.mutation)
		else
			Portrait.set(view, now.species, 1, "base", "none")
		end
		local slot = Roster.freeNest()
		place.setEnabled(slot ~= nil)
		place.setText(if slot then T(if now.seed then "ui_plant" else "ui_place") else T("ui_nests_full"))
		if lock and free then
			locked = now.locked
			lock.setText(T(if locked then "ui_unlock" else "ui_lock"))
			free.setEnabled(not locked)
		end
	end
end

local function rosterTab(ctx: any, list: () -> { any }, capacity: (() -> number)?, icon: string, emptyText: string)
	local top = if capacity then 36 else 0
	local set = if capacity then Parts.meter(ctx.body, T("ui_den")) else nil
	local left = Kit.group(ctx.body, { Name = "List", Position = UDim2.fromOffset(0, top), Size = UDim2.new(0.64, 0, 1, -top) })
	local scroll = Kit.scroll(left, {})
	Kit.grid(scroll, if ctx.width > 800 then 4 else 3, if ctx.compact then 144 else 164, 10)
	local host = Kit.card(ctx.body, { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, top), Size = UDim2.new(0.36, -10, 1, -top) })
	local empty = Kit.empty(ctx.body, icon, emptyText)
	local toMap = Kit.button(ctx.body, { Name = "ToMap", text = T("ui_see_eggs"), icon = "egg", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(280, 58), onClick = function()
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
		if not (Store.get("seeds") and Store.get("creatures") and Store.get("slots")) then
			return
		end
		local items = list()
		local current = items[1]
		for _, item in items do
			current = if item.key == selected then item else current
		end
		if current then
			current.selected = true
			selected = current.key
		end
		render(items)
		if set and capacity then
			set(#items, capacity())
		end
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
	for _, key in { "seeds", "creatures", "slots", "upgrades" } do
		ctx.maid.add(Store.changed(key, refresh))
	end
end

local function denCapacity(): number
	local passes = Store.get("passes") or {}
	return Economy.upgradeValue("den", (Store.get("upgrades") or {}).den or 0) + (if passes.vip then Products.VIP_DEN else 0) + (if passes.den then Products.DEN_PASS else 0)
end

return {
	icon = "bag",
	title = function()
		return T("ui_title_bag")
	end,
	tabs = function()
		return { { id = "items", icon = "berry", label = T("ui_tab_items") }, { id = "seeds", icon = "egg", label = T("ui_tab_seeds") }, { id = "den", icon = "den", label = T("ui_den") } }
	end,
	build = function(ctx)
		if ctx.tab == "seeds" then
			rosterTab(ctx, Roster.seeds, nil, "egg", T("ui_no_seeds"))
		elseif ctx.tab == "den" then
			rosterTab(ctx, Roster.den, denCapacity, "den", T("ui_den_empty"))
		else
			itemsTab(ctx)
		end
	end,
}
