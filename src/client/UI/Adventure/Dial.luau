--!strict
-- A disc or a ring that empties clockwise, out of two halves: each one is a gradient with a hard edge that turns, so the engine
-- moves it and no script runs per frame.
local TweenService = game:GetService("TweenService")
local Kit = require(script.Parent.Parent.Kit)

export type Dial = { root: Frame, set: (fraction: number) -> (), run: (fraction: number, seconds: number) -> () }
local EDGE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) })

-- ring = thickness of the line; nil fills the disc. props: Position, AnchorPoint, ZIndex...
return function(parent: Instance, size: number, color: Color3, ring: number?, props: { [string]: any }): Dial
	props.Name, props.Size = "Dial", UDim2.fromOffset(size, size)
	local root = Kit.group(parent, props)
	local halves: { UIGradient } = {}
	for i = 0, 1 do -- 0 = left, 1 = right
		local clip = Kit.group(root, { ClipsDescendants = true, Position = UDim2.fromScale(i / 2, 0), Size = UDim2.fromScale(0.5, 1) })
		local inset = ring or 0
		local disc = Kit.box(clip, { BackgroundColor3 = color, BackgroundTransparency = if ring then 1 else 0, Position = UDim2.new(-i, inset, 0, inset), Size = UDim2.new(2, -2 * inset, 1, -2 * inset), radius = size })
		local target: Instance = if ring then Kit.stroke(disc, ring, color) else disc
		halves[i + 1] = Kit.new("UIGradient", { Transparency = EDGE }, target)
	end
	local left, right = halves[1], halves[2]
	local playing: { Tween } = {}
	local token = 0
	local function set(fraction: number)
		token += 1
		for _, t in playing do
			t:Cancel()
		end
		table.clear(playing)
		local gone = 1 - math.clamp(fraction, 0, 1)
		root.Visible = gone < 1
		right.Rotation = 180 + 360 * math.min(gone, 0.5)
		left.Rotation = 180 + 360 * math.max(gone, 0.5)
	end
	local function turn(half: UIGradient, seconds: number, to: number)
		local t = TweenService:Create(half, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Rotation = to })
		table.insert(playing, t)
		t:Play()
	end
	return {
		root = root,
		set = set,
		run = function(fraction: number, seconds: number)
			set(fraction)
			if fraction <= 0 or seconds <= 0 then
				set(0)
				return
			end
			local mine = token
			local first = math.max(0, fraction - 0.5) / fraction * seconds -- time the right half takes
			if first > 0 then
				turn(right, first, 360)
			end
			task.delay(first, function()
				if mine == token and root.Parent then
					turn(left, seconds - first, 540)
				end
			end)
			task.delay(seconds, function()
				if mine == token then
					root.Visible = false
				end
			end)
		end,
	}
end
