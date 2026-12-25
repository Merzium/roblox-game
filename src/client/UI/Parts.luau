--!strict
-- Interface pieces tied to game data: rarity tag, stat stars, item tiles, costs, the diet bar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Abilities = require(Shared.Config.Abilities)
local Forms = require(Shared.Config.Forms)
local Format = require(Shared.Format)
local Growth = require(Shared.Logic.Growth)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Locale = require(Shared.Locale)
local Portrait = require(script.Parent.Portrait)
local Rarities = require(Shared.Config.Rarities)
local Screen = require(script.Parent.Screen)
local Species = require(Shared.Config.Species)
local Store = require(script.Parent.Parent.Store)
local Theme = require(script.Parent.Theme)
local T = Locale.t

local Parts = {}

Parts.FORM_ICON = { base = "paw", prime = "crown", verdant = "leaf", solar = "sun", glacial = "frost", mystic = "arcane", prismatic = "star" }

function Parts.rarity(parent: Instance, rarityId: string, props: { [string]: any }): Frame
	props.BackgroundColor3 = Rarities.byId[rarityId].color:Lerp(Theme.ink, 0.12)
	props.Size = props.Size or UDim2.fromOffset(104, 24)
	props.radius, props.line = 12, 2
	local f = Kit.box(parent, props)
	Kit.text(f, T("rarity_" .. rarityId), 16, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, 16) })
	return f
end

-- "+9.2/s"
function Parts.rate(n: number): string
	return T("ui_per_second", { n = if n < 100 then string.format("%.1f", n) else Format.number(n) })
end

-- "+3% coins": what the passive ability of an adult does.
function Parts.ability(speciesId: string): string
	local a = Abilities.byId[Species.byId[speciesId].ability]
	return T("ui_ability_" .. a.id, { n = math.floor(a.perRarity * Growth.rarityOf(speciesId).order * 1000 + 0.5) / 10 })
end

-- 1 to 5 stars from the three stats (3-10 each); crafted eggs (5/5/5) are 2 stars.
function Parts.starCount(stats: Growth.Stats): number
	return math.clamp(math.round((stats.vigor + stats.heart + stats.guile - 9) / 21 * 4) + 1, 1, 5)
end
function Parts.stars(parent: Instance, count: number, px: number, props: { [string]: any }): Frame
	props.Size = UDim2.fromOffset(px * 5, px)
	local g = Kit.group(parent, props)
	for i = 1, 5 do
		Icons.new(g, "star", px, { Position = UDim2.fromOffset((i - 1) * px, 0), tint = if i <= count then Color3.fromRGB(245, 166, 20) else Theme.edge })
	end
	return g
end

-- The same on a dark strip, readable on top of a picture.
function Parts.starTag(parent: Instance, count: number, props: { [string]: any })
	props.BackgroundColor3, props.BackgroundTransparency, props.radius, props.Size = Theme.navy, 0.12, 9, UDim2.fromOffset(84, 20)
	local tag = Kit.box(parent, props)
	for i = 1, 5 do
		Icons.new(tag, "star", 16, { Position = UDim2.fromOffset(2 + (i - 1) * 16, 2), tint = if i <= count then Theme.coin else Theme.ramp.navy.face })
	end
end

-- "7 vigour  5 heart  9 guile" as three small columns.
function Parts.stats(parent: Instance, stats: Growth.Stats, props: { [string]: any }): Frame
	local g = Kit.group(parent, props)
	for i, key in { "vigor", "heart", "guile" } do
		local c = Kit.box(g, { BackgroundColor3 = Theme.well, Position = UDim2.new((i - 1) / 3, if i == 1 then 0 else 3, 0, 0), Size = UDim2.new(1 / 3, -4, 1, 0), radius = 10 })
		Kit.text(c, T("ui_stat_" .. key), 15, { center = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 15) })
		Kit.text(c, tostring((stats :: any)[key]), 22, { center = true, Position = UDim2.fromOffset(4, 19), Size = UDim2.new(1, -8, 0, 22) })
	end
	return g
end

-- Label + bar "34 / 140"; red when full.
function Parts.meter(parent: Instance, label: string): (number, number, boolean?) -> ()
	local g = Kit.group(parent, { Name = "Meter", Size = UDim2.new(1, 0, 0, 28) })
	Kit.text(g, label, 20, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.new(0.32, 0, 0, 20) })
	local bar, set = Kit.bar(g, Theme.ramp.orange.face, { Position = UDim2.new(0.34, 0, 0, 2), Size = UDim2.new(0.66, -4, 0, 24) })
	return function(have, cap, neverFull)
		set(have / math.max(cap, 1), `{Format.number(have)} / {Format.number(cap)}`)
		local fill = bar:FindFirstChild("Fill") :: Frame
		fill.BackgroundColor3 = if have >= cap and not neverFull then Theme.ramp.red.face else Theme.ramp.orange.face
	end
