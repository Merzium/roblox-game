--!strict
-- A grumpy giant sits on a hoard in the arena. Everyone throws orbs of light at it; when it tires it drops the lot.
-- It gets tougher with each new helper, and drops more too.
local CollectionService = game:GetService("CollectionService")

local World = require(game:GetService("ReplicatedStorage").Shared.Config.World)

local HP, HP_PER_HELPER = 20, 45 -- throws
local RANGE = 45 -- the giant is large, and things are thrown
local LOOT, LOOT_PER_HELPER = 3, 2

return {
	failsOnTimeout = true,
	start = function(run: any)
		local spot = CollectionService:GetTagged("BossSpot")[1] :: BasePart?
		run.hp, run.maxHp, run.helpers, run.loot = HP, HP, {}, LOOT -- helpers by UserId: rejoining must not toughen it again
		local id = run:add("boss", if spot then spot.Position else World.Biomes.arena.center, math.huge)
		run.targets[id].range = RANGE
	end,
	hit = function(run: any, player: Player): (number, string?)
		if not run.helpers[player.UserId] then
			run.helpers[player.UserId] = true
			run.hp += HP_PER_HELPER
			run.maxHp += HP_PER_HELPER
			run.loot += LOOT_PER_HELPER
		end
		run.hp -= 1
		if run.hp <= 0 then
			run.success = true
			for _ = 1, run.loot do
				local spot = run:freeSpot()
				if spot then
					run:leave("boss", spot)
				end
			end
		end
		return 1, nil
	end,
}
