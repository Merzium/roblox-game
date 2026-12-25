--!strict
-- Seeds for coins. Always in stock, always 5/5/5 stats, nothing random.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Format = require(Shared.Format)
local Growth = require(Shared.Logic.Growth)
local Icons = require(UI.Icons)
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

return function(ctx: any)
	local scroll = Kit.scroll(ctx.body, {})
	Kit.grid(scroll, if ctx.width > 800 then 5 else 4, 240, 10)
	local list: { Species.Species } = {}
	for _, s in Species.list do
		if s.source == "shop" then
			table.insert(list, s)
		end
	end
	table.sort(list, function(a, b)
		local pa, pb = Growth.rarityOf(a.id).seedPrice, Growth.rarityOf(b.id).seedPrice
		return if pa == pb then a.id < b.id else pa < pb
	end)
	local rows = {}
	for i, s in list do
		local rarity = Growth.rarityOf(s.id)
		local card = Kit.card(scroll, { Name = "Seed_" .. s.id, LayoutOrder = i })
		local pic, view = Parts.picture(card, s.id, { Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -124) })
		view.Position, view.Size = UDim2.fromOffset(4, 22), UDim2.new(1, -8, 1, -24)
		Portrait.set(view, s.id, 3, "base", "none")
		Parts.rarity(pic, s.rarity, { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(94, 22), ZIndex = 3 })
		Icons.new(pic, s.element, 28, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -4), ZIndex = 3 })
		Kit.text(card, T("species_" .. s.id), 21, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -90), Size = UDim2.new(1, -12, 0, 21) })
		local line = Kit.text(card, "", 16, { center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -70), Size = UDim2.new(1, -12, 0, 16) })
		local buy: Kit.Button
		local open = false
		buy = Kit.button(card, { Name = "Buy_" .. s.id, icon = "coin", iconSize = 28, text = Format.number(rarity.seedPrice), textSize = 22, color = "green", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 56), onClick = function()
			if not open then
				Nav.open("map")
			elseif Request(buy, "BuySeed", s.id, 1) then
				Nav.toast("good", T(if Roster.freeNest() then "ui_bought_seed" else "ui_bought_seed_full", { species = T("species_" .. s.id) }))
			end
		end })
		rows[s.id] = function()
			local biomes, coins = Store.get("biomes") or {}, Store.get("coins") or 0
			open = biomes[s.biome] == true
			Icons.set(buy.face:FindFirstChild("Icon") :: Frame, if open then "coin" else "lock")
			buy.setText(if open then Format.number(rarity.seedPrice) else T("ui_nav_map"))
			line.Text = if open then T("ui_adult_income", { rate = Parts.rate(rarity.income) }) else T("biome_" .. s.biome)
			buy.setColor(if open then "green" else "navy")
			buy.setEnabled(not open or coins >= rarity.seedPrice)
		end
	end
	local function refresh()
		for _, update in rows do
			update()
		end
	end
	ctx.maid.add(Store.changed("coins", refresh))
	ctx.maid.add(Store.changed("biomes", refresh))
end
