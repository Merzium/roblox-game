--!strict
-- Restless: a ring shows from where it notices you. Step in and it trembles under a "!" until it jumps away in a puff of smoke.
-- The dots over it are the jumps it has left; without any it sways dizzy under a bouncing arrow: go!
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tempers = require(ReplicatedStorage.Shared.Config.Tempers)

local Fx = script.Parent.Parent
local Audio = require(Fx.Parent.Controllers.AudioController)
local Creatures = require(Fx.Parent.Controllers.CreatureController) :: any
local Emit = require(Fx.Emit)
local Ring = require(Fx.Ring)
local Sign = require(Fx.Sign)

local rules = Tempers.restless
local CALM, WARN, GO = Color3.fromRGB(196, 178, 255), Color3.fromRGB(255, 178, 58), Color3.fromRGB(126, 232, 96)
local STARS, TIRED_RING = 3, 6

return function(d: any)
	local total = rules.hops[d.tier]
	local height = Creatures.height(d.id)
	local ring: Ring.Ring?, at, wide = nil, Vector3.zero, 0
	local mark = Sign.new(d.position, { text = "!", px = 76, color = WARN })
	local pips = Sign.new(d.position, { px = 10 })
	local arrow = Sign.new(d.position, { icon = "arrow", turn = 90, px = 52 })
	local stars: { Part } = {}
	local alarmed = false

	local function frame(now: number, t: number)
		local tired, nervous = d.hops == 0, d.hopAt > 0
		local radius = if tired then TIRED_RING else rules.notice
		if at ~= d.position or wide ~= radius then -- it is somewhere else now
			if ring then
				ring:destroy()
			end
			at, wide = d.position, radius
			ring = Ring.new(at, radius, CALM)
			height = Creatures.height(d.id)
		end
		local top = at + Vector3.new(0, height + 1.8, 0)
		if nervous and not alarmed then
			Audio.play("warn", { at = at, pitch = 1.2 })
		end
		alarmed = nervous
		Creatures.feel(d.id, if tired then "tired" elseif nervous then "nervous" else "calm")
		local left = if nervous then math.clamp((d.hopAt - now) / rules.wait, 0, 1) else 1
		assert(ring):set(left, if tired then GO elseif nervous then WARN else CALM)
		mark:show(nervous)
		mark:move(top + Vector3.new(math.sin(t * 60) * 0.12, 1.4 + math.sin(t * 24) * 0.25, 0))
		pips:show(not tired)
		pips:dots(d.hops, total, WARN)
		pips:move(top)
		arrow:show(tired)
		arrow:move(top + Vector3.new(0, 1.6 + math.abs(math.sin(t * 5)) * 1.2, 0))
		if tired then
			for i = 1, STARS do
				local star = stars[i]
				if not star then
					star = Instance.new("Part")
					star.Name, star.Anchored, star.Size = "DizzyStar", true, Vector3.one * 0.5
					star.CanCollide, star.CanQuery, star.CanTouch, star.CastShadow = false, false, false, false
					star.Material, star.Color = Enum.Material.Neon, Color3.fromRGB(255, 224, 120)
					star.Parent = Emit.root()
					stars[i] = star
				end
				local a = t * 4 + i / STARS * math.pi * 2
				star.CFrame = CFrame.new(top + Vector3.new(math.cos(a) * 1.8, -0.7 + math.sin(a * 2) * 0.2, math.sin(a) * 1.8)) * CFrame.Angles(a, a, 0.8)
			end
		end
	end
	return {
		frame = frame,
		stop = function()
			if ring then
				ring:destroy()
			end
			mark:destroy()
			pips:destroy()
			arrow:destroy()
			for _, star in stars do
				star:Destroy()
			end
			Creatures.feel(d.id, "")
		end,
	}
end
