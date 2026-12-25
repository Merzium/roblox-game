--!strict
-- Travel: the egg areas, every world with what it takes to open it, and the islands of the players in this server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Art = require(UI.Art)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Parts = require(UI.Parts)
local Players = game:GetService("Players")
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
			elseif biome.runes then
				local n = 0
				for rune in Store.get("runes") or {} do
					n += if World.Biomes[rune] then 1 else 0
				end
				need.Text = T("ui_need_runes", { n = n, goal = biome.runes })
				go.setEnabled(false)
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
	for _, key in { "biomes", "stats", "coins", "runes" } do
		ctx.maid.add(Store.changed(key, refresh))
	end
end

local function islandOf(player: Player): Instance?
	local islands = workspace:FindFirstChild("Islands")
	return islands and islands:FindFirstChild("Island" .. tostring(player:GetAttribute("Island")))
end

local function people(ctx: any)
	local left = Kit.text(ctx.body, "", 18, { Name = "KudosLeft", TextColor3 = Theme.soft, Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 18) })
	ctx.maid.add(Store.changed("kudos", function(n)
		left.Text = T("ui_kudos_left", { n = n })
	end))
	local holder = Kit.group(ctx.body, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30) })
	local scroll = Kit.scroll(holder, {})
	Kit.list(scroll, 8)
	local empty = Kit.empty(ctx.body, "user", T("ui_alone"))
	local render = Kit.keyed(function(item)
		local player = item.player
		local card = Kit.card(scroll, { Name = "Player_" .. player.UserId, Size = UDim2.new(1, 0, 0, 72) })
		local well = Kit.box(card, { BackgroundColor3 = Theme.navyUp, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 56, 1, -16), radius = 12 })
		Icons.new(well, "user", 38, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Kit.text(card, player.DisplayName, 21, { Name = "Name", Position = UDim2.fromOffset(76, 12), Size = UDim2.new(1, -76 - 330, 0, 21) })
		local line = Kit.text(card, "", 17, { Name = "Line", TextColor3 = Theme.soft, Position = UDim2.fromOffset(76, 41), Size = UDim2.new(1, -76 - 330, 0, 17) })
		local visit: Kit.Button, kudos: Kit.Button, trade: Kit.Button
		visit = Kit.button(card, { Name = "Visit_" .. player.UserId, text = T("ui_visit"), textSize = 20, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(120, 56), onClick = function()
			if Request(visit, "Visit", player) then
				Nav.close()
			end
		end })
		kudos = Kit.button(card, { Name = "Kudos_" .. player.UserId, icon = "heart", color = "navy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -138, 0.5, 0), Size = UDim2.fromOffset(58, 56), onClick = function()
			if Request(kudos, "GiveKudos", player) then
				Nav.toast("good", T("ui_kudos_sent", { name = player.DisplayName }))
			end
		end })
		trade = Kit.button(card, { Name = "Trade_" .. player.UserId, icon = "swap", color = "navy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -206, 0.5, 0), Size = UDim2.fromOffset(58, 56), onClick = function()
			local reply = Request(trade, "TradeRequest", player)
			if reply and not (type(reply) == "table" and reply.opened) then
				Nav.toast("info", T("ui_trade_sent", { name = player.DisplayName }))
			end
		end })
		return { root = card, line = line }
	end, function(row, item)
		local island = islandOf(item.player)
		local income = island and island:GetAttribute("Income") :: number? or 0
		local hearts = island and island:GetAttribute("Kudos") :: number? or 0
		row.line.Text = T("ui_player_line", { rate = Parts.rate(income), n = Format.number(hearts) })
	end)
	-- island numbers move slowly: a refresh every 2 s is enough and needs no per-island connections
	ctx.maid.add(task.spawn(function()
		while true do
			local list = {}
			for _, p in Players:GetPlayers() do
				if p ~= Players.LocalPlayer then
					table.insert(list, { key = tostring(p.UserId), player = p })
				end
			end
			render(list)
			empty.Visible = #list == 0
			task.wait(2)
		end
	end))
end

return {
	icon = "map",
	title = function()
		return T("ui_title_map")
	end,
	tabs = function()
		return { { id = "zones", icon = "egg", label = T("ui_tab_zones") }, { id = "worlds", icon = "globe", label = T("ui_tab_worlds") }, { id = "players", icon = "user", label = T("ui_tab_players") } }
	end,
	build = function(ctx)
		if ctx.tab == "players" then
			people(ctx)
		elseif ctx.tab == "zones" then
			Zones(ctx)
		else
			worlds(ctx)
		end
	end,
}
