--!strict
-- The whole server together: pick up a number of objects anywhere on the map before the time runs out.
local Players = game:GetService("Players")

local GOAL, GOAL_PER_PLAYER = 4, 6

return {
	failsOnTimeout = true,
	start = function(run: any)
		run.maxHp = GOAL + GOAL_PER_PLAYER * #Players:GetPlayers()
		run.hp = run.maxHp
	end,
	pick = function(run: any): number
		run.hp -= 1
		if run.hp <= 0 then
			run.success = true
		end
		return 1
	end,
}
