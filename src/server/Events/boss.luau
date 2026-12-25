--!strict
-- A grumpy giant in the arena. Everyone throws food; richer food calms it more. It gets tougher with each new helper.
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Items = require(Shared.Config.Items)
local World = require(Shared.Config.World)
local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local CreatureService = require(Server.Services.CreatureService)

local HP, HP_PER_HELPER = 60, 180
local RANGE = 45 -- the giant is large, and food is thrown
local MAX_HIT = 0.08 -- share of the total calm one throw can give, so late-game food does not end it at once

return {
	failsOnTimeout = true,
	start = function(run: any)
		local spot = CollectionService:GetTagged("BossSpot")[1] :: BasePart?
		run.hp, run.maxHp, run.helpers = HP, HP, {} -- helpers by UserId: rejoining must not toughen it again
		local id = run:add("boss", if spot then spot.Position else World.Biomes.arena.center, math.huge)
		run.targets[id].range = RANGE
	end,
	hit = function(run: any, player: Player, profile: any): (number, string?)
		local food = CreatureService.plentifulFood(profile)
		if not food or not Profiles.takeItem(player, food, 1) then
			return 0, "err_no_food"
		end
		if not run.helpers[player.UserId] then
			run.helpers[player.UserId] = true
			run.hp += HP_PER_HELPER
			run.maxHp += HP_PER_HELPER
		end
		local calm = math.min(Items.byId[food].growth :: number, run.maxHp * MAX_HIT, run.hp)
		run.hp -= calm
		if run.hp <= 0 then
			run.success = true
		end
		return calm, nil
	end,
}
