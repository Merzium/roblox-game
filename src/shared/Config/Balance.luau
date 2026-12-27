--!strict
-- Every tunable constant that is not a list. tests/economy_sim.luau checks the pacing.
return {
	START_COINS = 50,
	STARTER_SPECIES = "Rootshade", -- already on its pedestal, so a new player sees at once what pedestals are for

	-- Objects. Income = rarity * variant * level.
	LEVEL_MAX = 25,
	LEVEL_INCOME = 0.2, -- each level adds this share of the first level's income
	LEVEL_COST = 60, -- seconds of first-level income for level 2...
	LEVEL_COST_MULT = 1.35, -- ...and this much more for each one after it
	STAGE_LEVELS = { 1, 5, 12, 25 }, -- level at which each look appears
	STAGE_SCALE = { 0.72, 0.88, 1.05, 1.25 },
	SELL_SECONDS = 60, -- selling pays this much of its own income
	VALUE_SECONDS = 600, -- "value" shown in rankings

	-- Income
	POT_SECONDS = 900, -- the coin pot holds this many seconds of income
	OFFLINE_SECONDS = 4 * 3600,
	OFFLINE_RATE = 0.5,
	FRIEND_BONUS = 0.1, -- playing in the same server as a friend
	SET_BONUS = 0.1, -- for each zone whose objects were all found

	-- Carrying found objects home
	PICK_RANGE = 14,
	CARRY_SLOW = 0.022, -- speed lost per rarity step of the best object carried

	-- Snatching from the hands of whoever carries a found object
	SNATCH_RANGE = 10,
	SNATCH_SECONDS = 1.2,
	SNATCH_COOLDOWN = 25, -- per attacker
	SNATCH_PAIR_COOLDOWN = 120, -- same attacker on the same carrier
	SNATCH_GRACE = 15, -- after losing one, nobody can take another from you
	SNATCH_COIN_SECONDS = 45, -- consolation: this much of the lost object's income

	-- Stealing from plots. The owner NEVER loses the object.
	STEAL_MIN_PLAYTIME = 600, -- beginners can neither steal nor be stolen from until 10 min of total playtime
	STEAL_RANGE = 14,
	STEAL_CARRY_SECONDS = 75, -- must reach the thief's gate before this
	STEAL_CARRY_SPEED = 0.8, -- times normal walk speed
	STEAL_TAG_RANGE = 9, -- owner side recovers by touching the thief
	STEAL_COOLDOWN = 60, -- per thief
	STEAL_VICTIM_COOLDOWN = 420, -- same thief on the same victim
	STEAL_VICTIM_GRACE = 180, -- automatic shield after losing one
	STEAL_AWAY_SECONDS = 180, -- the stolen object is back after this
	STEAL_COIN_SECONDS = 120, -- bounty = this many seconds of the object's income
	STEAL_HOMECOMING = 1.5, -- owner's compensation, times what it would have earned while away
	ECHO_INCOME = 0.5, -- the copy a thief keeps earns this share
	JOIN_SHIELD = 90,
	SHIELD_COOLDOWN = 120, -- counted from when a manual shield ends

	-- Rebirth: coins, object levels and the land and production upgrades start over
	REBIRTH_COST = 1.3e9,
	REBIRTH_COST_MULT = 3,
	REBIRTH_INCOME = 0.5, -- permanent, per rebirth
	REBIRTH_GEMS = 50,
	REBIRTH_MAX = 10,

	-- Social
	KUDOS_PER_DAY = 5,
	TRADE_MAX = 6,
	TRADE_COUNTDOWN = 5,
	TRADE_MIN_PLAYTIME = 1800,

	RUNE_GEMS = 25,
	SAVE_INTERVAL = 120,
}
