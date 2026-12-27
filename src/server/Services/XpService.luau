--!strict
-- What gives XP outside of the services that call KeeperService.xp themselves: catches, counters and opened zones.
local Shared = game:GetService("ReplicatedStorage").Shared
local Economy = require(Shared.Logic.Economy)
local Keeper = require(Shared.Config.Keeper)
local Tempers = require(Shared.Config.Tempers)

local Replicator = require(script.Parent.Parent.Replicator)
local CarryService = require(script.Parent.CarryService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)

-- counter -> kind of XP, paid for each unit
local COUNTERS = { placed = "place", expanded = "land", eventPoints = "eventPoint", stolen = "steal", defended = "defend", rebirths = "rebirth" }

local XpService = {}
local seen: { [Player]: { [string]: boolean } } = {} -- zones open so far

function XpService.init()
	table.insert(CarryService.onPick, function(player: Player, drop: any)
		if drop.spilled then -- dropped by somebody and picked again
			return
		end
		local won = if (drop.won or 0) ~= 0 then Tempers.XP else 1
		KeeperService.xp(player, "catch", Keeper.XP.catch[Economy.rarityOf(drop.species).order] * won, drop.position)
	end)
	table.insert(QuestsService.onBump, function(player: Player, stat: string, before: number, after: number)
		local kind = COUNTERS[stat]
		if kind then
			KeeperService.xp(player, kind, (Keeper.XP :: any)[kind] * (after - before))
		end
	end)
	Replicator.observe("biomes", function(player: Player, profile: any)
		local before = seen[player]
		seen[player] = table.clone(profile.biomes)
		for id in if before then profile.biomes else {} do
			if not before[id] then
				KeeperService.xp(player, "zone", Keeper.XP.zone)
			end
		end
	end)
end

function XpService.onLeave(player: Player)
	seen[player] = nil
end

return XpService
