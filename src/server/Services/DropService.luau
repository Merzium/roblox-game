--!strict
-- Objects lying on the shared map: where, what and for how long. Everyone sees the same ones and the first to pick gets it.
-- They are Configurations in ReplicatedStorage.Drops (attributes only), so streaming never hides them; clients draw them.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Drops = require(Shared.Config.Drops)
local Mutations = require(Shared.Config.Mutations)
local Species = require(Shared.Config.Species)
local World = require(Shared.Config.World)
local Economy = require(Shared.Logic.Economy)
local Replicator = require(script.Parent.Parent.Replicator)

export type Drop = { species: string, mutation: string, area: string, position: Vector3, expires: number, event: string? }
export type Options = { species: string?, mutation: string?, life: number?, event: string?, luck: number? }

local DropService = {}

local drops: { [string]: Drop } = {}
local spots: { [string]: { Vector3 } } = {} -- area -> places
local nextAt: { [string]: number } = {}
local folder: Folder
local rng = Random.new()
local serial = 0

local function now(): number
	return workspace:GetServerTimeNow()
end

function DropService.remove(id: string)
	drops[id] = nil
	local node = folder:FindFirstChild(id)
	if node then
		node:Destroy()
	end
end

function DropService.get(id: string): Drop?
	return drops[id]
end

-- `odds` = a row of Config/Drops. The object can be picked by whoever has opened the area it lies in.
function DropService.add(odds: string, position: Vector3, options: Options?): string
	local o: Options = options or {}
	local zone = World.zoneAt(position)
	local species = o.species or Drops.roll(odds, zone, rng:NextNumber(), rng:NextNumber())
	local rarity = Economy.rarityOf(species)
	local drop: Drop = {
		species = species, mutation = o.mutation or Mutations.roll(rng:NextNumber(), o.luck), area = World.areaAt(zone, position),
		position = position, expires = now() + (o.life or rarity.life), event = o.event,
	}
	serial += 1
	local id = "d" .. serial
	drops[id] = drop
	local node = Instance.new("Configuration")
	node.Name = id
	for name, value in { Species = species, Mutation = drop.mutation, Area = drop.area, Position = position, Expires = drop.expires } :: { [string]: any } do
		node:SetAttribute(name, value)
	end
	node.Parent = folder
	if rarity.order >= Drops.BROADCAST and not o.species then
		Replicator.notifyAll("rare", "toast_rare_drop", { species = "species_" .. species, rarity = "rarity_" .. rarity.id, zone = "biome_" .. drop.area })
	end
	return id
end

-- A place of the area without an object, or nil.
function DropService.freeSpot(area: string): Vector3?
	local free = {}
	for _, spot in spots[area] or {} do
		local taken = false
		for _, drop in drops do
			taken = taken or (drop.position - spot).Magnitude < 1
		end
		if not taken then
			table.insert(free, spot)
		end
	end
	return if #free > 0 then free[rng:NextInteger(1, #free)] else nil
end

local function count(area: string): number
	local n = 0
	for _, drop in drops do
		n += if drop.area == area and not drop.event then 1 else 0
	end
	return n
end

local function appear(area: string)
	local spot = DropService.freeSpot(area)
	if spot and count(area) < (if area == "lobby" then Drops.IN_LOBBY else Drops.PER_AREA) then
		DropService.add(area, spot)
	end
end

-- Who opened what decides picking, so closed areas show what waits behind their wall.
function DropService.init()
	folder = Instance.new("Folder")
	folder.Name = "Drops"
	folder.Parent = ReplicatedStorage
	for _, spot in CollectionService:GetTagged("DropSpot") do
		local position = (spot :: Attachment).WorldPosition
		local area = World.areaAt(World.zoneAt(position), position)
		spots[area] = spots[area] or {}
		table.insert(spots[area], position)
	end
	for _, s in Species.list do
		assert(Economy.rarityOf(s.id), s.id)
	end
end

function DropService.start()
	for area in spots do -- a map that starts full
		for _ = 1, if area == "lobby" then Drops.IN_LOBBY else Drops.PER_AREA do
			appear(area)
		end
	end
	while true do
		task.wait(0.25)
		local at = now()
		for id, drop in table.clone(drops) do
			if at >= drop.expires then
				DropService.remove(id)
			end
		end
		for area in spots do
			if at >= (nextAt[area] or 0) then
				-- more people, more objects
				nextAt[area] = at + Drops.EVERY / math.max(1, #Players:GetPlayers() / 2)
				appear(area)
			end
		end
	end
end

return DropService
