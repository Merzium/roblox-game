--!strict
-- The collection: every object and variant, where each one appears with its odds, the bonus of each full set, and the memories.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Art = require(UI.Art)
local Balance = require(Shared.Config.Balance)
local Drops = require(Shared.Config.Drops)
local Economy = require(Shared.Logic.Economy)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Known = require(UI.Known)
local Memories = require(UI.Growth.Memories)
local Locale = require(Shared.Locale)
local Mutations = require(Shared.Config.Mutations)
local Origins = require(Shared.Config.Origins)
local Parts = require(UI.Parts)
local Portrait = require(UI.Portrait)
local Resonance = require(UI.Resonance)
local Species = require(Shared.Config.Species)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local World = require(Shared.Config.World)
local T = Locale.t

-- 0.0525 -> "0.053"
local function percent(n: number): string
	return tostring(if n >= 1 then math.floor(n * 10 + 0.5) / 10 else tonumber(string.format("%.2g", n)) :: any)
end

-- Area where an object is most likely, with its share of everything that appears there.
local function howTo(s: any): string
	if s.event then
		return T("ui_how_event", { event = "event_" .. s.event })
	end
	local areas = { { "lobby", "lobby" }, { "secret", "secret" } }
	for _, a in World.Areas do
		table.insert(areas, { a.id, a.biome })
	end
	local best, odds = "lobby", 0
	for _, a in areas do
		for _, row in Drops.odds(a[1], a[2]) do
			if table.find(row.species, s.id) and row.percent / #row.species > odds then
				best, odds = a[1], row.percent / #row.species
			end
		end
	end
	return T("ui_how_drop", { zone = "biome_" .. best, n = percent(odds) })
end

local function detail(host: Frame, s: any, compact: boolean)
	local codex = Store.get("codex") or {}
	local seen = Known(s.id)
	local below = if compact then 230 else 292
	local pic, view = Parts.picture(host, s.id, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -below) })
	Parts.rarity(pic, s.rarity, { Position = UDim2.fromOffset(6, 6), ZIndex = 3 })
	local setVariant = Parts.variant(pic, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -6), ZIndex = 3 })
	local y = -below + 14
	Kit.text(host, if seen then T("species_" .. s.id) else T("ui_unknown"), 30, { Name = "Name", title = true, center = true, Position = UDim2.new(0, 10, 1, y - 2), Size = UDim2.new(1, -20, 0, 30) })
	local rate = Kit.text(host, "", 19, { Name = "Rate", center = true, TextColor3 = Theme.good, Position = UDim2.new(0, 10, 1, y + 30), Size = UDim2.new(1, -20, 0, 19) })
	local origin = Origins.byId[s.origin]
	local tag = Kit.box(pic, { Name = "Origin", BackgroundColor3 = origin.color:Lerp(Theme.ink, 0.72), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(if compact then 84 else 100, 25), radius = 6, line = 2, lineColor = origin.color, ZIndex = 3 })
	Kit.text(tag, T("origin_" .. s.origin), 15, { center = true, TextColor3 = origin.color:Lerp(Theme.white, 0.35), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.new(1, -10, 0, 15) })
	if seen and not compact then
		Kit.text(host, T("lore_" .. s.id), 16, { Name = "Lore", wrap = true, center = true, TextColor3 = Theme.text, Position = UDim2.new(0, 12, 1, y + 56), Size = UDim2.new(1, -24, 0, 58) })
	end
	Kit.text(host, howTo(s), 15, { Name = "HowTo", wrap = true, center = true, TextColor3 = Theme.soft, Position = UDim2.new(0, 10, 1, y + (if compact then 53 elseif seen then 116 else 72)), Size = UDim2.new(1, -20, 0, 36) })
	-- plain and the six variants: green ones are found, tap to see one
	local grid = Kit.group(host, { Name = "Variants", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -6), Size = UDim2.new(1, -16, 0, if compact then 122 else 112) })
	local buttons: { [string]: Kit.Button } = {}
	local function show(variant: string)
		Portrait.set(view, s.id, 1, variant, codex[`{s.id}:{variant}`] ~= true)
		setVariant(variant)
		rate.Text = Parts.rate(Economy.objectIncome({ species = s.id, level = 1, mutation = variant }))
		for id, b in buttons do
			b.root.Size = UDim2.new(b.root.Size.X.Scale, b.root.Size.X.Offset, 0.5, if id == variant then -2 else -6)
		end
	end
	for i, m in Mutations.list do
		local row, col = (i - 1) // 4, (i - 1) % 4
		local n = if row == 0 then 4 else 3
		local has = codex[`{s.id}:{m.id}`] == true
		local b = Kit.button(grid, { Name = "Variant_" .. m.id, color = if has then "green" else "navy", radius = 10, Position = UDim2.new(col / n, 3, row * 0.5, 2), Size = UDim2.new(1 / n, -6, 0.5, -6), onClick = function()
			show(m.id)
		end })
		Kit.box(b.face, { BackgroundColor3 = m.color, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18), radius = 9, line = 2 })
		buttons[m.id] = b
	end
	show("none")
end

