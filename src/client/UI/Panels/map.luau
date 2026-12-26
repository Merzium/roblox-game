--!strict
-- Travel: the areas and their odds, every world with what it takes to open it, and the plots of the players in this server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Art = require(UI.Art)
local Format = require(Shared.Format)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Raid = require(UI.Raid)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local World = require(Shared.Config.World)
local Zones = require(UI.Zones)
local T = Locale.t

local function worlds(ctx: any)
	local scroll = Kit.scroll(ctx.body, {})
	local h = if ctx.compact then 214 else 258
	Kit.grid(scroll, if ctx.width > 800 then 4 else 3, h, 10)
	local ids = { "home", "lobby", table.unpack(World.BiomeOrder) }
	local updates = {}
	for i, id in ids do
		local biome = World.Biomes[id]
		local card = Kit.card(scroll, { Name = "World_" .. id, LayoutOrder = i })
		local art = Kit.group(card, { Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -140), ClipsDescendants = true })
		Art.island(art, Art.scenes[id], h - 150)
		Kit.text(card, T("biome_" .. id), 20, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -108), Size = UDim2.new(1, -12, 0, 20) })
		local need = Kit.text(card, "", 16, { Name = "Need", wrap = true, center = true, TextColor3 = Theme.soft, TextYAlignment = Enum.TextYAlignment.Center, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -66), Size = UDim2.new(1, -16, 0, 40) })
		local open = false
		local go: Kit.Button
		go = Kit.button(card, { Name = "Go_" .. id, text = T("ui_go"), textSize = 21, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 56), onClick = function()
			if open then
				if Request(go, "Travel", id) then
					Nav.close()
				end
			elseif biome.rebirths then
				Nav.open("rebirth")
			else
				Request(go, "UnlockBiome", id)
			end
		end })
		table.insert(updates, function()
			local stats, coins = Store.get("stats") or {}, Store.get("coins") or 0
			open = biome == nil or (Store.get("biomes") or {})[id] == true
			go.setText(T(if open then "ui_go" else "ui_open"))
			go.setColor(if open then "orange" else "green")
			if open then
				need.Text = T("ui_world_" .. id)
				go.setEnabled(true)
			elseif biome.rebirths then
				need.Text = T("ui_need_rebirth")
				go.setText(T("ui_see"))
				go.setColor("purple")
				go.setEnabled(true)
			else
				local found = stats.discovered or 0
				need.Text = T("ui_need", { coins = Format.number(biome.cost), n = math.min(found, biome.discoveries), goal = biome.discoveries })
				go.setEnabled(found >= biome.discoveries and coins >= biome.cost)
			end
		end)
	end
	local function refresh()
		for _, update in updates do
			update()
		end
	end
	for _, key in { "biomes", "stats", "coins" } do
		ctx.maid.add(Store.changed(key, refresh))
	end
end

return {
	icon = "map",
	title = function()
		return T("ui_title_map")
	end,
	tabs = function()
		return { { id = "zones", icon = "pin", label = T("ui_tab_zones") }, { id = "worlds", icon = "globe", label = T("ui_tab_worlds") }, { id = "players", icon = "glove", label = T("ui_tab_players") } }
	end,
	build = function(ctx)
		if ctx.tab == "players" then
			Raid(ctx)
		elseif ctx.tab == "zones" then
			Zones(ctx)
		else
			worlds(ctx)
		end
	end,
}
