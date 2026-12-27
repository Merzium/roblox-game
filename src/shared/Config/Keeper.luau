--!strict
-- The player's own growth: everything you do gives XP, levels open powers and give one talent point each, and every few levels
-- the look around your character changes. A rebirth never touches it.
export type Power = { id: string, level: number, cooldown: number, duration: number }
export type Talent = { id: string, branch: string, max: number, step: number }

local MAX = 40

local powers: { Power } = {
	{ id = "dash", level = 2, cooldown = 3.5, duration = 0.28 }, -- a burst of speed; also shakes off whoever chases you
	{ id = "leap", level = 4, cooldown = 0.6, duration = 0 }, -- a second jump in the air
	{ id = "sense", level = 7, cooldown = 30, duration = 10 }, -- shows chests, memories and the best entity around
	{ id = "glide", level = 11, cooldown = 0, duration = 0 }, -- hold jump to float down
	{ id = "veil", level = 16, cooldown = 45, duration = 5 }, -- nobody can snatch from you and entities do not notice you
}

-- step = effect of each point (see where it is used: Keeper.talent)
local talents: { Talent } = {
	-- hunter: finding and catching
	{ id = "insight", branch = "hunter", max = 4, step = 0.06 }, -- more XP
	{ id = "fortune", branch = "hunter", max = 4, step = 0.08 }, -- chance that a caught plain entity turns out to be a variant, times the usual one
	{ id = "patience", branch = "hunter", max = 4, step = 0.1 }, -- challenges are more forgiving
	{ id = "tracker", branch = "hunter", max = 4, step = 0.15 }, -- Sense lasts longer and comes back sooner
	-- merchant: earning
	{ id = "yield", branch = "merchant", max = 4, step = 0.04 }, -- plot income
	{ id = "haggle", branch = "merchant", max = 4, step = 0.1 }, -- coins from chests, tasks and trials
	{ id = "thrift", branch = "merchant", max = 4, step = 0.03 }, -- cheaper object levels
	{ id = "slumber", branch = "merchant", max = 4, step = 0.1 }, -- more coins earned while away
	-- shadow: moving, stealing and defending
	{ id = "swift", branch = "shadow", max = 4, step = 0.03 }, -- walk speed
	{ id = "burden", branch = "shadow", max = 4, step = 0.15 }, -- carried objects slow you less
	{ id = "nimble", branch = "shadow", max = 4, step = 0.1 }, -- shorter cooldown of Dash and Veil
	{ id = "ward", branch = "shadow", max = 4, step = 0.1 }, -- longer manual shield and slower snatches against you
}

local powerById: { [string]: Power }, talentById: { [string]: Talent } = {}, {}
for _, p in powers do
	powerById[p.id] = p
end
for _, t in talents do
	talentById[t.id] = t
end

local Keeper = {
	MAX = MAX,
	powers = powers,
	powerById = powerById,
	talents = talents,
	talentById = talentById,
	BRANCHES = { "hunter", "merchant", "shadow" },
	-- levels at which the look around the character changes; rank 1 has none. Names: rank_1.. in Locale
	RANKS = { 1, 5, 10, 16, 23, 31, 40 },
	-- XP of each thing. Catches go by rarity order.
	XP = {
		catch = { 6, 12, 22, 40, 75, 130, 200, 300, 420, 600 },
		discover = 2, -- times the catch, the first time ever
		place = 4, evolve = 15, chest = { 20, 40, 90 }, fragment = 80, medal = { 30, 50, 80 }, task = 60,
		eventPoint = 3, steal = 40, defend = 40, land = 60, zone = 120, rebirth = 400, tutorial = 10,
	},
	-- Doing things one after another: each one within CHAIN_SECONDS adds CHAIN_STEP to the XP of the next.
	CHAIN_SECONDS = 45,
	CHAIN_STEP = 0.1,
	CHAIN_MAX = 10,
	-- What makes the chain grow. The rest (placing, event hits...) only keeps it going.
	CHAIN_LINKS = { catch = true, chest = true, fragment = true, medal = true, task = true, steal = true, defend = true, zone = true } :: { [string]: boolean },
}

-- XP needed to go from `level` to the next one. By hand for the first two hours, so that the second half of the first
-- hour still has a level every five or six minutes (tests/economy_sim); from there on a slow curve to the top.
local NEED = { 24, 150, 300, 700, 1100, 1200, 1200, 1100, 1100, 1150, 1200, 1250, 1500, 6500, 10500 }
function Keeper.need(level: number): number
	return NEED[level] or math.floor(10500 + 570 * (level - #NEED - 1) ^ 1.25)
end

-- level, XP inside it, XP it asks for (0 at the top)
function Keeper.progress(xp: number): (number, number, number)
	local level = 1
	while level < MAX and xp >= Keeper.need(level) do
		xp -= Keeper.need(level)
		level += 1
	end
	return level, if level < MAX then xp else 0, if level < MAX then Keeper.need(level) else 0
end

function Keeper.level(xp: number): number
	return (Keeper.progress(xp))
end

function Keeper.rank(level: number): number
	local rank = 1
	for i, from in Keeper.RANKS do
		rank = if level >= from then i else rank
	end
	return rank
end

function Keeper.has(level: number, power: string): boolean
	return level >= powerById[power].level
end

-- Points still to spend.
function Keeper.points(level: number, spent: { [string]: number }): number
	local left = level - 1
	for _, n in spent do
		left -= n
	end
	return left
end

-- Effect of a talent as a share: 0.12 = 12 %.
function Keeper.talent(spent: { [string]: number }?, id: string): number
	return (if spent then spent[id] or 0 else 0) * talentById[id].step
end

return Keeper
