--!strict
-- A Legendary or better hides in the plaza behind a ring of wisps. Everybody shoos them away together; then it shows itself
-- and the first to pick it has it... until someone snatches it.
local Players = game:GetService("Players")

local CreatureService = require(script.Parent.Parent.Services.CreatureService)
local DropService = require(script.Parent.Parent.Services.DropService)

local WISPS, WISPS_PER_PLAYER = 5, 3 -- to shoo in all
local AT_ONCE, AT_ONCE_PER_PLAYER = 3, 1
local FINDER = 3 -- points for picking it up

return {
	failsOnTimeout = true,
	start = function(run: any)
		run.maxHp = WISPS + WISPS_PER_PLAYER * #Players:GetPlayers()
		run.hp = run.maxHp
	end,
	tick = function(run: any)
		if run.hp > 0 then
			while run:count() < math.min(run.hp, AT_ONCE + AT_ONCE_PER_PLAYER * #Players:GetPlayers()) do
				local spot = run:freeSpot()
				if not spot then
					break
				end
				run:add("wisp", spot, 1)
			end
		elseif not run.shown then
			local spot = DropService.freeSpot("lobby")
			if spot then
				run.shown = true
				run:leave("apparition", spot, run.endsAt - CreatureService.now())
			end
		end
	end,
	hit = function(run: any): (number, string?)
		run.hp -= 1
		return 1, nil
	end,
	pick = function(run: any, _: Player, drop: DropService.Drop): number
		if drop.event ~= "apparition" or drop.spilled then
			return 0
		end
		run.success = true
		return FINDER
	end,
}
