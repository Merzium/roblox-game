--!strict
-- Trails, auras, arrivals, island themes and decor. Looks only. Pick on the left, preview and wear on the right.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Art = require(UI.Art)
local Cosmetics = require(Shared.Config.Cosmetics)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local function mine(): any
	return Store.get("cosmetics") or { owned = {}, decor = {} }
end
local function owns(c: any): boolean
	return mine().owned[c.id] == true or (c.rebirth ~= nil and ((Store.get("stats") or {}).rebirths or 0) >= c.rebirth) or (c.pass ~= nil and (Store.get("passes") or {})[c.pass] == true)
end
local function wearing(c: any): boolean
	if c.kind ~= "decor" then
		return mine()[c.kind] == c.id
	end
	for _, id in mine().decor do
		if id == c.id then
			return true
		end
	end
	return false
end

-- Six decor spots: tap to put this prop there, tap again to take it away.
local function spots(host: Frame, c: any, maid: Kit.Maid)
	Kit.text(host, T("ui_decor_spots"), 18, { center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -136), Size = UDim2.new(1, -20, 0, 18) })
	local buttons = {}
	for i = 1, Cosmetics.DECOR_SPOTS do
		local b: Kit.Button
		b = Kit.button(host, { Name = "Spot" .. i, text = tostring(i), textSize = 22, color = "navy", radius = 12, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) % 3 / 3, 10 - (i - 1) % 3 * 4, 1, if i <= 3 then -72 else -10), Size = UDim2.new(1 / 3, -12, 0, 54), onClick = function()
			Request(b, "PlaceDecor", i, if mine().decor[tostring(i)] == c.id then "" else c.id)
		end })
		buttons[i] = b
	end
	maid.add(Store.changed("cosmetics", function(state)
		for i, b in buttons do
			local id = state.decor[tostring(i)]
			b.setColor(if id == c.id then "green" elseif id then "blue" else "navy")
		end
	end))
end

local function detail(host: Frame, c: any, maid: Kit.Maid, compact: boolean)
	local owned = owns(c)
	local below = if c.kind == "decor" and owned then 200 else 128
	local px = if compact then 150 else 290
	local art = Kit.group(host, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -below - 8), ClipsDescendants = true })
	Art.cosmetic(art, c, if below > 150 then px * 0.8 else px)
	Kit.text(host, T("cosmetic_" .. c.id), 24, { Name = "Name", center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -below + 32), Size = UDim2.new(1, -20, 0, 24) })
	if owned and c.kind == "decor" then
		spots(host, c, maid)
		return
	end
	Kit.text(host, T("ui_kind_" .. c.kind), 17, { center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -74), Size = UDim2.new(1, -20, 0, 17) })
	local on = wearing(c)
	local button: Kit.Button
	button = Kit.button(host, {
		Name = "CosmeticAction", textSize = 22, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, 56),
		icon = if owned then nil elseif c.gems then "gem" elseif c.rebirth then "evolve" else "basket",
		text = if owned then T(if on then "ui_take_off" else "ui_wear") elseif c.gems then tostring(c.gems) elseif c.rebirth then T("ui_with_rebirth", { n = c.rebirth }) else T("pass_" .. c.pass),
		color = if owned then (if on then "navy" else "green") elseif c.gems then "orange" else "navy",
		onClick = function()
			if owned then
				Request(button, "EquipCosmetic", c.id, not on)
			elseif c.gems then
				Request(button, "BuyCosmetic", c.id)
			else
				Nav.open(if c.rebirth then "rebirth" else "robux")
			end
		end,
	})
	if not owned and c.gems then
		maid.add(Store.changed("gems", function(gems)
			button.setEnabled(gems >= c.gems)
		end))
	end
end

return function(ctx: any)
	local left = Kit.group(ctx.body, { Name = "List", Size = UDim2.new(0.64, 0, 1, 0) })
	local scroll = Kit.scroll(left, {})
	local cardH = if ctx.compact then 124 else 142
	Kit.grid(scroll, if ctx.width > 800 then 4 else 3, cardH, 10)
	local host = Kit.card(ctx.body, { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.36, -10, 1, 0) })
	local rows, selected, inner = {}, Cosmetics.list[1], Kit.maid()
	ctx.maid.add(inner.clean)
	local shown = ""
	local function refresh()
		for id, row in rows do
			local c = Cosmetics.byId[id]
			row.ring.Color = if c == selected then Theme.ramp.orange.face else Theme.edge
			row.ring.Thickness = if c == selected then 4 else 2
			row.mark.Visible = owns(c)
			Icons.set(row.icon, if wearing(c) then "check" else "bag")
			row.mark.BackgroundColor3 = if wearing(c) then Theme.ramp.green.face else Theme.navyUp
		end
		local key = `{selected.id}|{owns(selected)}|{selected.kind ~= "decor" and wearing(selected)}`
		if key ~= shown then
			shown = key
			inner.clean()
			for _, child in host:GetChildren() do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			detail(host, selected, inner, ctx.compact)
		end
	end
	local arts = {}
	for i, c in Cosmetics.list do
		local card = Kit.card(scroll, { Name = "Card_" .. c.id, LayoutOrder = i })
		local art = Kit.group(card, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -38), ClipsDescendants = true })
		arts[i] = art
		Kit.text(card, T("cosmetic_" .. c.id), 17, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -8), Size = UDim2.new(1, -6, 0, 17) })
		local mark = Kit.box(card, { ZIndex = 5, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(26, 26), radius = 13, line = 2 })
		local icon = Icons.new(mark, "check", 18, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		local hit = Kit.new("TextButton", { Name = "Pick_" .. c.id, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, card)
		hit.Activated:Connect(function()
			Kit.clicked:Fire()
			selected = c
			refresh()
		end)
		rows[c.id] = { ring = card:FindFirstChildOfClass("UIStroke"), mark = mark, icon = icon }
	end
	refresh()
	-- the drawings are thousands of small frames: two cards per frame keeps phones smooth
	task.spawn(function()
		for i, c in Cosmetics.list do
			if not scroll.Parent then
				return
			end
			Art.cosmetic(arts[i], c, cardH - 48)
			if i % 2 == 0 then
				task.wait()
			end
		end
	end)
	ctx.maid.add(Store.changed("cosmetics", refresh))
	ctx.maid.add(Store.changed("passes", refresh))
end
