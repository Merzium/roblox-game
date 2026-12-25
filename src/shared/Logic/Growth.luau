--!strict
-- Pure rules for growing and evolving. No services, no state: testable outside Roblox.
local Config = script.Parent.Parent.Config
local Balance = require(Config.Balance)
local Forms = require(Config.Forms)
local Items = require(Config.Items)
local Mutations = require(Config.Mutations)
local Rarities = require(Config.Rarities)
local Species = require(Config.Species)

export type Stats = { vigor: number, heart: number, guile: number }
export type Creature = {
	uid: string,
	species: string,
	stage: number, -- 1 baby, 2 young, 3 adult, 4 evolved
	growth: number, -- points inside the current stage
	diet: { [string]: number }, -- growth points eaten per element
	form: string,
	mutation: string,
	stats: Stats,
	locked: boolean, -- owner's trade lock
}

local Growth = {}

function Growth.rarityOf(speciesId: string): Rarities.Rarity
	return Rarities.byId[Species.byId[speciesId].rarity]
end

-- Points needed to leave `stage`; nil once adult (adults evolve, they do not level).
function Growth.needed(speciesId: string, stage: number): number?
	local mult = Balance.STAGE_GROWTH[stage]
	return if mult then math.floor(Growth.rarityOf(speciesId).growth * mult) else nil
end

function Growth.new(uid: string, speciesId: string, stats: Stats, mutation: string): Creature
	return {
		uid = uid,
		species = speciesId,
		stage = 1,
		growth = 0,
		diet = { leaf = 0, sun = 0, frost = 0, arcane = 0 },
		form = "base",
		mutation = mutation,
		stats = stats,
		locked = false,
	}
end

-- Adds points, returns how many stages were gained. Points never carry past adult.
function Growth.add(c: Creature, points: number): number
	local ups = 0
	c.growth += math.max(points, 0)
	local need = Growth.needed(c.species, c.stage)
	while need and c.growth >= need do
		c.growth -= need
		c.stage += 1
		ups += 1
		need = Growth.needed(c.species, c.stage)
	end
	if not need then
		c.growth = 0
	end
	return ups
end

-- Feeds one item. Adults still eat: it shapes the diet (so the evolution can be steered).
function Growth.feed(c: Creature, itemId: string): (boolean, number)
	local item = Items.byId[itemId]
	if not item or item.kind ~= "food" or c.stage >= 4 then
		return false, 0
	end
	local element, points = item.element :: string, item.growth :: number
	c.diet[element] = (c.diet[element] or 0) + points
	local loved = Species.byId[c.species].element == element
	return true, Growth.add(c, if loved then points * Balance.LOVED_BONUS else points)
end

function Growth.passivePerSecond(c: Creature, growthBonus: number): number
	return Balance.PASSIVE_GROWTH * (1 + (c.stats.heart - Balance.STAT_BASE) * Balance.STAT_WEIGHT) * (1 + growthBonus)
end

-- The form this diet leads to. Returns the form id and the share of each element.
function Growth.resolveForm(c: Creature): (string, { [string]: number })
	local total = 0
	for _, e in Forms.elements do
		total += c.diet[e] or 0
	end
	local share, best, low = {}, "leaf", 1
	for _, e in Forms.elements do
		share[e] = if total > 0 then (c.diet[e] or 0) / total else 0
		low = math.min(low, share[e])
		if share[e] > (share[best] or 0) then
			best = e
		end
	end
	local own = Species.byId[c.species].element
	if total == 0 then
		return "prime", share
	elseif low >= Forms.BALANCED then
		return "prismatic", share
	elseif share[best] < Forms.DOMINANT or best == own then
		return "prime", share
	end
	for _, f in Forms.list do
		if f.element == best then
			return f.id, share
		end
	end
	return "prime", share
end

function Growth.evolveCost(speciesId: string): (number, { [string]: number })
	local r = Growth.rarityOf(speciesId)
	return math.floor(r.income * 10 * Balance.EVOLVE_COINS), Balance.EVOLVE_MATERIALS[r.order]
end

function Growth.evolve(c: Creature): boolean
	if c.stage ~= 3 then
		return false
	end
	c.form = Growth.resolveForm(c)
	c.stage = 4
	c.growth = 0
	return true
end

-- `roll` is a number in [0, 1) so callers own the randomness.
function Growth.rollMutation(roll: number): string
	local acc = 0
	for _, m in Mutations.list do
		acc += m.chance
		if roll < acc then
			return m.id
		end
	end
	return "none"
end

return Growth
