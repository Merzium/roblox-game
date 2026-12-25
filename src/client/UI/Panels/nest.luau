--!strict
-- One nest: the Wildling in it (grow, feed, steer the evolution, evolve) or what to put there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Growth = require(Shared.Logic.Growth)
local Icons = require(UI.Icons)
local Items = require(Shared.Config.Items)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Parts = require(UI.Parts)
local Picker = require(UI.Picker)
local Portrait = require(UI.Portrait)
local Request = require(UI.Request)
local Species = require(Shared.Config.Species)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local AMOUNTS = { 1, 5, 25 }
local amount = 5 -- remembered while playing

local function resident(slot: number): Growth.Creature?
	local uid = (Store.get("slots") or {})[tostring(slot)]
	return uid and (Store.get("creatures") or {})[uid]
end

-- Left card: picture, name, what it is and what it does. update(creature)
local function identity(body: Frame, c: Growth.Creature, compact: boolean): (Growth.Creature) -> ()
	local species = Species.byId[c.species]
	local card = Kit.card(body, { Name = "Identity", Size = UDim2.new(0.34, -6, 1, 0) })
	local below = if compact then 128 else 184
	local pic, view = Parts.picture(card, c.species, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -below - 8) })
	Parts.rarity(pic, species.rarity, { Position = UDim2.fromOffset(8, 8), ZIndex = 3 })
	local name = Kit.text(card, T("species_" .. c.species), 28, { Name = "Name", Position = UDim2.new(0, 14, 1, -below + 8), Size = UDim2.new(1, -28 - 104, 0, 28) })
	name.TextXAlignment = Enum.TextXAlignment.Left
	Parts.stars(card, Parts.starCount(c.stats), 20, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 1, -below + 12) })
	local line = Kit.text(card, "", 18, { Name = "Line", TextColor3 = Theme.soft, Position = UDim2.new(0, 14, 1, -below + 42), Size = UDim2.new(1, -28, 0, 18) })
	Parts.stats(card, c.stats, { Position = UDim2.new(0, 10, 1, -below + 68), Size = UDim2.new(1, -20, 0, 46) })
	if not compact then
		Kit.text(card, Parts.ability(c.species), 17, { Name = "Ability", wrap = true, center = true, TextColor3 = Theme.soft, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.new(0, 12, 1, -58), Size = UDim2.new(1, -24, 0, 50) })
	end
	return function(now: Growth.Creature)
		Portrait.set(view, now.species, now.stage, now.form, now.mutation)
		local words = { T("stage_" .. now.stage) }
		if now.stage >= 4 then
			words[1] = T("form_" .. now.form)
		end
		if now.mutation ~= "none" then
			table.insert(words, T("mutation_" .. now.mutation))
		end
		table.insert(words, Parts.rate(Economy.creatureIncome(now)))
		line.Text = table.concat(words, "  ·  ")
	end
end

local function growthRow(right: Frame, compact: boolean): (Growth.Creature) -> ()
	local g = Kit.group(right, { Name = "Growth", Size = UDim2.new(1, 0, 0, 48) })
	local title = Kit.text(g, "", 20, { Position = UDim2.fromOffset(2, 0), Size = UDim2.new(0.55, 0, 0, 20) })
	local eta = Kit.text(g, "", 17, { align = "right", TextColor3 = Theme.soft, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.new(0.45, -4, 0, 17) })
	local _, setBar = Kit.bar(g, Theme.ramp.green.face, { Position = UDim2.fromOffset(0, if compact then 0 else 25), Size = UDim2.new(1, 0, 0, if compact then 26 else 22) })
	title.Visible, eta.Visible = not compact, not compact -- a phone writes both on the bar
	return function(c)
		local need = Growth.needed(c.species, c.stage)
		if need then
			title.Text = `{T("stage_" .. c.stage)} → {T("stage_" .. (c.stage + 1))}`
			setBar(c.growth / need, `{if compact then title.Text .. "  ·  " else ""}{Format.number(c.growth)} / {Format.number(need)}`)
			local all = {}
			for _, uid in Store.get("slots") or {} do
				table.insert(all, (Store.get("creatures") or {})[uid])
			end
			eta.Text = T("ui_eta", { time = Format.time((need - c.growth) / Growth.passivePerSecond(c, Economy.bonuses(all).growth)) })
		else
			title.Text = T(if c.stage == 3 then "ui_ready_evolve" else "ui_fully_grown")
			setBar(1, if compact then title.Text else nil)
			eta.Text = ""
		end
	end