local function objects(ctx: any)
	local share = if ctx.compact then 0.56 else 0.62
	local set = Parts.meter(ctx.body, T("ui_codex_found"))
	local left = Kit.group(ctx.body, { Name = "List", Position = UDim2.fromOffset(0, 36), Size = UDim2.new(share, 0, 1, -36) })
	local scroll = Kit.scroll(left, {})
	Kit.grid(scroll, if ctx.width > 800 then 4 else 3, if ctx.compact then 136 else 150, 10)
	local host = Kit.card(ctx.body, { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 36), Size = UDim2.new(1 - share, -10, 1, -36) })
	local rows, selected = {}, Species.list[1].id
	local function select(id: string)
		selected = id
		for sid, row in rows do
			row.ring.Color = if sid == id then Theme.ramp.orange.face else Theme.edge
			row.ring.Thickness = if sid == id then 4 else 2
		end
		for _, child in host:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		detail(host, Species.byId[id], ctx.compact)
	end
	for i, s in Species.list do
		local card = Kit.card(scroll, { Name = "Card_" .. s.id, LayoutOrder = i })
		local _, view = Parts.picture(card, s.id, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -50) })
		local name = Kit.text(card, "", 17, { Name = "Name", center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -23), Size = UDim2.new(1, -8, 0, 17) })
		local pips = Kit.group(card, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.fromOffset(#Mutations.list * 14 - 3, 11) })
		local dots = {}
		for k, m in Mutations.list do
			dots[m.id] = Kit.box(pips, { Position = UDim2.fromOffset((k - 1) * 14, 0), Size = UDim2.fromOffset(11, 11), radius = 6, line = 1.5, lineColor = Theme.edge })
		end
		local hit = Kit.new("TextButton", { Name = "Pick_" .. s.id, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, card)
		hit.Activated:Connect(function()
			Kit.clicked:Fire()
			select(s.id)
		end)
		rows[s.id] = { view = view, name = name, dots = dots, ring = card:FindFirstChildOfClass("UIStroke") }
	end
	ctx.maid.add(Store.changed("codex", function(codex)
		select(selected) -- first in the queue of pictures
		local found = 0
		for _, s in Species.list do
			local row, seen = rows[s.id], Known(s.id)
			Portrait.set(row.view, s.id, 1, "none", not seen)
			row.name.Text = if seen then T("species_" .. s.id) else T("ui_unknown")
			row.name.TextColor3 = if seen then Theme.text else Theme.soft
			found += if seen then 1 else 0
			for _, m in Mutations.list do
				row.dots[m.id].BackgroundColor3 = if not codex[`{s.id}:{m.id}`] then Theme.well elseif m.id == "none" then Theme.text else m.color
			end
		end
		set(found, #Species.list, true)
	end))
end

local function variants(ctx: any)
	Kit.text(ctx.body, T("ui_variant_note"), 18, { Name = "Note", wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 44) })
	local g = Kit.group(ctx.body, { Position = UDim2.fromOffset(4, 48), Size = UDim2.new(1, -8, 1, -50) })
	for i, m in Mutations.list do
		if m.chance > 0 then
			local k = i - 2
			local card = Kit.card(g, { Name = "Variant_" .. m.id, Position = UDim2.new(k % 3 / 3, 4, k // 3 / 2, 3), Size = UDim2.new(1 / 3, -8, 0.5, -6) })
			local _, view = Parts.picture(card, "Rootshade", { tint = m.color, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(0.5, -10, 1, -14) })
			Portrait.set(view, "Rootshade", 1, m.id)
			local side = Kit.group(card, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.5, -12, 0, 92) })
			Kit.text(side, T("mutation_" .. m.id), 22, { center = true, Size = UDim2.new(1, 0, 0, 22) })
			Kit.text(side, T("ui_variant_income", { n = m.income }), 30, { center = true, TextColor3 = Theme.good, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 30) })
			Kit.text(side, `{percent(m.chance * 100)}%`, 24, { Name = "Odds", center = true, TextColor3 = Theme.gem, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 24) })
		end
	end
end

local function sets(ctx: any)
	Kit.text(ctx.body, T("ui_sets_note", { n = Balance.SET_BONUS * 100 }), 18, { Name = "Note", wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 44) })
	local holder = Kit.group(ctx.body, { Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -48) })
	local scroll = Kit.scroll(holder, {})
	Kit.list(scroll, 8)
	for i, zone in Economy.ZONES do
		local card = Kit.card(scroll, { Name = "Set_" .. zone, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 82) })
		local art = Kit.group(card, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(0, 120, 1, -12), ClipsDescendants = true })
		Art.island(art, Art.scenes[zone], 66)
		Kit.text(card, T("biome_" .. zone), 22, { Position = UDim2.fromOffset(140, 12), Size = UDim2.new(1, -140 - 150, 0, 22) })
		local _, setBar = Kit.bar(card, Theme.ramp.green.face, { Position = UDim2.fromOffset(140, 44), Size = UDim2.new(1, -140 - 150, 0, 24) })
		local bonus = Kit.box(card, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(124, 48), radius = 14, line = 3 })
		Icons.new(bonus, "coin", 32, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
		Kit.text(bonus, `+{Balance.SET_BONUS * 100}%`, 24, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 42, 0.5, 0), Size = UDim2.new(1, -50, 0, 24) })
		ctx.maid.add(Store.changed("codex", function(codex)
			local found, total = Economy.set(codex, zone)
			setBar(found / total, `{found} / {total}`)
			bonus.BackgroundColor3 = if found == total then Theme.ramp.green.face else Theme.ramp.grey.face
		end))
	end
end

return {
	icon = "book",
	title = function()
		return T("ui_title_codex")
	end,
	tabs = function()
		return { { id = "objects", icon = "book", label = T("ui_tab_objects") }, { id = "origins", icon = "eclipse", label = T("ui_tab_origins") }, { id = "variants", icon = "crystal", label = T("ui_tab_variants") }, { id = "sets", icon = "trophy", label = T("ui_tab_sets") }, { id = "memories", icon = "memory", label = T("ui_tab_memories") } }
	end,
	build = function(ctx)
		(if ctx.tab == "variants" then variants elseif ctx.tab == "origins" then Resonance :: any elseif ctx.tab == "sets" then sets elseif ctx.tab == "memories" then Memories else objects)(ctx)
	end,
}
