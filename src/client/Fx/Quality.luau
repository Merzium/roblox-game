--!strict
-- Device tier: 1 = phone / low graphics, 2 = medium, 3 = high. Re-read every few seconds because players change it.
local UserInputService = game:GetService("UserInputService")

local Quality = { tier = 3 }
local COUNT = { 0.45, 0.75, 1 } -- particle count multiplier
local EMITTERS = { 28, 60, 100 } -- hard cap of simultaneous burst emitters

function Quality.refresh()
	local level = 0 -- 0 = automatic: Roblox does not expose the level it picked
	pcall(function()
		level = (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value
	end)
	local tier = if level == 0 then 3 elseif level <= 3 then 1 elseif level <= 6 then 2 else 3
	Quality.tier = if UserInputService.TouchEnabled then math.min(tier, if level >= 7 then 2 else 1) else tier
end

function Quality.count(n: number): number
	return math.max(1, math.floor(n * COUNT[Quality.tier] + 0.5))
end
function Quality.cap(): number
	return EMITTERS[Quality.tier]
end

Quality.refresh()
return Quality
