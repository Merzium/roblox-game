--!strict
-- First tab of the map: the areas in the order they open, the real odds of each rarity there, and its price.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent
local Art = require(UI.Art)
local Drops = require(Shared.Config.Drops)
local Format = require(Shared.Format)
local Kit = require(UI.Kit)
local Known = require(UI.Known)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Parts = require(UI.Parts)
local Portrait = require(UI.Portrait)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local World = require(Shared.Config.World)
local T = Locale.t

local MOST = 5 -- rarities in the fullest area

return function(ctx: any)
	local scroll = Kit.scroll(ctx.body, {})
	Kit.grid(scroll, 3, if ctx.compact then 168 else 184, 10)
	local updates = {}
	local areas = { { id = "lobby", biome = "lobby", cost = 0 } }
	for _, area in World.Areas do
		table.insert(areas, area :: any)
	end
	for i, area in areas :: { any } do
		local biome = World.Biomes[area.biome]
		local card = Kit.card(scroll, { Name = "Zone_" .. area.id, LayoutOrder = i })
		local head = Kit.box(card, { BackgroundColor3 = Art.scenes[area.biome].side, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 30), radius = 9 })
		Kit.text(head, T("biome_" .. area.id), 19, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(1, -16, 0, 19) })
		local views = {}
		for k, row in Drops.odds(area.id, area.biome) do
			local id = row.species[(i - 1) % #row.species + 1] -- a different face of the same rarity in each area
			local cell = Kit.group(card, { Name = "Odds_" .. row.rarity, Position = UDim2.new((k - 1) / MOST, 6, 0, 42), Size = UDim2.new(1 / MOST, -8, 1, -42 - 72) })
			local _, view = Parts.picture(cell, id, { Size = UDim2.new(1, 0, 1, -19), radius = 8, calm = true })
			views[id] = view
			Kit.text(cell, `{row.percent}%`, 16, { Name = "Odds", center = true, TextColor3 = Parts.rarityText(row.rarity), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, -4, 1, 0), Size = UDim2.new(1, 8, 0, 16) })
		end
		local open = false
		local go: Kit.Button
		go = Kit.button(card, { Name = "Area_" .. area.id, textSize = 21, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 56), onClick = function()
			if not open then
				Request(go, "UnlockBiome", area.id)
			elseif Request(go, "Travel", area.biome) then
				Nav.close()
			end
		end })
		table.insert(updates, function()
			local owned, coins = Store.get("biomes") or {}, Store.get("coins") or 0
			open = biome == nil or owned[area.id] == true
			for id, view in views do
				Portrait.set(view, id, 1, "none", not Known(id))
			end
			if open then
				go.setColor("orange")
				go.setEnabled(true)
				go.setText(T("ui_go"))
				return
			end
			local cost = if area.after then area.cost else biome.cost
			local found, goal = (Store.get("stats") or {}).discovered or 0, if area.after then 0 else biome.discoveries
			local before = not area.after or owned[area.after] == true
			go.setColor("green")
			go.setEnabled(before and coins >= cost and found >= goal)
			go.setText(if not before then T("ui_zone_before")
				elseif found < goal then T("ui_zone_found", { n = found, goal = goal })
				else T("ui_zone_open", { coins = Format.number(cost) }))
		end)
	end
	local function refresh()
		for _, update in updates do
			update()
		end
	end
	for _, key in { "biomes", "coins", "stats", "codex" } do
		ctx.maid.add(Store.changed(key, refresh))
	end
end
