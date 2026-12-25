--!strict
-- Floating seed pods around the plaza: one touch catches one, and new ones keep drifting in.
local Players = game:GetService("Players")

local PODS, PODS_PER_PLAYER = 6, 2

return {
	tick = function(run: any)
		if run:count() < PODS + PODS_PER_PLAYER * #Players:GetPlayers() then
			local spot = run:freeSpot()
			if spot then
				run:add("pod", spot, 1)
			end
		end
	end,
	hit = function(): (number, string?)
		return 1, nil
	end,
}
