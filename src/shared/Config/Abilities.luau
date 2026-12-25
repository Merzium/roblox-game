--!strict
-- Passive abilities of adult Wildlings standing on the island. Same ability stacks up to `cap`.
export type Ability = { id: string, stat: string, perRarity: number, cap: number }

local byId: { [string]: Ability } = {
	Nurturer = { id = "Nurturer", stat = "growth", perRarity = 0.03, cap = 0.6 }, -- faster passive growth
	Guardian = { id = "Guardian", stat = "stealTime", perRarity = 0.04, cap = 0.8 }, -- thieves need longer
	Swift = { id = "Swift", stat = "carrySpeed", perRarity = 0.015, cap = 0.25 }, -- faster while carrying
	Harvester = { id = "Harvester", stat = "gather", perRarity = 0.05, cap = 1 }, -- chance of a bonus item
	Merchant = { id = "Merchant", stat = "income", perRarity = 0.01, cap = 0.25 }, -- more coins
}

return { byId = byId }
