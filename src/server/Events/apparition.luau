--!strict
-- One Legendary or better in the plaza for the whole server. First to pick it has it... until someone snatches it.
local CreatureService = require(script.Parent.Parent.Services.CreatureService)
local DropService = require(script.Parent.Parent.Services.DropService)

return {
	failsOnTimeout = true,
	start = function(run: any)
		local spot = DropService.freeSpot("lobby")
		if spot then
			run:leave("apparition", spot, run.endsAt - CreatureService.now())
		else
			run.success = false
		end
	end,
	pick = function(run: any, _: Player, drop: DropService.Drop): number
		if drop.event ~= "apparition" then
			return 0
		end
		run.success = true
		return 1
	end,
}
