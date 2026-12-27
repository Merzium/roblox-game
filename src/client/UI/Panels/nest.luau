--!strict
-- One pedestal: the object on it (level it up, store it, lock it) or what to put there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Keeper = require(Shared.Config.Keeper)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Parts = require(UI.Parts)
local Picker = require(UI.Picker)
local Portrait = require(UI.Portrait)
local Request = require(UI.Request)
local Roster = require(UI.Roster)
local Species = require(Shared.Config.Species)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

type Object = Economy.Object
type Update = (Object) -> ()

-- Price of up to `count` levels. With `coins`, only what they pay for.
local function bundle(o: Object, count: number, coins: number?): (number, number)
	local level, total = o.level, 0
	local thrift = Keeper.talent(Store.get("talents"), "thrift")
	while level - o.level < count do
		local cost = Economy.levelCost({ species = o.species, level = level }, thrift)
		if not cost or (coins and total + cost > coins) then
			break
		end
		total += cost
		level += 1
	end
	return level - o.level, total
end

local function identity(body: Frame, o: Object, compact: boolean): Update
	local card = Kit.card(body, { Name = "Identity", Size = UDim2.new(0.36, -6, 1, 0) })
	local below = if compact then 74 else 92
	local pic, view = Parts.picture(card, o.species, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -below - 8) })
	Parts.rarity(pic, Species.byId[o.species].rarity, { Position = UDim2.fromOffset(8, 8), ZIndex = 3 })
	Parts.variant(pic, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), ZIndex = 3 })(o.mutation)
	local lock = Icons.new(pic, "lock", 32, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), ZIndex = 3 })
	Kit.text(card, T("species_" .. o.species), 34, { Name = "Name", title = true, center = true, Position = UDim2.new(0, 14, 1, -below + 6), Size = UDim2.new(1, -28, 0, 34) })
	local zone = Kit.text(card, "", 18, { Name = "Line", center = true, TextColor3 = Theme.soft, Position = UDim2.new(0, 14, 1, -below + 42), Size = UDim2.new(1, -28, 0, 18) })
	zone.Text = if o.echo then T("ui_echo") else T("biome_" .. Species.byId[o.species].zone)
	return function(now)
		Portrait.set(view, now.species, now.level, now.mutation)
		lock.Visible = now.locked
	end
end

-- What it earns now, and with one more level.
local function income(right: Frame, height: number): Update
	local g = Kit.box(right, { Name = "Income", BackgroundColor3 = Theme.navy, Size = UDim2.new(1, 0, 0, height), radius = 14, line = 3 })
	Icons.new(g, "coin", height - 22, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0) })
	local now = Kit.text(g, "", 40, { Name = "RateNow", outlined = true, TextColor3 = Theme.money, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, height, 0.5, 0), Size = UDim2.new(0.5, -height, 0, 40) })
	Icons.new(g, "arrow", 30, { Name = "Arrow", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 6, 0.5, 0), tint = Theme.mist })
	local after = Kit.text(g, "", 32, { Name = "RateNext", outlined = true, align = "right", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.new(0.5, -66, 0, 32) })
	return function(o)
		now.Text = Parts.rate(Roster.income(o))
		local up = table.clone(o)
		up.level += 1
		after.Text = if Economy.levelCost(o) then Parts.rate(Roster.income(up)) else T("ui_max");
		(g :: any).Arrow.Visible = Economy.levelCost(o) ~= nil
	end
end

local function levelBar(right: Frame, y: number): Update
	local _, setBar = Kit.bar(right, Theme.ramp.orange.face, { Name = "LevelBar", Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 28) })
	return function(o)
		local next: number? = nil -- level that changes its look
		for i = #Balance.STAGE_LEVELS, 1, -1 do
			next = if Balance.STAGE_LEVELS[i] > o.level then Balance.STAGE_LEVELS[i] else next
		end
		setBar(o.level / Balance.LEVEL_MAX, T("ui_level_of", { n = o.level, max = Balance.LEVEL_MAX }) .. (if next then " · " .. T("ui_next_look", { n = next }) else ""))
	end
end

-- The four looks; the ones to come are shadows.
local function looks(right: Frame, o: Object, y: number, height: number): Update
	local views = {}
	for i, from in Balance.STAGE_LEVELS do
		local cell = Kit.box(right, { Name = "Look" .. i, BackgroundColor3 = Theme.well, Position = UDim2.new((i - 1) / 4, if i == 1 then 0 else 4, 0, y), Size = UDim2.new(1 / 4, -6, 0, height), radius = 12 })
		views[i] = Portrait.new(cell, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(1, -8, 1, -30) })
		Kit.text(cell, T("ui_level", { n = from }), 17, { center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -6), Size = UDim2.new(1, -8, 0, 17) })
	end
	return function(now)
		for i, from in Balance.STAGE_LEVELS do
			Portrait.set(views[i], now.species, from, now.mutation, now.level < from)
		end
	end
end

