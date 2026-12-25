--!strict
-- Pure economy maths shared by the server (authority) and the UI (display only).
local Config = script.Parent.Parent.Config
local Abilities = require(Config.Abilities)
local Balance = require(Config.Balance)
local Forms = require(Config.Forms)
local Growth = require(script.Parent.Growth)
local Mutations = require(Config.Mutations)
local Species = require(Config.Species)
local Upgrades = require(Config.Upgrades)

local Economy = {}

export type Bonuses = { growth: number, stealTime: number, carrySpeed: number, gather: number, income: number }

-- Sums the abilities of every adult standing on the island.
function Economy.bonuses(creatures: { Growth.Creature }): Bonuses
	local out = { growth = 0, stealTime = 0, carrySpeed = 0, gather = 0, income = 0 }
	for _, c in creatures do
		if c.stage >= 3 then
			local a = Abilities.byId[Species.byId[c.species].ability]
			out[a.stat] = math.min(a.cap, out[a.stat] + a.perRarity * Growth.rarityOf(c.species).order)
		end
	end
	return out
end

-- Coins per second of one Wildling, before island multipliers.
function Economy.creatureIncome(c: Growth.Creature): number
	return Growth.rarityOf(c.species).income
		* Balance.STAGE_INCOME[c.stage]
		* Forms.byId[c.form].income
		* Mutations.byId[c.mutation].income
		* (1 + (c.stats.vigor - Balance.STAT_BASE) * Balance.STAT_WEIGHT)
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

function Economy.islandIncome(creatures: { Growth.Creature }, treeLevel: number, friend: boolean): number
	local sum = 0
	for _, c in creatures do
		sum += Economy.creatureIncome(c)
	end
	return sum
		* Economy.upgradeValue("tree", treeLevel)
		* (1 + Economy.bonuses(creatures).income + (if friend then Balance.FRIEND_BONUS else 0))
end

function Economy.offlineCoins(incomePerSecond: number, seconds: number): number
	return math.floor(incomePerSecond * math.clamp(seconds, 0, Balance.OFFLINE_SECONDS) * Balance.OFFLINE_RATE)
end

function Economy.stealSeconds(c: Growth.Creature, alarmLevel: number, stealTimeBonus: number): number
	return (Growth.rarityOf(c.species).steal + Economy.upgradeValue("alarm", alarmLevel))
		* (1 + stealTimeBonus)
		* (1 + (c.stats.guile - Balance.STAT_BASE) * Balance.STAT_WEIGHT)
end

function Economy.itemCount(items: { [string]: number }): number
	local n = 0
	for _, v in items do
		n += v
	end
	return n
end

return Economy
