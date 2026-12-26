--!strict
-- Name of the place carved over the world: a short line when crossing into it, a full cinema frame when it opens.
local Kit = require(script.Parent.Kit)
local Screen = require(script.Parent.Screen)
local Theme = require(script.Parent.Theme)

local current: Frame? = nil

return function(root: Frame, name: string, color: Color3, above: string?)
	if current then
		current:Destroy()
	end
	local small, stay = Screen.compact, if above then 3 else 1.9
	local size = if small then 44 else 72
	local layer = Kit.group(root, { Name = "PlaceTitle", ZIndex = 8, Size = UDim2.fromScale(1, 1) })
	current = layer
	local bars = {}
	if above then
		for i = 0, 1 do
			bars[i + 1] = Kit.box(layer, { BackgroundColor3 = Theme.ink, AnchorPoint = Vector2.new(0.5, i), Position = UDim2.fromScale(0.5, i), Size = UDim2.new(1.4, 0, 0, 0) })
			Kit.tween(bars[i + 1], 0.35, { Size = UDim2.new(1.4, 0, 0, if small then 40 else 84) }, Enum.EasingStyle.Quint)
		end
	end
	local g = Kit.group(layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if above then 0.42 else 0.3), Size = UDim2.new(0.8, 0, 0, size + 44) })
	if above then
		Kit.text(g, above, if small then 20 else 26, { Name = "Above", outlined = true, center = true, TextColor3 = Theme.gold, Position = UDim2.fromOffset(0, -14), Size = UDim2.new(1, 0, 0, if small then 20 else 26) })
	end
	Kit.text(g, name, size, { Name = "Place", title = true, outlined = true, center = true, TextColor3 = color:Lerp(Theme.white, 0.6), Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, size) })
	local line = Kit.box(g, { BackgroundColor3 = Theme.gold, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(0, 4), radius = 2, line = 2 })
	Kit.tween(line, 0.6, { Size = UDim2.fromOffset(if small then 260 else 420, 4) }, Enum.EasingStyle.Quint)
	local pop = Kit.new("UIScale", { Scale = 0.7 }, g)
	Kit.tween(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(stay, function()
		if current == layer then
			Kit.tween(pop, 0.2, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			for _, bar in bars do
				Kit.tween(bar, 0.25, { Size = UDim2.new(1.4, 0, 0, 0) })
			end
			task.wait(0.25)
			if current == layer then
				current = nil
			end
			layer:Destroy()
		end
	end)
end
