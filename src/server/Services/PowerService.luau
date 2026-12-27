--!strict
-- Using a power: the movement itself happens on the client, here only whether it may be used, Veil, and telling the others.
local Shared = game:GetService("ReplicatedStorage").Shared
local Keeper = require(Shared.Config.Keeper)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local IslandService = require(script.Parent.IslandService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)

local actions: { [string]: any } = {}
local PowerService = { actions = actions }

local JITTER = 0.2 -- two honest uses can arrive this much closer than they left
local SOONER = { dash = "nimble", veil = "nimble", sense = "tracker" } :: { [string]: string } -- talents that shorten the wait

local readyAt: { [Player]: { [string]: number } } = {}

function actions.UsePower(player: Player, profile: Profiles.Profile, id: string): (boolean, any)
	local power, now = Keeper.powerById[id], os.clock()
	local ready = readyAt[player]
	if not power or not ready then
		return false, "err_not_found"
	elseif not Keeper.has(Keeper.level(profile.xp), id) then
		return false, "err_power_level"
	elseif not IslandService.characterPosition(player) then
		return false, "err_dead"
	elseif now < (ready[id] or 0) - JITTER then
		return false, "err_cooldown"
	end
	local talent = SOONER[id]
	local cooldown = power.cooldown * (1 - (if talent then KeeperService.talent(player, talent) else 0))
	ready[id] = math.max(now, ready[id] or 0) + cooldown -- arriving early does not make the next one earlier
	if id == "veil" then
		player:SetAttribute("Veil", workspace:GetServerTimeNow() + power.duration)
	end
	QuestsService.bump(player, "powers", 1)
	for _, other in game:GetService("Players"):GetPlayers() do
		if other ~= player then
			Replicator.fx(other, "Power", { player = player.UserId, id = id })
		end
	end
	return true, { cooldown = cooldown }
end

function PowerService.onLoad(player: Player)
	readyAt[player] = {}
	player:SetAttribute("Veil", 0)
end

function PowerService.onLeave(player: Player)
	readyAt[player] = nil
end

return PowerService
