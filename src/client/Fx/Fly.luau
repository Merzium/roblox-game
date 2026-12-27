--!strict
-- Things that travel: coins fly from the world to the HUD counter or into the player, orbs of light to the colossus.
local Players = game:GetService("Players")
local Anim = require(script.Parent.Anim)
local Emit = require(script.Parent.Emit)
local Quality = require(script.Parent.Quality)
local Where = require(script.Parent.Where)

local Fly = {}
local MOST = { 6, 11, 16 } -- coins at once, by tier
local SPILL = { 6, 12, 18 }
local GOLD, GOLD_EDGE, LIGHT = Color3.fromRGB(255, 208, 62), Color3.fromRGB(196, 112, 20), Color3.fromRGB(236, 248, 255)
local freeParts: { Part }, freeCoins: { Frame } = {}, {}
local gui: ScreenGui?
local rng = Random.new()

local function takePart(): Part
	local p = table.remove(freeParts)
	if not p then
		p = Instance.new("Part")
		p.Name, p.Anchored = "FlyItem", true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	end
	return p :: Part
end

-- Coins jump out of something in the world, hang for a moment and run into the player.
function Fly.spill(from: Vector3, each: ((i: number) -> ())?)
	for i = 1, SPILL[Quality.tier] do
		local a, out = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(2, 5.5)
		local top = from + Vector3.new(math.cos(a) * out, rng:NextNumber(3, 7), math.sin(a) * out)
		task.delay(i * 0.03, function()
			local p = takePart()
			p.Shape, p.Material, p.Color, p.Size = Enum.PartType.Cylinder, Enum.Material.Neon, GOLD, Vector3.new(0.16, 0.8, 0.8)
			p.CFrame, p.Parent = CFrame.new(from), Emit.root()
			Anim.run(0.95 + i * 0.02, function(u)
				local up, go = math.min(1, u / 0.45), math.max(0, u - 0.5) / 0.5
				local at = from:Lerp(top, 1 - (1 - up) ^ 3)
				p.CFrame = CFrame.new(at:Lerp(Where.position() or top, go * go * go)) * CFrame.Angles(u * 14 + i, u * 9, 0)
			end, function()
				p.Parent = nil
				table.insert(freeParts, p)
				if each then
					each(i)
				end
			end)
		end)
	end
end

-- An orb of light for the sleeping colossus.
function Fly.throw(to: Vector3)
	local from = Where.position()
	if not from then
		return
	end
	local p = takePart()
	p.Shape, p.Material, p.Color, p.Parent = Enum.PartType.Ball, Enum.Material.Neon, LIGHT, Emit.root()
	p.Size = Vector3.one * 1.6
	Anim.run(0.4, function(u)
		p.CFrame = CFrame.new(from:Lerp(to, u) + Vector3.new(0, math.sin(u * math.pi) * 7, 0)) * CFrame.Angles(u * 9, u * 5, 0)
	end, function()
		p.Parent = nil
		table.insert(freeParts, p)
	end)
end

local function screen(): ScreenGui
	if not gui or not gui.Parent then
		local g = Instance.new("ScreenGui")
		g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder = "FxGui", true, false, 60
		g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		gui = g
		table.clear(freeCoins)
	end
	return gui :: ScreenGui
end

local function takeCoin(): Frame
	local layer = screen()
	local c = table.remove(freeCoins)
	if not c then
		c = Instance.new("Frame")
		c.Name, c.AnchorPoint, c.BackgroundColor3, c.BorderSizePixel = "Coin", Vector2.new(0.5, 0.5), GOLD, 0
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = c
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness = GOLD_EDGE, 3
		edge.Parent = c
	end
	(c :: Frame).Parent = layer
	return c :: Frame
end

-- Centre of the HUD coin counter; the top left corner while the HUD is hidden or missing.
local function counter(): Vector2
	local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("GameUI")
	local coins: any = hud and hud:FindFirstChild("CoinsText", true)
	if not coins then
		return Vector2.new(90, 90)
	end
	return coins.AbsolutePosition + coins.AbsoluteSize / 2 - screen().AbsolutePosition
end

-- share: 0 .. 1, how much this is for the player: from a couple of coins to a shower
function Fly.coins(from: Vector3, share: number, landed: ((i: number) -> ())?)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local at, visible = camera:WorldToViewportPoint(from)
	local start = if visible and at.Z > 0 then Vector2.new(at.X, at.Y) else camera.ViewportSize / 2
	local goal = counter()
	for i = 1, math.max(2, math.floor(MOST[Quality.tier] * math.clamp(share, 0, 1) + 0.5)) do
		local a, r = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(50, 130)
		local out = start + Vector2.new(math.cos(a) * r, math.sin(a) * r * 0.7)
		task.delay(i * 0.035, function()
			local c = takeCoin()
			Anim.run(0.75, function(u)
				-- pop out and hang, then rush to the counter
				local pop, go = math.min(1, u / 0.4), math.max(0, u - 0.35) / 0.65
				local p = start:Lerp(out, 1 - (1 - pop) ^ 3):Lerp(goal, go ^ 2.4)
				local size = 30 * math.min(1, u * 7) * (1 - 0.35 * go)
				c.Position = UDim2.fromOffset(p.X, p.Y)
				c.Size = UDim2.fromOffset(size * (0.35 + 0.65 * math.abs(math.cos(u * 11 + i))), size)
			end, function()
				c.Parent = nil
				table.insert(freeCoins, c)
				if landed then
					landed(i)
				end
			end)
		end)
	end
end

return Fly
