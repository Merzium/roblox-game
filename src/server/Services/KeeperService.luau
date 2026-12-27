--!strict
-- The player's own level: XP with its chain, talents, and what other services ask about both.
-- It requires no other service, so all of them can use it. Where most XP comes from is in XpService.
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Keeper = require(Shared.Config.Keeper)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)

type Profile = Profiles.Profile

local actions: { [string]: any } = {}
local KeeperService = { actions = actions }

local announcing: { [Player]: number } = {} -- level before the ones not announced yet

local function show(player: Player, level: number)
	player:SetAttribute("Level", level)
	player:SetAttribute("Rank", Keeper.rank(level))
end

-- One celebration, however many levels and XP calls came together.
local function announce(player: Player)
	local from, profile = announcing[player], Profiles.get(player)
	announcing[player] = nil
	if not from or not profile then
		return
	end
	local level, powers = Keeper.level(profile.xp), {}
	for _, power in Keeper.powers do
		if power.level > from and power.level <= level then
			table.insert(powers, power.id)
		end
	end
	Replicator.fx(player, "KeeperLevel", { level = level, rank = Keeper.rank(level), rankUp = Keeper.rank(level) > Keeper.rank(from), powers = powers })
	Replicator.fxAll("KeeperUp", { player = player, level = level })
end

-- kind = a key of Keeper.XP. `amount` is before the talent and the chain. `at` = where it happened.
function KeeperService.xp(player: Player, kind: string, amount: number, at: Vector3?)
	local profile = Profiles.get(player)
	if not profile or not (amount > 0 and amount < math.huge) then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local chain = if now <= ((player:GetAttribute("ChainUntil") :: number?) or 0) then (player:GetAttribute("Chain") :: number?) or 0 else 0
	local gained = math.floor(amount * (1 + KeeperService.talent(player, "insight")) * (1 + chain * Keeper.CHAIN_STEP) + 0.5)
	local before = Keeper.level(profile.xp)
	profile.xp += gained
	Replicator.touch(player, "xp")
	player:SetAttribute("Chain", math.min(Keeper.CHAIN_MAX, chain + (if Keeper.CHAIN_LINKS[kind] then 1 else 0)))
	player:SetAttribute("ChainUntil", now + Keeper.CHAIN_SECONDS)
	Replicator.fx(player, "Xp", { amount = gained, chain = chain, at = at })
	local level = Keeper.level(profile.xp)
	if level > before then
		show(player, level)
		if not announcing[player] then
			announcing[player] = before
			task.defer(announce, player)
		end
	end
end

function KeeperService.level(player: Player): number
	local profile = Profiles.get(player)
	return if profile then Keeper.level(profile.xp) else 1
end

-- Effect of a talent as a share: 0.12 = 12 %.
function KeeperService.talent(player: Player, id: string): number
	local profile = Profiles.get(player)
	return if profile then Keeper.talent(profile.talents, id) else 0
end

function KeeperService.veiled(player: Player): boolean
	return ((player:GetAttribute("Veil") :: number?) or 0) > Workspace:GetServerTimeNow()
end

function actions.SpendTalent(player: Player, profile: Profile, id: string): (boolean, any)
	local talent = Keeper.talentById[id]
	if not talent then
		return false, "err_not_found"
	elseif profile.talents[id] >= talent.max then
		return false, "err_max"
	elseif Keeper.points(Keeper.level(profile.xp), profile.talents) < 1 then
		return false, "err_no_points"
	end
	profile.talents[id] += 1
	Replicator.touch(player, "talents")
	return true, { points = Keeper.points(Keeper.level(profile.xp), profile.talents) }
end

function actions.ResetTalents(player: Player, profile: Profile): (boolean, any)
	for id in profile.talents do
		profile.talents[id] = 0
	end
	Replicator.touch(player, "talents")
	return true, { points = Keeper.points(Keeper.level(profile.xp), profile.talents) }
end

function KeeperService.onLoad(player: Player, profile: Profile)
	show(player, Keeper.level(profile.xp))
	player:SetAttribute("Chain", 0)
	player:SetAttribute("ChainUntil", 0)
end

function KeeperService.onLeave(player: Player)
	announcing[player] = nil
end

return KeeperService
