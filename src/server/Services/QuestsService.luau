--!strict
-- Lifetime counters (bump), the tutorial (pays by itself), daily/weekly quests and achievements (claimed by hand).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Achievements = require(Shared.Config.Achievements)
local Balance = require(Shared.Config.Balance)
local Keeper = require(Shared.Config.Keeper)
local Quests = require(Shared.Config.Quests)
local Profiles = require(script.Parent.Parent.Profiles)
local Replicator = require(script.Parent.Parent.Replicator)
local KeeperService = require(script.Parent.KeeperService)

type Profile = Profiles.Profile
local DAY = 86400
local ROLLOVER_CHECK = 30
local PVP = { stealAttempts = true, stolen = true, defended = true }

local QuestsService = {
	actions = {},
	-- fn(player, stat, before, after), runs after every bump
	onBump = {} :: { (Player, string, number, number) -> () },
}
local actions = QuestsService.actions :: { [string]: any }

function QuestsService.today(): number
	return os.time() // DAY
end
-- Unix day 0 was a Thursday; +3 makes weeks start on Monday (UTC).
function QuestsService.week(): number
	return (QuestsService.today() + 3) // 7
end

local function find(list: { any }, id: string): any
	for _, row in list do
		if row.id == id then
			return row
		end
	end
	return nil
end

local function pay(player: Player, quest: any)
	local income = Replicator.value(player, "income") or 0
	local coins = math.floor(math.max(quest.coins, income * 60 * (quest.minutes or 0)))
	Profiles.earn(player, coins, "quest_" .. quest.id)
	if quest.gems > 0 then
		Profiles.earn(player, quest.gems, "quest_" .. quest.id, "gems")
	end
	Replicator.fx(player, "QuestDone", { id = quest.id })
	return { coins = coins, gems = quest.gems }
end

-- Same player + same period = same quests, on any server.
local function pick(player: Player, profile: Profile, defs: { any }, count: number, period: number): { any }
	local pool = table.clone(defs)
	Random.new(player.UserId % 1e6 * 1000 + period % 1000):Shuffle(pool)
	local pvpLeft = if profile.stats.playtime >= Balance.STEAL_MIN_PLAYTIME then 1 else 0
	local out = {}
	for _, quest in pool do
		local pvp = PVP[quest.stat] == true
		if #out < count and not quest.retired and not (pvp and pvpLeft == 0) then
			pvpLeft -= if pvp then 1 else 0
			table.insert(out, { id = quest.id, base = profile.stats[quest.stat], claimed = false })
		end
	end
	return out
end

local function finished(profile: Profile, row: any, defs: { any }): any
	local quest = find(defs, row.id)
	return if quest and not row.claimed and profile.stats[quest.stat] - row.base >= quest.goal then quest else nil
end

local function refresh(player: Player, profile: Profile)
	local quests, changed = profile.quests, false
	local function roll(group: any, field: string, period: number, defs: { any }, count: number)
		if group[field] == period then
			return
		end
		for _, row in group.list do -- finished but forgotten: missing a day never costs a reward
			local quest = finished(profile, row, defs)
			if quest then
				row.claimed = true
				pay(player, quest)
			end
		end
		group[field], group.list = period, pick(player, profile, defs, count, period)
		changed = true
	end
	roll(quests.daily, "day", QuestsService.today(), Quests.daily, Quests.DAILY_COUNT)
	roll(quests.weekly, "week", QuestsService.week(), Quests.weekly, Quests.WEEKLY_COUNT)
	if changed then
		Replicator.touch(player, "quests")
	end
end

local function tellReady(player: Player, profile: Profile, stat: string, before: number, after: number)
	local function crossed(quest: any, base: number)
		if quest.stat == stat and before - base < quest.goal and after - base >= quest.goal then
			Replicator.notify(player, "good", "toast_quest_ready", { quest = "quest_" .. quest.id, goal = Format.number(quest.goal) })
		end
	end
	for _, group in { { profile.quests.daily.list, Quests.daily }, { profile.quests.weekly.list, Quests.weekly } } :: { any } do
		for _, row in group[1] do
			if not row.claimed then
				crossed(find(group[2], row.id), row.base)
			end
		end
	end
end

function QuestsService.tutorialDone(profile: Profile): boolean
	return Quests.tutorial[profile.quests.tutorial] == nil
end

-- Pays every step that is done, also several at once: a beginner may do things in another order.
local function advance(player: Player, profile: Profile)
	local quests = profile.quests
	local step = Quests.tutorial[quests.tutorial]
	while step and profile.stats[step.stat] - quests.tutorialBase >= step.goal do
		quests.tutorial += 1
		Replicator.touch(player, "quests")
		pay(player, step)
		KeeperService.xp(player, "tutorial", Keeper.XP.tutorial)
		step = Quests.tutorial[quests.tutorial]
	end
end

function QuestsService.bump(player: Player, stat: string, n: number?)
	local profile, by = Profiles.get(player), n or 1
	if not profile then
		return
	end
	local before = profile.stats[stat]
	assert(before, `unknown stat {stat}`)
	if not (by > 0 and by < math.huge) then
		return
	end
	profile.stats[stat] = before + by
	Replicator.touch(player, "stats")
	tellReady(player, profile, stat, before, before + by)
	for _, fn in QuestsService.onBump do
		task.spawn(fn, player, stat, before, before + by)
	end
	advance(player, profile)
end

function actions.ClaimQuest(player: Player, profile: Profile, id: string): (boolean, any)
	refresh(player, profile)
	local quests = profile.quests
	local row, defs = find(quests.daily.list, id), Quests.daily
	if not row then
		row, defs = find(quests.weekly.list, id), Quests.weekly
	end
	if not row then
		return false, "err_not_found"
	elseif row.claimed then
		return false, "err_claimed"
	end
	local quest = finished(profile, row, defs)
	if not quest then
		return false, "err_not_done"
	end
	row.claimed = true
	Replicator.touch(player, "quests")
	return true, pay(player, quest)
end

function actions.ClaimAchievement(player: Player, profile: Profile, id: string): (boolean, any)
	local def = find(Achievements, id)
	if not def then
		return false, "err_not_found"
	end
	local tier = profile.achievements[id] + 1
	if not def.tiers[tier] then
		return false, "err_claimed"
	elseif profile.stats[def.stat] < def.tiers[tier] then
		return false, "err_not_done"
	end
	profile.achievements[id] = tier
	Replicator.touch(player, "achievements")
	Profiles.earn(player, def.gems[tier], "achievement_" .. id, "gems")
	return true, { gems = def.gems[tier], tier = tier }
end

function QuestsService.onLoad(player: Player, profile: Profile)
	refresh(player, profile)
	advance(player, profile)
end

function QuestsService.start()
	while true do
		task.wait(ROLLOVER_CHECK)
		for _, player in Players:GetPlayers() do
			local profile = Profiles.get(player)
			if profile then
				refresh(player, profile)
			end
		end
	end
end

return QuestsService
