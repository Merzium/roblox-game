--!strict
-- The drawing of a power, still on a card and alive on the big screen. Everything moves with tweens: no script per frame.
local TweenService = game:GetService("TweenService")
local Icons = require(script.Parent.Parent.Icons)
local Kit = require(script.Parent.Parent.Kit)
local Powers = require(script.Parent.Parent.Drawings.Powers)
local Theme = require(script.Parent.Parent.Theme)

local IN_OUT, LINEAR, SINE = Enum.EasingDirection.InOut, Enum.EasingStyle.Linear, Enum.EasingStyle.Sine
local function loop(inst: Instance, seconds: number, goal: { [string]: any }, back: boolean, style: Enum.EasingStyle?, rest: number?, dir: Enum.EasingDirection?)
	TweenService:Create(inst, TweenInfo.new(seconds, style or SINE, dir or IN_OUT, -1, back, rest or 0), goal):Play()
end

-- Fills `parent`, which should clip. px = side of the drawing.
return function(parent: Instance, id: string, px: number, alive: boolean?)
	local s = Powers[id]
	local sky = Kit.box(parent, { Name = "Sky", BackgroundColor3 = Theme.white, Size = UDim2.fromScale(1, 1), radius = 8 })
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(s.sky[1], s.sky[2]) }, sky)
	Icons.cartoon(parent, s.back, px)
	local actor = Icons.cartoon(parent, s.actor, px)
	actor.ZIndex = 3
	if s.front then
		Icons.cartoon(parent, s.front, px).ZIndex = 4
	end
	if not alive or Kit.still() then
		return
	end
	local at = UDim2.fromScale(0.5, 0.5)
	if s.move == "dash" then
		actor.Position = at - UDim2.fromScale(0.4, 0)
		loop(actor, 1.3, { Position = at }, false, Enum.EasingStyle.Quint, 0, Enum.EasingDirection.Out) -- shoots in and brakes, again and again
	elseif s.move == "leap" then
		actor.Position = at + UDim2.fromOffset(0, px * 0.1)
		loop(actor, 0.5, { Position = at - UDim2.fromOffset(0, px * 0.18) }, true, Enum.EasingStyle.Quad)
	elseif s.move == "sense" then
		local scale = Kit.new("UIScale", {}, actor)
		loop(scale, 0.6, { Scale = 1.16 }, true)
		for i = 1, 2 do -- waves that leave the eye
			local wave = Kit.box(parent, { Name = "Wave", ZIndex = 2, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(px * 0.4, px * 0.4), radius = px })
			local line = Kit.stroke(wave, px / 50, Theme.gem)
			loop(wave, 1.6, { Size = UDim2.fromOffset(px * 1.7, px * 1.7) }, false, LINEAR, i * 0.4)
			loop(line, 1.6, { Transparency = 1 }, false, LINEAR, i * 0.4)
		end
	elseif s.move == "glide" then
		actor.Position, actor.Rotation = at - UDim2.fromOffset(px * 0.12, px * 0.12), -9
		loop(actor, 1.3, { Position = at + UDim2.fromOffset(px * 0.12, px * 0.1), Rotation = 9 }, true)
	else -- the veil: the cloak closes and only the eyes stay
		local dark = Kit.box(parent, { Name = "Dark", ZIndex = 2, BackgroundColor3 = Theme.ink, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), radius = 8 })
		loop(dark, 1.1, { BackgroundTransparency = 0.25 }, true)
		loop(actor, 1.1, { Position = at - UDim2.fromOffset(0, px * 0.07) }, true)
	end
end
