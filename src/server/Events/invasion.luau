--!strict
-- Wild wisps in the forest. They hop to another spot when shooed, and every few seconds on their own.
-- Each one hides an object and drops it when it has had enough.
local Players = game:GetService("Players")

local WISPS, WISPS_PER_PLAYER = 4, 2
local HITS = 3
local HOP_EVERY = 6

return {
	tick = function(run: any, now: number)
		if run:count() < WISPS + WISPS_PER_PLAYER * #Players:GetPlayers() then
			local spot = run:freeSpot()
			if spot then
				run:add("wisp", spot, HITS)
			end
		end
		if now >= run.nextAt then
			run.nextAt = now + HOP_EVERY
			for _, target in run.targets do
				target.position = run:freeSpot() or target.position
			end
			run:touch()
		end
	end,
	hit = function(run: any, _: Player, _: any, _: string, target: any): (number, string?)
		if target.hits <= 1 then
			run:leave("invasion", target.position)
		end
		target.position = run:freeSpot() or target.position
		return 1, nil
	end,
}
