--!strict
-- Who and where: my character, my island, and the zone a position belongs to.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local World = require(ReplicatedStorage.Shared.Config.World)

local Where = {}
local BIOME_RADIUS, ISLAND_RADIUS = 440, 95

function Where.root(player: Player?): BasePart?
	local p = player or Players.LocalPlayer
	return if p and p.Character then p.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
function Where.position(): Vector3?
	local r = Where.root()
	return if r then r.Position else nil
end

function Where.island(index: any): Model?
	local folder = workspace:FindFirstChild("Islands")
	return if folder and type(index) == "number" and index > 0 then folder:FindFirstChild("Island" .. index) :: Model? else nil
end
function Where.myIsland(): Model?
	return Where.island(Players.LocalPlayer:GetAttribute("Island"))
end
-- Direct lookup of a named piece ("Gate", "Slots/Slot3"); nil while it is not streamed in.
function Where.piece(island: Instance?, path: string): any
	local at = island
	for _, name in string.split(path, "/") do
		at = at and at:FindFirstChild(name)
	end
	return at
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
function Where.zone(pos: Vector3): string
	for id, b in World.Biomes do
		if (flat(pos) - flat(b.center)).Magnitude < BIOME_RADIUS then
			return id
		end
	end
	for i = 1, World.ISLANDS do
		if (flat(pos) - flat(World.islandCFrame(i).Position)).Magnitude < ISLAND_RADIUS then
			return "home"
		end
	end
	return "lobby"
end

return Where
