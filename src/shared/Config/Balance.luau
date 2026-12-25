--!strict
-- Every tunable constant that is not a list. tests/economy_sim.luau checks the pacing.
return {
	START_COINS = 60,
	START_ITEMS = { berry = 8 },
	STARTER_SPECIES = "Mossbun",

	-- Growth
	STAGE_INCOME = { 0.2, 0.5, 1, 1 }, -- baby, young, adult, evolved (form multiplier applies to evolved)
	STAGE_SCALE = { 0.45, 0.7, 1, 1.25 },
	STAGE_GROWTH = { 1, 2.2 }, -- times rarity.growth: baby->young, young->adult
	PASSIVE_GROWTH = 0.4, -- points/s without food
	LOVED_BONUS = 1.5, -- food of the species' own element
	EVOLVE_COINS = 25, -- times adult income * 10
	EVOLVE_MATERIALS = { -- by rarity order; keys are item ids
		{ amberSap = 3 },
		{ amberSap = 6 },
		{ amberSap = 10, sunstone = 2 },
		{ amberSap = 12, sunstone = 6, frostCore = 2 },
		{ sunstone = 14, frostCore = 8, starShard = 2 },
		{ sunstone = 24, frostCore = 20, starShard = 8 },
		{ sunstone = 30, frostCore = 30, starShard = 20 },
	} :: { { [string]: number } },

	-- Income
	POT_SECONDS = 900, -- the coin pot holds this many seconds of income
	OFFLINE_SECONDS = 4 * 3600,
	OFFLINE_RATE = 0.5,
	FRIEND_BONUS = 0.1, -- playing in the same server as a friend
	STAT_BASE = 5, -- crafted eggs always get 5/5/5; wild ones roll 3-10
	STAT_WEIGHT = 0.03, -- per point away from 5

	-- Stealing. The owner NEVER loses the Wildling.
	STEAL_MIN_PLAYTIME = 900, -- both sides are protected until 15 min of total playtime
	STEAL_RANGE = 14,
	STEAL_CARRY_SECONDS = 75, -- must reach the thief's gate before this
	STEAL_CARRY_SPEED = 0.72, -- times normal walk speed
	STEAL_TAG_RANGE = 9, -- owner side recovers by touching the thief
	STEAL_COOLDOWN = 60, -- per thief
	STEAL_VICTIM_COOLDOWN = 420, -- same thief on the same victim
	STEAL_VICTIM_GRACE = 180, -- automatic shield after losing one
	STEAL_AWAY_SECONDS = 180, -- the stolen Wildling walks home after this
	STEAL_COIN_SECONDS = 120, -- bounty = this many seconds of the Wildling's income
	STEAL_HOMECOMING = 1.5, -- owner's compensation, times what it would have earned while away
	JOIN_SHIELD = 90,
	SHIELD_COOLDOWN = 120, -- counted from when a manual shield ends

	-- The one Secret seed at the altar
	PRIMORDIA_TREE = 20,
	PRIMORDIA_FORMS = 12,

	-- Social
	KUDOS_PER_DAY = 5,
	TRADE_MAX = 6,
	TRADE_COUNTDOWN = 5,
	TRADE_MIN_PLAYTIME = 1800,

	-- Gathering
	GATHER_RANGE = 16,

	SAVE_INTERVAL = 120,
}
