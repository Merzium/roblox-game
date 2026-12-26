--!strict
-- Every plot earns more for a while.
local Events = require(game:GetService("ReplicatedStorage").Shared.Config.Events)
local CreatureService = require(script.Parent.Parent.Services.CreatureService)

return {
	start = function()
		CreatureService.setEvent(Events.DOUBLE)
	end,
	stop = function()
		CreatureService.setEvent(1)
	end,
}
