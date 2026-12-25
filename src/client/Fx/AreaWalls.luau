--!strict
-- The walls between the areas of a biome. They exist only for the player who has not opened them; the server refuses
-- eggs, plants and runes behind them anyway. A sign with the price follows the player along the wall.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Format = require(Shared.Format)
local Locale = require(Shared.Locale)
local World = require(Shared.Config.World)

local Client = script.Parent.Parent
local Anim = require(script.Parent.Anim)
local Art = require(Client.UI.Art)
local Emit = require(script.Parent.Emit)
local Icons = require(Client.UI.Icons)
local Kit = require(Client.UI.Kit)
local Store = require(Client.Store)
local Theme = require(Client.UI.Theme)

local AreaWalls = {}
local WIDTH, HEIGHT, SIGN = 460, 90, 6 -- SIGN: height of the sign and of its prompt
type Wall = { area: World.Area, parts: { BasePart }, at: Attachment, center: Vector3 }
local walls: { [string]: Wall } = {}

local function build(area: World.Area): Wall
	local row = tonumber(string.sub(area.id, -1)) :: number - 1
	local center = World.Biomes[area.biome].center + Vector3.new(0, 0, World.AREA_Z[row])
	local color = Art.scenes[area.biome].sky
	local parts = {}
	for i, look in { { height = HEIGHT, deep = 1, clear = 0.78 }, { height = 7, deep = 1.6, clear = 0.35 } } do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = "AreaWall", true, i == 1, false, false
		p.Material, p.Color, p.Transparency = Enum.Material.Plastic, color, look.clear
		p.Size = Vector3.new(WIDTH, look.height, look.deep)
		p.CFrame = CFrame.new(center + Vector3.new(0, look.height / 2 - (if i == 1 then 20 else 1), 0))
		p.Parent = Emit.root()
		parts[i] = p
	end
	local at = Instance.new("Attachment")
	at.CFrame = CFrame.new(center + Vector3.new(0, SIGN, 0))
	at.Parent = Emit.root()
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.StudsOffsetWorldSpace, gui.MaxDistance = "AreaSign", UDim2.fromOffset(230, 104), Vector3.new(0, 7, 0), 130
	gui.AlwaysOnTop, gui.LightInfluence, gui.Adornee = true, 0, at
	local plate = Kit.box(gui, { BackgroundColor3 = Theme.navy, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), radius = 14, line = 4 })
	Icons.new(plate, "lock", 44, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
	Kit.text(plate, Locale.t("biome_" .. area.id), 22, { outlined = true, center = true, Position = UDim2.fromOffset(56, 12), Size = UDim2.new(1, -64, 0, 22) })
	Icons.new(plate, "coin", 34, { Position = UDim2.fromOffset(66, 44) })
	Kit.text(plate, Format.number(area.cost), 32, { outlined = true, TextColor3 = Theme.coin, Position = UDim2.fromOffset(106, 45), Size = UDim2.new(1, -112, 0, 32) })
	gui.Parent = at
	return { area = area, parts = parts, at = at, center = center }
end

local function sync(open: { [string]: boolean })
	for _, area in World.Areas do
		local wall = walls[area.id]
		if area.after and not open[area.id] then
			walls[area.id] = wall or build(area)
		elseif wall then
			walls[area.id] = nil
			wall.at:Destroy()
			wall.parts[1].CanCollide = false
			for _, p in wall.parts do
				local clear = p.Transparency
				Anim.run(0.9, function(u)
					p.Transparency = clear + (1 - clear) * u
				end, function()
					p:Destroy()
				end)
			end
		end
	end
end

-- Moves each sign in front of the player and returns the walls within `reach`.
function AreaWalls.near(from: Vector3, reach: number): { Wall }
	local out = {}
	for _, wall in walls do
		local offset = from - wall.center
		if math.abs(offset.X) < WIDTH / 2 and math.abs(offset.Z) < 200 then
			local side = if offset.Z < 0 then -2 else 2
			wall.at.CFrame = CFrame.new(wall.center + Vector3.new(math.clamp(offset.X, -200, 200), math.max(SIGN, offset.Y + 2), side))
			if math.abs(offset.Z) < reach then
				table.insert(out, wall)
			end
		end
	end
	return out
end

function AreaWalls.start()
	Store.changed("biomes", sync)
	local lang = Locale.lang
	Store.changed("settings", function()
		if Locale.lang == lang then
			return
		end
		lang = Locale.lang -- new language: new signs
		for id, wall in walls do
			wall.at:Destroy()
			for _, p in wall.parts do
				p:Destroy()
			end
			walls[id] = nil
		end
		sync(Store.get("biomes") or {})
	end)
end

return AreaWalls
