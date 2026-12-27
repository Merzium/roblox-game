--!strict
-- What was just earned travels to the counter that shows it. A counter says where it is with `at`; the last one drawn wins
-- (the wallet of an open window, then the HUD again).
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Screen = require(script.Parent.Screen)

local Flights = {}
local MOST = 6
local root: Frame
local targets: { [string]: { GuiObject } } = {}

function Flights.start(r: Frame)
	root = r
end

-- what: "coin" | "gem" | "points" (XP). Returns the way to forget it.
function Flights.at(what: string, counter: GuiObject): () -> ()
	targets[what] = targets[what] or {}
	table.insert(targets[what], counter)
	return function()
		local i = table.find(targets[what], counter)
		if i then
			table.remove(targets[what], i)
		end
	end
end

local function centre(inst: GuiObject): Vector2
	return (inst.AbsolutePosition + inst.AbsoluteSize / 2 - root.AbsolutePosition) / Screen.scale
end

function Flights.go(from: GuiObject, what: string, amount: number)
	local list = targets[what]
	local goal = list and list[#list]
	if not goal or amount <= 0 or Kit.still() then
		return
	end
	local a, b = centre(from), centre(goal)
	for i = 1, math.clamp(math.ceil(amount), 1, if what == "coin" then MOST else 4) do
		task.delay((i - 1) * 0.05, function()
			if not goal.Parent then
				return
			end
			local turn = i * 2.4
			local icon = Icons.new(root, what, 34, { Name = "Flight", ZIndex = 60, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(a.X, a.Y) })
			Kit.tween(icon, 0.24, { Position = UDim2.fromOffset(a.X + math.cos(turn) * 54, a.Y + math.sin(turn) * 40) }, Enum.EasingStyle.Quad)
			task.wait(0.26)
			Kit.tween(icon, 0.42, { Position = UDim2.fromOffset(b.X, b.Y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.42)
			icon:Destroy()
			if goal.Parent then
				Kit.scale(goal, 1.2, 0.05)
				task.delay(0.05, Kit.scale, goal, 1, 0.25, Enum.EasingStyle.Back)
			end
		end)
	end
end

return Flights
