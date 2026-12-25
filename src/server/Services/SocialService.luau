--!strict
-- Kudos, reputation, the friend bonus and player settings.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local ProfileSchema = require(script.Parent.Parent.ProfileSchema)
local Profiles = require(script.Parent.Parent.Profiles)
local Replicator = require(script.Parent.Parent.Replicator)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
local SocialService = { actions = {} }
local actions = SocialService.actions :: { [string]: any }
local friendsHere: { [Player]: { [Player]: boolean } } = {}

-- True while a Roblox friend is in the same server (Balance.FRIEND_BONUS).
function SocialService.hasFriend(player: Player): boolean
	return next(friendsHere[player] or {}) ~= nil
end

local function givenToday(profile: Profile): { [string]: boolean }
	local log, today = profile.kudosLog, QuestsService.today()
	if log.day ~= today then
		log.day, log.to = today, {}
	end
	return log.to
end

local function kudosLeft(profile: Profile): number
	local n = Balance.KUDOS_PER_DAY
	for _ in givenToday(profile) do
		n -= 1
	end
	return math.max(n, 0)
end

function actions.GiveKudos(player: Player, profile: Profile, target: Player): (boolean, any)
	local key = tostring(target.UserId)
	if target == player then
		return false, "err_self"
	elseif not Profiles.get(target) then
		return false, "err_not_found"
	elseif givenToday(profile)[key] then
		return false, "err_kudos_given"
	elseif kudosLeft(profile) <= 0 then
		return false, "err_kudos_empty"
	end
	givenToday(profile)[key] = true
	Replicator.touch(player, "kudos")
	QuestsService.bump(player, "kudosGiven")
	QuestsService.bump(target, "kudosReceived")
	Replicator.fx(target, "Kudos", { from = player.DisplayName })
	Replicator.notify(target, "good", "toast_kudos", { name = player.DisplayName })
	return true, nil
end

function actions.SetSetting(player: Player, profile: Profile, key: string, value: string): (boolean, any)
	local values = ProfileSchema.SETTINGS[key]
	if not values or not table.find(values, value) then
		return false, "err_bad_request"
	end
	profile.settings[key] = value
	Replicator.touch(player, "settings")
	return true, nil
end

local function link(a: Player, b: Player, on: boolean?)
	if friendsHere[a] and friendsHere[b] or not on then
		for me, other in { [a] = b, [b] = a } do
			if friendsHere[me] then
				friendsHere[me][other] = on
				Replicator.touch(me, "income")
			end
		end
	end
end

function SocialService.init()
	Replicator.derive("kudos", function(_, profile)
		return kudosLeft(profile)
	end)
	Replicator.observe("stats", function(player, profile)
		player:SetAttribute("Reputation", profile.stats.kudosReceived + profile.stats.defended)
	end)
	Replicator.observe("passes", function(player, profile)
		player:SetAttribute("Vip", profile.passes.vip == true)
	end)
end

function SocialService.onLoad(player: Player)
	friendsHere[player] = {}
	for other in table.clone(friendsHere) do
		if other ~= player then
			task.spawn(function()
				local ok, friends = pcall(player.IsFriendsWithAsync, player, other.UserId)
				if ok and friends then
					link(player, other, true)
				end
			end)
		end
	end
end

function SocialService.onLeave(player: Player)
	for other in friendsHere[player] or {} do
		link(player, other, nil)
	end
	friendsHere[player] = nil
end

function SocialService.start()
	local day = QuestsService.today()
	while true do
		task.wait(30)
		if day ~= QuestsService.today() then
			day = QuestsService.today()
			for _, player in Players:GetPlayers() do
				Replicator.touch(player, "kudos")
			end
		end
	end
end

return SocialService