local function levelUp(right: Frame, uid: string, y: number, height: number, maid: Kit.Maid): Update
	local buttons = {}
	local shown: Object? = nil
	for i, count in { 1, 5, Balance.LEVEL_MAX } do
		local b: Kit.Button
		b = Kit.button(right, { Name = "Level" .. i, color = "green", Position = UDim2.new((i - 1) / 3, if i == 1 then 0 else 4, 0, y), Size = UDim2.new(1 / 3, -8, 0, height), onClick = function()
			Request(b, "LevelUp", uid, count)
		end })
		local title = Kit.text(b.face, "", 28, { Name = "Levels", outlined = true, center = true, Position = UDim2.new(0, 6, 0, height * 0.14), Size = UDim2.new(1, -12, 0, 28) })
		local price = Kit.text(b.face, "", 22, { Name = "Price", outlined = true, center = true, TextColor3 = Theme.coin, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -height * 0.13), Size = UDim2.new(1, -12, 0, 22) })
		buttons[count] = { button = b, title = title, price = price }
	end
	local function refresh()
		local o, coins = shown, Store.get("coins") or 0
		if not o then
			return
		end
		for count, b in buttons do
			local n, cost = bundle(o, count)
			if count == Balance.LEVEL_MAX then -- "all I can pay"
				local some, sum = bundle(o, count, coins)
				if some > 0 then
					n, cost = some, sum
				else
					n, cost = bundle(o, 1)
				end
			end
			b.title.Text = if n == 0 then T("ui_max") elseif count == Balance.LEVEL_MAX then T("ui_level_all", { n = n }) else T("ui_level_up", { n = n })
			b.price.Text = if n == 0 then "" else Format.number(cost)
			b.button.setEnabled(n > 0 and coins >= cost)
		end
	end
	maid.add(Store.changed("coins", refresh))
	return function(o)
		shown = o
		refresh()
	end
end

local function footer(right: Frame, slot: number, uid: string): Update
	local g = Kit.group(right, { Name = "Footer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 58) })
	local store: Kit.Button, lock: Kit.Button
	local locked = false
	store = Kit.button(g, { Name = "ToStorage", text = T("ui_to_storage"), icon = "den", iconSize = 34, textSize = 21, color = "navy", Size = UDim2.new(0.5, -5, 1, 0), onClick = function()
		if Request(store, "Store", slot) then
			Nav.close()
		end
	end })
	lock = Kit.button(g, { Name = "Lock", icon = "lock", iconSize = 30, text = T("ui_lock"), textSize = 21, color = "navy", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, -5, 1, 0), onClick = function()
		Request(lock, "SetLocked", uid, not locked)
	end })
	return function(o)
		locked = o.locked
		lock.setText(T(if locked then "ui_unlock" else "ui_lock"))
	end
end

local function object(ctx: any, slot: number, o: Object, maid: Kit.Maid): Update
	local compact = ctx.compact
	local right = Kit.group(ctx.body, { Name = "Care", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.64, -10, 1, 0) })
	local top = if compact then 72 else 92
	local buttons = if compact then 88 else 104
	local updates = { identity(ctx.body, o, compact), income(right, top), levelBar(right, top + 12), levelUp(right, o.uid, top + 54, buttons, maid), footer(right, slot, o.uid) }
	local room = ctx.height - (top + 54 + buttons + 14) - 74
	if room > 110 then
		table.insert(updates, looks(right, o, top + 54 + buttons + 14, math.min(room, 190)))
	end
	return function(now)
		for _, update in updates do
			update(now)
		end
	end
end

local function walkingHome(ctx: any, o: Object, back: number, maid: Kit.Maid)
	local _, view = Parts.picture(ctx.body, o.species, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.4, 0, 1, -118) })
	Portrait.set(view, o.species, o.level, o.mutation)
	Kit.text(ctx.body, T("ui_away_title", { species = "species_" .. o.species }), 26, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -72), Size = UDim2.new(1, 0, 0, 26) })
	local left = Kit.text(ctx.body, "", 20, { Name = "AwayTime", center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 20) })
	maid.add(task.spawn(function()
		while true do
			left.Text = T("ui_away_time", { time = Format.time(back - workspace:GetServerTimeNow()) })
			task.wait(0.5)
		end
	end))
end

local function closed(ctx: any, slot: number)
	local honour = slot > Economy.LAND_SLOTS
	Kit.empty(ctx.body, "lock", if honour then T("ui_nest_honour", { n = slot - Economy.LAND_SLOTS }) else T("ui_nest_locked"))
	Kit.button(ctx.body, { Name = "ToUpgrades", text = T(if honour then "ui_title_rebirth" else "ui_see_upgrades"), icon = if honour then "evolve" else "land", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(300, 58), onClick = function()
		Nav.open(if honour then "rebirth" else "upgrades")
	end })
end

return {
	icon = "star",
	title = function(args)
		local uid = (Store.get("slots") or {})[tostring(args.slot or 1)]
		local o = uid and (Store.get("creatures") or {})[uid]
		return if o then T("species_" .. o.species) else T("ui_nest_title", { n = args.slot or 1 })
	end,
	build = function(ctx)
		local slot = ctx.args.slot or 1
		local mode, parts, update = "", Kit.maid(), nil :: Update?
		ctx.maid.add(parts.clean)
		local function refresh()
			local objects, slots = Store.get("creatures"), Store.get("slots")
			if not (objects and slots and Store.get("upgrades")) then
				return
			end
			local uid = slots[tostring(slot)]
			local o: Object? = uid and objects[uid]
			local away = o and (Store.get("away") or {})[o.uid]
			-- the layout only changes with the object; numbers update in place
			local now = if not Roster.open(slot) then "closed" elseif not o then "empty" elseif away then "away" .. o.uid else o.uid
			if now ~= mode then
				mode, update = now, nil
				parts.clean()
				ctx.body:ClearAllChildren()
				if now == "closed" then
					closed(ctx, slot)
				elseif not o then
					Picker(ctx.body, slot, parts, ctx.compact)
				elseif away then
					walkingHome(ctx, o, away, parts)
				else
					update = object(ctx, slot, o, parts)
				end
			end
			if update and o then
				update(o)
			end
		end
		for _, key in { "creatures", "slots", "away", "upgrades", "stats" } do
			ctx.maid.add(Store.changed(key, refresh))
		end
	end,
}