end

-- Tinted picture card of a Wildling.
function Parts.picture(parent: Instance, species: string, props: { [string]: any }): (Frame, ViewportFrame)
	props.BackgroundColor3 = Rarities.byId[Species.byId[species].rarity].color:Lerp(Theme.white, 0.5)
	props.radius = props.radius or 12
	local f = Kit.box(parent, props)
	return f, Portrait.new(f, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4) })
end

-- Coins and materials needed for something, as chips. refresh() -> can the player pay all of it?
function Parts.costs(parent: Instance, coins: number?, materials: { [string]: number }?, props: { [string]: any }): (Frame, () -> boolean)
	local g = Kit.group(parent, props)
	Kit.list(g, 6, true, props.Name == "CostsRight" and "right" or nil)
	local checks: { () -> boolean } = {}
	local small = Screen.compact
	local function chip(order: number, icon: string, need: number, have: () -> number, money: boolean)
		local f = Kit.box(g, { BackgroundColor3 = Theme.well, LayoutOrder = order, Size = UDim2.fromOffset((if small then 66 else 80) + (if money then 6 else 0), 34), radius = 10 })
		Icons.new(f, icon, if small then 22 else 26, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0) })
		local x = if small then 27 else 32
		local label = Kit.text(f, "", 18, { center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x, 0.5, 0), Size = UDim2.new(1, -x - 3, 0, 18) })
		table.insert(checks, function()
			local n = have()
			label.Text = if money then Format.number(need) else `{Format.number(math.min(n, 999))}/{need}`
			label.TextColor3 = if n >= need then Theme.text else Theme.bad
			return n >= need
		end)
	end
	if coins and coins > 0 then
		chip(1, "coin", coins, function()
			return Store.get("coins") or 0
		end, true)
	end
	for i, id in { "amberSap", "sunstone", "frostCore", "starShard" } do
		local need = materials and materials[id]
		if need then
			chip(1 + i, id, need, function()
				return (Store.get("items") or {})[id] or 0
			end, false)
		end
	end
	return g, function()
		local all = true
		for _, check in checks do
			all = check() and all
		end
		return all
	end
end

-- The signature of the game: what a Wildling has eaten, and the form that leads to.
-- set(creature) redraws the four segments, their shares and the predicted form.
function Parts.diet(parent: Instance, props: { [string]: any }): (Frame, (Growth.Creature) -> ())
	props.Size = props.Size or UDim2.new(1, 0, 0, 92)
	local g = Kit.group(parent, props)
	Kit.text(g, T("ui_diet"), 20, { Position = UDim2.fromOffset(2, 6), Size = UDim2.new(0.3, 0, 0, 20) })
	local result = Kit.box(g, { Name = "DietResult", BackgroundColor3 = Theme.navy, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.7, -8, 0, 32), radius = 16, line = 2 })
	local formIcon = Icons.new(result, "paw", 28, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0) })
	local formText = Kit.text(result, "", 18, { Name = "FormText", outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 38, 0.5, 0), Size = UDim2.new(1, -50, 0, 18) })
	local bar = Kit.box(g, { Name = "DietBar", BackgroundColor3 = Theme.well, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 22), radius = 8, line = 2, lineColor = Theme.text })
	local segments, shares = {}, {}
	for i, e in Forms.elements do
		segments[e] = Kit.box(bar, { BackgroundColor3 = Theme.element[e], Size = UDim2.fromScale(0, 1), radius = 8 })
		local cell = Kit.group(g, { Position = UDim2.new((i - 1) / 4, 0, 0, 68), Size = UDim2.new(0.25, 0, 0, 24) })
		Icons.new(cell, e, 22, { Position = UDim2.fromOffset(2, 1) })
		shares[e] = Kit.text(cell, "", 17, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 28, 0.5, 0), Size = UDim2.new(1, -32, 0, 17) })
	end
	return g, function(c: Growth.Creature)
		local form, share = Growth.resolveForm(c)
		if c.stage >= 4 then
			form = c.form
		end
		local x = 0
		for _, e in Forms.elements do
			local s = share[e]
			segments[e].Visible = s > 0.004
			segments[e].Position, segments[e].Size = UDim2.fromScale(x, 0), UDim2.fromScale(s, 1)
			x += s
			shares[e].Text = `{T("element_" .. e)} {math.floor(s * 100 + 0.5)}%`
		end
		Icons.set(formIcon, Parts.FORM_ICON[form])
		-- the balanced diet stays a secret until it has been discovered once
		local secret = form == "prismatic" and c.stage < 4 and not (Store.get("codex") or {})[c.species .. ":prismatic"]
		formText.Text = if c.stage >= 4 then T("ui_form_is", { form = T("form_" .. form) }) elseif secret then T("ui_form_secret") else T("ui_form_will", { form = T("form_" .. form), n = Forms.byId[form].income })
	end
end

return Parts