end

local function feeding(right: Frame, slot: number, y: number, compact: boolean, maid: Kit.Maid)
	local tileH = if compact then 84 else 128
	local g = Kit.group(right, { Name = "Feeding", Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, tileH + 62) })
	Kit.text(g, T("ui_feed"), 20, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(2, if compact then 28 else 24), Size = UDim2.new(0.5, 0, 0, 20) })
	local pick: { [number]: Kit.Button } = {}
	for i, n in AMOUNTS do
		pick[n] = Kit.button(g, { Name = "Amount" .. n, text = "x" .. n, textSize = 20, color = if n == amount then "orange" else "navy", radius = 12, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -(3 - i) * 72, 0, 0), Size = UDim2.fromOffset(62, if compact then 54 else 46), onClick = function()
			amount = n
			for m, b in pick do
				b.setColor(if m == n then "orange" else "navy")
			end
		end })
	end
	local foods = {}
	for _, item in Items.list do
		if item.kind == "food" then
			table.insert(foods, item)
		end
	end
	local counts = {}
	for i, item in foods do
		local b: Kit.Button
		b = Kit.button(g, { Name = "Feed_" .. item.id, color = "cream", radius = 12, Position = UDim2.new((i - 1) / #foods, 1, 0, if compact then 62 else 54), Size = UDim2.new(1 / #foods, if compact then -6 else -8, 0, tileH), onClick = function()
			local have = (Store.get("items") or {})[item.id] or 0
			if have > 0 then
				Request(b, "Feed", slot, item.id, math.min(amount, have))
			end
		end })
		Icons.new(b.face, item.id, if compact then 36 else 58, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 8 else 12) })
		Icons.new(b.face, item.element :: string, 20, { Position = UDim2.fromOffset(3, 3) })
		local count = Kit.text(b.face, "", 20, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -6), Size = UDim2.new(1, -8, 0, 20) })
		counts[item.id] = { button = b, label = count }
	end
	maid.add(Store.changed("items", function(items)
		for id, row in counts do
			local n = items[id] or 0
			row.label.Text = Format.number(n)
			row.label.TextColor3 = if n > 0 then Theme.text else Theme.white
			row.button.setEnabled(n > 0)
		end
	end))
end

local function footer(right: Frame, slot: number, c: Growth.Creature, compact: boolean, maid: Kit.Maid)
	local g = Kit.group(right, { Name = "Footer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 58) })
	local store: Kit.Button
	local evolving = c.stage == 3 -- the costs need the room, so the den button keeps only its icon
	store = Kit.button(g, { Name = "ToDen", text = if evolving then nil else T("ui_to_den"), icon = "den", iconSize = 34, textSize = 20, color = "navy", Size = if evolving then UDim2.new(0, 58, 1, 0) else UDim2.new(0.45, 0, 1, 0), onClick = function()
		if Request(store, "Store", slot) then
			Nav.close()
		end
	end })
	if not evolving then
		return
	end
	local coins, materials = Growth.evolveCost(c.species)
	local costW = if compact then 290 else 344 -- coins and up to three materials
	local _, affordable = Parts.costs(g, coins, materials, { Name = "CostsRight", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 68, 0.5, -2), Size = UDim2.fromOffset(costW, 34) })
	local evolve: Kit.Button
	evolve = Kit.button(g, { Name = "Evolve", text = T("ui_evolve"), icon = if compact then nil else "evolve", color = "green", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1, -76 - costW, 1, 0), onClick = function()
		Request(evolve, "Evolve", slot)
	end })
	local function refresh()
		evolve.setEnabled(affordable())
	end
	maid.add(Store.changed("items", refresh))
	maid.add(Store.changed("coins", refresh))
