--!strict
-- Every plot earns more for a while, and golden wisps come to play in them: whoever shoos them gets paid.
local Players = game:GetService("Players")

local Cosmetics = require(game:GetService("ReplicatedStorage").Shared.Config.Cosmetics)
local Events = require(game:GetService("ReplicatedStorage").Shared.Config.Events)
local CreatureService = require(script.Parent.Parent.Services.CreatureService)
local IslandService = require(script.Parent.Parent.Services.IslandService)

local PER_PLOT = 2
local EVERY = 2.5 -- seconds between two arrivals
local ABOVE = Vector3.new(0, 4, 0)
local rng = Random.new()

return {
	start = function(run: any)
		run.homes = {} -- target id -> owner of the plot
		CreatureService.setEvent(Events.DOUBLE)
	end,
	tick = function(run: any, now: number)
		if now < run.nextAt then
			return
		end
		run.nextAt = now + EVERY
		for _, player in Players:GetPlayers() do
			local n = 0
			for id, owner in run.homes do
				if run.targets[id] == nil then
					run.homes[id] = nil
				elseif owner == player then
					n += 1
				end
			end
			-- over the decoration spots: always clear ground
			local at = if n < PER_PLOT then IslandService.position(player, "Decor/Decor" .. rng:NextInteger(1, Cosmetics.DECOR_SPOTS)) else nil
			if at then
				run.homes[run:add("wisp", at + ABOVE, 1)] = player
			end
		end
	end,
	hit = function(): (number, string?)
		return 1, nil
	end,
	stop = function()
		CreatureService.setEvent(1)
	end,
}
