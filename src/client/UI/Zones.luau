--!strict
-- First tab of the map: the areas in the order they open, the eggs of each one with their real odds, and its price.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent
local Art = require(UI.Art)
local Eggs = require(Shared.Config.Eggs)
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

local MOST = 5 -- species in the fullest area

return function(ctx: any)
	local scroll = Kit.scroll(ctx.body, {})
	Kit.grid(scroll, 3, if ctx.compact then 168 else 184, 10)
	local updates = {}
	for i, area in World.Areas do
		local biome = World.Biomes[area.biome]
		local card = Kit.card(scroll, { Name = "Zone_" .. area.id, LayoutOrder = i })
		local head = Kit.box(card, { BackgroundColor3 = Art.scenes[area.biome].side, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 30), radius = 9 })
		Kit.text(head, T("biome_" .. area.id), 19, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(1, -16, 0, 19) })
		local views = {}
		for k, row in Eggs.byArea[area.id] do
			local cell = Kit.group(card, { Name = "Egg_" .. row.id, Position = UDim2.new((k - 1) / MOST, 6, 0, 42), Size = UDim2.new(1 / MOST, -8, 1, -42 - 72) })
			local _, view = Parts.picture(cell, row.id, { Size = UDim2.new(1, 0, 1, -19), radius = 8 })
			views[row.id] = view
			Kit.text(cell, `{row.weight}%`, 16, { Name = "Odds", center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, -4, 1, 0), Size = UDim2.new(1, 8, 0, 16) })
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
			open = owned[area.id] == true
			for id, view in views do
				Portrait.set(view, id, 1, "base", "none", not Known(id))
			end
			local cost = if area.after then area.cost else biome.cost
			local found, goal = (Store.get("stats") or {}).discovered or 0, if area.after then 0 else biome.discoveries
			local before = not area.after or owned[area.after] == true
			go.setColor(if open then "orange" else "green")
			go.setEnabled(open or (before and coins >= cost and found >= goal))
			go.setText(if open then T("ui_go")
				elseif not before then T("ui_zone_before")
				elseif found < goal then T("ui_zone_forms", { n = found, goal = goal })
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
