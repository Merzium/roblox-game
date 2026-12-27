--!strict
-- Pure economy maths shared by the server (authority) and the UI (display only).
local Config = script.Parent.Parent.Config
local Balance = require(Config.Balance)
local Mutations = require(Config.Mutations)
local Origins = require(Config.Origins)
local Rarities = require(Config.Rarities)
local Secrets = require(Config.Secrets)
local Species = require(Config.Species)
local Upgrades = require(Config.Upgrades)

local Economy = {}

export type Object = { uid: string, species: string, level: number, mutation: string, locked: boolean, echo: boolean }
type Earner = { read species: string, read level: number, read mutation: string, read echo: boolean? }
-- `yield` = share of the talent, `memories` = zones with every memory found
export type Boosts = { tree: number, prism: number, rebirths: number, sets: number, friend: boolean, event: number, read yield: number?, read memories: number? }

Economy.LAND_SLOTS = Upgrades.byId.land.value + Upgrades.byId.land.step * Upgrades.byId.land.max
Economy.HONOUR_SLOTS = 2 -- pedestals that only rebirths open; they come after the land ones
Economy.SLOTS = Economy.LAND_SLOTS + Economy.HONOUR_SLOTS
Economy.ZONES = { "lobby", "forest", "desert", "frost", "secret" }

function Economy.rarityOf(species: string): Rarities.Rarity
	return Rarities.byId[Species.byId[species].rarity]
end

-- Look 1..4 of an object.
function Economy.stage(level: number): number
	local stage = 1
	for i, from in Balance.STAGE_LEVELS do
		stage = if level >= from then i else stage
	end
	return stage
end

-- Coins per second of one object, before plot multipliers. `prism` = upgrade level, only for variants.
function Economy.objectIncome(o: Earner, prism: number?): number
	local variant = Mutations.byId[o.mutation].income
	return Economy.rarityOf(o.species).income
		* (if variant > 1 then variant * Economy.upgradeValue("prism", prism or 0) else 1)
		* (1 + (o.level - 1) * Balance.LEVEL_INCOME)
		* (if o.echo then Balance.ECHO_INCOME else 1)
end

-- Price of the next level, nil at the top. Variants pay the same, so they are always worth it. `thrift` = share off (talent).
function Economy.levelCost(o: { species: string, level: number }, thrift: number?): number?
	if o.level >= Balance.LEVEL_MAX then
		return nil
	end
	return math.floor(Economy.rarityOf(o.species).income * Balance.LEVEL_COST * Balance.LEVEL_COST_MULT ^ (o.level - 1) * (1 - (thrift or 0)))
end

function Economy.value(o: Object): number
	return math.floor(Economy.objectIncome(o) * Balance.VALUE_SECONDS)
end

function Economy.sellPrice(o: Object): number
	return math.max(1, math.floor(Economy.objectIncome(o) * Balance.SELL_SECONDS))
end

function Economy.upgradeValue(id: string, level: number): number
	local u = Upgrades.byId[id]
	return u.value + u.step * math.min(level, u.max)
end

-- nil when maxed.
function Economy.upgradeCost(id: string, level: number): number?
	local u = Upgrades.byId[id]
	return if level < u.max then math.floor(u.base * u.mult ^ level) else nil
end

function Economy.slotOpen(slot: number, land: number, rebirths: number): boolean
	if slot > Economy.LAND_SLOTS then
		return slot - Economy.LAND_SLOTS <= math.min(rebirths, Economy.HONOUR_SLOTS)
	end
	return slot >= 1 and slot <= Economy.upgradeValue("land", land)
end

-- found, total of a zone's collection. codex keys are "Species:variant".
function Economy.set(codex: { [string]: boolean }, zone: string): (number, number)
	local found, total = 0, 0
	for _, s in Species.list do
		if s.zone == zone then
			total += 1
			found += if codex[s.id .. ":none"] then 1 else 0
		end
	end
	return found, total
end

function Economy.sets(codex: { [string]: boolean }): number
	local n = 0
	for _, zone in Economy.ZONES do
		local found, total = Economy.set(codex, zone)
		n += if found == total then 1 else 0
	end
	return n
end

-- Entities of the same origin working together: origin -> how many, and the bonus those entities get.
function Economy.resonance(objects: { read [number]: { read species: string } }): { [string]: { count: number, bonus: number } }
	local out = {}
	for _, o in objects do
		local origin = Species.byId[o.species].origin
		local row = out[origin] or { count = 0, bonus = 0 }
		row.count += 1
		for _, step in Origins.STEPS do
			row.bonus = if row.count >= step.count then step.bonus else row.bonus
		end
		out[origin] = row
	end
	return out
end

-- Zones whose memories were all found. fragments: { ["forest3"] = true }
function Economy.memories(fragments: { [string]: boolean }): number
	local n = 0
	for zone, total in Secrets.FRAGMENTS do
		local found = 0
		for i = 1, total do
			found += if fragments[zone .. i] then 1 else 0
		end
		n += if found == total then 1 else 0
	end
	return n
end

function Economy.plotIncome(objects: { Object }, boosts: Boosts): number
	local sum = 0
	local resonance = Economy.resonance(objects)
	for _, o in objects do
		sum += Economy.objectIncome(o, boosts.prism) * (1 + resonance[Species.byId[o.species].origin].bonus)
	end
	return sum
		* Economy.upgradeValue("tree", boosts.tree)
		* (1 + boosts.rebirths * Balance.REBIRTH_INCOME)
		* (1 + boosts.sets * Balance.SET_BONUS + (if boosts.friend then Balance.FRIEND_BONUS else 0) + (boosts.memories or 0) * Secrets.FRAGMENT_BONUS)
		* (1 + (boosts.yield or 0))
		* boosts.event
end

function Economy.offlineCoins(incomePerSecond: number, seconds: number, slumber: number?): number
	return math.floor(incomePerSecond * math.clamp(seconds, 0, Balance.OFFLINE_SECONDS) * Balance.OFFLINE_RATE * (1 + (slumber or 0)))
end

function Economy.stealSeconds(species: string, alarmLevel: number): number
	return Economy.rarityOf(species).steal + Economy.upgradeValue("alarm", alarmLevel)
end

-- Walk speed factor while carrying: the more valuable the best object, the slower.
function Economy.carrySpeed(species: { string }): number
	local best = 0
	for _, id in species do
		best = math.max(best, Economy.rarityOf(id).order)
	end
	return 1 - best * Balance.CARRY_SLOW
end

-- nil after the last one.
function Economy.rebirthCost(rebirths: number): number?
	return if rebirths < Balance.REBIRTH_MAX then Balance.REBIRTH_COST * Balance.REBIRTH_COST_MULT ^ rebirths else nil
end

return Economy
