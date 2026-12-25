--!strict
-- Collection of every Wildling and form, how to get each one, and the published mutation odds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Format = require(Shared.Format)
local Forms = require(Shared.Config.Forms)
local Growth = require(Shared.Logic.Growth)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Mutations = require(Shared.Config.Mutations)
local Parts = require(UI.Parts)
local Portrait = require(UI.Portrait)
local Species = require(Shared.Config.Species)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local function known(id: string): boolean
	local codex = Store.get("codex") or {}
	for _, f in Forms.list do
		if codex[`{id}:{f.id}`] then
			return true
		end
	end
	return false
end

local function howTo(s: any): string
	if s.source == "shop" then
		return T("ui_how_shop", { price = Format.number(Growth.rarityOf(s.id).seedPrice), biome = T("biome_" .. s.biome) })
	elseif s.source == "event" then
		return T("ui_how_event", { event = T("event_" .. s.event) })
	end
	return T(if s.source == "craft" then "ui_how_craft" else "ui_how_rune")
end

local function detail(host: Frame, s: any, compact: boolean)
	local codex = Store.get("codex") or {}
	local seen = known(s.id)
	local pic, view = Parts.picture(host, s.id, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, if compact then -140 else -236) })
	Parts.rarity(pic, s.rarity, { Position = UDim2.fromOffset(6, 6), ZIndex = 3 })
	Icons.new(pic, s.element, 34, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), ZIndex = 3 })
	local formTag = Kit.box(pic, { BackgroundColor3 = Theme.navy, ZIndex = 3, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(0.8, 0, 0, 26), radius = 13, line = 2 })
	local formText = Kit.text(formTag, "", 17, { Name = "FormText", outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, 17) })
	local y = if compact then -130 else -222
	Kit.text(host, if seen then T("species_" .. s.id) else T("ui_unknown"), 26, { Name = "Name", center = true, Position = UDim2.new(0, 10, 1, y), Size = UDim2.new(1, -20, 0, 26) })
	Kit.text(host, howTo(s), 17, { Name = "HowTo", wrap = true, center = true, TextColor3 = Theme.soft, Position = UDim2.new(0, 10, 1, y + 30), Size = UDim2.new(1, -20, 0, if compact then 36 else 54) })
	-- seven forms: tap to see one
	local forms = {}
	for i, f in Forms.list do
		forms[i] = f.id
	end
	local grid = Kit.group(host, { Name = "Forms", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -6), Size = UDim2.new(1, -16, 0, if compact then 54 else 122) })
	local buttons: { [string]: Kit.Button } = {}
	local shown = 1
	local function show(form: string)
		shown = table.find(forms, form) or 1
		local has = codex[`{s.id}:{form}`] == true
		Portrait.set(view, s.id, if form == "base" then 3 else 4, form, "none", not has)
		formText.Text = if has or form ~= "prismatic" then T("form_" .. form) else T("ui_unknown")
		for id, b in buttons do
			b.setColor(if id == form then "orange" elseif codex[`{s.id}:{id}`] then "green" else "navy")
		end
	end
	local first = "base"
	for i, f in Forms.list do
		if codex[`{s.id}:{f.id}`] then
			first = f.id
		end
		if compact then
			continue -- a phone steps through them with two arrows
		end
		local row, col = (i - 1) // 4, (i - 1) % 4
		local n = if row == 0 then 4 else 3
		buttons[f.id] = Kit.button(grid, { Name = "Form_" .. f.id, icon = Parts.FORM_ICON[f.id], iconSize = 32, radius = 12, Position = UDim2.new(col / n, 4, row * 0.5, 2), Size = UDim2.new(1 / n, -8, 0.5, -6), onClick = function()
			show(f.id)
		end })
	end
	if compact then
		for step, at in { [-1] = 0, [1] = 1 } do
			local b = Kit.button(grid, { Name = if step < 0 then "PrevForm" else "NextForm", icon = "arrow", iconSize = 32, color = "navy", AnchorPoint = Vector2.new(at, 0), Position = UDim2.fromScale(at, 0), Size = UDim2.new(0.5, -6, 1, 0), onClick = function()
				show(forms[(shown - 1 + step) % #forms + 1])
			end });
			(b.face:FindFirstChild("Icon") :: Frame).Rotation = if step < 0 then 180 else 0
		end
	end
	show(first)
end

local function wildlings(ctx: any)
	local set = Parts.meter(ctx.body, T("ui_codex_found"))
	local left = Kit.group(ctx.body, { Name = "List", Position = UDim2.fromOffset(0, 36), Size = UDim2.new(0.64, 0, 1, -36) })
	local scroll = Kit.scroll(left, {})
	Kit.grid(scroll, if ctx.width > 800 then 4 else 3, if ctx.compact then 136 else 150, 10)
	local host = Kit.card(ctx.body, { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 36), Size = UDim2.new(0.36, -10, 1, -36) })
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
		local pips = Kit.group(card, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.fromOffset(7 * 14 - 3, 11) })
		local dots = {}
		for k, f in Forms.list do
			dots[f.id] = Kit.box(pips, { Position = UDim2.fromOffset((k - 1) * 14, 0), Size = UDim2.fromOffset(11, 11), radius = 6, line = 1.5, lineColor = Theme.edge })
		end
		local hit = Kit.new("TextButton", { Name = "Pick_" .. s.id, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, card)
		hit.Activated:Connect(function()
			Kit.clicked:Fire()
			select(s.id)
		end)
		rows[s.id] = { view = view, name = name, dots = dots, ring = card:FindFirstChildOfClass("UIStroke") }
	end
	ctx.maid.add(Store.changed("codex", function(codex)
		local found = 0
		for _, s in Species.list do
			local row, seen = rows[s.id], known(s.id)
			Portrait.set(row.view, s.id, 3, "base", "none", not seen)
			row.name.Text = if seen then T("species_" .. s.id) else T("ui_unknown")
			row.name.TextColor3 = if seen then Theme.text else Theme.soft
			for _, f in Forms.list do
				local has = codex[`{s.id}:{f.id}`] == true
				found += if has then 1 else 0
				row.dots[f.id].BackgroundColor3 = if not has then Theme.well elseif f.id == "base" then Theme.text else f.color
			end
		end
		set(found, #Species.list * #Forms.list, true)
		select(selected)
	end))
end

local function mutations(ctx: any)
	local codex = Store.get("codex") or {}
	Kit.text(ctx.body, T("ui_mutation_note"), 19, { Name = "Note", wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 52) })
	local g = Kit.group(ctx.body, { Position = UDim2.fromOffset(4, 58), Size = UDim2.new(1, -8, 1, -62) })
	for i, m in Mutations.list do
		if m.chance > 0 then
			local k = i - 2
			local card = Kit.card(g, { Name = "Mutation_" .. m.id, Position = UDim2.new(k / 4, if k == 0 then 0 else 5, 0, 0), Size = UDim2.new(1 / 4, -8, 1, 0) })
			local pic, view = Parts.picture(card, "Mossbun", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -128) })
			pic.BackgroundColor3 = m.color:Lerp(Theme.white, 0.5)
			Portrait.set(view, "Mossbun", 3, "base", m.id, not codex["mutation:" .. m.id])
			Kit.text(card, T("mutation_" .. m.id), 24, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -86), Size = UDim2.new(1, -16, 0, 24) })
			Kit.text(card, `{m.chance * 100}%`, 32, { Name = "Odds", center = true, TextColor3 = Theme.ramp.blue.lip, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -44), Size = UDim2.new(1, -16, 0, 32) })
			Kit.text(card, T("ui_mutation_income", { n = m.income }), 18, { center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -16), Size = UDim2.new(1, -16, 0, 18) })
		end
	end
end

return {
	icon = "book",
	title = function()
		return T("ui_title_codex")
	end,
	tabs = function()
		return { { id = "wildlings", icon = "paw", label = T("ui_tab_wildlings") }, { id = "mutations", icon = "starShard", label = T("ui_tab_mutations") } }
	end,
	build = function(ctx)
		if ctx.tab == "mutations" then
			mutations(ctx)
		else
			wildlings(ctx)
		end
	end,
}
