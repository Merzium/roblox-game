--!strict
-- Interface pieces tied to game data: rarity and variant tags, income, meters and pictures.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Format = require(Shared.Format)
local Kit = require(script.Parent.Kit)
local Locale = require(Shared.Locale)
local Mutations = require(Shared.Config.Mutations)
local Portrait = require(script.Parent.Portrait)
local Rarities = require(Shared.Config.Rarities)
local Species = require(Shared.Config.Species)
local Theme = require(script.Parent.Theme)
local T = Locale.t

local Parts = {}

function Parts.rarity(parent: Instance, rarityId: string, props: { [string]: any }, textSize: number?): Frame
	local r, size = Rarities.byId[rarityId], textSize or 16
	props.BackgroundColor3 = r.deep
	props.Size = props.Size or UDim2.fromOffset(112, 25)
	props.radius, props.line, props.lineColor = 6, 2, r.color
	local f = Kit.box(parent, props)
	Kit.text(f, T("rarity_" .. rarityId), size, { TextColor3 = r.color:Lerp(Theme.white, 0.35), center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, size) })
	return f
end

-- "+9.2/s"
function Parts.rate(n: number): string
	return T("ui_per_second", { n = if n < 100 then string.format("%.1f", n) else Format.number(n) })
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

-- Light bands across a card, at any angle, in one frame. bands = { { centre, half width }, ... } along the gradient.
local function beams(parent: Frame, color: Color3, angle: number, strength: number, bands: { { number } }): UIGradient
	local f = Kit.box(parent, { Name = "Beams", BackgroundColor3 = color, Size = UDim2.fromScale(1, 1), radius = 8 })
	local keys = { NumberSequenceKeypoint.new(0, 1) }
	for _, band in bands do
		table.insert(keys, NumberSequenceKeypoint.new(band[1] - band[2], 1))
		table.insert(keys, NumberSequenceKeypoint.new(band[1], strength))
		table.insert(keys, NumberSequenceKeypoint.new(band[1] + band[2], 1))
	end
	table.insert(keys, NumberSequenceKeypoint.new(1, 1))
	return Kit.new("UIGradient", { Rotation = angle, Transparency = NumberSequence.new(keys) }, f)
end

local STARS = { { 0.12, 0.16, 3 }, { 0.3, 0.08, 2 }, { 0.82, 0.12, 4 }, { 0.68, 0.24, 2 }, { 0.9, 0.44, 2 }, { 0.07, 0.5, 4 }, { 0.2, 0.78, 2 }, { 0.86, 0.72, 3 }, { 0.6, 0.9, 2 }, { 0.42, 0.18, 2 } }

-- Picture card of an entity. Its rarity decides the treatment, always readable without the label:
--   all: glow behind the figure · Epic+: light shafts · Legendary+: double rim · Divine, Celestial: halo · Forbidden: red cuts · Secret: stars
-- tint = another colour instead of the rarity (variants). calm = no treatment, for tiny pictures.
function Parts.picture(parent: Instance, species: string, props: { [string]: any }): (Frame, ViewportFrame)
	local r = Rarities.byId[Species.byId[species].rarity]
	local tint, calm = props.tint, props.calm
	props.tint, props.calm = nil, nil
	local color: Color3, deep: Color3 = tint or r.color, if tint then tint:Lerp(Theme.ink, 0.75) else r.deep
	local order = if tint or calm then 1 else r.order
	props.BackgroundColor3 = Theme.white
	props.radius = props.radius or 8
	props.line, props.lineColor = if order >= 5 then 2.5 else 1.5, color:Lerp(deep, if order >= 5 then 0 else 0.35)
	local f = Kit.box(parent, props)
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(deep, deep:Lerp(color, 0.55)) }, f)
	for i = 1, if calm then 1 else 3 do
		local glow = Kit.box(f, { Name = "Glow", BackgroundColor3 = color:Lerp(Theme.white, i * 0.08), BackgroundTransparency = 0.8, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.12 - i * 0.22, 1.12 - i * 0.22), radius = 400 })
		Kit.new("UIAspectRatioConstraint", {}, glow)
	end
	if order == 9 then
		beams(f, Theme.ink, 62, 0.15, { { 0.2, 0.03 }, { 0.46, 0.05 }, { 0.78, 0.04 } })
		beams(f, color, 68, 0, { { 0.24, 0.012 }, { 0.51, 0.018 }, { 0.81, 0.012 } })
	elseif order >= 4 then
		local shafts = beams(f, Theme.white, 28, if order >= 7 then 0.45 else 0.66, { { 0.22, 0.1 }, { 0.5, 0.07 }, { 0.76, 0.12 } })
		if order >= 5 then -- the light moves, slowly
			shafts.Offset = Vector2.new(-0.18, 0)
			game:GetService("TweenService"):Create(shafts, TweenInfo.new(3.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Offset = Vector2.new(0.18, 0) }):Play()
		end
	end
	if order == 7 or order == 8 then
		local ring = Kit.box(f, { Name = "Halo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.7), radius = 400 })
		Kit.new("UIAspectRatioConstraint", {}, ring)
		Kit.stroke(ring, 3, color:Lerp(Theme.white, 0.4)).Transparency = 0.2
	end
	if order == 10 then
		for _, s in STARS do
			Kit.box(f, { Name = "Star", BackgroundColor3 = Theme.white, Position = UDim2.fromScale(s[1], s[2]), Size = UDim2.fromOffset(s[3], s[3]), radius = 2 })
		end
	end
	if order >= 5 then
		Kit.stroke(Kit.box(f, { Name = "Rim", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), radius = 5 }), 1, color:Lerp(Theme.white, 0.3)).Transparency = 0.25
	end
	return f, Portrait.new(f, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), ZIndex = 2 })
end

-- Rarity colour, a little lighter, for text on cards.
function Parts.rarityText(rarityId: string): Color3
	return Rarities.byId[rarityId].color:Lerp(Theme.white, 0.15)
end

-- "Golden Rootshade": the name of an object with its variant.
function Parts.name(o: { read species: string, read mutation: string? }): string
	local variant = o.mutation or "none"
	return if variant == "none" then T("species_" .. o.species) else T("ui_variant_name", { species = T("species_" .. o.species), variant = T("mutation_" .. variant) })
end

-- Round tag in the colour of a variant; hidden for plain objects. set(variant)
function Parts.variant(parent: Instance, props: { [string]: any }): (string) -> ()
	props.radius, props.line = 6, 2
	props.Size = props.Size or UDim2.fromOffset(96, 22)
	local f = Kit.box(parent, props)
	local label = Kit.text(f, "", 15, { Name = "Variant", outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.new(1, -10, 0, 15) })
	return function(variant: string)
		f.Visible = variant ~= "none"
		if variant ~= "none" then
			f.BackgroundColor3 = Mutations.byId[variant].color:Lerp(Theme.ink, 0.15)
			label.Text = T("mutation_" .. variant)
		end
	end
end

return Parts
