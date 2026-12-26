--!strict
-- Map tab with the other sanctuaries of this server: their best entity, whether it can be stolen now, and visit, kudos, trade.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Parts = require(UI.Parts)
local Portrait = require(UI.Portrait)
local Request = require(UI.Request)
local Species = require(Shared.Config.Species)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local function islandOf(player: Player): Instance?
	local islands = workspace:FindFirstChild("Islands")
	return islands and islands:FindFirstChild("Island" .. tostring(player:GetAttribute("Island")))
end

-- What stands on the pedestals of a plot is public: the best earner there right now.
local function best(island: Instance?): any
	local top, most = nil, 0
	local slots = island and island:FindFirstChild("Slots")
	for _, anchor in if slots then slots:GetChildren() else {} do
		local species = anchor:GetAttribute("Species") :: string?
		if species and Species.byId[species] and anchor:GetAttribute("Status") == "home" then
			local o: any = { species = species, level = anchor:GetAttribute("Level") or 1, mutation = anchor:GetAttribute("Mutation") or "none", echo = anchor:GetAttribute("Echo") == true }
			local income = Economy.objectIncome(o)
			if income > most then
				top, most = o, income
			end
		end
	end
	return top
end

local function row(scroll: Frame, item: any, compact: boolean): any
	local player: Player = item.player
	local buttons = if compact then 250 else 344
	local card = Kit.card(scroll, { Name = "Player_" .. player.UserId, Size = UDim2.new(1, 0, 0, 96) })
	local bed = Kit.box(card, { Name = "Best", BackgroundColor3 = Theme.well, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 80, 1, -16), radius = 8 })
	local view = Portrait.new(bed, { Size = UDim2.fromScale(1, 1) })
	Kit.text(card, player.DisplayName, 21, { Name = "Name", Position = UDim2.fromOffset(100, 10), Size = UDim2.new(1, -100 - buttons, 0, 21) })
	local prize = Kit.text(card, "", 17, { Name = "Prize", Position = UDim2.fromOffset(100, 39), Size = UDim2.new(1, -100 - buttons, 0, 17) })
	local line = Kit.text(card, "", 16, { Name = "Line", TextColor3 = Theme.soft, Position = UDim2.fromOffset(100, 66), Size = UDim2.new(1, -100 - buttons, 0, 16) })
	local state = Kit.box(card, { Name = "State", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(if compact then 100 else 194, 24), radius = 6, line = 1.5 })
	local stateText = Kit.text(state, "", 15, { center = true, outlined = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, 15) })
	local visit: Kit.Button, kudos: Kit.Button, trade: Kit.Button
	visit = Kit.button(card, { Name = "Visit_" .. player.UserId, text = T("ui_visit"), textSize = 20, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -7), Size = UDim2.fromOffset(if compact then 100 else 194, 54), onClick = function()
		if Request(visit, "Visit", player) then
			Nav.close()
		end
	end })
	kudos = Kit.button(card, { Name = "Kudos_" .. player.UserId, icon = "heart", color = "navy", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, if compact then -116 else -212, 1, -7), Size = UDim2.fromOffset(56, 54), onClick = function()
		if Request(kudos, "GiveKudos", player) then
			Nav.toast("good", T("ui_kudos_sent", { name = player.DisplayName }))
		end
	end })
	trade = Kit.button(card, { Name = "Trade_" .. player.UserId, icon = "swap", color = "navy", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, if compact then -178 else -274, 1, -7), Size = UDim2.fromOffset(56, 54), onClick = function()
		local reply = Request(trade, "TradeRequest", player)
		if reply and not (type(reply) == "table" and reply.opened) then
			Nav.toast("info", T("ui_trade_sent", { name = player.DisplayName }))
		end
	end })
	return { root = card, bed = bed, view = view, prize = prize, line = line, state = state, stateText = stateText, visit = visit }
end

local function update(r: any, item: any)
	local player: Player, island = item.player, islandOf(item.player)
	local top = best(island)
	r.view.Visible = top ~= nil
	if top then
		local rarity = Economy.rarityOf(top.species)
		Portrait.set(r.view, top.species, top.level, top.mutation)
		r.bed.BackgroundColor3 = rarity.deep:Lerp(rarity.color, 0.35)
		r.prize.TextColor3 = Parts.rarityText(rarity.id)
	end
	r.prize.Text = if top then Parts.name(top) else T("ui_raid_nothing")
	r.line.Text = T("ui_player_line", { rate = Parts.rate(island and island:GetAttribute("Income") :: number? or 0), n = Format.number(island and island:GetAttribute("Kudos") :: number? or 0) })
	local left = (island and island:GetAttribute("ShieldUntil") :: number? or 0) - workspace:GetServerTimeNow()
	local beginner = player:GetAttribute("Protected") == true
	local open = top ~= nil and not beginner and left <= 0 and Players.LocalPlayer:GetAttribute("Protected") ~= true
	r.stateText.Text = if beginner then T("ui_protected") elseif left > 0 then `{T("ui_shield_ready")} {Format.time(left)}` elseif open then T("ui_raid_open") else T("ui_raid_closed")
	r.state.BackgroundColor3 = if beginner or left > 0 then Theme.ramp.blue.lip elseif open then Theme.ramp.red.lip else Theme.ramp.grey.lip
	r.visit.setText(T(if open then "ui_raid_go" else "ui_visit"))
	r.visit.setColor(if open then "red" else "orange")
end

return function(ctx: any)
	Kit.text(ctx.body, T("ui_raid_note"), 17, { Name = "Note", wrap = true, TextYAlignment = Enum.TextYAlignment.Center, TextColor3 = Theme.soft, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -196, 0, 44) })
	local left = Kit.text(ctx.body, "", 16, { Name = "KudosLeft", align = "right", TextColor3 = Theme.soft, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 13), Size = UDim2.fromOffset(176, 16) })
	ctx.maid.add(Store.changed("kudos", function(n)
		left.Text = T("ui_kudos_left", { n = n })
	end))
	local holder = Kit.group(ctx.body, { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50) })
	local scroll = Kit.scroll(holder, {})
	Kit.list(scroll, 8)
	local empty = Kit.empty(ctx.body, "user", T("ui_alone"))
	local render = Kit.keyed(function(item)
		return row(scroll :: any, item, ctx.compact)
	end, update)
	-- plots change slowly: a refresh every second is enough and needs no connections per island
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
			task.wait(1)
		end
	end))
end
