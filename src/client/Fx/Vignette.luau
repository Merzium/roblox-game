--!strict
-- Colour closing in from the edges of the screen. flash = once and gone; hold = stays until released, beating at `beat` per second.
--   Vignette.flash(color, seconds, strength)   Vignette.hold("steal", { color = c, strength = 0.5, beat = 1 }?)   nil releases
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Anim = require(script.Parent.Anim)

export type Held = { color: Color3, strength: number, beat: number? }
local Vignette = {}
local EDGES: { any } = { -- position, size, angle at which it fades towards the middle
	{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.3), 90 }, { UDim2.fromScale(0, 0.7), UDim2.fromScale(1, 0.3), -90 },
	{ UDim2.fromScale(0, 0), UDim2.fromScale(0.2, 1), 0 }, { UDim2.fromScale(0.8, 0), UDim2.fromScale(0.2, 1), 180 },
}
local gui: ScreenGui?
local edges: { Frame } = {}
local held: { [string]: Held } = {}
local spark: { color: Color3, strength: number, left: number, length: number }?
local shown, shade = 0, Color3.new()
local stop: (() -> ())?

local function screen()
	if gui and gui.Parent then
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder = "FxVignette", true, false, 5 -- under the interface
	table.clear(edges)
	for _, e in EDGES do
		local f = Instance.new("Frame")
		f.Position, f.Size, f.BorderSizePixel, f.BackgroundTransparency = e[1], e[2], 0, 1
		local fall = Instance.new("UIGradient")
		fall.Rotation, fall.Transparency = e[3], NumberSequence.new(0, 1)
		fall.Parent = f
		f.Parent = g
		table.insert(edges, f)
	end
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = g
end

local function frame(t: number, dt: number)
	local want = 0
	for _, h in held do
		local pulse = if h.beat and not GuiService.ReducedMotionEnabled then 0.45 + 0.55 * math.max(0, math.sin(t * h.beat * math.pi * 2)) ^ 3 else 1
		if h.strength * pulse > want then
			want, shade = h.strength * pulse, h.color
		end
	end
	local s = spark
	if s then
		s.left -= dt
		local level = s.strength * math.max(s.left / s.length, 0)
		if level > want then
			want, shade = level, s.color
		end
		if s.left <= 0 then
			spark = nil
		end
	end
	shown += (want - shown) * math.min(1, dt * 14)
	for _, f in edges do
		f.BackgroundColor3, f.BackgroundTransparency = shade, 1 - shown
	end
	if want == 0 and shown < 0.01 and not next(held) and stop then
		for _, f in edges do
			f.BackgroundTransparency = 1
		end
		stop()
		stop = nil
	end
end

local function wake()
	screen()
	stop = stop or Anim.loop(frame)
end

function Vignette.flash(color: Color3, seconds: number, strength: number)
	spark = { color = color, strength = strength, left = seconds, length = seconds }
	wake()
end

function Vignette.hold(key: string, look: Held?)
	held[key] = look :: any
	if look then
		wake()
	end
end

return Vignette
