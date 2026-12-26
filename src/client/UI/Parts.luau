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

-- Tinted picture card of an object.
function Parts.picture(parent: Instance, species: string, props: { [string]: any }): (Frame, ViewportFrame)
	props.BackgroundColor3 = Rarities.byId[Species.byId[species].rarity].color:Lerp(Theme.white, 0.5)
	props.radius = props.radius or 12
	local f = Kit.box(parent, props)
	return f, Portrait.new(f, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4) })
end

-- Darker rarity colour for text on cream.
function Parts.rarityText(rarityId: string): Color3
	return Rarities.byId[rarityId].color:Lerp(Theme.ink, 0.45)
end

-- "Golden Rootshade": the name of an object with its variant.
function Parts.name(o: { read species: string, read mutation: string? }): string
	local variant = o.mutation or "none"
	return if variant == "none" then T("species_" .. o.species) else T("ui_variant_name", { species = T("species_" .. o.species), variant = T("mutation_" .. variant) })
end

-- Round tag in the colour of a variant; hidden for plain objects. set(variant)
function Parts.variant(parent: Instance, props: { [string]: any }): (string) -> ()
	props.radius, props.line = 11, 2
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
