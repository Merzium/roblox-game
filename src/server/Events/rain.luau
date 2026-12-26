--!strict
-- Better objects keep landing all over the plaza. Every one picked counts.
local Players = game:GetService("Players")

local DropService = require(script.Parent.Parent.Services.DropService)

local EVERY = 1.5

return {
	tick = function(run: any, now: number)
		if now >= run.nextAt then
			run.nextAt = now + EVERY / math.max(1, #Players:GetPlayers() / 3)
			local spot = DropService.freeSpot("lobby")
			if spot then
				run:leave("rain", spot, 45)
			end
		end
	end,
	pick = function(_: any, _: Player, drop: DropService.Drop): number
		return if drop.event == "rain" then 1 else 0
	end,
}
