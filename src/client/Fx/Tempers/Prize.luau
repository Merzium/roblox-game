--!strict
-- Won. Mine: a golden ring that runs out while only I may take it, and an arrow that says "here". Somebody else's: a red ring.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tempers = require(ReplicatedStorage.Shared.Config.Tempers)

local Fx = script.Parent.Parent
local Creatures = require(Fx.Parent.Controllers.CreatureController) :: any
local Ring = require(Fx.Ring)
local Sign = require(Fx.Sign)

local GOLD, NO = Color3.fromRGB(255, 214, 82), Color3.fromRGB(196, 84, 104)

return function(d: any)
	local mine = d.won == Players.LocalPlayer.UserId
	local color = if mine then GOLD else NO
	local ring = Ring.new(d.position, 6, color, if mine then 0 else 0.4)
	local arrow = if mine then Sign.new(d.position, { icon = "arrow", turn = 90, px = 60 }) else nil
	Creatures.feel(d.id, "calm")
	return {
		frame = function(now: number, t: number)
			local left = d.wonUntil - now
			ring:set(if left > 0 then left / Tempers.HOLD else 0)
			if arrow then
				arrow:move(d.position + Vector3.new(0, Creatures.height(d.id) + 3.4 + math.abs(math.sin(t * 5.5)) * 1.4, 0))
			end
		end,
		stop = function()
			ring:destroy()
			if arrow then
				arrow:destroy()
			end
			Creatures.feel(d.id, "")
		end,
	}
end
