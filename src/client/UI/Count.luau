--!strict
-- Rolls a label from one number to another; growing makes it jump. One roll per label: a new one takes over.
local RunService = game:GetService("RunService")
local Kit = require(script.Parent.Kit)

local running: { [TextLabel]: number } = setmetatable({}, { __mode = "k" }) :: any

return function(label: TextLabel, from: number, to: number, format: (number) -> string, seconds: number?)
	local mine = (running[label] or 0) + 1
	running[label] = mine
	if from == to or Kit.still() then
		label.Text = format(to)
		return
	end
	if to > from then
		Kit.scale(label, 1.16, 0.08)
		task.delay(0.08, Kit.scale, label, 1, 0.3, Enum.EasingStyle.Back)
	end
	local start, length = os.clock(), seconds or 0.45
	while running[label] == mine and label.Parent do
		local a = math.min(1, (os.clock() - start) / length)
		label.Text = format(if a >= 1 then to else from + (to - from) * (1 - (1 - a) ^ 2))
		if a >= 1 then
			return
		end
		RunService.RenderStepped:Wait()
	end
end
