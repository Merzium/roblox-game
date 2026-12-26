--!strict
-- Meteors fall on the arena. `landsAt` lets the client draw the fall; from then on they can be broken open: each one holds an object.
local Players = game:GetService("Players")

local FALL_SECONDS, EVERY = 2.5, 3
local METEORS, METEORS_PER_PLAYER = 5, 1
local HITS = 4

return {
	tick = function(run: any, now: number)
		if now >= run.nextAt and run:count() < METEORS + METEORS_PER_PLAYER * #Players:GetPlayers() then
			local spot = run:freeSpot()
			if spot then
				run.nextAt = now + EVERY
				run:add("meteor", spot, HITS, now + FALL_SECONDS)
			end
		end
	end,
	hit = function(run: any, _: Player, _: any, _: string, target: any): (number, string?)
		if target.hits <= 1 then
			run:leave("meteor", target.position)
		end
		return 1, nil
	end,
}