end

local function living(ctx: any, slot: number, c: Growth.Creature, maid: Kit.Maid): (Growth.Creature) -> ()
	local compact = ctx.compact
	local updates = { identity(ctx.body, c, compact) }
	local right = Kit.group(ctx.body, { Name = "Care", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.66, -10, 1, 0) })
	table.insert(updates, growthRow(right, compact))
	local _, setDiet = Parts.diet(right, { Name = "Diet", Position = UDim2.fromOffset(0, if compact then 32 else 72) })
	table.insert(updates, setDiet)
	if c.stage < 4 then
		feeding(right, slot, if compact then 128 else 196, compact, maid)
		if not compact then
			Kit.text(right, T("ui_diet_hint"), 18, { Name = "Hint", wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(2, 392), Size = UDim2.new(1, -4, 0, 60) })
		end
	else
		Kit.text(right, T("ui_evolved_hint"), 18, { Name = "Hint", wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(2, if compact then 140 else 196), Size = UDim2.new(1, -4, 0, 76) })
	end
	footer(right, slot, c, compact, maid)
	return function(now)
		for _, update in updates do
			update(now)
		end
	end
end

local function walkingHome(ctx: any, c: Growth.Creature, back: number, maid: Kit.Maid)
	local pic, view = Parts.picture(ctx.body, c.species, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.4, 0, 1, -118) })
	pic.BackgroundColor3 = Theme.well
	Portrait.set(view, c.species, c.stage, c.form, c.mutation)
	Kit.text(ctx.body, T("ui_away_title", { species = T("species_" .. c.species) }), 26, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -72), Size = UDim2.new(1, 0, 0, 26) })
	local left = Kit.text(ctx.body, "", 20, { Name = "AwayTime", center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 20) })
	maid.add(task.spawn(function()
		while true do
			left.Text = T("ui_away_time", { time = Format.time(back - workspace:GetServerTimeNow()) })
			task.wait(0.5)
		end
	end))
end

local function lockedNest(ctx: any)
	Kit.empty(ctx.body, "lock", T("ui_nest_locked"))
	Kit.button(ctx.body, { Name = "ToUpgrades", text = T("ui_see_upgrades"), icon = "tree", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(300, 58), onClick = function()
		Nav.open("upgrades")
	end })
end

return {
	icon = "nest",
	title = function(args)
		return T("ui_nest_title", { n = args.slot or 1 })
	end,
	build = function(ctx)
		local slot = ctx.args.slot or 1
		local mode, parts, update = "", Kit.maid(), nil :: ((Growth.Creature) -> ())?
		ctx.maid.add(parts.clean)
		local function refresh()
			if not (Store.get("creatures") and Store.get("slots") and Store.get("upgrades")) then
				return
			end
			local c = resident(slot)
			local away = c and (Store.get("away") or {})[c.uid]
			local locked = slot > Economy.upgradeValue("slots", Store.get("upgrades").slots or 0)
			-- the layout only changes with the resident and its stage; numbers update in place
			local now = if locked then "locked" elseif not c then "empty" elseif away then "away" .. c.uid else `{c.uid}|{math.max(c.stage, 2)}`
			if now ~= mode then
				mode, update = now, nil
				parts.clean()
				ctx.body:ClearAllChildren()
				if locked then
					lockedNest(ctx)
				elseif not c then
					Picker(ctx.body, slot, parts, ctx.compact)
				elseif away then
					walkingHome(ctx, c, away, parts)
				else
					update = living(ctx, slot, c, parts)
				end
			end
			if update and c then
				update(c)
			end
		end
		for _, key in { "creatures", "slots", "away", "upgrades" } do
			ctx.maid.add(Store.changed(key, refresh))
		end
	end,
}
