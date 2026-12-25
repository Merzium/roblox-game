--!strict
-- Rewards that travel: gathered items arc into the player, coins fly from the world to the HUD counter.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Anim = require(script.Parent.Anim)
local Emit = require(script.Parent.Emit)
local Quality = require(script.Parent.Quality)
local Where = require(script.Parent.Where)

local Fly = {}
local MAX_ITEMS, COINS = 6, { 5, 9, 13 }
local GOLD, GOLD_EDGE = Color3.fromRGB(255, 208, 62), Color3.fromRGB(196, 112, 20)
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

-- items = { [id] = n }. The amounts were already granted by the server; this only shows them.
function Fly.items(from: Vector3, items: { [string]: number }, landed: (() -> ())?)
	local list = {}
	for id, n in items do
		for _ = 1, math.min(n, 3) do
			table.insert(list, id)
		end
	end
	for i = 1, math.min(#list, MAX_ITEMS) do
		local item = Items.byId[list[i]]
		if not item then
			continue
		end
		task.delay((i - 1) * 0.06, function()
			local p = takePart()
			local food = item.kind == "food"
			p.Shape = if food then Enum.PartType.Ball else Enum.PartType.Block
			p.Material = if food then Enum.Material.SmoothPlastic else Enum.Material.Neon
			p.Color, p.Parent = item.color, Emit.root()
			local start = from + rng:NextUnitVector() * 1.5
			local top = start + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(5, 8), rng:NextNumber(-4, 4))
			local spin = rng:NextNumber(-9, 9)
			Anim.run(0.55, function(u)
				local root = Where.root()
				local goal = if root then root.Position else from
				local e = u * u * (3 - 2 * u)
				local at = start:Lerp(top, e):Lerp(top:Lerp(goal, e), e)
				p.Size = Vector3.one * (1.15 * math.min(1, u * 6) * (1 - math.max(0, u - 0.75) * 3))
				p.CFrame = CFrame.new(at) * CFrame.Angles(u * spin, u * spin * 0.7, 0)
			end, function()
				p.Parent = nil
				table.insert(freeParts, p)
				if i == 1 and landed then
					landed()
				end
			end)
		end)
	end
end

-- One piece of food lobbed at the boss.
function Fly.throw(to: Vector3, color: Color3)
	local from = Where.position()
	if not from then
		return
	end
	local p = takePart()
	p.Shape, p.Material, p.Color, p.Parent = Enum.PartType.Ball, Enum.Material.SmoothPlastic, color, Emit.root()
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

function Fly.coins(from: Vector3, landed: ((i: number) -> ())?)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local at, visible = camera:WorldToViewportPoint(from)
	local start = if visible and at.Z > 0 then Vector2.new(at.X, at.Y) else camera.ViewportSize / 2
	local goal = counter()
	for i = 1, COINS[Quality.tier] do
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
